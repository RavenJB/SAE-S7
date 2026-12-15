# M3 – Compatibilité des serveurs Linux

Séance du 15 décembre 2026 · [Tâche 06](../docs/roles-et-taches.md#tâche-06--choisir-lextranet-léchange-clients-et-la-distribution-linux) · S5, Q6, T1

**Debian 13 offre l’horizon de maintenance le plus long sans achat**, sous réserve de la couverture des paquets en phase LTS. Les trois distributions disposent de Samba et des paquets officiels de Zabbix 8.0. Pour Modoboa, la compatibilité annoncée concerne un installateur encore en bêta. Cette étude documentaire suppose des VM amd64 et reste à vérifier sur la maquette.

## Maintenance et paquets

| Distribution | Échéances sans extension commerciale | Branche du paquet `samba` |
| --- | --- | --- |
| [Debian 13 Trixie](https://www.debian.org/releases/trixie/) | Support complet jusqu’au 9 août 2028, puis LTS jusqu’au 30 juin 2030 | [4.22](https://packages.debian.org/trixie/samba) |
| [Ubuntu Server 24.04 LTS Noble](https://ubuntu.com/about/release-cycle) | Maintenance de sécurité standard de `Main` jusqu’en mai 2029, hors Ubuntu Pro | [4.19 dans Main](https://packages.ubuntu.com/noble/samba) |
| [Debian 12 Bookworm](https://www.debian.org/releases/bookworm/) | Déjà en phase LTS, échéance au 30 juin 2028 | [4.17](https://packages.debian.org/bookworm/samba) |

La maintenance standard de `Main` chez Ubuntu dépasse de neuf mois environ la période de support complet de Debian 13. Pour compter sur la période supplémentaire de [Debian LTS](https://wiki.debian.org/LTS/Using), vérifier les architectures couvertes et repérer les paquets exclus avec `check-support-status`. Contrôler séparément les logiciels issus de dépôts tiers et de l’installateur de messagerie.

## Compatibilité par service

- **Messagerie (V3).** Le [projet Modoboa Installer](https://github.com/modoboa/modoboa-installer#modoboa-installer) déclare des essais à partir de Debian 12 et d’Ubuntu 24.04. L’installation demande un `/tmp` autorisant l’exécution. Vérifier ce point sur l’image durcie, la disponibilité des dépendances en réseau isolé et les [prérequis de Modoboa](https://modoboa.readthedocs.io/en/latest/installation/requirements.html). L’intégration Active Directory reste à tester selon l’[ADR-0005](../docs/adr/ADR-0005-messagerie.md).
- **Supervision (V9).** Les dépôts stables Zabbix pour [Debian 12 et 13](https://repo.zabbix.com/zabbix/8.0/stable/debian/pool/main/z/zabbix/) et [Ubuntu 24.04](https://repo.zabbix.com/zabbix/8.0/stable/ubuntu/pool/main/z/zabbix/) publient notamment `zabbix-server-pgsql` pour amd64 et `zabbix-frontend-php`. Ces exemples laissent le choix de la base ouvert. Pour la version 8.0 LTS proposée dans l’[ADR-0004](../docs/adr/ADR-0004-supervision.md), [Zabbix](https://www.zabbix.com/life_cycle_and_release_policy) annonce un support complet jusqu’au 30 novembre 2029, puis limité jusqu’au 30 novembre 2031. Les trois distributions arrivent à échéance plus tôt. Prévoir la migration avant la fin de maintenance du système et contrôler les [versions de PHP et de la base](https://www.zabbix.com/documentation/8.0/en/manual/installation/requirements).
- **Partages (V2, S6).** Les fiches Debian ci-dessus précisent le rôle de `winbind` pour rejoindre l’annuaire. Le [guide Ubuntu Server](https://ubuntu.com/server/docs/how-to/samba/member-server-in-an-ad-domain/) détaille la jonction et les contrôles d’identité. Pour la CVE-2026-15779 de `pam_winbind`, [Debian](https://security-tracker.debian.org/tracker/CVE-2026-15779) indique une correction sur Trixie et un report sur Bookworm. L’option concernée est désactivée par défaut sous Debian. [Ubuntu](https://ubuntu.com/security/CVE-2026-15779) indique une correction sur Noble. Cet exemple justifie de vérifier les correctifs de chaque distribution selon la configuration retenue.

## Essais à consigner

Dans le [réseau isolé prévu par le brief](../docs/SAE_Cyber_Valdore_Services.md#13-règles), relever les versions et dépôts utilisés pour chaque rôle. Tester une mise à jour après sauvegarde, puis vérifier les droits RH depuis Windows et Linux, le courrier vers un correspondant simulé et le déclenchement d’une alerte Zabbix. Mesurer la mémoire et le stockage par VM avant de confirmer le dimensionnement dans [M3](M3-choix-solutions.md).
