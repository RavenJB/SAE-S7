#Requires -Version 5.1
<#
.SYNOPSIS
Crée les VM d’essai du SAE dans VirtualBox 7.2 sur un hôte Windows x64.
.EXAMPLE
.\powershell\Creer-VMs.ps1 -Profil Socle -Iso @{ Server = 'C:\ISO\server.iso'; Windows = 'C:\ISO\win11.iso' } -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateSet('Socle', 'Complet')]
    [string] $Profil = 'Socle',

    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9-]*$')]
    [string] $Prefixe = 'SAE-S7',

    [string] $DossierVM = (Join-Path $env:USERPROFILE 'VirtualBox VMs'),

    [hashtable] $Iso = @{},

    [string] $VBoxManage
)

$ErrorActionPreference = 'Stop'
if (-not $VBoxManage) {
    $VBoxManage = (Get-Command VBoxManage.exe -CommandType Application -ErrorAction SilentlyContinue).Source
    if (-not $VBoxManage) {
        $VBoxManage = Join-Path $env:ProgramFiles 'Oracle\VirtualBox\VBoxManage.exe'
    }
}
if (-not (Test-Path -LiteralPath $VBoxManage -PathType Leaf)) {
    throw 'VBoxManage.exe est introuvable. Indique son chemin avec -VBoxManage.'
}

function Invoke-VBox([string[]] $Arguments) {
    $result = & $VBoxManage @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Échec VBoxManage ($LASTEXITCODE) : $($Arguments -join ' ')"
    }
    $result
}

$version = Invoke-VBox @('--version')
if ($version -notmatch '^7\.2\.') {
    throw "Ce script cible VirtualBox 7.2. Version détectée : $version."
}

$osTypes = @{
    Server = 'Windows2022_64'
    Windows = 'Windows11_64'
    Debian = 'Debian_64'
    PareFeu = 'FreeBSD_64'
    NAS = 'Debian_64'
}
$isoPaths = @{}
foreach ($key in $Iso.Keys) {
    if ($key -notin $osTypes.Keys) {
        throw "Clé ISO inconnue : $key. Clés disponibles : $($osTypes.Keys -join ', ')."
    }
    $item = Get-Item -LiteralPath $Iso[$key]
    if ($item.PSIsContainer -or $item.Extension -ne '.iso') {
        throw "Un fichier .iso est attendu pour $key."
    }
    $isoPaths[$key] = $item.FullName
}

$machines = Get-Content -LiteralPath (Join-Path $PSScriptRoot '../machines.conf') | ForEach-Object {
    if ($_ -and $_ -notlike '#*') {
        $machineProfile, $name, $image, $ram, $cpu, $disk, $data, $networks, $completeNetworks = $_ -split '\|'
        if ($machineProfile -eq 'Socle' -or $Profil -eq 'Complet') {
            if ($Profil -eq 'Complet' -and $completeNetworks) { $networks = $completeNetworks }
            @{
                Nom = $name
                Image = $image
                Ram = [int] $ram
                Cpu = [int] $cpu
                Disque = [int] $disk
                Donnees = [int] $data
                Reseaux = $networks -split ' '
            }
        }
    }
}

$dossier = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($DossierVM)
$registered = Invoke-VBox @('list', 'vms') | ForEach-Object {
    if ($_ -match '^"(?<Name>[^"]+)"\s+\{[a-fA-F0-9-]+\}$') { $Matches.Name }
}
foreach ($machine in $machines) {
    $name = "$Prefixe-$($machine.Nom)"
    $vmPath = Join-Path $dossier $name
    if ($name -in $registered) {
        Write-Warning "VM déjà enregistrée : $name. Vérifie sa configuration dans VirtualBox."
        continue
    }
    if (Test-Path -LiteralPath $vmPath) {
        throw "Le dossier $vmPath existe déjà. Vérifie son contenu ou choisis un autre préfixe."
    }
    if (-not $PSCmdlet.ShouldProcess($name, 'Créer une VM sur des réseaux VirtualBox internes')) {
        continue
    }

    $diskPath = Join-Path $vmPath "$name.vdi"
    $options = @('modifyvm', $name, '--memory', $machine.Ram, '--cpus', $machine.Cpu,
        '--ioapic=on', '--boot1=dvd', '--boot2=disk', '--boot3=none', '--boot4=none')
    $isWindowsGuest = $machine.Image -in 'Windows', 'Server'
    if ($isWindowsGuest) {
        $options += @('--firmware=efi', '--graphicscontroller=vboxsvga', '--vram=128')
    } else {
        $options += @('--graphicscontroller=vmsvga', '--vram=64')
    }
    if ($machine.Image -eq 'Windows') {
        $options += '--tpm-type=2.0'
    }

    $networks = @($machine.Reseaux)
    for ($index = 1; $index -le 8; $index++) {
        if ($index -le $networks.Count) {
            $options += @("--nic$index=intnet", "--intnet$index=$Prefixe-$($networks[$index - 1])",
                "--nic-type$index=82540EM", "--cable-connected$index=on")
        } else {
            $options += "--nic$index=none"
        }
    }

    try {
        Invoke-VBox @('createvm', '--name', $name, '--platform-architecture', 'x86',
            '--ostype', $osTypes[$machine.Image], '--basefolder', $dossier, '--register') | Out-Null
        Invoke-VBox $options | Out-Null
        Invoke-VBox @('storagectl', $name, '--name', 'SAE-SATA', '--add', 'sata', '--controller', 'IntelAhci') | Out-Null
        Invoke-VBox @('createmedium', 'disk', '--filename', $diskPath, '--size', ($machine.Disque * 1024), '--format', 'VDI') | Out-Null
        Invoke-VBox @('storageattach', $name, '--storagectl', 'SAE-SATA', '--port', '0', '--device', '0', '--type', 'hdd', '--medium', $diskPath) | Out-Null
        if ($machine.Donnees) {
            $dataPath = Join-Path $vmPath "$name-donnees.vdi"
            Invoke-VBox @('createmedium', 'disk', '--filename', $dataPath, '--size', ($machine.Donnees * 1024), '--format', 'VDI') | Out-Null
            Invoke-VBox @('storageattach', $name, '--storagectl', 'SAE-SATA', '--port', '2', '--device', '0', '--type', 'hdd', '--medium', $dataPath) | Out-Null
        }
        $isoPath = $isoPaths[$machine.Image]
        if (-not $isoPath) {
            $isoPath = 'emptydrive'
        }
        Invoke-VBox @('storageattach', $name, '--storagectl', 'SAE-SATA', '--port', '1', '--device', '0', '--type', 'dvddrive', '--medium', $isoPath) | Out-Null
    } catch {
        Write-Warning "La VM $name peut être partiellement créée. Vérifie-la avant de relancer."
        throw
    }

    [pscustomobject]@{
        VM = $name
        Reseaux = ($networks | ForEach-Object { "$Prefixe-$_" }) -join ', '
        RAM_Mio = $machine.Ram
        ISO = $isoPath
    }
}
