#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

usage() {
    cat <<'EOF'
Usage : bash Creer-VMs-Proxmox.sh [--profil Socle|Complet] [--plan|--verifier|--appliquer]
        [--stockage ID] [--vmid-depart ID]

Sans option, affiche l’aperçu du Socle (stockage local-lvm, ID de départ 1000).
--verifier contrôle le stockage, les VMID et les ponts sur Proxmox sans les modifier.
--appliquer crée les VM éteintes sur le nœud Proxmox, avec des lecteurs ISO vides.
Les VLAN internes utilisent vmbr0. Le WAN et l’Internet simulé restent sur vmbr90 et vmbr91.
EOF
}

fail() {
    printf 'Erreur : %s\n' "$*" >&2
    exit 1
}

profil=Socle
stockage=local-lvm
premier_id=1000
mode=''
while (( $# )); do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        --plan|--verifier|--appliquer)
            [[ -z $mode || $mode == "$1" ]] || fail 'Choisis --plan, --verifier ou --appliquer.'
            mode=$1
            shift
            ;;
        --profil|--stockage|--vmid-depart)
            [[ $# -ge 2 && -n $2 && $2 != --* ]] || fail "Valeur manquante pour $1."
            case "$1" in
                --profil) profil=$2 ;;
                --stockage) stockage=$2 ;;
                --vmid-depart) premier_id=$2 ;;
            esac
            shift 2
            ;;
        *) fail "Option inconnue : $1. Consulte --help." ;;
    esac
done

[[ $profil == Socle || $profil == Complet ]] || fail 'Profil attendu : Socle ou Complet.'
[[ $stockage =~ ^[[:alnum:]][[:alnum:]_.-]*$ ]] || fail 'Identifiant de stockage invalide.'
[[ $premier_id =~ ^[1-9][0-9]{2,8}$ ]] || fail 'Le VMID de départ doit être entre 100 et 999999999.'

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
inventaire="$script_dir/../machines.conf"
[[ -r $inventaire ]] || fail "Inventaire introuvable : $inventaire."

declare -A reseau=([WAN]=vmbr90 [EXT]=vmbr91 [UTIL]=vmbr0,tag=10 [SRV]=vmbr0,tag=20
    [DMZ]=vmbr0,tag=30 [ADM]=vmbr0,tag=40 [BAK]=vmbr0,tag=50 [GEST]=vmbr0,tag=60)
declare -a machines=() ponts_requis=()
declare -A noms=() ponts_vus=() existantes=()
ram_mio=0
disque_gio=0
marqueur=sae-s7-m10
id=$((premier_id - 1))
while IFS= read -r ligne || [[ -n $ligne ]]; do
    ligne=${ligne%$'\r'}
    [[ -z $ligne || $ligne == \#* ]] && continue
    IFS='|' read -r groupe nom image ram cpu disque donnees reseaux reseaux_complet <<< "$ligne"
    [[ $groupe == Socle || $groupe == Complet ]] || fail "Profil invalide dans l’inventaire : $groupe."
    [[ $groupe == Socle || $profil == Complet ]] || continue
    [[ $nom =~ ^[[:alnum:]][[:alnum:]-]{0,62}$ ]] || fail "Nom de VM invalide : $nom."
    nom=${nom,,}
    [[ -z ${noms[$nom]-} ]] || fail "VM en double dans l’inventaire : $nom."
    noms[$nom]=1
    id=$((id + 1))
    # Réserve le VMID historique de DC-01 pour conserver les ID des autres VM.
    [[ $nom == dc-01 ]] && continue
    [[ $ram =~ ^[1-9][0-9]*$ && $cpu =~ ^[1-9][0-9]*$ && $disque =~ ^[1-9][0-9]*$ &&
        $donnees =~ ^(0|[1-9][0-9]*)$ ]] || fail "Ressources invalides pour $nom."
    case "$image" in
        PareFeu) ostype=other ;;
        Debian|NAS) ostype=l26 ;;
        Server|Windows) ostype=win11 ;;
        *) fail "Image inconnue pour $nom : $image." ;;
    esac
    if [[ $profil == Complet && -n $reseaux_complet ]]; then
        reseaux=$reseaux_complet
    fi
    read -r -a zones <<< "$reseaux"
    cartes=()
    for zone in "${zones[@]}"; do
        liaison=${reseau[$zone]-}
        [[ -n $liaison ]] || fail "Zone inconnue pour $nom : $zone."
        if [[ $nom == fw-01 ]]; then
            # Socle : quatre cartes d’accès. Complet : WAN et un seul trunk LAN.
            if [[ $profil == Complet && $zone != WAN ]]; then
                [[ $zone == ADM ]] || continue
                liaison='vmbr0,trunks=10;20;30;40;50;60'
            elif [[ $zone == DMZ ]]; then
                continue
            fi
        fi
        cartes+=("$liaison")
        pont=${liaison%%,*}
        if [[ -z ${ponts_vus[$pont]-} ]]; then
            ponts_requis+=("$pont")
            ponts_vus[$pont]=1
        fi
    done
    (( ${#cartes[@]} > 0 )) || fail "Aucune carte prévue pour $nom."
    ram_mio=$((ram_mio + ram))
    disque_gio=$((disque_gio + disque + donnees))
    machines+=("$id|$nom|$image|$ostype|$ram|$cpu|$disque|$donnees|${cartes[*]}")
done < "$inventaire"
(( ${#machines[@]} > 0 && id <= 999999999 )) ||
    fail 'Inventaire vide ou plage de VMID trop grande.'

verifier_vm_existante() {
    local config=$1 id=$2 nom=$3
    shift 3
    grep -Fxq "name: $nom" <<< "$config" &&
        grep -Eq "^tags: ([^;]+;)*$marqueur(;[^;]+)*$" <<< "$config" &&
        grep -q '^scsi0: ' <<< "$config" ||
        fail "VMID $id occupé ou VM incomplète. Vérifie sa configuration."
    local -a cartes
    mapfile -t cartes < <(grep -E '^net[0-9]+:' <<< "$config")
    (( ${#cartes[@]} == $# )) || fail "VM $id : raccordement différent du profil $profil."
    local i=0 liaison carte pont option
    for liaison in "$@"; do
        carte=$(grep "^net$i: " <<< "$config") || fail "VM $id : net$i manquante."
        carte+=,
        pont=${liaison%%,*}
        [[ $carte == *",bridge=$pont,"* && $carte != *,link_down=1,* ]] ||
            fail "VM $id : pont ou état de net$i incorrect."
        case $liaison in
            *,tag=*)    option=${liaison#*,}; [[ $carte == *",$option,"* && $carte != *,trunks=* ]] ;;
            *,trunks=*) option=${liaison#*,}; [[ $carte == *",$option,"* && $carte != *,tag=* ]] ;;
            *)          [[ $carte != *,tag=* && $carte != *,trunks=* ]] ;;
        esac || fail "VM $id : VLAN de net$i incompatible avec $liaison."
        i=$((i + 1))
    done
}

verifier_pont() {
    local pont=$1 details adresses ports port gestion
    details=$(ip -d -o link show dev "$pont" type bridge) || fail "Pont absent : $pont."
    [[ $details =~ [[:space:]]bridge[[:space:]] ]] || fail "$pont doit être un pont Linux."
    ports=$(ip -o link show master "$pont") || fail "Ports de $pont illisibles."
    if [[ $pont == vmbr0 ]]; then
        [[ $details =~ [[:space:]]vlan_filtering[[:space:]]1([[:space:]]|$) ]] ||
            fail 'Filtrage VLAN inactif sur vmbr0.'
        [[ $ports == *': nic0:'* ]] || fail 'nic0 absent de vmbr0. Vérifie le câblage du rig.'
        adresses=$(ip -o -4 addr show scope global) || fail 'Adresses de gestion illisibles.'
        gestion=$(awk '$4 == "10.20.60.3/27" {print $2}' <<< "$adresses")
        [[ $gestion == vmbr0 || $gestion == vmbr0.60 ]] ||
            fail 'Gestion 10.20.60.3/27 absente ou ambiguë sur vmbr0 ou vmbr0.60.'
        if [[ $profil == Complet && $gestion == vmbr0 ]]; then
            printf 'Gestion non étiquetée. Laisse le trunk du pare-feu hors service avant la migration du VLAN 60.\n' >&2
        fi
    else
        adresses=$(ip -o addr show dev "$pont" scope global) || fail "Adresses de $pont illisibles."
        [[ -z $adresses ]] || fail "$pont porte une adresse IP globale."
    fi
    while read -r _ port _; do
        [[ -n $port ]] || continue
        port=${port%:}
        port=${port%%@*}
        # Le pont partagé accepte aussi les cartes des autres VM du rig.
        if [[ $pont == vmbr0 ]]; then
            [[ $port == nic0 || $port =~ ^(tap|fwpr)[0-9]+[ip][0-9]+$ ]] ||
                fail "Port imprévu sur vmbr0 : $port."
            continue
        fi
        [[ $port =~ ^(tap|fwpr)([0-9]+)[ip][0-9]+$ ]] ||
            fail "$pont doit rester isolé. Port inattendu : $port."
        [[ -n ${existantes[${BASH_REMATCH[2]}]-} ]] ||
            fail "Vérifie la VM extérieure au profil sur $pont : $port."
    done <<< "$ports"
}

if [[ $mode == --verifier || $mode == --appliquer ]]; then
    [[ $mode == --verifier || $EUID == 0 ]] || fail "Exécute --appliquer en root depuis le shell de Proxmox VE."
    for outil in pveversion qm pvesh pvesm ip; do
        command -v "$outil" >/dev/null || fail "Commande introuvable sur le nœud : $outil."
    done
    pveversion >/dev/null || fail 'Impossible de vérifier l’installation de Proxmox VE.'
    etat_stockage=$(pvesm status --storage "$stockage" --content images) ||
        fail "Impossible de vérifier le stockage $stockage."
    disponible=$(awk -v id="$stockage" '$1 == id && $3 == "active" {print $6}' <<< "$etat_stockage")
    [[ $disponible =~ ^[0-9]+$ && $disponible -gt 0 ]] ||
        fail "Vérifie le stockage $stockage, son espace libre et la prise en charge des disques VM."
    a_creer_gio=0

    for machine in "${machines[@]}"; do
        IFS='|' read -r id nom image ostype ram cpu disque donnees liste_cartes <<< "$machine"
        read -r -a cartes <<< "$liste_cartes"
        if config=$(qm config "$id" 2>/dev/null); then
            verifier_vm_existante "$config" "$id" "$nom" "${cartes[@]}"
            config=$(qm config "$id" --current 1) || fail "Impossible de relire la VM $id."
            verifier_vm_existante "$config" "$id" "$nom" "${cartes[@]}"
            existantes[$id]=1
        else
            a_creer_gio=$((a_creer_gio + disque + donnees))
            pvesh get /cluster/nextid --vmid "$id" >/dev/null ||
                fail "VMID $id indisponible. Choisis une autre plage avec --vmid-depart."
        fi
    done

    for pont in "${ponts_requis[@]}"; do verifier_pont "$pont"; done
    if (( a_creer_gio * 1024 * 1024 > disponible )); then
        printf 'Attention : %s Gio virtuels à créer pour %s Gio libres sur %s. Vérifie le provisionnement fin et surveille le volume.\n' \
            "$a_creer_gio" "$((disponible / 1024 / 1024))" "$stockage" >&2
    fi
fi

printf 'Profil %s — %s VM sur Proxmox VE. DC-01 reste sur serveur-34.\n' "$profil" "${#machines[@]}"
printf 'Ponts de la maquette : %s\n' "${ponts_requis[*]}"
printf 'Ressources configurées : %s Mio de RAM, %s Gio de disques virtuels hors EFI et TPM.\n' "$ram_mio" "$disque_gio"
if [[ $profil == Complet ]]; then
    printf 'Avant le démarrage du pare-feu, vérifie le trunk du Catalyst et la séparation de la gestion (VLAN 60).\n'
fi
if [[ $mode == --verifier ]]; then
    printf 'Vérifications Proxmox terminées. Aucune VM modifiée.\n'
fi

for machine in "${machines[@]}"; do
    IFS='|' read -r id nom image ostype ram cpu disque donnees liste_cartes <<< "$machine"
    if [[ -n ${existantes[$id]-} ]]; then
        printf 'VM %s (%s) déjà présente, conservée.\n' "$id" "$nom"
        continue
    fi
    commande=(qm create "$id" --name "$nom" --tags "$marqueur" --ostype "$ostype"
        --memory "$ram" --cores "$cpu" --onboot 0 --scsihw virtio-scsi-single
        --scsi0 "$stockage:$disque" --ide2 none,media=cdrom --boot 'order=ide2;scsi0')
    if [[ $donnees != 0 ]]; then
        commande+=(--scsi1 "$stockage:$donnees")
    fi
    if [[ $ostype == win11 ]]; then
        commande+=(--bios ovmf --machine q35 --efidisk0 "$stockage:1,efitype=4m,pre-enrolled-keys=1")
    fi
    if [[ $image == Windows ]]; then
        commande+=(--tpmstate0 "$stockage:1,version=v2.0")
    fi
    read -r -a cartes <<< "$liste_cartes"
    for j in "${!cartes[@]}"; do
        commande+=("--net$j" "virtio,bridge=${cartes[$j]}")
    done

    if [[ $mode == --appliquer ]]; then
        printf 'Création de la VM %s (%s).\n' "$id" "$nom"
        "${commande[@]}" ||
            fail "Création interrompue sur $nom ($id). Vérifie ce VMID avant de relancer."
    else
        printf '%q ' "${commande[@]}"
        printf '\n'
    fi
done
