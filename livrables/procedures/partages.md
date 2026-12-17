# Tâche 22 – Partages Samba de FIC-01

[Ticket #45](https://github.com/RavenJB/SAE-S7/issues/45) · [Plan réseau](../M10-plan-reseau.md) · [Matrice des groupes AD](ad.md) · [Droits attendus](../configs/fic-01/droits-attendus.csv)

**Au 17 décembre 2026**, la VM 1014 sous Debian 13.8 est membre du domaine Windows et publie huit partages. Les [contrôles sur le rig](../preuves-m10/22-partages-rig.md) couvrent les 725 combinaisons de droits Linux et les refus SMB avec le compte ordinateur. Les essais SMB par compte ont été menés en [laboratoire isolé](../preuves-m10/22-partages-laboratoire.md). La recette depuis les postes Windows et Linux reste à faire.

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

### Installation sur disque et reprise

Debian 13.8 amd64 a été installé sans miroir réseau sur le disque vierge `/dev/sda`. Le profil serveur sépare `/`, `/var` et `/srv` sur ext4. Les partages utilisent la partition `/dev/sda7` montée sur `/srv` (16,5 Go). Le premier utilisateur nominatif appartient au groupe `sudo`. Le compte root est verrouillé pour les connexions par mot de passe.

Le kit initial a échoué avant le dépaquetage. Les utilitaires standard de Debian avaient installé `krb5-locales` en version `1.21.3-5+deb13u1`. APT demandait la version `1.21.3-5+deb13u2`, absente du kit testé sur un système minimal. Après vérification de l’état de dpkg et de l’absence de Samba, la sauvegarde précédant le masquage des services a été conservée dans `/root/avant-fic-01-initial`. C’est la référence pour revenir à l’état initial. La sauvegarde du second essai reste dans `/root/avant-fic-01`.

Le kit **`fic-01-samba-45-v2.iso`** ajoute le paquet dont le SHA-256 correspond à l’index de sécurité Debian signé. Les 145 autres fichiers sont identiques. Proxmox et la VM ont vérifié l’empreinte de la nouvelle ISO.

```text
57dada5736096d306567cb09ef5fb460c7465bc5814615572a47af9996b011f1
```

Avant le premier redémarrage, le kit a été monté en lecture seule sous `/target/mnt/fic`. L’exécution de `in-target --pass-stdout bash /mnt/fic/kit/preparer.sh` a installé les paquets et les configurations. La dernière commande du kit v2 a échoué car systemd ne tournait pas dans la cible de l’installateur. La commande `chroot /target systemctl enable rsyslog` a activé la journalisation pour le prochain démarrage. Le script du dépôt tient désormais compte de ce cas.

| Vérification dans la cible avant redémarrage | Résultat |
| --- | --- |
| `dpkg --audit` et `apt-get check` | Aucune anomalie, dépendances satisfaites |
| `smbd -V` et `wbinfo -V` | `4.22.11-Debian-4.22.11+dfsg-0+deb13u3` |
| `cmp` avec le kit | `smb.conf`, `krb5.conf`, `partages.py` et `comptes-fictifs.csv` identiques |
| `testparm -s --parameter-name='server role'` | `member server`. Seule la configuration est validée à cette étape. |
| `systemctl is-enabled rsyslog smbd nmbd winbind` | `enabled`, `masked`, `masked`, `masked` |
| DNS SRV pour LDAP et Kerberos | `serv2k-25-hp.ad.valdore-services.fr` sur les ports 389 et 88 |
| `net ads info` | LDAP et KDC en `10.20.20.10`, domaine `VALDORE`. Écart de −3 512 s, puis −1 s après mise à l’heure de la VM sur le contrôleur. |

Le contrôleur a répondu en NTP. Le fichier `/etc/systemd/timesyncd.conf.d/20-valdore.conf` de la VM fixe `NTP=10.20.20.10` et vide `FallbackNTP=` dans la section `[Time]`. Après éjection du média, GRUB a démarré le noyau `6.12.117+deb13-amd64` et la console a affiché `Debian GNU/Linux 13 fic-01 tty1`.

Après connexion, `hostname -f` a renvoyé `fic-01.ad.valdore-services.fr`. L'adresse `10.20.20.21/24`, le DNS interne et les montages `/`, `/var` et `/srv` ont persisté. Aucun service en échec. `rsyslog` est actif. Les versions de Samba et Winbind sont confirmées. `smbd`, `nmbd` et `winbind` étaient alors masqués. `testparm` signale l’absence de `/run/samba` avant le démarrage des services.

### Synchronisation avec le contrôleur

Après redémarrage, `net ads info` a de nouveau mesuré −3 512 s et `timedatectl` indiquait `NTPSynchronized=no`. Le journal de `systemd-timesyncd` indiquait à deux reprises `Server has too large root distance`. La [dispersion NTP](https://www.rfc-editor.org/rfc/rfc5905.html#section-7.3) annoncée par le contrôleur, environ 10 s, dépassait à elle seule la [limite de distance](https://manpages.debian.org/trixie/systemd-timesyncd/timesyncd.conf.5.en.html) de 5 s sur la VM.

Sur FIC-01 uniquement, le [fichier de configuration](../configs/fic-01/20-valdore.conf) fixe désormais `RootDistanceMaxSec=12s`. La copie d’origine est conservée à côté du fichier, avec le suffixe `.avant-ntp`. Cette limite admet la source locale du rig (`LOCL`, distance mesurée de 10,06 s). Elle ne change pas la tolérance de Kerberos. L’exactitude du contrôleur par rapport à UTC reste à vérifier.

Après redémarrage de `systemd-timesyncd`, le journal confirme la synchronisation initiale avec `10.20.20.10:123`. Au troisième paquet, `timedatectl timesync-status` indiquait un écart inférieur à 1 ms et `NTPSynchronized=yes` était confirmé par `timedatectl show`. Samba a mesuré 0 s d’écart à deux reprises. Le service est activé au démarrage. Refaire le contrôle au prochain redémarrage de la VM.

### Jonction à l’AD Windows et droits sur disque

Le 17 décembre, les recherches Kerberos dans l’annuaire sur `sAMAccountName=FIC-01$` et `dNSHostName=fic-01.ad.valdore-services.fr` n’ont renvoyé aucun objet. Il n’y avait pas non plus d’enregistrement A pour le nom de la VM. Après la jonction à `Serv2K-25-HP`, le ticket de jonction temporaire a été détruit.

| Contrôle sur FIC-01 | Résultat observé |
| --- | --- |
| `net ads testjoin` puis résolution du nom complet | `Join is OK`, adresse `10.20.20.21` |
| Activation de Winbind et `wbinfo -t` | Canal sécurisé validé par RPC pour `VALDORE` |
| Groupe `DL_RH_PAIE_RW` résolu par NSS | GID `101116` dans la plage RID du domaine |
| Volume avant création | `/dev/sda7` monté en ext4 sur `/srv`, seul `lost+found` présent |
| `partages.py installer` puis `partages.py verifier` | Les deux contrôles confirment les ACL d’accès et d’héritage des 31 dossiers |
| `getfacl -cpn /srv/samba/RH-Paie` | GID `101116` en `rwx`, GID `101117` en `r-x`, mêmes règles par défaut, aucun droit pour les autres |
| `testparm` | Configuration ADS chargée, minimum SMB 3, signature et chiffrement obligatoires, audit LOCAL5 configuré. Avertissement de GnuTLS sur les algorithmes de compatibilité disponibles. |

**État du service** · Les [contrôles sur FIC-01](../preuves-m10/22-partages-rig.md) confirment les droits locaux et l’activation des partages. Poursuivre avec les [recettes sur les deux postes](#5-recettes-01-et-03) dès leur déploiement. Ne pas relancer la jonction ou l’initialisation.

## 1. Contrôler le rig et installer Debian

1. Dans Proxmox, rechercher le nom `fic-01`, le VMID et les disques existants. Sur une VM existante, exporter sa configuration et sauvegarder ses disques avant intervention. Ne jamais réinstaller sur un disque existant. Vérifier la capacité disponible et le raccordement de `vmbr0` au VLAN 20 avec l'équipe réseau.
2. En l'absence de VM, créer uniquement `fic-01`. Le [profil Complet](../M10-vms/machines.conf) propose le VMID 1014 avec la numérotation par défaut. S'il est occupé, vérifier le plan d'attribution avant de continuer. Utiliser le tag `sae-s7-m10`, Linux, 2 vCPU, 2 048 Mio, disque SCSI de 24 Gio sur `local-lvm`, contrôleur VirtIO SCSI single, carte VirtIO sur `vmbr0` avec tag 20. Laisser le démarrage automatique désactivé.
3. Depuis la console, installer [Debian 13 amd64](../../docs/adr/ADR-0008-linux.md) minimale sur le disque neuf. Utiliser l'ISO netinst [vérifiée](https://www.debian.org/CD/verify), sans miroir Internet. Choisir un compte d'administration nominatif. Configurer `fic-01.ad.valdore-services.fr` avec `10.20.20.21/24`, passerelle `10.20.20.1` et DNS `10.20.20.10`. Le tag est porté par Proxmox. Vérifier l'absence de conflit d'adresse avant activation.
4. Détacher l'ISO d'installation. Contrôler le démarrage sur disque, l'adresse avec `ip -br a` et l'heure avec `timedatectl`. En présence d'un écart d'horloge, le corriger avec la source commune avant Kerberos.

## 2. Préparer le serveur hors ligne

Sur un poste de préparation connecté, hors du rig, réunir dans un même ISO les éléments suivants.

- Dans `kit/`, copier les fichiers de [configuration](../configs/fic-01/) et [comptes-fictifs.csv](../../scripts/ad/comptes-fictifs.csv). Ne transférer aucun secret.
- Dans `debian/` et `debian-security/`, conserver la structure des miroirs Debian amd64 pour `trixie` et `trixie-security`. Inclure `dists/<suite>/InRelease`, l'index non compressé `main/binary-amd64/Packages` sous cette suite et les paquets avec leurs chemins `pool/`. Résoudre les dépendances des paquets de [preparer.sh](../configs/fic-01/preparer.sh) et de `krb5-locales` avec APT et `--no-install-recommends`. Vérifier aussi la résolution depuis l’état d’une installation netinst avec les utilitaires standard. Un état vide peut omettre des mises à jour requises par les paquets déjà installés. Utiliser Rock Ridge pour conserver les chemins. Renouveler les index et les paquets si la signature ou la date de validité ne convient plus.

Pour une nouvelle installation, reconstruire le kit avec les scripts du dépôt et des index valides. L’ISO `fic-01-samba-45-v2.iso` du 17 décembre (135 paquets) reste la référence du déploiement initial. Son index de sécurité expire le **24 décembre 2026 à 12 h 38 UTC**. Cette ISO précède les corrections de préparation et de recette ainsi que le réglage NTP. Calculer le SHA-256 du nouveau média et le vérifier à l’import dans Proxmox. Laisser APT contrôler les signatures et les empreintes.

Insérer le kit dans le lecteur `ide2` de la VM démarrée sur disque. Dans un shell administrateur de **fic-01** uniquement, exécuter les blocs dans l'ordre et s'arrêter au premier échec.

```bash
mkdir -p /mnt/fic
mount -o ro,nosuid,nodev /dev/sr0 /mnt/fic
bash /mnt/fic/kit/preparer.sh
umount /mnt/fic
```

Éjecter le kit dans Proxmox. Conserver le lecteur vide jusqu’au contrôle avant publication.

Le script réserve la première installation à une VM vierge. Il sauvegarde `/etc` et la liste des paquets dans `/root/avant-fic-01`, masque les services Samba, installe les paquets depuis le média et vérifie la configuration. Les archives restent sur la VM avec accès administrateur uniquement. Les conserver dans le stockage de sauvegarde protégé avant toute nouvelle intervention.

### Contrôler l’heure avant la jonction

Sur une VM neuve, désigner d’abord le contrôleur comme source de temps interne. Pour reproduire la configuration hors ligne, saisir les lignes suivantes. Si le fichier existe déjà, conserver une sauvegarde et examiner son contenu avant toute modification.

```bash
conf=/etc/systemd/timesyncd.conf.d/20-valdore.conf
mkdir -p /etc/systemd/timesyncd.conf.d
( set -C; printf '%s\n' '[Time]' 'NTP=10.20.20.10' 'FallbackNTP=' > "$conf" )
systemctl enable --now systemd-timesyncd
systemctl restart systemd-timesyncd
```

Consulter le journal et attendre la réponse du contrôleur. Si le journal confirme le même rejet pour distance excessive et que la dispersion annoncée sur le rig est toujours proche de 10 s, sauvegarder le fichier, ajouter `RootDistanceMaxSec=12s` dans `[Time]` comme dans [20-valdore.conf](../configs/fic-01/20-valdore.conf), puis relancer `systemctl restart systemd-timesyncd` et refaire les contrôles. Réserver ce réglage à FIC-01.

```bash
systemctl is-enabled systemd-timesyncd
journalctl -b -u systemd-timesyncd --no-pager -n 10
timedatectl timesync-status
timedatectl show -p NTPSynchronized
net ads info
```

Vérifier que le serveur est `10.20.20.10`, que le compteur de paquets progresse, que `NTPSynchronized=yes` et que l’écart avec le contrôleur reste proche de zéro. En cas de nouveau rejet, vérifier la référence de temps du contrôleur avant de poursuivre.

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
```

### Contrôle avant publication

Vérifier la jonction et les droits des dossiers existants avec `net ads testjoin`, `wbinfo -t` et `python3 partages.py verifier comptes-fictifs.csv` depuis `/root/fic-01`. Contrôler ensuite les appartenances effectives aux groupes avec [controle-local.py](../configs/fic-01/controle-local.py). Dans Proxmox, insérer dans `ide2` le média `fic-01-controle-45.iso` qui contient ce seul fichier. Vérifier les deux empreintes SHA-256 avant exécution.

| Fichier | SHA-256 |
| --- | --- |
| ISO de contrôle | `4bf717158675cfb255bc935bf63ff98b0f21d5804692ecbfde53fa22ad603ec6` |
| Script de contrôle | `dc74dd93f47fee22aade3edfe9c2fdb7e7969dba681db77418f32837ce5cf0a5` |

```bash
cd /root/fic-01
mount -o ro,nosuid,nodev,noexec /dev/sr0 /mnt/fic
sha256sum /dev/sr0 /mnt/fic/controle-local.py
```

Si les deux empreintes correspondent au tableau, exécuter le contrôle et relever son résultat avant de démonter le disque.

```bash
python3 -B - < /mnt/fic/controle-local.py
umount /mnt/fic
```

Pour chaque compte, un processus distinct prend les groupes et les identifiants Unix résolus par Winbind. Il interroge le noyau sur la lecture, l’écriture et la traversée des répertoires sans ouvrir les fichiers. Attendre 725 combinaisons et zéro compte en erreur. En cas d’écart, vérifier les groupes AD et les ACL avant publication. Ce contrôle local laisse à tester le filtrage SMB, la visibilité, les transferts et l’audit depuis les postes.

Éjecter le média, puis activer le service après validation.

```bash
systemctl unmask smbd.service
systemctl enable --now smbd.service
systemctl is-active smbd && systemctl is-active winbind && systemctl is-active rsyslog
ss -lntp 'sport = :445'
```

L'initialisation résout tous les comptes et groupes avant de créer les dossiers. Elle refuse de remplacer `/srv/samba`. Pour une installation existante, utiliser uniquement `verifier`. Les 31 dossiers contrôlés comprennent les deux parents `Personnels` et `Projets`, qui interdisent la création de dossiers à leur racine. Laisser `nmbd` masqué. Les clients utilisent le nom DNS et TCP 445.

## 4. Comprendre les droits

- [Winbind RID](https://manpages.debian.org/trixie/winbind/idmap_rid.8.en.html) associe les identités de `VALDORE` à la plage 100000–999999 sans ajouter d'attributs Unix à l'AD. Le domaine par défaut utilise TDB sur 3000–7999. Conserver ces plages et sauvegarder les bases Samba avec les fichiers pour préserver les identités.
- [smb.conf](../configs/fic-01/smb.conf) impose SMB 3 et le chiffrement. Les groupes locaux de domaine `DL_*` commandent les accès. Les ACL héritées du système de fichiers et [acl_xattr](https://www.samba.org/samba/docs/current/man-html/vfs_acl_xattr.8.html) conservent les restrictions et les descripteurs Windows. Sauvegarder les ACL et les attributs étendus avec les données.
- `Personnels/<identifiant>` est visible uniquement de son titulaire. `Projets/A-001` et `Projets/B-001` séparent les affectations. Le masquage complète le refus d'accès direct. Pour une nouvelle arrivée, créer son répertoire privé avec la même ACL nominative avant d'ouvrir la session. Ne jamais relancer l'initialisation sur les données existantes.
- [full_audit](https://www.samba.org/samba/docs/current/man-html/vfs_full_audit.8.html) trace les opérations dans LOCAL5. Vérifier `journalctl -t smbd_audit` ou `/var/log/syslog`, y compris un refus sur un dossier privé. Un refus avant ouverture du partage peut nécessiter le journal de `smbd`. Contrôler la rotation et expurger les extraits avant publication.

## 5. Recettes 01 et 03

**Matrice.** Les cellules de [droits-attendus.csv](../configs/fic-01/droits-attendus.csv) indiquent `RW` pour lecture et écriture, `RO` pour lecture seule et `-` pour refus. Pour la régénérer depuis la racine du dépôt, exécuter `python3 livrables/configs/fic-01/partages.py matrice scripts/ad/comptes-fictifs.csv`. Les comptes de service et d'administration servent de contrôles négatifs. Ne pas ouvrir de session interactive avec ces comptes sur les postes.

### Préparer une arrivée pour la recette 01

Procéder avec le responsable de l’annuaire sur la maquette. Vérifier que le compte fictif choisi est libre. L’exemple ci-dessous utilise `alix.recette`. Sauvegarder les configurations et les ACL avant intervention. Le cas suivant est à exécuter lors de la recette.

**Annuaire.** Copier le CSV de référence sous le nom `recette.csv` et y ajouter la ligne `Alix;Recette;Communication;;Non`. Garder les 20 lignes d’origine. Appliquer la [procédure AD](ad.md) avec `-Csv .\recette.csv` après contrôle du plan et des appartenances. Vérifier que le seul salarié ajouté rejoint le service Communication.

**Serveur.** Transférer cette même copie sans secret sur FIC-01 dans `/root/fic-01/recette.csv` et sur le poste Linux. Conserver les fichiers de référence. Sur FIC-01, vérifier que l’identité résolue est bien celle du nouveau compte et que le dossier n’existe pas. Exécuter le bloc suivant en tant que root. Il s’arrête si un dossier existe déjà.

```bash
(
    set -eu
    cd /root/fic-01
    python3 partages.py verifier comptes-fictifs.csv
    uid=$(id -u 'VALDORE\alix.recette')
    test "$uid" -ge 100000 && test "$uid" -le 999999 || exit 1
    dossier=/srv/samba/Personnels/alix.recette
    mkdir -m 0700 -- "$dossier"
    setfacl --set "u::rwx,u:$uid:rwx,g::---,o::---,d:u::rwx,d:u:$uid:rwx,d:g::---,d:o::---" "$dossier"
    python3 partages.py verifier recette.csv
)
```

Si le contrôle échoue, interrompre la recette, examiner le nouveau dossier et ses ACL, puis reprendre au contrôle. Ne jamais relancer `installer` sur l’arborescence existante.

**Matrice de séance.** Attendre 32 dossiers conformes. Générer séparément la matrice de séance avec `python3 partages.py matrice recette.csv` et utiliser cette matrice sur les deux postes. Pour cette séance, remplacer `comptes-fictifs.csv` par `recette.csv` dans les commandes client. Le nouveau salarié doit accéder en écriture à Commun, Communication et son seul dossier personnel. Tester aussi le refus d’accès à son dossier depuis une autre session.

### Vérifier les accès depuis les postes

**Linux.** Depuis `LINUX-01` (tâche 21), utiliser le nom complet et un ticket Kerberos de l'utilisateur fictif. Copier les versions du dépôt de [recette.py](../configs/fic-01/recette.py) et [partages.py](../configs/fic-01/partages.py) à côté du CSV choisi. Installer `smbclient`, `krb5-user` et Python 3. Dans ce répertoire, choisir une seule fois un identifiant inédit pour toute la séance avec `python3 -c 'import secrets; print(secrets.token_hex(8))'`. Conserver cet identifiant entre les sessions.

```bash
read -r -p "Identifiant de séance : " seance
klist
python3 recette.py comptes-fictifs.csv "$seance" --preparer
# Une fois tous les témoins déposés, rejouer dans chaque session.
python3 recette.py comptes-fictifs.csv "$seance"
```

Chaque titulaire prépare son dossier privé. Le premier compte autorisé en écriture dans la matrice dépose le témoin de chaque dossier partagé. Le contrôle lit ce contenu puis tente de créer un fichier distinct sous un nom aléatoire. Après création, il modifie ce fichier, vérifie le contenu relu et retire uniquement son propre essai. Les lignes indiquent le compte, le dossier, le droit attendu, les résultats lecture et écriture (1 ou 0) et le verdict. Une erreur de transport ou un témoin manquant doit être corrigé avant validation. Retirer les témoins de séance après la recette sur les deux postes.

**Windows.** Depuis `PC-01` (tâche 20), fermer la session entre les comptes. Vérifier `whoami`, ouvrir `\\fic-01.ad.valdore-services.fr`, tester chaque chemin de la matrice, y compris les dossiers masqués par accès direct. Lire le témoin, créer et modifier un fichier d'essai distinct, puis contrôler le chiffrement avec `Get-SmbConnection | Select-Object ServerName,ShareName,Dialect,Encrypted`.

Vérifier en particulier l'écriture de Julie Fournier dans RH-Paie, la lecture seule d'Hélène Marchand, le refus de Léa Martin et la séparation des projets pour Nina Renaud. Joindre au [cahier de recette](../M10-cahier-de-recette.md) les résultats datés des deux postes, la version de Samba, les preuves des succès et des refus et une trace d'audit expurgée.

**Retour arrière.** En cas de droits trop larges, arrêter `smbd` avant tout autre essai. Conserver les données et les preuves. Restaurer la configuration et les ACL sauvegardées, vérifier la jonction et rejouer les contrôles avant réouverture. Si le déploiement neuf est abandonné, coordonner la sortie du domaine et le retrait DNS avec l'administrateur AD. Ne pas restaurer l'état d'une VM jointe sans vérifier le canal sécurisé.
