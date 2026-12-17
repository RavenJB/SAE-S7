<#
.SYNOPSIS
    Retire les secrets d'un export config.xml d'OPNsense avant son ajout au dépôt.

.DESCRIPTION
    Remplace par [EXPURGÉ] le texte des éléments qui portent un secret : mots de passe
    et hashes, clés privées des certificats, clés OpenVPN et WireGuard, clés partagées
    IPsec, clés d'API, graines OTP, clés SSH autorisées, communautés SNMP et
    adresses e-mail des comptes. Après le remplacement, le script cherche les motifs
    restants (bloc PEM privé, en clair ou en base64, hash crypt, adresse e-mail) et
    refuse d'écrire la sortie s'il en trouve un.
    Compatible avec Windows PowerShell 5.1 et PowerShell 7.

.EXAMPLE
    .\configs\opnsense\Expurger-ConfigOpnsense.ps1 -Source C:\Sauvegardes\config-fw-01.xml -Destination .\configs\opnsense\config-fw-01.xml
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Source,
    [Parameter(Mandatory = $true)][string]$Destination
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Marque = '[EXPURGÉ]'

# Noms d'éléments relevés dans les modèles d'OPNsense 26.7 (opnsense/core, stable/26.7)
# et dans la configuration historique. Comparaison sans tenir compte de la casse.
$NomsSecrets = @(
    'password', 'passwd', 'bcrypt-hash', 'md5-hash', 'sha512-hash', 'ldap_bindpw', 'bindpw',
    'prv', 'prv_payload', 'privkey', 'privatekey', 'private_key',
    'key', 'tls', 'tls_key', 'tlsauth', 'shared_key', 'static_key',
    'psk', 'pre-shared-key', 'presharedkey', 'pre_shared_key', 'secret', 'radius_secret',
    'apikeys', 'otp_seed', 'authorizedkeys',
    'rocommunity', 'rwcommunity', 'community',
    # Données personnelles : adresse e-mail des comptes et destinataire des alertes Monit.
    'email', 'recipient'
)

# Motifs qui ne doivent plus apparaître dans la sortie.
$MotifsInterdits = @(
    '-----BEGIN [A-Z ]*PRIVATE KEY-----',
    '-----BEGIN OpenVPN Static key',
    # Mêmes en-têtes encodés en base64, forme utilisée par OPNsense pour les certificats.
    'LS0tLS1CRUdJTiBQUklWQVRFIEtFWS0tLS0t',
    'LS0tLS1CRUdJTiBSU0EgUFJJVkFURSBLRVktLS0t',
    'LS0tLS1CRUdJTiBFQyBQUklWQVRFIEtFWS0tLS0t',
    'LS0tLS1CRUdJTiBPUEVOU1NIIFBSSVZBVEUgS0VZLS0t',
    'LS0tLS1CRUdJTiBFTkNSWVBURUQgUFJJVkFURSBLRVktLS0t',
    'LS0tLS1CRUdJTiBPcGVuVlBOIFN0YXRpYyBrZXkgVjEtLS0t',
    # Adresse e-mail restée dans un champ non prévu.
    '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
    '\$2[aby]\$\d{2}\$',
    '\$[156]\$[^<\s]{4,}\$'
)

if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) {
    throw "Fichier source introuvable : $Source"
}

$document = New-Object System.Xml.XmlDocument
$document.PreserveWhitespace = $true
$document.Load((Resolve-Path -LiteralPath $Source).Path)

if ($document.DocumentElement.Name -ne 'opnsense') {
    throw "La racine du fichier est <$($document.DocumentElement.Name)> au lieu de <opnsense>. Ce n'est pas un export OPNsense."
}

$expurges = @{}
foreach ($element in $document.SelectNodes('//*')) {
    if ($NomsSecrets -notcontains $element.LocalName.ToLowerInvariant()) { continue }
    # Ne remplacer que les feuilles : un élément qui contient d'autres éléments est un conteneur.
    if ($element.SelectNodes('*').Count -gt 0) { continue }
    if ([string]::IsNullOrWhiteSpace($element.InnerText)) { continue }
    $element.InnerText = $Marque
    $expurges[$element.LocalName] = 1 + [int]$expurges[$element.LocalName]
}

$encodage = New-Object System.Text.UTF8Encoding($false)
$flux = New-Object System.IO.MemoryStream
$reglages = New-Object System.Xml.XmlWriterSettings
$reglages.Encoding = $encodage
$ecrivain = [System.Xml.XmlWriter]::Create($flux, $reglages)
$document.Save($ecrivain)
$ecrivain.Close()
$octets = $flux.ToArray()
$texte = $encodage.GetString($octets)

$restes = foreach ($motif in $MotifsInterdits) {
    if ($texte -match $motif) { $motif }
}
if ($restes) {
    throw "Secret encore visible après expurgation (motifs : $($restes -join ', ')). Aucun fichier écrit. Ajouter l'élément concerné à `$NomsSecrets."
}

$cible = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
$dossier = Split-Path -Parent $cible
if (-not (Test-Path -LiteralPath $dossier)) {
    New-Item -ItemType Directory -Path $dossier | Out-Null
}
[System.IO.File]::WriteAllBytes($cible, $octets)

Write-Host "Configuration expurgée écrite dans $cible"
if ($expurges.Count -eq 0) {
    Write-Warning 'Aucun élément secret trouvé. Vérifier que le fichier est bien un export complet.'
} else {
    $expurges.GetEnumerator() | Sort-Object Name | ForEach-Object {
        Write-Host ("  {0,-16} {1}" -f $_.Name, $_.Value)
    }
}
Write-Host 'Relire le fichier avant de le commiter.'
