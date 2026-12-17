# M3 – Comparer et sélectionner les solutions

État : proposition initiale à valider avec l’équipe et l’équipe enseignante.
Première étude du 26 novembre 2026, complétée le 15 décembre 2026 pour les choix 6 à 8 ([tâche 06](https://github.com/RavenJB/SAE-S7/issues/18)) et le 17 décembre 2026 pour les choix 9 à 11 ([tâche 07](https://github.com/RavenJB/SAE-S7/issues/19)).
Périmètre : choix de solutions pour la maquette Valdoré Services, en tenant compte du brief SAE et de ses exigences R, S, V, Q et T.

## Contexte et hypothèses

Valdoré Services compte 82 salariés, dont environ 35 télétravailleurs simultanés, et prévoit une croissance de 25 %. La maquette doit rester isolée, intégrer les équipements Cisco Catalyst 3750 et routeur fournis, publier seulement les services requis et ne nécessiter aucun achat. Les solutions retenues doivent être libres ou utiliser une licence déjà détenue. Le pare-feu doit fournir OpenVPN. Les choix 1 à 5 reflètent les hypothèses initiales. Le [plan M10](M10-plan-reseau.md) précise depuis les machines et les adresses. Le [relevé du 15 décembre](../docs/adr/ADR-0008-linux.md#conséquences) donne les ressources observées sur le rig 1476.

Les notes ci-dessous constituent une proposition de travail fondée sur la documentation éditeur consultée à la date indiquée. Elles ne remplacent pas une validation sur le matériel prêté. Les besoins de mémoire annoncés par les éditeurs ne sont pas directement comparables lorsque l’un indique un minimum et l’autre un minimum pour un jeu de fonctions complet.

## Méthode

Échelle : 1 = faible adéquation, 2 = limitée, 3 = acceptable, 4 = bonne, 5 = très bonne. Pour chaque critère, la note est multipliée par son poids. Le total est la somme pondérée divisée par 100, sur 5. Les critères et leurs poids sont fixés avant les notes.

Les critères couvrent l’adéquation aux besoins, les contraintes de licence et de budget, la sécurité et le support, l’intégration aux systèmes et au Cisco, les ressources, l’exploitation par un administrateur unique et la documentation. Les matrices propres à chaque choix ajustent le poids de ces critères.

## Choix 1 – Pare-feu : OPNsense ou pfSense CE

Exigences principalement concernées : R4, R5, R6, Q1, Q2, Q3, Q4, Q7, T1.

Critères et poids : couverture du besoin pare-feu/OpenVPN/NAT/filtrage 30 ; coût et respect des contraintes 15 ; sécurité et maintenance 15 ; VLAN et compatibilité Cisco 10 ; ressources nécessaires 10 ; facilité d’exploitation 10 ; documentation 10.

| Critère | Poids | OPNsense | pfSense CE |
|---|---:|---:|---:|
| Couverture pare-feu, OpenVPN, NAT, filtrage | 30 | 5 | 5 |
| Coût et contraintes | 15 | 5 | 5 |
| Sécurité et maintenance | 15 | 5 | 4 |
| VLAN et compatibilité Cisco | 10 | 5 | 5 |
| Ressources | 10 | 3 | 4 |
| Exploitation par un administrateur | 10 | 4 | 4 |
| Documentation | 10 | 4 | 5 |
| Total pondéré / 5 | 100 | 4,60 | 4,65 |

Décision proposée : évaluer pfSense CE en premier, sous réserve de confirmer l’image disponible. Les deux options couvrent OpenVPN, NAT, filtrage stateful, VLAN et journaux. pfSense CE a 0,05 point d’avance grâce aux notes de documentation et de ressources. Le gain de ressources reste à mesurer à périmètre égal sur la VM de pare-feu. OPNsense reste l’alternative à évaluer si pfSense CE échoue à l’essai.

Arbitrage du 17 décembre 2026 : OPNsense 26.7 est retenu. L’installateur Netgate télécharge pfSense CE en ligne, alors que la maquette du rig est isolée. L’image complète d’OPNsense s’installe sans réseau. [ADR-0001](../docs/adr/ADR-0001-pare-feu.md)

Solutions écartées : aucune des deux solutions autorisées par le brief n’est écartée à ce stade. Les offres payantes et les VPN tiers sont hors périmètre.

À vérifier : mémoire réellement allouable ; version CE exacte ; support des interfaces virtuelles et du trunk VLAN ; fonctionnement d’OpenVPN avec le plan d’adressage et les règles de moindre privilège ; collecte et export des journaux.

## Choix 2 – Virtualisation : Proxmox VE, VirtualBox, VMware Workstation Pro

Exigences principalement concernées : R1–R4, S5, T1, T2. Le brief autorise explicitement ces trois plateformes et demande des réseaux virtuels isolés.

Critères et poids : adéquation à une maquette multi-VM 20 ; isolation et flexibilité VLAN 25 ; coût/licence 10 ; ressources/hôte 15 ; simplicité pour un administrateur 10 ; documentation et maintenance 10 ; adéquation au matériel scolaire qui reste à confirmer 10.

| Critère | Poids | Proxmox VE | VirtualBox | VMware Workstation Pro |
|---|---:|---:|---:|---:|
| Maquette multi-VM | 20 | 5 | 4 | 4 |
| Réseaux isolés, ponts, VLAN | 25 | 5 | 3 | 4 |
| Coût/licence dans le cadre SAE | 10 | 5 | 5 | 5 |
| Ressources et utilisation de l’hôte | 15 | 4 | 5 | 4 |
| Simplicité pour l’administrateur | 10 | 3 | 5 | 4 |
| Documentation et maintenance | 10 | 5 | 4 | 4 |
| Compatibilité avec un serveur dédié d’école | 10 | 5 | 2 | 2 |
| Total pondéré / 5 | 100 | 4,65 | 3,90 | 3,90 |

Le 11 décembre 2026, l’équipe a retenu Proxmox VE sur le rig `1476`. Ses ponts Linux, ses VLAN 802.1Q et ses sauvegardes permettent de gérer plusieurs zones sur un hôte dédié. Le contrôleur de domaine reste sur le serveur physique `serveur-34`. [Décision de virtualisation](../docs/adr/ADR-0002-virtualisation.md)

Pour les essais sur poste, VirtualBox et VMware Workstation Pro restent à égalité. VirtualBox obtient de meilleures notes de simplicité et de ressources, VMware de meilleures notes d’isolation et de prise en charge des VLAN.

La [configuration du rig](https://github.com/RavenJB/SAE-S7/pull/36) indique 16 Go de RAM et 66 Go de stockage LVM-Thin pour les disques virtuels. Limiter les démarrages aux services du scénario et suivre l’espace réellement consommé. La liaison avec le Catalyst et l’accès à l’annuaire restent à vérifier dans [#29](https://github.com/RavenJB/SAE-S7/issues/29).

## Choix 3 – NAS et sauvegarde : TrueNAS CE, OpenMediaVault avec Restic, Debian avec Restic

Exigences principalement concernées : V2, V8, Q1, Q7, Q8, T1, T2. La restauration doit être démontrée. La protection contre l’effacement ne peut pas reposer uniquement sur un instantané accessible au même compte administrateur.

Critères et poids : adéquation NAS et sauvegarde/restauration 20 ; protection contre effacement/chiffrement 20 ; chiffrement et contrôle d’accès 15 ; ressources 15 ; simplicité d’exploitation 10 ; intégration Windows/Linux 10 ; documentation et maintenance 10.

| Critère | Poids | TrueNAS CE | OpenMediaVault + Restic/rest-server | Debian + Restic/rest-server |
|---|---:|---:|---:|---:|
| NAS et sauvegarde/restauration | 20 | 5 | 4 | 3 |
| Résistance à l’effacement ou au chiffrement par un tiers | 20 | 4 | 5 | 5 |
| Chiffrement des données et contrôle d’accès | 15 | 5 | 5 | 5 |
| Ressources | 15 | 2 | 4 | 5 |
| Simplicité d’exploitation | 10 | 4 | 4 | 2 |
| Windows/Linux | 10 | 5 | 5 | 4 |
| Documentation/maintenance | 10 | 5 | 4 | 4 |
| Total pondéré / 5 | 100 | 4,25 | 4,45 | 4,10 |

Décision proposée : OpenMediaVault pour le service NAS, avec Restic sur Windows/Linux et rest-server en mode append-only pour le dépôt de sauvegarde. Le service Rest Server sera isolé dans un conteneur ou une VM Linux dédiée et écrira dans un espace NAS limité ; on évite ainsi d’ajouter ses dépendances directement au système administré par OpenMediaVault. Restic chiffre les dépôts, déduplique les données et peut utiliser les instantanés VSS de Windows. Rest-server en mode append-only interdit à un client de supprimer ou modifier les sauvegardes existantes. La maintenance avec droits de suppression doit utiliser un compte distinct, réservé à l’administrateur.

Solutions écartées : TrueNAS CE reste une bonne option si l’école fournit au moins 8 Go de RAM et un stockage convenable ; la configuration ZFS et les instantanés sont utiles, mais son minimum matériel documenté est plus lourd pour la maquette. Debian + Restic est économe en ressources, mais demande davantage d’administration manuelle qu’OpenMediaVault. Aucune des options ne remplace une copie isolée ou hors ligne si le matériel est disponible.

Limites et précautions : append-only n’est pas une sauvegarde hors ligne ni une immutabilité absolue. Un client compromis pourrait remplir le stockage de données inutiles ; il faut fixer un quota, surveiller la capacité, séparer la clé d’administration de maintenance, conserver une copie de récupération de la clé Restic et programmer `check`/tests de restauration. Pour Active Directory, Restic ne remplace pas une sauvegarde cohérente de l’état du système : la proposition utilise Windows Server Backup pour l’état du système du contrôleur de domaine et prévoit de protéger sa destination par les droits du NAS, puis d’exercer une restauration conforme à la procédure Microsoft. Les bases applicatives et la messagerie devront aussi être exportées avec leurs outils cohérents avant le transfert des fichiers ; une simple copie à chaud ne suffit pas à démontrer leur restaurabilité.

## Choix 4 – Supervision : Zabbix, Prometheus avec Grafana, Nagios Core

Exigences principalement concernées : V9, Q7, Q9, T1. Les besoins incluent la disponibilité, les métriques système, SNMP pour les équipements, les seuils et les alertes.

Critères et poids : couverture équipement/service/alertes 25 ; SNMP et systèmes Windows/Linux 20 ; ressources et architecture 10 ; simplicité pour un administrateur 15 ; sécurité, support et maintenance 10 ; coût/licence 10 ; documentation 10.

| Critère | Poids | Zabbix 8.0 LTS | Prometheus + Grafana | Nagios Core 4.x |
|---|---:|---:|---:|---:|
| Couverture et alertes | 25 | 5 | 4 | 4 |
| SNMP, Windows, Linux | 20 | 5 | 3 | 4 |
| Ressources/architecture | 10 | 3 | 5 | 4 |
| Exploitation par un administrateur | 15 | 5 | 3 | 2 |
| Sécurité, support, maintenance | 10 | 5 | 4 | 3 |
| Coût/licence | 10 | 5 | 5 | 5 |
| Documentation | 10 | 5 | 5 | 4 |
| Total pondéré / 5 | 100 | 4,80 | 3,95 | 3,70 |

Décision proposée : Zabbix 8.0 LTS. Il regroupe agents Windows/Linux, collecte SNMP du Catalyst et du routeur, seuils, déclencheurs, tableaux et notifications dans une même solution. La politique publiée indique un support complet jusqu’au 30 novembre 2029 et un support limité jusqu’au 30 novembre 2031 pour Zabbix 8.0 LTS, sorti le 5 novembre 2026. Ce cycle est adapté à la durée du projet ; la version retenue au déploiement devra être revérifiée.

Solutions écartées : Prometheus avec Grafana est puissant et peu dépendant, mais l’assemblage des exporters, des règles, d’Alertmanager et de Grafana demande plus d’intégration pour un seul administrateur et pour un parc mixte. Nagios Core est léger et extensible, mais les seuils, plugins, vues et configuration nécessitent davantage d’assemblage. Les deux restent possibles si les ressources ou la familiarité de l’équipe changent l’évaluation.

## Choix 5 – Messagerie : Modoboa, Mailu, mailcow

Exigences principales · V3, Q4, Q5, Q6, Q7, V8 et V10 (souhaitable). L’essai utilise le client mail, le webmail et un correspondant sur l’Internet simulé.

La pondération existante est conservée. La note de ressources tient compte de la RAM de `MAIL-01` et compare les profils avec antivirus quand les prérequis sont documentés. Les notes représentent une évaluation documentaire du 17 décembre 2026.

| Critère | Poids | Modoboa | Mailu 2024.06 | mailcow |
| --- | ---: | ---: | ---: | ---: |
| SMTP, IMAP, webmail, TLS | 20 | 5 | 5 | 5 |
| AD/LDAP | 15 | 4 | 3 | 5 |
| Ressources | 25 | 3 | 4 | 2 |
| Exploitation | 15 | 4 | 4 | 4 |
| Maintenance/version | 10 | 4 | 4 | 5 |
| Coût/licence | 5 | 5 | 5 | 5 |
| Documentation/sauvegarde | 10 | 4 | 4 | 5 |
| Total pondéré / 5 | 100 | 4,00 | 4,10 | 4,10 |

- **Modoboa** passe de 4 à 3 en ressources. Les prérequis actuels sont de 4 CPU, 4 Go de RAM et 10 Go de disque, contre 2 CPU et 2 Go dans l’ancienne documentation R23. C’est une charge proche de l’allocation de `MAIL-01`. La synchronisation optionnelle est documentée avec OpenLDAP et reste à tester avec l’AD. [Prérequis](https://modoboa.readthedocs.io/en/latest/installation/requirements.html) · [Intégration LDAP](https://modoboa.readthedocs.io/en/latest/configuration.html#ldap)
- **Mailu** passe de 2 à 4 en maintenance. La branche 2024.06 est la stable recommandée et la version 2024.06.79 corrige des vulnérabilités du webmail. Aucune échéance de support n’a été relevée. Le profil avec ClamAV demande 3 Go de RAM et 1 Go de swap, d’où une note de 4 en ressources. Le minimum de 1 Go de RAM avec 1 Go de swap concerne le profil sans antivirus. Une intégration AD de bout en bout reste à démontrer. [Prérequis Mailu](https://mailu.io/2024.06/compose/requirements.html) · [Version stable](https://mailu.io/2024.06/setup.html#pick-a-mailu-version) · [Correctif 2024.06.79](https://github.com/Mailu/Mailu/releases/tag/2024.06.79)
- **mailcow** conserve son avantage d’intégration AD. Sa configuration par défaut demande 6 Gio de RAM, 1 Gio de swap et 20 Gio de disque hors messages. Les 4 Gio prévus pour `MAIL-01` imposeraient un nouveau dimensionnement. [Prérequis mailcow](https://docs.mailcow.email/getstarted/prerequisite-system/)

**Proposition pour l’arbitrage.** Tester Mailu avec ClamAV en priorité pour V3 dans le budget de `MAIL-01`. Mailu et mailcow sont à égalité et la mémoire les départage sur le rig. Si l’équipe privilégie V10, tester Modoboa avec LDAPS et mesurer sa charge. Tester dans les deux cas SMTP interne et vers le correspondant simulé, IMAP, le webmail, le chiffrement et la restauration d’une boîte avant de conclure. [ADR-0005](../docs/adr/ADR-0005-messagerie.md)

## Choix 6 – Extranet clients

Un client doit consulter ses dossiers après authentification (V4). Chaque dossier comprend une référence, un objet, un état et une date de mise à jour en base interne (V6). L’isolement entre clients est impératif. Le parcours et les droits pèsent ensemble 45 points, puis la charge de réalisation et d’exploitation en vaut 20 pour un seul administrateur. Les notes de ressources des choix 6 à 8 sont des estimations à vérifier sur la maquette.

| Critère | Poids | Redmine 7.0 | Django 5.2 LTS sur mesure |
| --- | ---: | ---: | ---: |
| Dossiers en base et parcours client | 25 | 4 | 5 |
| Isolation, droits et chiffrement | 20 | 4 | 3 |
| Réalisation et exploitation par une personne | 20 | 5 | 2 |
| Maintenance et correctifs | 10 | 4 | 4 |
| Ressources de WEB-01 | 10 | 3 | 4 |
| Intégration au réseau et à la base interne | 5 | 5 | 5 |
| Licence et coût | 5 | 5 | 5 |
| Documentation | 5 | 4 | 5 |
| Total pondéré / 5 | 100 | 4,20 | 3,80 |

**Proposition pour les enseignants — [Redmine 7.0](../docs/adr/ADR-0006-extranet.md).** Un [projet privé](https://www.redmine.org/projects/redmine/wiki/RedmineProjectSettings) par client contient une fiche par dossier. Le [rôle client](https://www.redmine.org/projects/redmine/wiki/RedmineRoles) autorise la consultation seule. Les droits et l’historique existent déjà. En contrepartie, le vocabulaire de suivi de projets devra être adapté. Désactiver les modules superflus et appliquer les [correctifs de sécurité](https://www.redmine.org/projects/redmine/wiki/Security_Advisories), notamment ceux relatifs aux données de projets privés.

Un portail Django offrirait des écrans sur mesure, mais l’équipe devrait développer et maintenir la sélection des dossiers par client ainsi que ses tests. Le [système d’authentification Django](https://docs.djangoproject.com/en/5.2/topics/auth/customizing/#handling-object-permissions) laisse les permissions par objet à implémenter. Les deux candidats sont libres, [Redmine sous GPL](https://www.redmine.org/) et [Django sous BSD](https://www.djangoproject.com/foundation/faq/). La [branche stable de Redmine](https://www.redmine.org/projects/redmine/wiki/Download) et [Django 5.2 LTS](https://www.djangoproject.com/download/) exigent un suivi des correctifs.

## Choix 7 – Échange de documents

Le [scénario de recette](M10-cahier-de-recette.md) prévoit un dépôt depuis le dossier du client. L’usage dans un navigateur est une préférence de la maquette. V5 laisse le protocole libre. Les 60 premiers points couvrent le parcours, la confidentialité et la remise vérifiable du fichier. Les deux solutions doivent permettre au client de récupérer un document volumineux et au salarié affecté de le traiter.

| Critère | Poids | Nextcloud sur HTTPS | SFTP avec OpenSSH |
| --- | ---: | ---: | ---: |
| Transfert de gros fichiers et usage depuis le navigateur | 25 | 5 | 2 |
| Cloisonnement et chiffrement | 20 | 4 | 5 |
| Quotas, traçabilité et remise au salarié | 15 | 5 | 3 |
| Exploitation et mises à jour | 10 | 3 | 4 |
| Ressources de WEB-01 | 10 | 2 | 5 |
| Intégration au plan de publication | 10 | 5 | 3 |
| Licence et coût | 5 | 5 | 5 |
| Documentation | 5 | 5 | 4 |
| Total pondéré / 5 | 100 | 4,30 | 3,60 |

**Proposition — [Nextcloud sur HTTPS](../docs/adr/ADR-0007-echange-clients.md).** Un lien authentifié depuis la fiche Redmine conduit à l’espace du client. Le navigateur suffit et les deux services utilisent le port HTTPS déjà prévu en DMZ. Les [droits de partage](https://docs.nextcloud.com/server/stable/admin_manual/configuration_files/file_sharing_configuration.html), les [quotas](https://docs.nextcloud.com/server/stable/user_manual/en/files/quota.html) et le [journal d’audit](https://docs.nextcloud.com/server/stable/admin_manual/configuration_server/logging_configuration.html) facilitent le suivi. En contrepartie, cette [solution libre AGPLv3](https://nextcloud.com/faq/) ajoute une seconde application, une seconde connexion et un [cycle de maintenance d’un an par branche](https://github.com/nextcloud/server/wiki/Maintenance-and-Release-Schedule).

SFTP avec [OpenSSH](https://www.openssh.org/policy.html) est plus léger. Il permet le [confinement par compte](https://man.openbsd.org/sshd_config#ChrootDirectory) et la [journalisation des transactions](https://man.openbsd.org/sftp-server). Il impose un client compatible, des quotas système et une publication supplémentaire à distinguer du SSH d’administration. Conserver cette option si le test conjoint sur `WEB-01` dépasse la capacité disponible.

## Choix 8 – Distribution Linux des serveurs

La compatibilité des services et le maintien en sécurité représentent chacun 25 points. On distingue la durée de prise en charge standard et la dernière échéance gratuite disponible pour les paquets couverts. Le réemploi des procédures compte pour 15 points puisque l’[inventaire Proxmox](M10-vms/machines.conf) cible déjà Debian. Les VM restent raccordées aux mêmes VLAN, indépendamment de la distribution.

| Critère | Poids | Debian 13 | Ubuntu Server 24.04 LTS | Debian 12 |
| --- | ---: | ---: | ---: | ---: |
| Durée de maintenance standard restante | 15 | 4 | 5 | 1 |
| Horizon avec prolongation gratuite | 10 | 5 | 4 | 3 |
| Modoboa, Zabbix et Samba | 25 | 4 | 4 | 4 |
| Intégration AD et réseau | 10 | 4 | 4 | 4 |
| Réemploi des images et procédures | 15 | 5 | 3 | 4 |
| Ressources en installation minimale | 10 | 4 | 4 | 4 |
| Qualité de la documentation | 10 | 4 | 5 | 4 |
| Licence et coût | 5 | 5 | 5 | 5 |
| Total pondéré / 5 | 100 | 4,30 | 4,15 | 3,50 |

**Proposition — [Debian 13 minimal](../docs/adr/ADR-0008-linux.md).** Les trois candidats fournissent Samba, sont couverts par les dépôts de Zabbix 8.0 et entrent dans le périmètre annoncé par l’installateur bêta de Modoboa. Le [relevé de compatibilité et ses sources](M3-compatibilite-linux.md) distinguent paquets disponibles, correctifs et essais restant à faire. La présence d’un paquet ne démontre ni la jonction AD ni le fonctionnement du service.

Debian 13 conserve la famille d’images prévue et peut bénéficier de la LTS jusqu’en juin 2030. Ubuntu 24.04 dispose d’une maintenance standard de Main plus longue, jusqu’en mai 2029, et d’un guide de jonction AD détaillé. Son retard de 0,15 point dépend du réemploi des procédures. Si Ubuntu obtient 4 au lieu de 3 sur ce critère, les deux solutions sont à égalité. Debian 12 est déjà en LTS et imposerait de préparer une migration plus tôt.

## Validation de la tâche 06

**Question à soumettre aux enseignants avant le déploiement (V4)** — Acceptez-vous qu’un dossier soit une fiche Redmine enregistrée en base interne, visible dans un projet privé du client, avec un lien vers un espace Nextcloud authentifié pour les fichiers volumineux ?

Pour la revue, présenter les dossiers fictifs A et B et le parcours attendu depuis `EXT-01`. Le client A consulte sa fiche, dépose un fichier de 128 Mio et le récupère. Le client B ne peut ouvrir ni la fiche ni le fichier de A. La taille est une cible de recette. Les essais relèvent des tâches 25 à 27.

- [ ] Consigner la réponse datée des enseignants et les éventuelles réserves dans le [registre M9](M9-suivi-client.md).
- [ ] Faire arbitrer les ADR 0006 à 0008 par l’équipe et reporter la décision dans l’[index](../docs/adr/README.md) et le [ticket #18](https://github.com/RavenJB/SAE-S7/issues/18).

## Choix 9 – Proxy de navigation

Pour la [tâche 07](https://github.com/RavenJB/SAE-S7/issues/19), le contrôle des sorties et la maintenance comptent chacun pour un quart de la note. Une solution dépréciée échoue à Q6 quel que soit son score. Les ressources et la charge d’exploitation des choix 9 à 11 restent des estimations.

| Critère | Poids | Squid sur Debian 13 | Squid sur pfSense CE |
| --- | ---: | ---: | ---: |
| Filtrage et consultation des traces (V7, R6) | 25 | 5 | 4 |
| Correctifs et maintien en sécurité | 25 | 4 | 1 |
| Isolation du pare-feu et du VPN | 15 | 5 | 2 |
| Intégration aux VLAN et aux postes | 10 | 4 | 4 |
| Ressources du rig | 10 | 3 | 5 |
| Exploitation par une personne | 5 | 3 | 3 |
| Licence et coût | 5 | 5 | 5 |
| Documentation | 5 | 4 | 3 |
| Total pondéré / 5 | 100 | 4,30 | 3,00 |

**[Squid sur une VM Debian](../docs/adr/ADR-0010-proxy.md)** ajoute une machine, mais sépare les journaux et la charge de navigation du pare-feu. [Netgate recommande de désinstaller le paquet pfSense](https://docs.netgate.com/pfsense/en/latest/packages/list.html). Vérifier aussi les [correctifs Debian](https://security-tracker.debian.org/tracker/source-package/squid). Pour la recette, afficher une visite autorisée, un refus par le proxy et un refus de sortie directe par le pare-feu. En HTTPS, seul le tunnel vers la destination est observable sans déchiffrement.

## Choix 10 – Authentification OpenVPN

Le choix porte sur la manière de reconnaître le salarié. OpenVPN sur le pare-feu est imposé. Les 50 premiers points mesurent la résistance à la perte d’un justificatif et le retrait des droits par l’annuaire. Les trois modes utilisent la même plateforme et le même filtrage réseau.

| Critère | Poids | Certificat et AD | Certificat seul | AD seul |
| --- | ---: | ---: | ---: | ---: |
| Résistance au vol d’un seul justificatif | 25 | 5 | 2 | 2 |
| Contrôle du groupe et de la désactivation AD | 25 | 5 | 1 | 5 |
| Intégration AD sur LDAPS | 15 | 5 | 1 | 5 |
| Exploitation et renouvellement | 10 | 3 | 3 | 5 |
| Maintenance et correctifs | 10 | 4 | 4 | 4 |
| Ressources supplémentaires sur le rig | 5 | 5 | 5 | 5 |
| Licence et coût | 5 | 5 | 5 | 5 |
| Documentation | 5 | 5 | 5 | 5 |
| Total pondéré / 5 | 100 | 4,70 | 2,35 | 4,15 |

**[Certificat individuel et compte AD sur LDAPS](../docs/adr/ADR-0011-authentification-vpn.md)**. Seul un membre de `GG-VPN` avec la clé correspondant à son propre certificat doit entrer. Le certificat seul laisse l’accès indépendant de l’AD. Le compte seul dispense du justificatif individuel de possession. Le [mode combiné](https://docs.netgate.com/pfsense/en/latest/recipes/openvpn-ra.html) impose davantage de suivi, mais permet de révoquer une clé perdue tout en conservant le compte du salarié. Q10 reste à démontrer.

## Choix 11 – Autorité de certification

La protection de la clé de signature pèse 25 points. Une compromission toucherait tous les services qui font confiance à l’autorité. Les ressources comptent pour 15 points compte tenu des 15,49 Gio du rig. L’évaluation suppose une autorité AD CS d’entreprise distincte du contrôleur et une licence Windows Server déjà disponible, à confirmer.

| Critère | Poids | OpenSSL hors ligne | pfSense | AD CS |
| --- | ---: | ---: | ---: | ---: |
| Isolation de la clé de signature | 25 | 5 | 2 | 4 |
| Compatibilité Windows, Linux et VPN | 20 | 4 | 4 | 5 |
| Émission, renouvellement et révocation | 15 | 3 | 5 | 5 |
| Ressources permanentes | 15 | 5 | 5 | 2 |
| Exploitation par une personne | 10 | 3 | 4 | 3 |
| Maintenance et support | 5 | 4 | 4 | 4 |
| Licence et coût | 5 | 5 | 5 | 5 |
| Documentation | 5 | 5 | 5 | 5 |
| Total pondéré / 5 | 100 | 4,25 | 3,90 | 4,05 |

**[Autorité OpenSSL hors ligne](../docs/adr/ADR-0012-autorite-certification.md)** pour l’échantillon de la maquette. La signature manuelle limite les ressources permanentes et évite de placer la clé sur le pare-feu exposé. Si la note de ressources d’AD CS passe de 2 à 4 grâce à un serveur dédié déjà disponible, AD CS atteint 4,35/5 et passe devant OpenSSL. Réexaminer ce point avec le rôle 2. [Sources techniques des choix 9 à 11](M2-dossier-documentaire.md#proxy-vpn-et-certificats).

## Validation de la tâche 07

- [ ] **Réseau et virtualisation** · Confirmer `10.20.20.41` et les ressources de `PRX-01`. L’adresse `.40` revient à la supervision dans le [plan M10](M10-plan-reseau.md).
- [ ] **Réseau et annuaire** · Vérifier le groupe `GG-VPN`, le nom DNS du contrôleur, le compte de lecture et la personne chargée de renouveler la liste de révocation. Préparer l’autorité et LDAPS en tâche 30 avant le test VPN de la tâche 29.
- [ ] **Équipe** · Consigner la date et le lien de l’arbitrage dans chaque ADR, mettre à jour l’[index](../docs/adr/README.md) et reporter le résultat sur [#19](https://github.com/RavenJB/SAE-S7/issues/19). Les essais des tâches 28 à 30 relèvent de M10.

## Proposition d’architecture réseau liée à ces choix

Le plan proposé utilise des plages RFC1918 et réserve une plage /24 aux postes, capable d’accueillir au moins 120 équipements. Les zones proposées sont : utilisateurs `10.20.10.0/24`, serveurs internes `10.20.20.0/24`, DMZ `10.20.30.0/27`, administration `10.20.40.0/27`, sauvegarde/NAS `10.20.50.0/27`, réseau de gestion des équipements `10.20.60.0/27`. Ces adresses sont des propositions et devront être vérifiées contre les contraintes de l’environnement de séance.

Le Catalyst 3750 transporte les VLAN en niveau 2. Le pare-feu assure le routage entre zones et applique la politique inter-VLAN, afin que les flux passent par un point de filtrage unique. Les postes d’administration utilisent le VLAN 40. Le VLAN 60 porte la gestion du Catalyst et de Proxmox. Les serveurs exposés sont isolés dans la DMZ. Si la maquette impose le routage L3 sur le Catalyst, ses ACL doivent être documentées et les flux vers la DMZ et les zones sensibles doivent rester filtrés par le pare-feu ; ne pas activer le routage inter-VLAN sans justification et scénario de validation.

Ce schéma est une proposition d’étude, pas un plan de configuration : les interfaces, passerelles, ports de trunk, plages publiques et règles détaillées restent à confirmer en fonction du routeur et de l’équipement prêtés.

## Résumé des choix proposés

- [Pare-feu](../docs/adr/ADR-0001-pare-feu.md) — OPNsense 26.7 pour l’installation hors ligne.
- [Virtualisation](../docs/adr/ADR-0002-virtualisation.md) — Proxmox VE sur le rig `1476`, VirtualBox et VMware Workstation Pro pour les essais locaux.
- [NAS et sauvegarde](../docs/adr/ADR-0003-nas-sauvegarde.md) — OpenMediaVault avec Restic et rest-server en mode append-only.
- [Supervision](../docs/adr/ADR-0004-supervision.md) — Zabbix 8.0 LTS.
- [Messagerie](../docs/adr/ADR-0005-messagerie.md) — Proposer un essai Mailu avec ClamAV pour V3 et confirmer la priorité de V10 en équipe.
- [Extranet](../docs/adr/ADR-0006-extranet.md) — Redmine 7.0 avec un projet privé par client, sous réserve de validation enseignante.
- [Échange de documents](../docs/adr/ADR-0007-echange-clients.md) — Nextcloud sur HTTPS, avec SFTP en repli.
- [Serveurs Linux](../docs/adr/ADR-0008-linux.md) — Debian 13 minimal sur les VM de services.
- [Proxy](../docs/adr/ADR-0010-proxy.md) — Squid sur une VM Debian avec contrôle des sorties par OPNsense.
- [OpenVPN](../docs/adr/ADR-0011-authentification-vpn.md) — Certificat personnel et compte AD membre de `GG-VPN`, vérifié via LDAPS.
- [Autorité interne](../docs/adr/ADR-0012-autorite-certification.md) — OpenSSL hors ligne pour la maquette.

## Présentation au client

Le [support de la revue M3](M3-revue-choix.md) indique le déroulé de dix minutes, les décisions à consigner et les questions aux enseignants.

Demander en priorité la validation de l’extranet. Le [point de reprise M10](M10-etat-maquette.md) confirme l’installation de Proxmox sur le rig 1476. Avec 15,49 Gio de RAM sur le nœud, le [scénario de recette externe](../docs/adr/ADR-0008-linux.md#conséquences) doit tenir compte des 4 Gio de FW-01. Le stockage et la charge réelle de WEB-01 restent à contrôler.

## Sources de cette première analyse

Les métadonnées et apports commentés sont consignés dans [le dossier M2](M2-dossier-documentaire.md). Principales sources consultées : documentations officielles OPNsense et Netgate ; guides Proxmox, Oracle VirtualBox et Broadcom VMware ; documentations TrueNAS, OpenMediaVault, Restic et rest-server ; politiques de version Zabbix, documentation Prometheus et Nagios ; documentation Modoboa, Mailu et mailcow ; guide Catalyst 3750 de Cisco ; recommandations ANSSI et Microsoft pour Active Directory.
