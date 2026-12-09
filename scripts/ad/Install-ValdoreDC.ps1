<#
.SYNOPSIS
    Transforme un Windows Server vierge en contrôleur de domaine Valdoré (tâche 15, #23).

.DESCRIPTION
    Relancer le script jusqu'à ce qu'il annonce la fin. Chaque lancement fait l'étape suivante :
      1. nom et adresse IP fixes, puis redémarrage ;
      2. rôles AD DS et DNS, création de la forêt, puis redémarrage automatique ;
      3. client DNS, redirecteur DNS, corbeille AD et contrôles.

    Aucun mot de passe n'est écrit dans le script. Celui du mode restauration (DSRM) est demandé
    à l'étape 2 et se conserve hors Git.

.EXAMPLE
    .\Install-ValdoreDC.ps1
    Valeurs du plan d'adressage proposé : SRV-DC01, 10.20.20.10/24, ad.valdore-services.fr.

.EXAMPLE
    .\Install-ValdoreDC.ps1 -ComputerName DC-01 -DnsForwarder ''
    Nom de la fiche du premier test M10, sans redirecteur (VM locale sans Internet simulé).
#>
#Requires -RunAsAdministrator
[CmdletBinding()]
param(
    [ValidateLength(1, 15)]
    [string]$ComputerName = 'SRV-DC01',
    [string]$IPAddress = '10.20.20.10',
    [ValidateRange(8, 30)]
    [int]$PrefixLength = 24,
    [string]$Gateway = '10.20.20.1',
    [string]$DomainName = 'ad.valdore-services.fr',
    [ValidateLength(1, 15)]
    [string]$NetbiosName = 'VALDORE',
    # Serveur DNS de l'Internet simulé (tâche 24). Chaîne vide : pas de redirecteur.
    [string]$DnsForwarder = '198.51.100.53',
    # Carte réseau à configurer. Obligatoire si plusieurs cartes sont actives.
    [string]$InterfaceAlias
)

$ErrorActionPreference = 'Stop'

function Write-Etape([string]$Message) {
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Get-CarteReseau {
    if ($InterfaceAlias) {
        return Get-NetAdapter -Name $InterfaceAlias
    }
    $cartes = @(Get-NetAdapter | Where-Object Status -eq 'Up')
    if ($cartes.Count -ne 1) {
        throw "Cartes réseau actives : $($cartes.Name -join ', '). Préciser la bonne avec -InterfaceAlias."
    }
    return $cartes[0]
}

function Test-AdresseFixe {
    $carte = Get-CarteReseau
    $adresses = Get-NetIPAddress -InterfaceIndex $carte.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
    return ($adresses.IPAddress -contains $IPAddress)
}

# Étape 1 : nom et adresse IP fixes.
function Set-NomEtAdresse {
    $carte = Get-CarteReseau

    if (-not (Test-AdresseFixe)) {
        Write-Etape "Adresse $IPAddress/$PrefixLength sur la carte « $($carte.Name) »"
        Set-NetIPInterface -InterfaceIndex $carte.ifIndex -Dhcp Disabled
        Get-NetIPAddress -InterfaceIndex $carte.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue |
            Remove-NetIPAddress -Confirm:$false
        Get-NetRoute -InterfaceIndex $carte.ifIndex -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
            Remove-NetRoute -Confirm:$false
        $adresse = @{
            InterfaceIndex = $carte.ifIndex
            IPAddress      = $IPAddress
            PrefixLength   = $PrefixLength
        }
        if ($Gateway) { $adresse.DefaultGateway = $Gateway }
        New-NetIPAddress @adresse | Out-Null
    }

    if ($env:COMPUTERNAME -ne $ComputerName) {
        Write-Etape "Renommage de $env:COMPUTERNAME en $ComputerName"
        Rename-Computer -NewName $ComputerName -Force
        Write-Etape 'Redémarrage. Relancer ensuite le script pour l''étape 2.'
        Restart-Computer -Force
    }
}

# Étape 2 : rôles AD DS et DNS, puis nouvelle forêt.
function Install-Foret {
    Write-Etape 'Installation des rôles AD DS et DNS'
    Install-WindowsFeature -Name AD-Domain-Services, DNS -IncludeManagementTools | Out-Null
    Import-Module ADDSDeployment

    do {
        $dsrm = Read-Host 'Mot de passe du mode restauration (DSRM), à conserver hors Git' -AsSecureString
        $confirmation = Read-Host 'Confirmer le mot de passe' -AsSecureString
        $identiques = ([Net.NetworkCredential]::new('', $dsrm).Password -ceq
                       [Net.NetworkCredential]::new('', $confirmation).Password)
        if (-not $identiques) { Write-Warning 'Les deux saisies diffèrent.' }
    } until ($identiques)

    Write-Etape "Création de la forêt $DomainName ($NetbiosName). Le serveur redémarre tout seul à la fin."
    Write-Etape 'Après le redémarrage, ouvrir une session avec le compte du domaine et relancer le script pour l''étape 3.'
    Install-ADDSForest `
        -DomainName $DomainName `
        -DomainNetbiosName $NetbiosName `
        -InstallDns `
        -SafeModeAdministratorPassword $dsrm `
        -Force
}

# Étape 3 : réglages après la promotion, puis contrôles.
function Complete-Controleur {
    Import-Module ActiveDirectory, DnsServer
    $carte = Get-CarteReseau

    Write-Etape 'Client DNS du contrôleur pointé sur lui-même'
    Set-DnsClientServerAddress -InterfaceIndex $carte.ifIndex -ServerAddresses $IPAddress, '127.0.0.1'

    if ($DnsForwarder) {
        $redirecteurs = @((Get-DnsServerForwarder).IPAddress | ForEach-Object { $_.IPAddressToString })
        if ($redirecteurs -notcontains $DnsForwarder) {
            Write-Etape "Redirecteur DNS vers $DnsForwarder"
            Add-DnsServerForwarder -IPAddress $DnsForwarder
        }
    }

    $corbeille = Get-ADOptionalFeature -Filter "Name -eq 'Recycle Bin Feature'"
    if (-not $corbeille.EnabledScopes) {
        Write-Etape 'Activation de la corbeille AD'
        Enable-ADOptionalFeature -Identity $corbeille -Scope ForestOrConfigurationSet `
            -Target (Get-ADForest).Name -Confirm:$false
    }

    Write-Etape 'Contrôle dcdiag (aucune ligne = aucune erreur)'
    dcdiag /q

    Write-Etape "Contrôle DNS : $ComputerName.$DomainName"
    Resolve-DnsName "$ComputerName.$DomainName" | Format-Table Name, Type, IPAddress -AutoSize

    Write-Host ''
    Write-Host "Contrôleur de domaine prêt. Étape suivante : .\New-ValdoreUsers.ps1 (tâche 16)." -ForegroundColor Green
}

$roleDomaine = (Get-CimInstance Win32_ComputerSystem).DomainRole   # 4 ou 5 : contrôleur de domaine

if ($roleDomaine -ge 4) {
    Complete-Controleur
}
elseif ($env:COMPUTERNAME -ne $ComputerName -or -not (Test-AdresseFixe)) {
    Set-NomEtAdresse
}
else {
    Install-Foret
}
