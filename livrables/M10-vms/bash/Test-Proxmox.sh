#!/usr/bin/env bash
# Tests hors ligne. Les commandes de l’hyperviseur sont simulées dans ce processus.
set -euo pipefail
cd -- "$(dirname -- "$0")"

executer() ( source ./Creer-VMs-Proxmox.sh "$@" )
refuser() {
    local motif=$1 sortie
    shift
    if sortie=$(executer "$@" 2>&1); then
        printf 'Échec : refus attendu pour %s\n' "$*" >&2
        exit 1
    fi
    [[ $sortie == *"$motif"* ]] || { printf '%s\n' "$sortie" >&2; exit 1; }
}

# Normaliser uniquement les séparateurs protégés par printf %q.
socle=$(executer | tr -d '\\')
complet=$(executer --profil Complet --plan | tr -d '\\')
[[ $(grep -c '^qm create ' <<< "$socle") == 3 ]]
[[ $(grep -c '^qm create ' <<< "$complet") == 15 ]]
[[ $complet != *'qm create 1001 '* && $complet != *'--name dc-01 '* ]]
[[ $socle == *'--net0 virtio,bridge=vmbr90 --net1 virtio,bridge=vmbr0,tag=40 --net2 virtio,bridge=vmbr0,tag=10 --net3 virtio,bridge=vmbr0,tag=20 '* ]]
[[ $socle != *'--net4 '* && $socle != *'vmbr91'* ]]
grep -q '^qm create 1002 --name pc-01 .*--tpmstate0 .*--net0 virtio,bridge=vmbr0,tag=10 ' <<< "$socle"
grep -q '^qm create 1003 --name adm-01 .*--net0 virtio,bridge=vmbr0,tag=40 ' <<< "$socle"
grep -q '^qm create 1000 --name fw-01 .*--net1 virtio,bridge=vmbr0,trunks=10;20;30;40;50;60 $' <<< "$complet"
grep -q '^qm create 1005 --name rtr-01 .*--net0 virtio,bridge=vmbr90 --net1 virtio,bridge=vmbr91 ' <<< "$complet"
grep -q 'name web-01 .*bridge=vmbr0,tag=30 ' <<< "$complet"
grep -q 'name nas-01 .*--scsi1 local-lvm:80 .*bridge=vmbr0,tag=50 ' <<< "$complet"
[[ $socle == *'10240 Mio'*'120 Gio'* && $complet == *'35840 Mio'*'476 Gio'* ]]
refuser 'Option inconnue' --port-ad nic1
refuser 'plage de VMID' --vmid-depart 999999999
echo 'OK - profils, VLAN, ressources, VMID et exclusion du contrôleur.'

# Aucun accès au réseau, aux volumes ni aux VM. Refuser toute écriture.
pveversion() { echo 'pve-manager/9.3.1'; }
pvesm() { [[ $1 == status ]] && echo "local-lvm lvmthin active 69206016 0 ${libre-69206016} 0.00%"; }
pvesh() { [[ $1 == get && $2 == /cluster/nextid && $4 != "${occupe-}" ]]; }
ip() {
    case "$*" in
        '-d -o link show dev '*' type bridge') echo "2: vmbr: bridge forward_delay 0 vlan_filtering ${filtrage-1}" ;;
        '-o -4 addr show scope global') echo "5: ${gestion-vmbr0}    inet 10.20.60.3/27 scope global" ;;
        '-o link show master vmbr0') echo '2: nic0: <UP>'; echo '3: tap100i0: <UP>'; echo "${autre-}" ;;
        '-o link show master vmbr90') echo "${wan-}" ;;
        '-o link show master vmbr91') ;;
        '-o addr show dev vmbr'*' scope global') echo "${adresse-}" ;;
        *) return 1 ;;
    esac
}
qm() {
    [[ $1 == config && $2 == 1002 ]] || return 1
    local tag=10
    if [[ ${3-} == --current ]]; then tag=${tag_actuel-10}; fi
    printf '%s\n' 'name: pc-01' 'tags: sae-s7-m10' 'scsi0: local-lvm:vm-1002-disk-0' \
        "net0: virtio=02:00:00:00:00:01,tag=$tag,bridge=vmbr0"
}
verif=$(executer --verifier)
[[ $verif == *'1002 (pc-01) déjà présente'* && $verif != *'qm create 1002 '* ]]
complet_verifie=$(executer --profil Complet --verifier 2>&1)
[[ $complet_verifie == *'396 Gio virtuels à créer pour 66 Gio libres'* ]]
libre=0 refuser 'Vérifie le stockage' --verifier
autre='4: nic3: <UP>' refuser 'Port imprévu' --verifier
gestion=vmbr0.60 executer --verifier >/dev/null
gestion=vmbr1 refuser 'Gestion 10.20.60.3/27 absente' --verifier
filtrage=0 refuser 'Filtrage VLAN inactif' --verifier
wan='8: nic4: <UP>' refuser 'doit rester isolé' --verifier
adresse='inet 192.0.2.1/24' refuser 'adresse IP globale' --verifier
occupe=1000 refuser 'VMID 1000 indisponible' --verifier
tag_actuel=20 refuser 'VLAN de net0 incompatible' --verifier
echo 'OK - simulation du rejeu, refus des ponts non isolés, des collisions et des VLAN incorrects.'
