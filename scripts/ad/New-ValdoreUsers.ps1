#Requires -Version 5.1
<#
.SYNOPSIS
Construit le plan hors ligne. Avec -Domaine, compare sur le DC local.
-Appliquer ajoute les objets manquants après contrôle de tous les conflits.
-InitialiserExistants active une fois le changement au premier accès des
salariés du laboratoire créés avant ce script, sans réinitialiser leur secret.
#>
[CmdletBinding(DefaultParameterSetName='Plan', SupportsShouldProcess)]
param(
    [string] $Csv = (Join-Path $PSScriptRoot 'comptes-fictifs.csv'),
    [Parameter(ParameterSetName='Lecture', Mandatory)] [switch] $Domaine,
    [Parameter(ParameterSetName='Ecriture', Mandatory)] [switch] $Appliquer,
    [Parameter(ParameterSetName='Ecriture')] [switch] $InitialiserExistants
)

$ErrorActionPreference = 'Stop'
$dns = 'ad.valdore-services.fr'
$base = 'DC=ad,DC=valdore-services,DC=fr'
$racine = "OU=Valdore,$base"
$marque = 'SAE M10 - laboratoire Valdore'
$services = [ordered]@{
    Direction = 'GG_DIR'
    Commercial = 'GG_COM'
    Conseil = 'GG_CONSEIL'
    'Administration-RH-Finance' = 'GG_RH'
    Communication = 'GG_COMM'
    Informatique = 'GG_IT_USAGERS'
}

$unites = @($racine)
foreach ($nom in 'Utilisateurs','Groupes','Comptes-Admin','Comptes-Service','Postes','Serveurs') {
    $unites += "OU=$nom,$racine"
}
foreach ($service in $services.Keys) { $unites += "OU=$service,OU=Utilisateurs,$racine" }

# Chaque valeur contient les membres directs du groupe. Seuls les groupes
# locaux de domaine DL_* seront associés aux ACL des ressources.
$groupes = @{
    DL_COMMUN_RW = @($services.Values) + 'GG_IT'
    GG_IT = @()
    GG_AD_DEVERROUILLAGE = @('adm-ines.rivet')
    DL_DIRECTION_RW = 'GG_DIR'
    DL_COMMERCIAL_RW = 'GG_COM'
    DL_CONSEIL_RW = 'GG_CONSEIL'
    DL_COMMUNICATION_RW = 'GG_COMM'
    DL_RH_PAIE_RW = 'GG_RH'
    DL_RH_PAIE_RO = 'GG_DIR'
    DL_SAUVEGARDES_RW = 'GG_IT'
    DL_OUTILS_ADMIN = 'GG_IT'
    'GG-VPN' = @()
}
foreach ($nom in $services.Values) { $groupes[$nom] = @() }
$projets = 'A-001','B-001'
foreach ($projet in $projets) {
    foreach ($droit in 'RW','RO') {
        $groupes["GG_$($projet)_$droit"] = @()
        $groupes["DL_$($projet)_$droit"] = "GG_$($projet)_$droit"
    }
}

$comptes = @{}
$lignes = @(Import-Csv -LiteralPath $Csv -Delimiter ';' -Encoding UTF8)
if ($lignes.Count -lt 20 -or ($lignes[0].PSObject.Properties.Name -join ';') -cne 'Prenom;Nom;Service;Projets;VPN') {
    throw 'CSV attendu : Prenom;Nom;Service;Projets;VPN et au moins 20 salariés.'
}
foreach ($ligne in $lignes) {
    $service = $ligne.Service
    $login = "$($ligne.Prenom).$($ligne.Nom)".ToLowerInvariant()
    if ($login -cnotmatch '^[a-z]+(-[a-z]+)*\.[a-z]+(-[a-z]+)*$' -or $login.Length -gt 20 -or
        $comptes.ContainsKey($login) -or $service -cnotin $services.Keys -or $ligne.VPN -cnotin 'Oui','Non') {
        throw "Identifiant en doublon ou ligne incorrecte pour $login."
    }
    $groupes[$services[$service]] += $login
    if ($ligne.VPN -eq 'Oui') { $groupes['GG-VPN'] += $login }
    if ($ligne.Projets) {
        $droit = switch ($service) {
            'Commercial' { 'RO' }
            'Conseil' { 'RW' }
            default { throw "Affectation projet interdite pour $login." }
        }
        foreach ($projet in $ligne.Projets.Split(',')) {
            $groupe = "GG_$($projet)_$droit"
            if ($projet -cnotin $projets -or $login -in $groupes[$groupe]) {
                throw "Projet inconnu ou répété pour $login."
            }
            $groupes[$groupe] += $login
        }
    }
    $comptes[$login] = @{
        Name = "$($ligne.Prenom) $($ligne.Nom)"
        GivenName = $ligne.Prenom
        Surname = $ligne.Nom
        Department = $service
        Path = "OU=$service,OU=Utilisateurs,$racine"
        EmailAddress = "$login@valdore-services.fr"
        ChangePasswordAtLogon = $true
    }
}
foreach ($service in $services.Keys) {
    if ($service -ne 'Informatique' -and $service -notin $lignes.Service) { throw "Service absent : $service." }
}
foreach ($application in 'pfsense','modoboa','zabbix') {
    $login = "svc-ldap-$application"
    $comptes[$login] = @{
        Name = $login
        Path = "OU=Comptes-Service,$racine"
        ChangePasswordAtLogon = $false
        AccountNotDelegated = $true
    }
}

# La délégation est accordée séparément. Aucune ligne du CSV ne peut produire
# un compte d'administration ou ajouter un salarié au groupe GG_IT.
if ($comptes.ContainsKey('ines.rivet')) { throw 'Identifiant réservé au binôme support.' }
$comptes['ines.rivet'] = @{
    Name='Ines Rivet'; GivenName='Ines'; Surname='Rivet'; Department='Informatique'
    Path="OU=Informatique,OU=Utilisateurs,$racine"; EmailAddress='ines.rivet@valdore-services.fr'
    ChangePasswordAtLogon=$true
}
$groupes['GG_IT_USAGERS'] += 'ines.rivet'
$comptes['adm-ines.rivet'] = @{
    Name='adm-ines.rivet'; Path="OU=Comptes-Admin,$racine"
    ChangePasswordAtLogon=$true; AccountNotDelegated=$true
}

if (-not ($Domaine -or $Appliquer)) {
    return [pscustomobject]@{ Unites=$unites; Comptes=$comptes; Groupes=$groupes }
}

$machine = Get-CimInstance -ClassName Win32_ComputerSystem
if ($machine.DomainRole -notin 4,5 -or $machine.Domain -ne $dns) {
    throw "Exécuter sur un contrôleur de $dns."
}
$dc = "$env:COMPUTERNAME.$dns"
$attributs = 'sAMAccountName','description','mail','userPrincipalName','department','groupType',
    'member','memberOf','pwdLastSet','lastLogon','lastLogonTimestamp','userAccountControl','primaryGroupID'
$parDN = @{}
$parLogin = @{}
$adresses = @{}
# Une seule lecture du petit domaine de recette, y compris les homonymes hors de Valdore.
foreach ($objet in Get-ADObject -Server $dc -SearchBase $base -LDAPFilter '(|(objectClass=organizationalUnit)(sAMAccountName=*)(mail=*)(userPrincipalName=*))' -Properties $attributs) {
    $parDN[$objet.DistinguishedName] = $objet
    if ($objet.sAMAccountName) { $parLogin[$objet.sAMAccountName] = $objet }
    foreach ($adresse in $objet.mail,$objet.userPrincipalName) {
        if ($adresse) { $adresses[$adresse] += @($objet.DistinguishedName) }
    }
}

function New-ActionAD ($type, $nom, $cible) {
    [pscustomobject]@{ Type=$type; Nom=$nom; Cible=$cible }
}

# Valider tout le plan avant de modifier le premier objet.
$actions = @(
    foreach ($dn in $unites) {
        if (-not $parDN[$dn]) {
            $ou, $parent = $dn -split ',',2
            New-ActionAD 'OU' $ou.Substring(3) $parent
        } elseif ($parDN[$dn].ObjectClass -ne 'organizationalUnit') {
            throw "Conflit d'OU : $dn."
        }
    }
    $noms = @{}
    foreach ($nom in ($groupes.Keys | Sort-Object)) {
        $dn = "CN=$nom,OU=Groupes,$racine"
        $noms[$nom] = $dn
        $portee = if ($nom -like 'DL_*') { 'DomainLocal' } else { 'Global' }
        $typeAD = if ($portee -eq 'Global') { -2147483646 } else { -2147483644 }
        $existant = $parLogin[$nom]
        if (-not $existant -and -not $parDN[$dn]) {
            New-ActionAD 'Groupe' $nom $portee
        } elseif ($existant.DistinguishedName -ne $dn -or $existant.groupType -ne $typeAD -or
                  $existant.Description -ne $marque) {
            throw "Groupe en conflit : $nom."
        }
    }
    foreach ($nom in $groupes.Keys) {
        foreach ($parent in $parLogin[$nom].memberOf) {
            if ($parent -notin $noms.Values) { throw "Appartenance inattendue du groupe $nom." }
        }
    }
    foreach ($login in ($comptes.Keys | Sort-Object)) {
        $fiche = $comptes[$login]
        $dn = "CN=$($fiche.Name),$($fiche.Path)"
        $noms[$login] = $dn
        $existant = $parLogin[$login]
        foreach ($adresse in "$login@$dns",$fiche.EmailAddress) {
            if ($adresse -and ($adresses[$adresse] | Where-Object { $_ -and $_ -ne $dn })) {
                throw "Adresse déjà utilisée pour $login."
            }
        }
        if (-not $existant -and -not $parDN[$dn]) {
            New-ActionAD 'Compte' $login $fiche.Path
            continue
        }
        if ($existant.ObjectClass -ne 'user' -or $existant.DistinguishedName -ne $dn -or
            $existant.Description -ne $marque -or $existant.userPrincipalName -ne "$login@$dns" -or
            $existant.mail -ne $fiche.EmailAddress -or $existant.department -ne $fiche.Department -or
            ($existant.userAccountControl -band 2)) {
            throw "Identité en conflit ou compte désactivé : $login."
        }
        if ($existant.primaryGroupID -ne 513) { throw "Groupe principal inattendu pour $login." }
        foreach ($parent in $existant.memberOf) {
            if ($parent -notin $noms.Values) { throw "Appartenance inattendue de $login." }
        }
        if (-not $fiche.ChangePasswordAtLogon) {
            if ($existant.memberOf -or -not $existant.pwdLastSet) {
                throw "Groupes ou état du compte LDAP à vérifier : $login."
            }
        } elseif ($existant.pwdLastSet -and -not $existant.lastLogon -and -not $existant.lastLogonTimestamp) {
            New-ActionAD 'PremiereConnexion' $login $dn
        }
    }
    foreach ($nom in ($groupes.Keys | Sort-Object)) {
        $actuels = $parLogin[$nom].member
        $prevus = foreach ($membre in $groupes[$nom]) { $noms[$membre] }
        foreach ($dn in $actuels) {
            if ($dn -notin $prevus) { throw "Membre inattendu de $nom. Vérifier les droits avant de poursuivre." }
        }
        foreach ($membre in $groupes[$nom]) {
            if ($noms[$membre] -notin $actuels) { New-ActionAD 'Membre' $membre $nom }
        }
    }
)
if (-not $Appliquer -or -not $actions.Count) { return $actions }
if ($InitialiserExistants -and @(Get-ADDomainController -Filter * -Server $dc).Count -ne 1) {
    throw 'La reprise des anciens comptes est limitée à un domaine à contrôleur unique.'
}
if (-not $InitialiserExistants -and 'PremiereConnexion' -in $actions.Type) {
    throw 'Vérifier les anciens comptes avec -Domaine avant de demander -InitialiserExistants.'
}
if (-not $PSCmdlet.ShouldProcess($dc, "Appliquer $($actions.Count) opérations AD")) { return $actions }

function New-MotDePasse {
    $alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!%'
    $octets = New-Object byte[] 32
    $generateur = [Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        do {
            $generateur.GetBytes($octets)
            $secret = -join $(foreach ($octet in $octets) { $alphabet[$octet -band 63] })
        } until ($secret -cmatch '[A-Z]' -and $secret -cmatch '[a-z]' -and $secret -match '\d' -and $secret -match '[!%]')
        return $secret
    } finally { $generateur.Dispose() }
}

# Un répertoire neuf par import. Aucun secret avant la pose de la DACL.
if ('Compte' -in $actions.Type) {
    $dossier = Join-Path $env:ProgramFiles "SAE-M10\Acces-$([guid]::NewGuid())"
    $null = New-Item -ItemType Directory -Path $dossier
    $acl = [Security.AccessControl.DirectorySecurity]::new()
    $acl.SetAccessRuleProtection($true, $false)
    foreach ($sid in 'S-1-5-18','S-1-5-32-544') {
        $identite = [Security.Principal.SecurityIdentifier]::new($sid)
        $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
            $identite, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow'))
    }
    Set-Acl -LiteralPath $dossier -AclObject $acl
    $fichier = Join-Path $dossier 'acces-initiaux.txt'
    Write-Verbose "Fichier réservé aux administrateurs et à SYSTEM : $fichier"
}

foreach ($action in $actions) {
    $nom = $action.Nom
    $cible = $action.Cible
    switch ($action.Type) {
        'OU' {
            New-ADOrganizationalUnit -Name $nom -Path $cible -Description $marque -Server $dc
        }
        'Groupe' {
            New-ADGroup -Name $nom -SamAccountName $nom -Path "OU=Groupes,$racine" -Description $marque `
                -GroupScope $cible -GroupCategory Security -Server $dc
        }
        'Compte' {
            $fiche = $comptes[$nom]
            $secret = New-MotDePasse
            $motDePasse = ConvertTo-SecureString $secret -AsPlainText -Force
            try {
                # Conserver le secret avant activation, même si le serveur coupe la session.
                Add-Content -LiteralPath $fichier -Value "$nom;$secret" -Encoding UTF8
                New-ADUser @fiche -SamAccountName $nom -UserPrincipalName "$nom@$dns" -Server $dc `
                    -Description $marque -AccountPassword $motDePasse -Enabled $true
            } finally {
                $motDePasse.Dispose()
                $secret = $null
            }
        }
        'PremiereConnexion' {
            Set-ADUser -Identity $cible -ChangePasswordAtLogon $true -Server $dc
        }
        'Membre' {
            Add-ADGroupMember -Identity $noms[$cible] -Members $noms[$nom] -Server $dc
        }
    }
    $action
}
