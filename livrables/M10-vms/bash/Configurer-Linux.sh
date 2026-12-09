#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

usage() {
    printf 'Usage: sudo bash %s ROLE CARTE [CARTE_EXT pour RTR-01]\n' "$0" >&2
    exit 2
}

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

[[ $# -ge 2 && $# -le 3 ]] || usage
[[ $EUID -eq 0 ]] || fail 'Exécute le script avec sudo depuis la console de la VM.'
case "$(systemd-detect-virt --vm)" in
    oracle|vmware) ;;
    *) fail 'Ce script cible une VM VMware Workstation ou VirtualBox dédiée.' ;;
esac
command -v nmcli >/dev/null || fail 'NetworkManager doit être installé dans cette VM.'
nmcli general status >/dev/null

role=${1^^}
nic=$2
address=''
gateway=''
dns=''
case "$role" in
    ADM-01)   address=10.20.40.10/27 ;;
    LINUX-01) ;;
    RTR-01)   address=203.0.113.1/29 ;;
    TEL-01)   address=198.51.100.10/24; gateway=198.51.100.1 ;;
    EXT-01)   address=198.51.100.20/24; gateway=198.51.100.1 ;;
    WEB-01)   address=10.20.30.10/24; gateway=10.20.30.1 ;;
    MAIL-01)  address=10.20.30.20/24; gateway=10.20.30.1 ;;
    DB-01)    address=10.20.20.20/24; gateway=10.20.20.1; dns=10.20.20.10 ;;
    BAK-01)   address=10.20.20.31/24; gateway=10.20.20.1; dns=10.20.20.10 ;;
    SUP-01)   address=10.20.40.20/27; gateway=10.20.40.1 ;;
    *) usage ;;
esac

require_nic() {
    local device=$1
    local details
    details=$(nmcli -t -f DEVICE,TYPE,STATE device status)
    grep -Eq "^${device}:ethernet:(disconnected|connecting.*|connected)$" <<< "$details" ||
        fail "Carte Ethernet $device indisponible ou non gérée par NetworkManager."
}

[[ $nic =~ ^[[:alnum:]_-]+$ ]] || usage
require_nic "$nic"
if [[ $role == RTR-01 ]]; then
    [[ $# -eq 3 && $3 != "$nic" && $3 =~ ^[[:alnum:]_-]+$ ]] || usage
    require_nic "$3"
else
    [[ $# -eq 2 ]] || usage
fi

configure_nic() {
    local device=$1 cidr=$2 router=$3 resolver=$4
    local profile="sae-s7-${role,,}-$device"
    local settings=(ipv6.method disabled connection.autoconnect yes connection.autoconnect-priority 100)
    if [[ -n $cidr ]]; then
        settings+=(ipv4.method manual ipv4.addresses "$cidr" ipv4.gateway "$router" ipv4.dns "$resolver")
    else
        settings+=(ipv4.method auto ipv4.addresses '' ipv4.gateway '' ipv4.dns '')
    fi

    if nmcli -g connection.id connection show id "$profile" >/dev/null 2>&1; then
        nmcli connection modify id "$profile" "${settings[@]}"
    else
        nmcli connection add type ethernet ifname "$device" con-name "$profile" "${settings[@]}"
    fi
    nmcli connection up id "$profile" ifname "$device" >/dev/null
    nmcli -f GENERAL.DEVICE,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS device show "$device"
}

hostnamectl set-hostname "${role,,}"
configure_nic "$nic" "$address" "$gateway" "$dns"
if [[ $role == RTR-01 ]]; then
    configure_nic "$3" '198.51.100.1/24' '' ''
    printf 'net.ipv4.ip_forward = 1\n' > /etc/sysctl.d/90-sae-rtr-01.conf
    sysctl -p /etc/sysctl.d/90-sae-rtr-01.conf
fi
