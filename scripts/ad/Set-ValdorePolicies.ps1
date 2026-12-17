#Requires -Version 5.1
<#
.SYNOPSIS
Sans option, présente les stratégies de la tâche 17 hors ligne.
-Domaine compare le plan au domaine. -Appliquer crée les éléments manquants.
-Exporter sauvegarde uniquement les trois GPO vérifiées dans un dossier neuf.
#>
[CmdletBinding(SupportsShouldProcess, DefaultParameterSetName='Plan')]
param(
    [Parameter(ParameterSetName='Lecture', Mandatory)] [switch] $Domaine,
    [Parameter(ParameterSetName='Ecriture', Mandatory)] [switch] $Appliquer,
    [Parameter(ParameterSetName='Sauvegarde', Mandatory)] [string] $Exporter
)
$ErrorActionPreference = 'Stop'
$dns = 'ad.valdore-services.fr'
$racine = 'OU=Valdore,DC=ad,DC=valdore-services,DC=fr'
$employes = "OU=Utilisateurs,$racine"
$postes = "OU=Postes,$racine"
$support = 'GG_AD_DEVERROUILLAGE'
$services = 'Direction','Commercial','Conseil','Administration-RH-Finance','Communication'
$marque = 'SAE M10 - strategies Valdore'
$politiques = @(
    @{
        Nom='M10-Salaries'; Groupes=@('GG_DIR','GG_COM','GG_CONSEIL','GG_RH','GG_COMM','GG_IT_USAGERS')
        Regles=@{
            Precedence=20; MinPasswordLength=14; LockoutThreshold=10
            LockoutDuration=[timespan]'00:15:00'; LockoutObservationWindow=[timespan]'00:15:00'
            MaxPasswordAge=[timespan]::FromDays(42)
        }
    }
    @{
        Nom='M10-Assistance'; Groupes=@($support)
        Regles=@{
            Precedence=10; MinPasswordLength=20; LockoutThreshold=5
            LockoutDuration=[timespan]'00:30:00'; LockoutObservationWindow=[timespan]'00:30:00'
            MaxPasswordAge=[timespan]::FromDays(30)
        }
    }
)
foreach ($p in $politiques) {
    $p.Regles += @{
        ComplexityEnabled=$true; ReversibleEncryptionEnabled=$false
        PasswordHistoryCount=24; MinPasswordAge=[timespan]::FromDays(1)
    }
}
$gpos = @(
    @{
        Nom='M10 - Verrouillage des postes apres 15 min'; OU=$postes
        Cle='HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
        Entree='InactivityTimeoutSecs'; Valeur=900
    }
    @{
        Nom='M10 - Pare-feu des postes'; OU=$postes
        Cle=@('DomainProfile','PrivateProfile','PublicProfile' | ForEach-Object {
            "HKLM\Software\Policies\Microsoft\WindowsFirewall\$_"
        })
        Entree='EnableFirewall'; Valeur=1
    }
    @{
        Nom='M10 - Consoles des utilisateurs'; OU=$employes
        Cle='HKCU\Software\Policies\Microsoft\MMC'; Entree='RestrictToPermittedSnapins'; Valeur=1
    }
)
if (-not ($Domaine -or $Appliquer -or $Exporter)) {
    return [pscustomobject]@{ Politiques=$politiques; GPO=$gpos; Services=$services }
}

$machine = Get-CimInstance -ClassName Win32_ComputerSystem
if ($machine.DomainRole -notin 4,5 -or $machine.Domain -ne $dns -or
    @(Get-ADDomainController -Filter *).Count -ne 1) {
    throw "Réservé au contrôleur unique du domaine $dns."
}
if (@(& (Join-Path $PSScriptRoot 'New-ValdoreUsers.ps1') -Domaine).Count) {
    throw 'Terminer et contrôler le provisionnement des comptes avant les stratégies.'
}
Import-Module GroupPolicy
$dc = (Get-ADDomain).PDCEmulator
$groupe = Get-ADGroup -Identity $support
$sid = $groupe.SID
$schema = (Get-ADRootDSE).schemaNamingContext
$attribut = [guid](Get-ADObject -SearchBase $schema -LDAPFilter '(lDAPDisplayName=lockoutTime)' -Properties schemaIDGUID).schemaIDGUID
$classe = [guid](Get-ADObject -SearchBase $schema -LDAPFilter '(lDAPDisplayName=user)' -Properties schemaIDGUID).schemaIDGUID

function Open-Unite ($dn) {
    $entree = [DirectoryServices.DirectoryEntry]::new("LDAP://$dc/$dn")
    $entree.psbase.Options.SecurityMasks = [DirectoryServices.SecurityMasks]::Dacl
    return $entree
}

function Get-Ecarts {
    $existantes = @(Get-ADFineGrainedPasswordPolicy -Filter * -Properties Description)
    foreach ($p in $politiques) {
        $pso = $existantes | Where-Object Name -eq $p.Nom
        if (-not $pso) {
            [pscustomobject]@{ Type='Politique'; Nom=$p.Nom; Plan=$p }
        } else {
            if ($pso.Description -ne $marque) { throw "Politique externe : $($p.Nom)." }
            foreach ($champ in $p.Regles.Keys) {
                if ($pso.$champ -ne $p.Regles[$champ]) { throw "Écart à examiner sur $($p.Nom) / $champ." }
            }
        }
        $cibles = @($p.Groupes | ForEach-Object { (Get-ADGroup -Identity $_).DistinguishedName })
        foreach ($dn in $pso.AppliesTo) {
            if ($dn -notin $cibles) { throw "Cible imprévue pour $($p.Nom)." }
        }
        foreach ($dn in $cibles) {
            if ($dn -notin $pso.AppliesTo) {
                [pscustomobject]@{ Type='Cible'; Nom=$p.Nom; Plan=$dn }
            }
        }
    }

    # Le droit porte uniquement sur lockoutTime des utilisateurs descendants.
    foreach ($service in $services) {
        $dn = "OU=$service,$employes"
        $entree = Open-Unite $dn
        try { $acl = $entree.psbase.ObjectSecurity } finally { $entree.Dispose() }
        $regles = @($acl.GetAccessRules($true,$true,[Security.Principal.SecurityIdentifier]) |
            Where-Object { $_.IdentityReference.Value -eq $sid.Value })
        if (-not $regles.Count) {
            [pscustomobject]@{ Type='Delegation'; Nom=$dn; Plan=$acl }
        } elseif ($regles.Count -ne 1 -or $regles[0].ObjectType -ne $attribut -or
            $regles[0].InheritedObjectType -ne $classe -or $regles[0].AccessControlType -ne 'Allow' -or
            $regles[0].InheritanceType -ne 'Descendents' -or $regles[0].ActiveDirectoryRights -ne 'WriteProperty') {
            throw "Délégation existante à vérifier sur $dn."
        }
    }

    $inventaire = @(Get-GPO -All)
    foreach ($g in $gpos) {
        $obj = $inventaire | Where-Object DisplayName -eq $g.Nom
        if (-not $obj) {
            [pscustomobject]@{ Type='GPO'; Nom=$g.Nom; Plan=$g }
        } else {
            if ($obj.GpoStatus -ne 'AllSettingsEnabled') { throw "GPO désactivée : $($g.Nom)." }
            foreach ($cle in $g.Cle) {
                $val = Get-GPRegistryValue -Guid $obj.Id -Key $cle -ValueName $g.Entree
                if ($val.Type -ne 'DWord' -or $val.Value -ne $g.Valeur) { throw "Valeur inattendue dans $($g.Nom) / $cle." }
            }
            $rapport = [xml](Get-GPOReport -Guid $obj.Id -ReportType Xml)
            foreach ($lien in $rapport.GPO.LinksTo) {
                if ($lien -and $lien.SOMPath -ne (Get-ADOrganizationalUnit $g.OU -Properties CanonicalName).CanonicalName) {
                    throw "GPO liée hors périmètre : $($g.Nom)."
                }
            }
        }
        $direct = (Get-GPInheritance -Target $g.OU).GpoLinks | Where-Object DisplayName -eq $g.Nom
        if (-not $direct -and $obj) {
            throw "Liaison refusée pour une GPO préexistante. Examiner son contenu et sa portée : $($g.Nom)."
        }
        if (-not $direct) {
            [pscustomobject]@{ Type='Lien'; Nom=$g.Nom; Plan=$g.OU }
        } elseif (-not $direct.Enabled) { throw "Lien désactivé : $($g.Nom)." }
    }
}

$ecarts = @(Get-Ecarts)
if ($Domaine) { return $ecarts | Select-Object Type,Nom }
if ($Exporter) {
    if ($ecarts.Count) { throw 'Configuration incomplète. Contrôler avec -Domaine.' }
    if ($PSCmdlet.ShouldProcess($Exporter, 'Sauvegarder les trois GPO vérifiées')) {
        $sortie = New-Item -ItemType Directory -Path $Exporter
        foreach ($g in $gpos) { Backup-GPO -Name $g.Nom -Path $sortie.FullName }
    }
    return
}
if (-not $ecarts.Count) { return }
if (-not $PSCmdlet.ShouldProcess($dc, "Appliquer $($ecarts.Count) opérations de la tâche 17")) {
    return $ecarts | Select-Object Type,Nom
}

foreach ($operation in $ecarts) {
    $nom = $operation.Nom
    $plan = $operation.Plan
    switch ($operation.Type) {
        'Politique' {
            $regles = $plan.Regles
            New-ADFineGrainedPasswordPolicy -Name $nom -Description $marque @regles
        }
        'Cible' { Add-ADFineGrainedPasswordPolicySubject -Identity $nom -Subjects $plan }
        'Delegation' {
            $ace = [DirectoryServices.ActiveDirectoryAccessRule]::new(
                $sid, 'WriteProperty', 'Allow', $attribut, 'Descendents', $classe)
            $entree = Open-Unite $nom
            try {
                $acl = $entree.psbase.ObjectSecurity
                if ($acl.GetSecurityDescriptorSddlForm('Access') -ne $plan.GetSecurityDescriptorSddlForm('Access')) {
                    throw "Les droits ont changé pendant le contrôle : $nom."
                }
                $acl.AddAccessRule($ace)
                $entree.psbase.ObjectSecurity = $acl
                $entree.psbase.CommitChanges()
            } finally { $entree.Dispose() }
        }
        'GPO' {
            $nouvelle = New-GPO -Name $nom -Comment $marque -Server $dc
            foreach ($cle in $plan.Cle) {
                $null = Set-GPRegistryValue -Guid $nouvelle.Id -Key $cle -ValueName $plan.Entree `
                    -Type DWord -Value $plan.Valeur -Server $dc
            }
        }
        'Lien' { $null = New-GPLink -Name $nom -Target $plan -LinkEnabled Yes -Server $dc }
    }
    $operation | Select-Object Type,Nom
}
if (@(Get-Ecarts).Count) { throw 'Écarts après application. Examiner -Domaine avant de poursuivre.' }
