#Requires -Version 5.1
# Exécuter dans une nouvelle console. Le test reste hors ligne.
$ErrorActionPreference = 'Stop'
$scriptAD = Join-Path $PSScriptRoot 'New-ValdoreUsers.ps1'
$plan = & $scriptAD
if ($plan.Comptes.Count -ne 25 -or $plan.Unites.Count -ne 13 -or
    $plan.Comptes['lea.martin'].EmailAddress -ne 'lea.martin@valdore-services.fr' -or
    $plan.Comptes['lea.martin'].Path -notlike 'OU=Conseil,OU=Utilisateurs,OU=Valdore,*') {
    throw 'Structure, effectifs ou adresse de messagerie incorrects.'
}
'OK - 13 OU, 20 salariés, 2 comptes support, 3 comptes LDAP.'

$groupes = $plan.Groupes
if ($groupes['GG_IT_USAGERS'] -notcontains 'ines.rivet' -or
    $groupes['GG_AD_DEVERROUILLAGE'] -ne 'adm-ines.rivet' -or
    $plan.Comptes['adm-ines.rivet'].Path -notlike 'OU=Comptes-Admin,*' -or
    $groupes['GG_IT'].Count -ne 0 -or 'GG_IT_USAGERS' -notin $groupes['DL_COMMUN_RW']) {
    throw 'Comptes et habilitations de l''assistance mal séparés.'
}
'OK - support sans accès aux outils administratifs ni aux sauvegardes.'
if ($groupes.Count -ne 26 -or $groupes['DL_RH_PAIE_RO'] -ne 'GG_DIR' -or
    $groupes['DL_RH_PAIE_RW'] -ne 'GG_RH' -or $groupes['DL_OUTILS_ADMIN'] -ne 'GG_IT' -or
    'nina.renaud' -notin $groupes['GG_A-001_RO'] -or 'nina.renaud' -in $groupes['GG_B-001_RO'] -or
    'lea.martin' -notin $groupes['GG_A-001_RW'] -or 'lea.martin' -in $groupes['GG_B-001_RW'] -or
    'aline.vasseur' -notin $groupes['GG_B-001_RW'] -or 'aline.vasseur' -notin $groupes['GG_A-001_RW'] -or
    'lea.martin' -notin $groupes['GG-VPN'] -or 'lucie.garcia' -in $groupes['GG-VPN']) {
    throw 'Accès croisés, VPN ou séparation des groupes incorrects.'
}
'OK - droits des services, projets et VPN.'

# Simulation des seules interfaces externes. Aucun module AD requis sur le PC.
$annuaire = @{}
function Get-CimInstance { [pscustomobject]@{ DomainRole=5; Domain='ad.valdore-services.fr' } }
function Get-ADDomainController { [pscustomobject]@{Name="DC-01"} }
function Get-ADObject { $annuaire.Values }
$initial = @(& $scriptAD -Domaine)
if (@($initial | Where-Object Type -eq 'OU').Count -ne 13 -or
    @($initial | Where-Object Type -eq 'Compte').Count -ne 25 -or
    @($initial | Where-Object Type -eq 'Groupe').Count -ne 26 -or
    @($initial | Where-Object Type -eq 'Membre').Count -ne 56) {
    throw 'Plan de création incomplet sur domaine vide.'
}
'OK - plan sur annuaire vide.'

# Intercepter les écritures AD et les fichiers d'accès dans cette console uniquement.
$secrets = @{}
function New-Item { param($Path,$ItemType) }
function Set-Acl { param($LiteralPath,$AclObject) }
function Add-Content {
    param($LiteralPath,$Value,$Encoding)
    $id, $secret = $Value -split ';',2
    if ($secret.Length -lt 24 -or $secret -in $secrets.Values -or $secrets.ContainsKey($id)) {
        throw 'Secret initial absent, réutilisé ou réécrit.'
    }
    $secrets[$id] = $secret
}
function New-ADOrganizationalUnit {
    param($Name,$Path,$Description,$Server)
    $dn = "OU=$Name,$Path"
    $annuaire[$dn] = @{ DistinguishedName=$dn; ObjectClass='organizationalUnit' }
}
function New-ADGroup {
    param($Name,$Path,$Description,$GroupCategory,$GroupScope,$SamAccountName,$Server)
    $dn = "CN=$Name,$Path"
    $annuaire[$dn] = @{
        DistinguishedName=$dn; ObjectClass='group'; Description=$Description; Member=@()
        SamAccountName=$SamAccountName; groupType=if ($GroupScope -eq 'Global') {-2147483646} else {-2147483644}
    }
}
function New-ADUser {
    param($Name,$Path,$Description,$SamAccountName,$UserPrincipalName,$EmailAddress,$Department,
          $Enabled,$AccountPassword,$ChangePasswordAtLogon,$GivenName,$Surname,$AccountNotDelegated,$Server)
    $dn = "CN=$Name,$Path"
    if (-not $Enabled -or $AccountPassword -isnot [securestring] -or
        $ChangePasswordAtLogon -ne ($SamAccountName -notlike 'svc-ldap-*')) {
        throw "Initialisation du compte incorrecte pour $SamAccountName."
    }
    $annuaire[$dn] = @{
        DistinguishedName=$dn; ObjectClass='user'; Description=$Description; primaryGroupID=513
        SamAccountName=$SamAccountName; userPrincipalName=$UserPrincipalName; mail=$EmailAddress
        department=$Department; pwdLastSet=[int](-not $ChangePasswordAtLogon); userAccountControl=512
    }
}
function Add-ADGroupMember {
    param($Identity,$Members,$Server)
    if (-not $annuaire[$Members]) { throw "Membre manquant : $Members." }
    $annuaire[$Identity].member += $Members
}
function Set-ADUser {
    param($Identity,$ChangePasswordAtLogon,$Server)
    if (-not $ChangePasswordAtLogon) { throw 'Changement initial attendu.' }
    $annuaire[$Identity].pwdLastSet = 0
}

$null = & $scriptAD -Appliquer
if ($annuaire.Count -ne 64 -or $secrets.Count -ne 25 -or @(& $scriptAD -Appliquer).Count) {
    throw 'Création ou rejeu incorrect. Aucun secret ne doit être régénéré.'
}
'OK - création sur domaine simulé, secrets distincts et rejeu sans écriture.'

$lea = $annuaire['CN=Lea Martin,OU=Conseil,OU=Utilisateurs,OU=Valdore,DC=ad,DC=valdore-services,DC=fr']
$lea.pwdLastSet = 123
$lea.lastLogon = 456
if (@(& $scriptAD -Appliquer -InitialiserExistants).Count) { throw 'Compte déjà utilisé modifié.' }
$lea.lastLogon = 0
$migration = @(& $scriptAD -Appliquer -InitialiserExistants)
if ($migration.Count -ne 1 -or $migration[0].Type -ne 'PremiereConnexion' -or
    $lea.pwdLastSet -ne 0 -or $secrets.Count -ne 25) { throw 'Migration des comptes existants incorrecte.' }
'OK - changement initial sans réinitialiser les mots de passe.'

function Assert-Refus ([string] $motif) {
    try { $null = & $scriptAD -Appliquer } catch {
        if ($_.Exception.Message -like $motif) { return }
        throw
    }
    throw "Refus attendu : $motif"
}
$lea.primaryGroupID = 512
Assert-Refus '*groupe principal*'
$lea.primaryGroupID = 513
$lea.memberOf = @('CN=Administrateurs,CN=Builtin,DC=ad,DC=valdore-services,DC=fr')
Assert-Refus '*Appartenance inattendue*'
$lea.memberOf = @()
$lea.Description = 'Autre laboratoire'
Assert-Refus '*Identité en conflit*'
$lea.Description = 'SAE M10 - laboratoire Valdore'
$vpn = $annuaire['CN=GG-VPN,OU=Groupes,OU=Valdore,DC=ad,DC=valdore-services,DC=fr']
$vpn.member += 'CN=Intrus'
Assert-Refus '*Membre inattendu*'
'OK - rejet des homonymes et membres inattendus.'
