#Requires -Version 5.1
#Requires -PSEdition Desktop
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Joint le client Windows de la maquette M10 à l’AD et vérifie la jonction.
.PARAMETER NomWindows
Nom actuel renvoyé par hostname. La jonction attribue le nom PC-01.
.PARAMETER NomControleur
Nom Windows du contrôleur de la maquette. Par défaut : DC-01.
#>
[CmdletBinding()]
param(
    [ValidateSet('Jonction', 'Recette')]
    [string] $Etape = 'Jonction',

    [ValidateNotNullOrEmpty()]
    [string] $NomWindows = 'PC-01',

    [ValidatePattern('^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,13}[a-zA-Z0-9])?$')]
    [string] $NomControleur = 'DC-01'
)

$ErrorActionPreference = 'Stop'
$domainName = 'ad.valdore-services.fr'
$dcHost = "$NomControleur.$domainName".ToLowerInvariant()
$dcIp = '10.20.20.10'
$gateway = '10.20.10.1'
$clientName = 'PC-01'
$computer = Get-CimInstance -ClassName Win32_ComputerSystem

if ($computer.Name -ne $NomWindows -or $computer.DomainRole -notin 0, 1) {
    throw "Exécute le script sur le client Windows attendu. État de $($computer.Name) (DomainRole=$($computer.DomainRole))."
}
if ($computer.PartOfDomain -and $computer.Domain -ne $domainName) {
    throw "Ce client appartient déjà à $($computer.Domain). Utilise une VM dédiée à la maquette."
}
if ($Etape -eq 'Recette' -and (-not $computer.PartOfDomain -or $computer.Name -ne $clientName)) {
    throw "La recette exige $clientName joint à $domainName après redémarrage."
}

$leases = @(Get-NetIPAddress -AddressFamily IPv4 -PrefixOrigin Dhcp -ErrorAction SilentlyContinue | Where-Object {
    $_.AddressState -eq 'Preferred' -and $_.PrefixLength -eq 24 -and
    $_.IPAddress -match '^10\.20\.10\.(?:[5-9][0-9]|1[0-9]{2})$'
})
if ($leases.Count -ne 1) {
    throw 'Un bail DHCP 10.20.10.50 à 10.20.10.199/24 est attendu. Vérifie le réseau UTIL et le DHCP du pare-feu.'
}
$network = Get-NetIPConfiguration -InterfaceIndex $leases[0].InterfaceIndex
$dns = Get-DnsClientServerAddress -InterfaceIndex $network.InterfaceIndex -AddressFamily IPv4
if ($gateway -notin $network.IPv4DefaultGateway.NextHop -or ($dns.ServerAddresses -join ',') -ne $dcIp) {
    throw "La carte UTIL doit recevoir la passerelle $gateway et le DNS $dcIp. Vérifie les options du bail DHCP."
}

$a = Resolve-DnsName -Name $dcHost -Type A -DnsOnly
$srv = Resolve-DnsName -Name "_ldap._tcp.dc._msdcs.$domainName" -Type SRV -DnsOnly
if ($dcIp -notin $a.IPAddress -or
    -not ($srv | Where-Object { $_.Type -eq 'SRV' -and $_.NameTarget.TrimEnd('.') -eq $dcHost })) {
    throw "Le DNS AD doit annoncer $dcHost à l’adresse $dcIp et publier son enregistrement SRV LDAP."
}

if (-not $computer.PartOfDomain) {
    $join = @{
        DomainName = $domainName
        Credential = Get-Credential -Message "Compte habilité à joindre un poste au domaine $domainName"
        Restart = $true
        PassThru = $true
    }
    if ($computer.Name -ne $clientName) {
        $join.NewName = $clientName
    }
    $result = Add-Computer @join
    if (-not $result.HasSucceeded) {
        throw 'La jonction au domaine a échoué.'
    }
    $result
    return
}

if ($computer.Name -ne $clientName) {
    throw "Le poste est membre du domaine mais porte encore le nom $($computer.Name). Vérifie son nom et son compte AD."
}
if (-not (Test-ComputerSecureChannel -Server $dcHost)) {
    throw "Le canal sécurisé de $clientName avec $dcHost est en échec."
}

$adminTest = Test-NetConnection -ComputerName '10.20.40.1' -Port 443 -WarningAction SilentlyContinue
[pscustomobject]@{
    Poste = $computer.Name
    Domaine = $computer.Domain
    BailIPv4 = $leases[0].IPAddress
    DNS = $dcIp
    Controleur = $dcHost
    CanalSecurise = $true
    AccesHttpsAdminDepuisUtilisateurs = $adminTest.TcpTestSucceeded
}
if ($adminTest.TcpTestSucceeded) {
    throw "Le VLAN utilisateurs peut joindre l’administration du pare-feu. Corrige la règle de filtrage."
}
Write-Host 'Ouvre une session sur PC-01 avec VALDORE\test.m10 et conserve la sortie de whoami pour la recette.'
