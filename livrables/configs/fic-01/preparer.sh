#!/bin/bash
# Installation initiale sur une VM Debian 13 dédiée. La jonction reste interactive.
set -euo pipefail
umask 077
refus() { echo "$*" >&2; exit 1; }
kit=$(cd -- "$(dirname -- "$0")" && pwd)
cd "$kit"
[[ $EUID == 0 && $(hostname -s) == fic-01 && ! -d /etc/pve ]] ||
    refus "Cette commande est réservée à la VM fic-01."
[[ $(systemd-detect-virt --vm) == kvm || $(systemd-detect-virt --vm) == qemu ]] ||
    refus "La machine attendue est une VM Proxmox."
grep -q '^13\.' /etc/debian_version && [[ $(dpkg --print-architecture) == amd64 ]] ||
    refus "Debian 13 amd64 requis."
ip -4 -o addr show | grep -qw '10\.20\.20\.21/24' || refus "Vérifier l'adresse du VLAN 20."
for chemin in /srv/samba /etc/samba/smb.conf /var/lib/samba/private/secrets.tdb /root/avant-fic-01; do
    [[ ! -e $chemin && ! -L $chemin ]] || refus "Installation existante à contrôler : $chemin"
done
for fichier in smb.conf krb5.conf partages.py comptes-fictifs.csv; do
    [[ -f $fichier && -s $fichier && -r $fichier ]] || refus "Kit incomplet : $fichier"
done
[[ $kit == /mnt/fic/kit && -f ../debian/dists/trixie/InRelease &&
    -f ../debian-security/dists/trixie-security/InRelease ]] || refus "Monter le média en /mnt/fic."

install -d -m 700 /root/avant-fic-01
tar -C / -cpf /root/avant-fic-01/etc.tar etc
dpkg-query -W >/root/avant-fic-01/paquets.txt
umask 022
travail=$(mktemp -d)
trap 'rm -f -- "$travail/fic.list"; rmdir -- "$travail"' EXIT
printf '%s\n' 'deb file:/mnt/fic/debian trixie main' \
    'deb file:/mnt/fic/debian-security trixie-security main' >"$travail/fic.list"
opts=(-o "Dir::Etc::sourcelist=$travail/fic.list" -o Dir::Etc::sourceparts=-
      -o Acquire::Languages=none -o APT::Get::List-Cleanup=false)
apt-get "${opts[@]}" --error-on=any update
# Ne pas publier les partages d'exemple fournis par Debian, même brièvement.
systemctl mask smbd.service nmbd.service winbind.service
DEBIAN_FRONTEND=noninteractive apt-get "${opts[@]}" --no-install-recommends --no-remove -y install \
    samba smbclient winbind libnss-winbind samba-vfs-modules acl krb5-user python3 bind9-dnsutils rsyslog attr
testparm -s "$kit/smb.conf" >/dev/null
install -m 0644 smb.conf /etc/samba/smb.conf
install -m 0644 krb5.conf /etc/krb5.conf
install -d -m 0700 /root/fic-01
install -m 0600 comptes-fictifs.csv partages.py /root/fic-01/
for base in passwd group; do
    grep -Eq "^$base:.*[[:space:]]winbind([[:space:]]|$)" /etc/nsswitch.conf ||
        refus "Vérifier la ligne $base dans /etc/nsswitch.conf."
done
# Dans l’installateur Debian, PID 1 appartient à l’environnement d’installation.
if systemd-detect-virt --chroot; then
    systemctl enable rsyslog
else
    systemctl enable --now rsyslog
fi
echo "Configuration prête. Contrôler DNS et Kerberos avant de joindre le domaine."
