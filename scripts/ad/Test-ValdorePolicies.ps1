#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
$plan = & (Join-Path $PSScriptRoot 'Set-ValdorePolicies.ps1')
$courant, $admin = $plan.Politiques
if ($admin.Regles.MinPasswordLength -le $courant.Regles.MinPasswordLength -or
    $admin.Regles.LockoutThreshold -ge $courant.Regles.LockoutThreshold -or
    $admin.Regles.Precedence -ge $courant.Regles.Precedence -or
    $admin.Regles.MaxPasswordAge -ge $courant.Regles.MaxPasswordAge -or
    $admin.Groupes.Count -ne 1 -or $admin.Groupes[0] -ne 'GG_AD_DEVERROUILLAGE') {
    throw 'La politique du support doit être distincte et renforcée.'
}
$annuaire = & (Join-Path $PSScriptRoot 'New-ValdoreUsers.ps1')
$membres = @($courant.Groupes | ForEach-Object { $annuaire.Groupes[$_] })
if ($membres.Count -ne 21 -or 'ines.rivet' -notin $membres -or 'adm-ines.rivet' -in $membres -or
    ($membres -like 'svc-*') -or $plan.Services.Count -ne 5 -or 'Informatique' -in $plan.Services) {
    throw 'Périmètre des salariés incorrect.'
}
if ($plan.GPO.Count -ne 3 -or @($plan.GPO | Where-Object OU -like 'OU=Postes,*').Count -ne 2 -or
    $plan.GPO[1].Cle.Count -ne 3 -or $plan.GPO[1].Entree -ne 'EnableFirewall' -or
    $plan.GPO[1].Valeur -ne 1 -or $plan.GPO[0].Valeur -ne 900 -or $plan.GPO[2].OU -notlike 'OU=Utilisateurs,*' -or
    $plan.GPO[2].Entree -ne 'RestrictToPermittedSnapins' -or $plan.GPO[2].Valeur -ne 1) {
    throw 'Ciblage des GPO incorrect.'
}
'OK - stratégies distinctes, 21 comptes courants, 5 OU déléguées et 3 GPO ciblées.'
