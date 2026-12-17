# Tâche 22 – Partages Samba de FIC-01

[Ticket #45](https://github.com/RavenJB/SAE-S7/issues/45) · [Plan réseau](../M10-plan-reseau.md) · [Matrice des groupes AD](ad.md) · [Droits attendus](../configs/fic-01/droits-attendus.csv)

**Au 17 décembre 2026**, la configuration et les droits ont été testés sur un domaine Samba isolé. La VM `fic-01` est créée et l’installateur Debian communique avec le contrôleur Windows. L’installation sur disque, la jonction au domaine et les recettes des deux postes restent à réaliser. Voir les [résultats du laboratoire](../preuves-m10/22-partages-laboratoire.md).

## État du rig 1476 le 17 décembre

L’interface Proxmox VE 9.3.1 du nœud `pve` affichait six VM (100 à 105). Aucune ne portait le nom `fic-01`. Le pont `vmbr0` était actif sur `nic0` avec prise en charge des VLAN. Cette observation ne confirme pas le raccordement au contrôleur AD.

L’import de `local:iso/fic-01-samba-45.iso` (109,78 Mio) a abouti. Proxmox a vérifié le SHA-256 et affiché `TASK OK`.

```text
6122327957b285664eaba088c35906cc7a90a95735fb4714d9b0591100416ff2
```

Après une interruption de la liaison de gestion, le second transfert de `debian-13.8.0-amd64-netinst.iso` (758 Mio) a abouti. Proxmox a vérifié le SHA-512 du média Debian et affiché `TASK OK`. Avant la création, le VMID 1014 était libre. Les seuls disques de `local-lvm` appartenaient aux VM 100 à 105. Le stockage utilisait 5,85 Go sur 70,62 Go et le nœud 6,43 Gio de mémoire sur 15,49 Gio.

### VM créée et contrôles depuis l’installateur

Le journal Proxmox indique `VM 1014 - Create OK` puis `VM 1014 - Start OK`. La VM `fic-01` porte l’étiquette `sae-s7-m10`. Le panneau Matériel confirme 2 cœurs, 2 048 Mio, un disque neuf `local-lvm:vm-1014-disk-0` de 24 Gio sur `scsi0` et une carte VirtIO sur `vmbr0` avec `tag=20,firewall=1`. Le lecteur `ide2` a démarré sur le média Debian. Les VM 100 à 105 et les ponts existants n’ont pas été modifiés.

L’installateur a démarré avec `netcfg/disable_autoconfig=true`. La console de la VM a donné les résultats suivants avant l’installation sur disque.

| Contrôle sur `ens18` | Résultat observé |
| --- | --- |
| Détection d’un doublon avant attribution avec `busybox arping -D -I ens18 -c 3 -w 5 10.20.20.21` | 3 sondes, aucune réponse |
| `ip addr show ens18`, `ip route` et `cat /etc/resolv.conf` | `10.20.20.21/24`, route par défaut via `10.20.20.1`, DNS `10.20.20.10` |
| `ping -c 2 -w 4 10.20.20.10` | 2 réponses sur 2 |
| `ping -c 1 -w 4 serv2k-25-hp.ad.valdore-services.fr` | Résolution en `10.20.20.10`, 1 réponse sur 1 |
| `ping -c 2 -w 4 10.20.20.1` et `ip neigh` | 0 réponse ICMP sur 2. Voisin de la passerelle à l’état `REACHABLE` |

Le contrôleur est joignable sur le même sous-réseau. Le routage entre VLAN reste à tester depuis les postes. L’horloge de l’installateur affichait environ une heure d’avance sur le poste de gestion en UTC. Comparer l’heure de la VM à celle du contrôleur avant Kerberos, sans modifier l’horloge de l’hôte Proxmox.

L’installation s’est poursuivie avec le nom `fic-01`, le domaine DNS `ad.valdore-services.fr` et le choix d’un compte nominatif avec `sudo`. Reprendre à la création du compte local.

## 1. Contrôler le rig et installer Debian

1. Dans Proxmox, rechercher le nom `fic-01`, le VMID et les disques existants. Sur une VM existante, exporter sa configuration et sauvegarder ses disques avant intervention. Ne jamais réinstaller sur un disque existant. Vérifier la capacité disponible et le raccordement de `vmbr0` au VLAN 20 avec l'équipe réseau.
2. En l'absence de VM, créer uniquement `fic-01`. Le [profil Complet](../M10-vms/machines.conf) propose le VMID 1014 avec la numérotation par défaut. S'il est occupé, vérifier le plan d'attribution avant de continuer. Utiliser le tag `sae-s7-m10`, Linux, 2 vCPU, 2 048 Mio, disque SCSI de 24 Gio sur `local-lvm`, contrôleur VirtIO SCSI single, carte VirtIO sur `vmbr0` avec tag 20. Laisser le démarrage automatique désactivé.
3. Depuis la console, installer [Debian 13 amd64](../../docs/adr/ADR-0008-linux.md) minimale sur le disque neuf. Utiliser l'ISO netinst [vérifiée](https://www.debian.org/CD/verify), sans miroir Internet. Choisir un compte d'administration nominatif. Configurer `fic-01.ad.valdore-services.fr` avec `10.20.20.21/24`, passerelle `10.20.20.1` et DNS `10.20.20.10`. Le tag est porté par Proxmox. Vérifier l'absence de conflit d'adresse avant activation.
4. Détacher l'ISO d'installation. Contrôler le démarrage sur disque, l'adresse avec `ip -br a` et l'heure avec `timedatectl`. En présence d'un écart d'horloge, le corriger avec la source commune avant Kerberos.

## 2. Préparer le serveur hors ligne

Sur un poste de préparation connecté, hors du rig, réunir dans un même ISO les éléments suivants.

- Dans `kit/`, copier les fichiers de [configuration](../configs/fic-01/) et [comptes-fictifs.csv](../../scripts/ad/comptes-fictifs.csv). Ne transférer aucun secret.
- Dans `debian/` et `debian-security/`, conserver la structure des miroirs Debian amd64 pour `trixie` et `trixie-security`. Inclure `dists/<suite>/InRelease`, l'index non compressé `main/binary-amd64/Packages` sous cette suite et les paquets avec leurs chemins `pool/`. Résoudre les dépendances des paquets de [preparer.sh](../configs/fic-01/preparer.sh) depuis un état vide avec APT et `--no-install-recommends`. Utiliser Rock Ridge pour conserver les chemins. Renouveler les index et les paquets si la signature ou la date de validité ne convient plus.

Le média local `fic-01-samba-45.iso` du 17 décembre contient les 134 paquets retenus. Son index de sécurité expire le **24 décembre 2026 à 12 h 38 UTC**. Laisser APT contrôler les signatures et les empreintes. Monter le média en lecture seule sur la VM. Dans un shell administrateur de **fic-01** uniquement, exécuter les blocs dans l'ordre et s'arrêter au premier échec.

```bash
mkdir -p /mnt/fic
mount -o ro /dev/sr0 /mnt/fic
bash /mnt/fic/kit/preparer.sh
```

Le script réserve la première installation à une VM vierge. Il sauvegarde `/etc` et la liste des paquets dans `/root/avant-fic-01`, masque les services Samba, installe les paquets depuis le média et vérifie la configuration. Les archives restent sur la VM avec accès administrateur uniquement. Les conserver dans le stockage de sauvegarde protégé avant toute nouvelle intervention.

## 3. Joindre le domaine et publier les dossiers

Vérifier le raccordement de `serveur-34` au Catalyst ([#29](https://github.com/RavenJB/SAE-S7/issues/29)). Le premier nom doit donner `10.20.20.10`, les deux recherches SRV doivent désigner le contrôleur. Vérifier dans l'AD que le nom de machine est libre ou précréé pour cette VM. Utiliser un compte délégué à la jonction, avec saisie locale du mot de passe.

```bash
dig +short Serv2K-25-HP.ad.valdore-services.fr A
dig +short _ldap._tcp.dc._msdcs.ad.valdore-services.fr SRV
dig +short _kerberos._tcp.ad.valdore-services.fr SRV
net ads info
read -r -p "Compte de jonction sans suffixe : " compte
kinit "${compte}@AD.VALDORE-SERVICES.FR"
net ads join --use-kerberos=required -S Serv2K-25-HP.ad.valdore-services.fr
kdestroy
net ads testjoin
dig +short fic-01.ad.valdore-services.fr A
```

Exiger `Join is OK` et `10.20.20.21`. En cas d'échec de l'enregistrement DNS, vérifier l'objet ordinateur et l'enregistrement existant avant de reprendre. Après une jonction réussie, reprendre à l'étape Winbind sans refaire la jonction.

```bash
systemctl unmask winbind.service
systemctl enable --now winbind.service
wbinfo -t
getent group 'VALDORE\DL_RH_PAIE_RW'
cd /root/fic-01
python3 partages.py installer comptes-fictifs.csv
python3 partages.py verifier comptes-fictifs.csv
testparm -s
systemctl unmask smbd.service
systemctl enable --now smbd.service
systemctl is-active smbd winbind rsyslog
```

L'initialisation résout tous les comptes et groupes avant de créer les dossiers. Elle refuse de remplacer `/srv/samba`. Pour une installation existante, utiliser uniquement `verifier`. Les 31 dossiers contrôlés comprennent les deux parents `Personnels` et `Projets`, qui interdisent la création de dossiers à leur racine. Laisser `nmbd` masqué. Les clients utilisent le nom DNS et TCP 445.

## 4. Comprendre les droits

- [Winbind RID](https://manpages.debian.org/trixie/winbind/idmap_rid.8.en.html) associe les identités de `VALDORE` à la plage 100000–999999 sans ajouter d'attributs Unix à l'AD. Le domaine par défaut utilise TDB sur 3000–7999. Conserver ces plages et sauvegarder les bases Samba avec les fichiers pour préserver les identités.
- [smb.conf](../configs/fic-01/smb.conf) impose SMB 3 et le chiffrement. Les groupes locaux de domaine `DL_*` commandent les accès. Les ACL héritées du système de fichiers et [acl_xattr](https://www.samba.org/samba/docs/current/man-html/vfs_acl_xattr.8.html) conservent les restrictions et les descripteurs Windows. Sauvegarder les ACL et les attributs étendus avec les données.
- `Personnels/<identifiant>` est visible uniquement de son titulaire. `Projets/A-001` et `Projets/B-001` séparent les affectations. Le masquage complète le refus d'accès direct. Pour une nouvelle arrivée, créer son répertoire privé avec la même ACL nominative avant d'ouvrir la session. Ne jamais relancer l'initialisation sur les données existantes.
- [full_audit](https://www.samba.org/samba/docs/current/man-html/vfs_full_audit.8.html) trace les opérations dans LOCAL5. Vérifier `journalctl -t smbd_audit` ou `/var/log/syslog`, y compris un refus sur un dossier privé. Un refus avant ouverture du partage peut nécessiter le journal de `smbd`. Contrôler la rotation et expurger les extraits avant publication.

## 5. Recettes 01 et 03

**Matrice.** Les cellules de [droits-attendus.csv](../configs/fic-01/droits-attendus.csv) indiquent `RW` pour lecture et écriture, `RO` pour lecture seule et `-` pour refus. Pour la régénérer depuis la racine du dépôt, exécuter `python3 livrables/configs/fic-01/partages.py matrice scripts/ad/comptes-fictifs.csv`. Les comptes de service et d'administration servent de contrôles négatifs. Ne pas ouvrir de session interactive avec ces comptes sur les postes.

**Linux.** Depuis `LINUX-01` (tâche 21), utiliser le nom complet et un ticket Kerberos de l'utilisateur fictif. Copier le répertoire `kit` sur le poste, installer `smbclient`, `krb5-user` et Python 3. Dans ce répertoire, choisir une seule fois un identifiant inédit pour toute la séance avec `python3 -c 'import secrets; print(secrets.token_hex(8))'`. Conserver cet identifiant entre les sessions.

```bash
read -r -p "Identifiant de séance : " seance
klist
python3 recette.py comptes-fictifs.csv "$seance" --preparer
# Une fois tous les témoins déposés, rejouer dans chaque session.
python3 recette.py comptes-fictifs.csv "$seance"
```

Chaque titulaire prépare son dossier privé. Le premier compte autorisé en écriture dans la matrice dépose le témoin de chaque dossier partagé. Le contrôle lit ce contenu puis tente une écriture sous un nom aléatoire et retire uniquement son propre essai. Les lignes indiquent le compte, le dossier, le droit attendu, les résultats lecture et écriture (1 ou 0) et le verdict. Une erreur de transport ou un témoin manquant doit être corrigé avant validation. Retirer les témoins de séance après la recette.

**Windows.** Depuis `PC-01` (tâche 20), fermer la session entre les comptes. Vérifier `whoami`, ouvrir `\\fic-01.ad.valdore-services.fr`, tester chaque chemin de la matrice, y compris les dossiers masqués par accès direct. Lire le témoin, créer et modifier un fichier d'essai distinct, puis contrôler le chiffrement avec `Get-SmbConnection | Select-Object ServerName,ShareName,Dialect,Encrypted`.

Vérifier en particulier l'écriture de Julie Fournier dans RH-Paie, la lecture seule d'Hélène Marchand, le refus de Léa Martin et la séparation des projets pour Nina Renaud. Joindre au [cahier de recette](../M10-cahier-de-recette.md) les résultats datés des deux postes, la version de Samba, les preuves des succès et des refus et une trace d'audit expurgée.

**Retour arrière.** En cas de droits trop larges, arrêter `smbd` avant tout autre essai. Conserver les données et les preuves. Restaurer la configuration et les ACL sauvegardées, vérifier la jonction et rejouer les contrôles avant réouverture. Si le déploiement neuf est abandonné, coordonner la sortie du domaine et le retrait DNS avec l'administrateur AD. Ne pas restaurer l'état d'une VM jointe sans vérifier le canal sécurisé.
