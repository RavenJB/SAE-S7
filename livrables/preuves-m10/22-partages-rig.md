# FIC-01 – Contrôles sur le rig 1476 du 17 décembre 2026

[Tâche 22](https://github.com/RavenJB/SAE-S7/issues/45) · [Procédure](../procedures/partages.md) · [Matrice](../configs/fic-01/droits-attendus.csv) · [Essais en laboratoire](22-partages-laboratoire.md)

Les huit partages sont en service sur la VM 1014, sous Debian 13.8 avec Samba et Winbind `4.22.11-Debian-4.22.11+dfsg-0+deb13u3`. Les contrôles ci-dessous ont été exécutés **depuis FIC-01**. Les essais depuis le VLAN 10 restent ouverts.

## Identités et autorisations Linux

- `net ads testjoin` renvoie `Join is OK`. `wbinfo -t` valide le canal sécurisé par RPC et `wbinfo --ping-dc` confirme la connexion NETLOGON à `Serv2K-25-HP`. Le DNS résout `fic-01.ad.valdore-services.fr` en `10.20.20.21`.
- `timedatectl show -p NTPSynchronized` renvoie `NTPSynchronized=yes`. Au dernier contrôle, six paquets NTP reçus et 0 s d’écart entre le serveur et le contrôleur d’après `net ads info`.
- Les empreintes SHA-256 du disque de contrôle et du script correspondaient aux [empreintes de référence](../procedures/partages.md#contrôle-avant-publication). Le disque a été démonté puis éjecté. L’empreinte de `/etc/samba/smb.conf` correspond au [fichier versionné](../configs/fic-01/smb.conf).

Après vérification des ACL, [controle-local.py](../configs/fic-01/controle-local.py) a évalué la lecture, l’écriture et la traversée de 29 chemins avec les UID et groupes de 25 comptes fictifs résolus par Winbind. La console a affiché les deux lignes suivantes, avec un code de retour nul.

```text
31 dossiers vérifiés, ACL d'accès et d'héritage conformes.
725 combinaisons POSIX, 0 comptes en erreur
```

Les 31 dossiers incluent les deux parents `Personnels` et `Projets`. La matrice sur les 29 cibles comporte 69 accès en lecture et écriture, 5 en lecture seule et 651 refus. Ce test n’ouvre aucune session utilisateur SMB.

| Compte fictif | GID RH-Paie relevé par `id -G` | Droit local vérifié sur RH-Paie |
| --- | --- | --- |
| `julie.fournier` | 101116 | Lecture, écriture et traversée |
| `helene.marchand` | 101117 | Lecture et traversée |
| `lea.martin` | Aucun des deux | Refus |

## Contrôles SMB sur la VM

`smbd`, `winbind` et `rsyslog` sont actifs et activés au démarrage. `nmbd` reste masqué. `ss -lntp sport = :445` indique deux écoutes de `smbd`, sur `10.20.20.21` et `127.0.0.1`. Aucune unité en échec au dernier contrôle.

Pour rejouer les contrôles avec le compte ordinateur, exécuter depuis FIC-01 dans un shell administrateur. Le compte machine n’est membre d’aucun groupe salarié autorisé. Chaque tentative directe doit être refusée à l’ouverture du partage.

```bash
serveur=fic-01.ad.valdore-services.fr
smbclient -P --use-kerberos=required --client-protection=encrypt -L "$serveur"
for nom in Commun Personnels Commercial Conseil Communication Direction RH-Paie Projets
do
    echo "$nom"
    testparm -s --section-name="$nom" --parameter-name=path
    smbclient -P --use-kerberos=required --client-protection=encrypt "//$serveur/$nom" -c quit
done
```

| Contrôle | Résultat observé |
| --- | --- |
| Chemins `testparm` | Les huit sections correspondent chacune à `/srv/samba/<nom du partage>` |
| Énumération avec le compte machine | Seul `IPC$` apparaît. Code retour 0 |
| Ouverture directe de chaque partage de données | 8 refus sur 8, `tree connect failed: NT_STATUS_ACCESS_DENIED` |
| Connexion Kerberos à `IPC$` avec chiffrement exigé | `smbstatus -b` affiche `SMB3_11`, chiffrement `AES-128-GCM` et signature `AES-128-CMAC` |
| Accès anonyme à Commun | `session setup failed: NT_STATUS_ACCESS_DENIED` |
| Client limité à SMB 2.1 | Échec de négociation, `NT_STATUS_NOT_SUPPORTED` |

Le client `smbclient -P` signale l’absence de `secrets.ldb`. L’ouverture de la session Kerberos est confirmée côté serveur par `smbstatus` avec l’identité machine. Les huit refus sont intervenus lors de l’accès aux partages. `testparm` affiche aussi un avertissement sur les algorithmes de compatibilité disponibles dans GnuTLS.

## Audit et essais restants

Les événements de connexion et de déconnexion à `IPC$` sont visibles dans le journal système et dans `/var/log/syslog`. Extrait du journal `smbd_audit` du 17 décembre, identité et adresse retirées.

```text
17:13:56  IPC_ | connect    | ok | IPC$
17:14:02  IPC_ | disconnect | ok | IPC$
```

Le refus à l’ouverture du partage a été observé côté client. Il reste à relever les traces de lecture, d’écriture et de refus sur des fichiers avec des comptes salariés.

Lors du relevé, le nœud `pve` ne présentait ni `PC-01` ni `LINUX-01`. Rejouer la matrice sur ces deux postes et joindre les preuves des [recettes 01 et 03](../M10-cahier-de-recette.md). Vérifier en particulier l’écriture dans Commun et dans le dossier personnel, l’isolement entre titulaires, les droits par projet et les trois cas RH-Paie.
