#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'EOF'
Usage : bash Creer-VMs-VMware.sh [--profil Socle|Complet] [--plan]
        [--prefixe SAE-S7] [--dossier CHEMIN] [--preferences CHEMIN]
        [--vdiskmanager CHEMIN] [--iso TYPE FICHIER.iso]...

Types ISO : Server, Windows, Debian, PareFeu, NAS.
Le script cible VMware Workstation Pro sur Windows, depuis Git Bash.
EOF
}

fail() {
    printf 'Erreur : %s\n' "$*" >&2
    exit 1
}

profil=Socle
prefixe=SAE-S7
dossier="$HOME/Documents/Virtual Machines"
preferences=''
vdiskmanager=''
plan=false
declare -A iso=() iso_paths=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --help|-h) usage; exit 0 ;;
        --plan) plan=true; shift ;;
        --profil|--prefixe|--dossier|--preferences|--vdiskmanager)
            [[ $# -ge 2 && -n $2 ]] || fail "Valeur manquante pour $1."
            case "$1" in
                --profil) profil=$2 ;;
                --prefixe) prefixe=$2 ;;
                --dossier) dossier=$2 ;;
                --preferences) preferences=$2 ;;
                --vdiskmanager) vdiskmanager=$2 ;;
            esac
            shift 2
            ;;
        --iso)
            [[ $# -ge 3 && -n $3 ]] || fail 'Indique --iso TYPE FICHIER.iso.'
            case "$2" in Server|Windows|Debian|PareFeu|NAS) ;; *) fail "Type ISO inconnu : $2." ;; esac
            iso[$2]=$3
            shift 3
            ;;
        *) fail "Option inconnue : $1. Consulte --help." ;;
    esac
done

[[ $profil == Socle || $profil == Complet ]] || fail 'Profil attendu : Socle ou Complet.'
[[ $prefixe =~ ^[a-zA-Z0-9][a-zA-Z0-9-]*$ ]] || fail 'Préfixe invalide.'

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
declare -a machines=() networks=()
declare -A required=()
while IFS= read -r entry || [[ -n $entry ]]; do
    entry=${entry%$'\r'}
    [[ -z $entry || $entry == \#* ]] && continue
    IFS='|' read -r profile name image ram cpu disk data segments complet_segments <<< "$entry"
    [[ $profile == Socle || $profil == Complet ]] || continue
    if [[ $profil == Complet && -n $complet_segments ]]; then
        segments=$complet_segments
    fi
    machines+=("$profile|$name|$image|$ram|$cpu|$disk|$data|$segments")
    read -r -a vm_networks <<< "$segments"
    for zone in "${vm_networks[@]}"; do
        lan="$prefixe-$zone"
        if [[ -z ${required[$lan]-} ]]; then
            networks+=("$lan")
            required[$lan]=1
        fi
    done
done < "$script_dir/../machines.conf"

printf 'Segments LAN VMware requis : %s\n' "${networks[*]}"
if [[ $plan == true ]]; then
    for entry in "${machines[@]}"; do
        IFS='|' read -r profile name image ram cpu disk data segments <<< "$entry"
        printf '%s-%s : %s Mio, %s vCPU, disque %s Gio, réseaux %s\n' "$prefixe" "$name" "$ram" "$cpu" "$disk" "$segments"
    done
    exit 0
fi

command -v cygpath >/dev/null || fail 'Exécute le script avec Git Bash sur l’hôte Windows.'
dossier=$(cygpath -au "$dossier")
if [[ -z $preferences ]]; then
    [[ -n ${APPDATA:-} ]] || fail 'Indique le fichier preferences.ini avec --preferences.'
    preferences="$(cygpath -au "$APPDATA")/VMware/preferences.ini"
else
    preferences=$(cygpath -au "$preferences")
fi
[[ -r $preferences ]] || fail "Préférences VMware introuvables : $preferences. Crée les segments LAN dans Workstation et ferme-le."

# Workstation associe le nom affiché du segment à son identifiant PVN.
name_re='^pref\.namedPVNs([0-9]+)\.name[[:space:]]*=[[:space:]]*"([a-zA-Z0-9-]+)"[[:space:]]*$'
id_re='^pref\.namedPVNs([0-9]+)\.pvnID[[:space:]]*=[[:space:]]*"([a-fA-F0-9 -]+)"[[:space:]]*$'
valid_id='^([a-fA-F0-9]{2} ){7}[a-fA-F0-9]{2}-([a-fA-F0-9]{2} ){7}[a-fA-F0-9]{2}$'
declare -A segment_names=() segment_ids=() pvn_ids=() seen_ids=()
while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    if [[ $line =~ $name_re ]]; then
        segment_names[${BASH_REMATCH[1]}]=${BASH_REMATCH[2]}
    elif [[ $line =~ $id_re ]]; then
        segment_ids[${BASH_REMATCH[1]}]=${BASH_REMATCH[2]}
    fi
done < "$preferences"
for index in "${!segment_names[@]}"; do
    lan=${segment_names[$index]}
    [[ -n ${required[$lan]-} ]] || continue
    id=${segment_ids[$index]-}
    [[ $id =~ $valid_id ]] || fail "Identifiant VMware invalide pour $lan."
    [[ -z ${pvn_ids[$lan]-} && -z ${seen_ids[${id,,}]-} ]] || fail "Segment VMware en double : $lan."
    pvn_ids[$lan]=$id
    seen_ids[${id,,}]=1
done
for lan in "${networks[@]}"; do
    [[ -n ${pvn_ids[$lan]-} ]] || fail "Segment LAN absent : $lan. Crée-le dans VMware, ferme Workstation et relance."
done

for image in "${!iso[@]}"; do
    path=$(cygpath -au "${iso[$image]}")
    [[ -f $path && ${path,,} == *.iso ]] || fail "Fichier ISO introuvable pour $image : $path."
    native=$(cygpath -aw "$path")
    [[ $native != *'"'* && $native != *$'\n'* && $native != *$'\r'* ]] || fail 'Chemin ISO incompatible avec le format VMX.'
    iso_paths[$image]=$native
done

if [[ -n $vdiskmanager ]]; then
    vdiskmanager=$(cygpath -au "$vdiskmanager")
elif command -v vmware-vdiskmanager.exe >/dev/null; then
    vdiskmanager=$(command -v vmware-vdiskmanager.exe)
else
    for directory in '/c/Program Files (x86)' '/c/Program Files'; do
        candidate="$directory/VMware/VMware Workstation/vmware-vdiskmanager.exe"
        if [[ -x $candidate ]]; then
            vdiskmanager=$candidate
            break
        fi
    done
fi
[[ -n $vdiskmanager && -x $vdiskmanager ]] || fail 'vmware-vdiskmanager.exe introuvable. Indique son chemin avec --vdiskmanager.'

create_disk() {
    local path=$1 size=$2
    MSYS2_ARG_CONV_EXCL='*' "$vdiskmanager" -c -s "${size}GB" -a lsilogic -t 0 "$(cygpath -aw "$path")" ||
        fail "Échec de création du disque $path. Le dossier de la VM peut être partiel."
    [[ -s $path ]] || fail "Le disque attendu est introuvable ou vide : $path."
}

for entry in "${machines[@]}"; do
    IFS='|' read -r profile name image ram cpu disk data segments <<< "$entry"
    vm="$prefixe-$name"
    vm_dir="$dossier/$vm"
    vmx="$vm_dir/$vm.vmx"
    if [[ -f $vmx ]]; then
        printf 'VM existante conservée : %s\n' "$vmx"
        continue
    fi
    [[ ! -e $vm_dir ]] || fail "Dossier existant sans VMX : $vm_dir. Vérifie-le ou choisis un autre dossier."
    mkdir -p -- "$dossier"
    mkdir -- "$vm_dir"
    create_disk "$vm_dir/$vm.vmdk" "$disk"
    if [[ $data != 0 ]]; then
        create_disk "$vm_dir/$vm-donnees.vmdk" "$data"
    fi

    case "$image" in
        Server) guest=windows2019srvNext-64; firmware=efi ;;
        Windows) guest=windows11-64; firmware=efi ;;
        Debian|NAS) guest=debian12-64; firmware=bios ;;
        PareFeu) guest=freebsd-64; firmware=bios ;;
    esac
    {
        printf '.encoding = "UTF-8"\nconfig.version = "8"\nvirtualHW.version = "20"\n'
        printf 'displayName = "%s"\nguestOS = "%s"\nfirmware = "%s"\n' "$vm" "$guest" "$firmware"
        printf 'memsize = "%s"\nnumvcpus = "%s"\n' "$ram" "$cpu"
        if [[ $image == Windows ]]; then
            printf 'uefi.secureBoot.enabled = "TRUE"\n'
        fi
        printf 'scsi0.present = "TRUE"\nscsi0.virtualDev = "lsisas1068"\n'
        printf 'scsi0:0.present = "TRUE"\nscsi0:0.fileName = "%s.vmdk"\n' "$vm"
        if [[ $data != 0 ]]; then
            printf 'scsi0:1.present = "TRUE"\nscsi0:1.fileName = "%s-donnees.vmdk"\n' "$vm"
        fi
        if [[ -n ${iso_paths[$image]-} ]]; then
            printf 'sata0.present = "TRUE"\nsata0:0.present = "TRUE"\nsata0:0.deviceType = "cdrom-image"\n'
            printf 'sata0:0.fileName = "%s"\nsata0:0.startConnected = "TRUE"\n' "${iso_paths[$image]}"
        fi
        index=0
        read -r -a vm_networks <<< "$segments"
        for zone in "${vm_networks[@]}"; do
            nic="ethernet$index"
            printf '%s.present = "TRUE"\n%s.connectionType = "pvn"\n' "$nic" "$nic"
            printf '%s.pvnID = "%s"\n%s.virtualDev = "e1000e"\n' "$nic" "${pvn_ids[$prefixe-$zone]}" "$nic"
            printf '%s.addressType = "generated"\n%s.startConnected = "TRUE"\n' "$nic" "$nic"
            index=$((index + 1))
        done
    } > "$vmx.part"
    mv -n -- "$vmx.part" "$vmx"
    [[ ! -e $vmx.part ]] || fail "Fichier VMX créé par une autre opération : $vmx."
    printf 'VM créée : %s\n' "$(cygpath -aw "$vmx")"
done
