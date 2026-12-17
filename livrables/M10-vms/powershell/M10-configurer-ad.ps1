#Requires -Version 5.1
#Requires -PSEdition Desktop
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Prépare le premier contrôleur AD DS et DNS de la maquette M10.
.DESCRIPTION
Exécuter depuis la console du serveur dédié et autorisé, sur le réseau isolé M10.
Reseau configure la carte choisie. Promotion crée la forêt après contrôle des
prérequis. Recette vérifie AD et DNS après redémarrage et crée le compte test.m10.
.PARAMETER NomWindows
Nom renvoyé par hostname sur le serveur autorisé. Il peut différer du nom
de la machine physique serveur-34. Utiliser la même valeur à chaque étape.
#>
[CmdletBinding()]
param(
    [ValidateSet('Reseau', 'Promotion', 'Recette')]
    [string] $Etape = 'Promotion',

    [ValidateRange(1, [int]::MaxValue)]
    [int] $InterfaceIndex,

    [ValidateNotNullOrEmpty()]
    [string] $NomWindows = 'Serv2K-25-HP'
)

$ErrorActionPreference = 'Stop'
$domainName = 'ad.valdore-services.fr'
$netBiosName = 'VALDORE'
$serverIp = '10.20.20.10'
$gateway = '10.20.20.1'
$prefixLength = 24
$computer = Get-CimInstance -ClassName Win32_ComputerSystem

if ($computer.Name -ne $NomWindows) {
    throw "Machine détectée : $($computer.Name). Machine attendue : $NomWindows. Vérifie le serveur, puis relance avec -NomWindows '$($computer.Name)'."
}
if ($Etape -eq 'Recette') {
    if ($computer.DomainRole -notin 4, 5 -or $computer.Domain -ne $domainName) {
        throw "La recette exige un contrôleur de $domainName après redémarrage."
    }
} elseif ($computer.DomainRole -ne 2 -or $computer.PartOfDomain) {
    throw "La préparation et la promotion exigent un Windows Server autonome. État de $($computer.Name) (DomainRole=$($computer.DomainRole), PartOfDomain=$($computer.PartOfDomain), Domain=$($computer.Domain))."
}

$serverAddresses = @(Get-NetIPAddress -AddressFamily IPv4 | Where-Object IPAddress -eq $serverIp)
if ($Etape -eq 'Reseau') {
    if (-not $InterfaceIndex) {
        throw "Indique l’index de la carte du VLAN serveurs. Consulte Get-NetAdapter."
    }
    $network = Get-NetIPConfiguration -InterfaceIndex $InterfaceIndex
    if ($network.NetAdapter.Status -ne 'Up') {
        throw "La carte $InterfaceIndex doit être reliée au réseau de la maquette."
    }
    if ($serverAddresses | Where-Object InterfaceIndex -ne $InterfaceIndex) {
        throw "$serverIp est déjà attribuée à une autre carte de ce serveur."
    }
    if ($network.IPv4Address | Where-Object { $_.IPAddress -ne $serverIp -and $_.PrefixOrigin -ne 'WellKnown' }) {
        throw 'La carte a déjà une autre adresse IPv4. Vérifie son affectation au VLAN serveurs.'
    }
    if (-not $serverAddresses) {
        if ($network.IPv4DefaultGateway) {
            throw 'La carte a déjà une passerelle IPv4. Vérifie son affectation au VLAN serveurs.'
        }
        New-NetIPAddress -InterfaceIndex $InterfaceIndex -AddressFamily IPv4 `
            -IPAddress $serverIp -PrefixLength $prefixLength -DefaultGateway $gateway
        return
    }
}

if ($serverAddresses.Count -ne 1 -or $serverAddresses[0].PrefixLength -ne $prefixLength -or
    $serverAddresses[0].PrefixOrigin -ne 'Manual' -or $serverAddresses[0].AddressState -ne 'Preferred') {
    throw "Le serveur doit avoir une adresse statique utilisable $serverIp/$prefixLength."
}
$network = Get-NetIPConfiguration -InterfaceIndex $serverAddresses[0].InterfaceIndex
if ($gateway -notin $network.IPv4DefaultGateway.NextHop) {
    throw "La passerelle IPv4 attendue sur la carte de la maquette est $gateway."
}
if ($Etape -eq 'Reseau') {
    $network
    return
}

if ($Etape -eq 'Promotion') {
    $role = Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools
    if (-not $role.Success) {
        throw "Installation du rôle AD DS en échec ($($role.ExitCode))."
    }
    if ($role.RestartNeeded -eq 'Yes') {
        Write-Warning "Redémarre le serveur, puis relance l’étape Promotion."
        return
    }

    $forest = @{
        DomainName = $domainName
        DomainNetbiosName = $netBiosName
        InstallDns = $true
        CreateDnsDelegation = $false
        SafeModeAdministratorPassword = Read-Host 'Nouveau mot de passe de récupération DSRM' -AsSecureString
    }

    try {
        $checks = @(ADDSDeployment\Test-ADDSForestInstallation @forest)
        $checks | Format-Table Status, Message -AutoSize | Out-Host
        if (-not $checks -or ($checks | Where-Object { $_.Status -ne 'Success' -or $_.RebootRequired })) {
            throw "La vérification des prérequis AD DS n’a pas abouti."
        }
        ADDSDeployment\Install-ADDSForest @forest -Confirm
    } catch {
        Write-Warning "Consulte $env:windir\debug\dcpromoui.log et dcpromo.log en cas d’échec de la promotion."
        throw
    } finally {
        $forest.SafeModeAdministratorPassword.Dispose()
    }
    return
}

$dcName = "$($computer.Name).$domainName"
$srv = Resolve-DnsName -Name "_ldap._tcp.dc._msdcs.$domainName" -Type SRV -Server $serverIp -DnsOnly
$a = Resolve-DnsName -Name $dcName -Type A -Server $serverIp -DnsOnly
if (-not ($srv | Where-Object { $_.Type -eq 'SRV' -and $_.NameTarget.TrimEnd('.') -eq $dcName }) -or
    $serverIp -notin $a.IPAddress) {
    throw "Les enregistrements DNS du contrôleur $dcName doivent pointer vers $serverIp."
}

$dnsClient = Get-DnsClientServerAddress -InterfaceIndex $network.InterfaceIndex -AddressFamily IPv4
if (($dnsClient.ServerAddresses -join ',') -ne $serverIp) {
    Set-DnsClientServerAddress -InputObject $dnsClient -ServerAddresses $serverIp
}

$domain = Get-ADDomain -Server $dcName
if ($domain.DNSRoot -ne $domainName -or $domain.Forest -ne $domainName -or $domain.NetBIOSName -ne $netBiosName) {
    throw "Le domaine local ne correspond pas à la forêt M10 $domainName ($netBiosName)."
}

$testUser = Get-ADUser -Filter "SamAccountName -eq 'test.m10'" -Server $dcName
if (-not $testUser) {
    $password = Read-Host 'Mot de passe fictif du compte test.m10' -AsSecureString
    try {
        $testUser = New-ADUser -Name 'test.m10' -SamAccountName 'test.m10' `
            -UserPrincipalName "test.m10@$domainName" -Path $domain.UsersContainer `
            -AccountPassword $password -Enabled $true -PassThru -Server $dcName
    } finally {
        $password.Dispose()
    }
}
if (-not $testUser.Enabled) {
    throw 'Le compte test.m10 existe mais est désactivé. Vérifie son état et la stratégie de mot de passe dans AD.'
}

$srv | Where-Object Type -eq 'SRV' | Select-Object Name, NameTarget, Port
Write-Host "AD et DNS vérifiés. Compte $netBiosName\test.m10 actif pour la recette sur PC-01."
