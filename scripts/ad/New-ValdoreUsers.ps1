<#
.SYNOPSIS
    Crée les unités d'organisation, les groupes et les comptes de l'annuaire Valdoré (tâche 16, #24).

.DESCRIPTION
    Le script se rejoue sans risque : ce qui existe déjà est laissé tel quel, seul ce qui manque est créé.
    Ordre : unités d'organisation, groupes et imbrications, compte de service LDAP, comptes du CSV.

    Les groupes suivent le modèle AGDLP : les comptes vont dans des groupes globaux (GG-), membres
    des groupes d'accès en domaine local (GDL-) qui recevront les droits sur les partages (tâche 22).

    Les mots de passe initiaux des nouveaux comptes sont générés au hasard. Ils sont écrits dans un
    fichier hors du dépôt, à remettre aux salariés puis à supprimer. Chaque salarié doit changer son
    mot de passe à la première connexion (T5, Q5).

.EXAMPLE
    .\New-ValdoreUsers.ps1

.EXAMPLE
    .\New-ValdoreUsers.ps1 -CsvPath .\nouveaux-arrivants.csv
#>
#Requires -Modules ActiveDirectory
[CmdletBinding()]
param(
    # CSV séparé par des points-virgules : Prenom;Nom;Service;Fonction;Projets;VPN
    [string]$CsvPath = (Join-Path $PSScriptRoot 'comptes-fictifs.csv'),
    [string]$MailDomain = 'valdore-services.fr',
    [string]$RootOUName = 'Valdore',
    # Fichier des mots de passe initiaux. Il doit rester hors du dépôt Git.
    [string]$PasswordFile = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) `
        "valdore-mots-de-passe-$(Get-Date -Format 'yyyyMMdd-HHmmss').csv")
)

$ErrorActionPreference = 'Stop'

# Services de l'entreprise (§2.2 du brief) et leur groupe global. Informatique s'ajoute aux cinq services.
$Services = [ordered]@{
    'Direction'                 = 'GG-Direction'
    'Commercial'                = 'GG-Commercial'
    'Conseil'                   = 'GG-Conseil'
    'Administration-RH-Finance' = 'GG-AdminRHFinance'
    'Communication'             = 'GG-Communication'
    'Informatique'              = 'GG-Informatique'
}

$AutresOU = 'Comptes-Admin', 'Comptes-Service', 'Groupes', 'Postes', 'Serveurs'

# Groupes d'accès (domaine local) et groupes globaux qui en sont membres : règles du §3.2.
# Les dossiers projets sont traités à part, à partir de la colonne Projets du CSV.
$Acces = [ordered]@{
    'GDL-Commun-RW'        = @($Services.Values)
    'GDL-Direction-RW'     = @('GG-Direction')
    'GDL-Commercial-RW'    = @('GG-Commercial')
    'GDL-Conseil-RW'       = @('GG-Conseil')
    'GDL-Communication-RW' = @('GG-Communication')
    'GDL-RH-RW'            = @('GG-AdminRHFinance')
    'GDL-RH-R'             = @('GG-Direction')
    'GDL-Sauvegardes-RW'   = @('GG-Informatique')
}

function ConvertTo-Identifiant([string]$Texte) {
    # « Émilie Le Gall » donne « emilie » et « legall » : sans accent, sans espace ni apostrophe.
    $decompose = $Texte.Normalize([Text.NormalizationForm]::FormD)
    $sansAccent = -join ($decompose.ToCharArray() | Where-Object {
        [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark'
    })
    return ($sansAccent.ToLowerInvariant() -replace '[^a-z0-9-]', '')
}

function New-MotDePasse([int]$Longueur = 16) {
    # Au moins une majuscule, une minuscule, un chiffre et un symbole. Caractères ambigus exclus (0, O, 1, l, I).
    $jeux = 'ABCDEFGHJKLMNPQRSTUVWXYZ', 'abcdefghijkmnopqrstuvwxyz', '23456789', '!#%+-=?@'
    $tous = -join $jeux
    $aleatoire = [Security.Cryptography.RandomNumberGenerator]::Create()
    $octet = [byte[]]::new(1)
    $tirer = {
        param([string]$Jeu)
        # Rejet des valeurs hors plage pour un tirage uniforme.
        $limite = 256 - (256 % $Jeu.Length)
        do { $aleatoire.GetBytes($octet) } while ($octet[0] -ge $limite)
        $Jeu[$octet[0] % $Jeu.Length]
    }
    $caracteres = [Collections.Generic.List[char]]::new()
    foreach ($jeu in $jeux) { $caracteres.Add((& $tirer $jeu)) }
    while ($caracteres.Count -lt $Longueur) { $caracteres.Add((& $tirer $tous)) }
    # Mélange de Fisher-Yates pour ne pas laisser les quatre caractères imposés en tête.
    for ($i = $caracteres.Count - 1; $i -gt 0; $i--) {
        do { $aleatoire.GetBytes($octet) } while ($octet[0] -ge 256 - (256 % ($i + 1)))
        $j = $octet[0] % ($i + 1)
        $caracteres[$i], $caracteres[$j] = $caracteres[$j], $caracteres[$i]
    }
    return -join $caracteres
}

function New-OUSiAbsente([string]$Nom, [string]$Parent) {
    $dn = "OU=$Nom,$Parent"
    if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$dn'")) {
        New-ADOrganizationalUnit -Name $Nom -Path $Parent -ProtectedFromAccidentalDeletion $true
        Write-Host "  + unité d'organisation $Nom"
    }
    return $dn
}

function New-GroupeSiAbsent([string]$Nom, [string]$Etendue, [string]$Description) {
    if (-not (Get-ADGroup -Filter "SamAccountName -eq '$Nom'")) {
        New-ADGroup -Name $Nom -SamAccountName $Nom -GroupScope $Etendue -GroupCategory Security `
            -Path $script:OUGroupes -Description $Description
        Write-Host "  + groupe $Nom"
    }
}

function Add-MembreSiAbsent([string]$Groupe, [string]$Membre) {
    $groupeAD = Get-ADGroup -Identity $Groupe -Properties member
    $membreAD = Get-ADObject -Filter "sAMAccountName -eq '$Membre'"
    if (-not $membreAD) { throw "Objet introuvable dans l'annuaire : $Membre" }
    if ($groupeAD.member -notcontains $membreAD.DistinguishedName) {
        Add-ADGroupMember -Identity $groupeAD -Members $membreAD.DistinguishedName
        Write-Host "  + $Membre dans $Groupe"
    }
}

# Le fichier des mots de passe ne doit pas atterrir dans le dépôt.
$depot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$dossierMotsDePasse = [IO.Path]::GetFullPath((Split-Path $PasswordFile -Parent))
if ($dossierMotsDePasse.StartsWith($depot, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Le fichier des mots de passe doit être hors du dépôt Git ($depot). Changer -PasswordFile."
}

$domaine = Get-ADDomain
$racine = $domaine.DistinguishedName
$nouveaux = [Collections.Generic.List[object]]::new()

Write-Host "Domaine $($domaine.DNSRoot)" -ForegroundColor Cyan

Write-Host 'Unités d''organisation' -ForegroundColor Cyan
$OURacine = New-OUSiAbsente $RootOUName $racine
$OUServices = @{}
foreach ($service in $Services.Keys) {
    $OUServices[$service] = New-OUSiAbsente $service $OURacine
}
$OUAutres = @{}
foreach ($nom in $AutresOU) {
    $OUAutres[$nom] = New-OUSiAbsente $nom $OURacine
}
$script:OUGroupes = $OUAutres['Groupes']

Write-Host 'Groupes' -ForegroundColor Cyan
foreach ($service in $Services.Keys) {
    New-GroupeSiAbsent $Services[$service] 'Global' "Salariés du service $service"
}
New-GroupeSiAbsent 'GG-VPN' 'Global' 'Télétravailleurs autorisés sur OpenVPN'
foreach ($groupeAcces in $Acces.Keys) {
    New-GroupeSiAbsent $groupeAcces 'DomainLocal' 'Droits sur un partage (§3.2)'
    foreach ($membre in $Acces[$groupeAcces]) {
        Add-MembreSiAbsent $groupeAcces $membre
    }
}

Write-Host 'Compte de service LDAP' -ForegroundColor Cyan
$compteService = 'svc-ldap'
if (-not (Get-ADUser -Filter "SamAccountName -eq '$compteService'")) {
    $motDePasse = New-MotDePasse 24
    New-ADUser -Name $compteService -SamAccountName $compteService `
        -UserPrincipalName "$compteService@$($domaine.DNSRoot)" `
        -Path $OUAutres['Comptes-Service'] `
        -Description 'Lecture seule de l''annuaire pour pfSense, Modoboa et Zabbix' `
        -AccountPassword (ConvertTo-SecureString $motDePasse -AsPlainText -Force) `
        -PasswordNeverExpires $true -CannotChangePassword $true -Enabled $true
    $nouveaux.Add([pscustomobject]@{ Identifiant = $compteService; Nom = 'Compte de service LDAP'; MotDePasse = $motDePasse })
    Write-Host "  + $compteService"
}

Write-Host 'Comptes des salariés' -ForegroundColor Cyan
$lignes = Import-Csv -Path $CsvPath -Delimiter ';' -Encoding UTF8
foreach ($ligne in $lignes) {
    $nomComplet = "$($ligne.Prenom) $($ligne.Nom)".Trim()
    if (-not $Services.Contains($ligne.Service)) {
        Write-Warning "Service inconnu « $($ligne.Service) » pour $nomComplet : ligne ignorée."
        continue
    }

    $login = "$(ConvertTo-Identifiant $ligne.Prenom).$(ConvertTo-Identifiant $ligne.Nom)"
    # sAMAccountName est limité à 20 caractères ; l'UPN et l'adresse gardent le nom complet.
    $sam = if ($login.Length -gt 20) { $login.Substring(0, 20) } else { $login }

    if (-not (Get-ADUser -Filter "SamAccountName -eq '$sam'")) {
        $motDePasse = New-MotDePasse
        $compte = @{
            Name                  = $nomComplet
            GivenName             = $ligne.Prenom
            Surname               = $ligne.Nom
            DisplayName           = $nomComplet
            SamAccountName        = $sam
            UserPrincipalName     = "$login@$($domaine.DNSRoot)"
            EmailAddress          = "$login@$MailDomain"
            Department            = $ligne.Service
            Company               = 'Valdoré Services'
            Path                  = $OUServices[$ligne.Service]
            AccountPassword       = ConvertTo-SecureString $motDePasse -AsPlainText -Force
            ChangePasswordAtLogon = $true
            Enabled               = $true
        }
        if ($ligne.Fonction) { $compte.Title = $ligne.Fonction }
        New-ADUser @compte
        $nouveaux.Add([pscustomobject]@{ Identifiant = $sam; Nom = $nomComplet; MotDePasse = $motDePasse })
        Write-Host "  + $sam ($($ligne.Service))"
    }

    Add-MembreSiAbsent $Services[$ligne.Service] $sam
    if ($ligne.VPN -match '^\s*(oui|o|yes|y|1)\s*$') {
        Add-MembreSiAbsent 'GG-VPN' $sam
    }

    # Projets : consultants en écriture, commerciaux en lecture sur les projets de leurs clients (§3.2).
    $projets = @($ligne.Projets -split '[,\s]+' | Where-Object { $_ } | ForEach-Object { (ConvertTo-Identifiant $_).ToUpperInvariant() })
    foreach ($projet in $projets) {
        $consultants = "GG-PRJ-$projet-Consultants"
        $commerciaux = "GG-PRJ-$projet-Commerciaux"
        New-GroupeSiAbsent $consultants 'Global' "Consultants affectés au projet $projet"
        New-GroupeSiAbsent $commerciaux 'Global' "Commerciaux du client du projet $projet"
        New-GroupeSiAbsent "GDL-PRJ-$projet-RW" 'DomainLocal' "Écriture sur le dossier du projet $projet"
        New-GroupeSiAbsent "GDL-PRJ-$projet-R" 'DomainLocal' "Lecture du dossier du projet $projet"
        Add-MembreSiAbsent "GDL-PRJ-$projet-RW" $consultants
        Add-MembreSiAbsent "GDL-PRJ-$projet-R" $commerciaux

        switch ($ligne.Service) {
            'Conseil'    { Add-MembreSiAbsent $consultants $sam }
            'Commercial' { Add-MembreSiAbsent $commerciaux $sam }
            default      { Write-Warning "$nomComplet ($($ligne.Service)) : projet $projet ignoré, réservé au conseil et au commercial." }
        }
    }
}

Write-Host ''
if ($nouveaux.Count -gt 0) {
    $nouveaux | Export-Csv -Path $PasswordFile -Delimiter ';' -Encoding UTF8 -NoTypeInformation
    Write-Host "$($nouveaux.Count) compte(s) créé(s). Mots de passe initiaux : $PasswordFile" -ForegroundColor Yellow
    Write-Host 'Remettre chaque mot de passe à son titulaire, puis supprimer ce fichier. Ne jamais le versionner.' -ForegroundColor Yellow
}
else {
    Write-Host 'Aucun nouveau compte : l''annuaire était déjà à jour.' -ForegroundColor Green
}
