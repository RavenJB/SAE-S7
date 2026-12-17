# Rôles et tâches du projet

**Statut** · Proposition de répartition pour un groupe de cinq, à valider en équipe. Les choix techniques cités restent ceux des [ADR](adr/README.md), encore au statut « proposé ». Les adresses, noms de machines et dimensionnements ci-dessous sont des propositions de départ, à confirmer dans les tâches 01 et 08.

Ce document sert à choisir une tâche et à savoir quoi faire. Le [brief](SAE_Cyber_Valdore_Services.md) reste la référence des exigences. Le détail des tickets (responsable, avancement, preuves) vit dans les [GitHub Issues](https://github.com/RavenJB/SAE-S7/issues).

## Comment prendre une tâche

1. Choisir une tâche dont les **prérequis** sont terminés. La liste des [tâches à démarrer tout de suite](#tâches-à-démarrer-tout-de-suite) aide au début.
2. Créer ou reprendre le ticket GitHub de la tâche (titre : `Tâche NN – <titre>`), s'en déclarer responsable et ajouter le lien vers la spécification de mission concernée. Ajouter la carte `#<numéro> <titre>` sur le [tableau Trello](https://trello.com/b/EzhWpZR2/sae-s7) et la passer en `En cours`. Voir [le suivi des tickets](agents/issue-tracker.md).
3. Travailler sur une branche dédiée, par exemple `tache/15-controleur-domaine`. Référencer le ticket dans les commits (`#<numéro>`).
4. Pendant la tâche :
   - écrire la **procédure reproductible** au fil de l'eau (T2) dans `procedures/<service>.md` ;
   - versionner les **configurations sans secret** dans `configs/<équipement>/` et les sauvegarder avant toute modification (T3) ;
   - rédiger un **ADR** dès qu'on choisit une technologie ([modèle](adr/template.md)).
5. Terminer quand la case **« Fini quand »** est vraie et que la preuve (capture, sortie de commande, journal) est jointe au ticket. Passer la carte en `À valider` : un autre membre rejoue le test, puis le ticket est fermé.
6. En fin de séance, compléter le compte rendu (tâche 03) et la [chronologie](chronologie.md).

Règles qui valent pour toutes les tâches : maquette isolée, comptes et données fictifs, aucun mot de passe réel ni secret dans Git, versions encore supportées (Q6), échanges chiffrés (Q4).

## Les cinq rôles

Chaque rôle pilote un bloc de l'infrastructure, une mission transverse et la matrice de choix de son domaine. Chacun touche à Windows 11, Windows Server et Linux, comme le demande le brief.

| Rôle | Membre | Bloc technique | Windows 11 | Windows Server | Linux | Mission transverse |
|---|---|---|---|---|---|---|
| 1. Réseau et pare-feu | À compléter | Catalyst, routeur, OPNsense, OpenVPN, proxy (R1–R6, V7) | Client OpenVPN du télétravailleur | Annuaire déclaré comme serveur LDAP dans OPNsense | Proxy tracé | M8 Audit |
| 2. Annuaire et postes | À compléter | AD, DNS, DHCP, GPO, comptes (S1–S4, V1, Q3, Q5, T5) | Postes dans le domaine | AD, GPO, script PowerShell | Poste Linux joint à l'AD | M6 Formation |
| 3. Fichiers et messagerie | À compléter | Partages et droits du §3.2, messagerie (V2, V3, S6) | Lecteurs réseau, client mail | Groupes d'accès par service | Samba, Modoboa | M5 Exploitation |
| 4. Web et données | À compléter | Site vitrine, extranet, BDD, échange clients (V4–V6) | Poste « client externe » | Authentification AD d'un service Linux (V10) | Serveur web, BDD, service d'échange | M4 Performances |
| 5. Virtualisation, supervision, sauvegarde | À compléter | Hyperviseur, NAS, sauvegardes, Zabbix, NTP, journaux (V8, V9, Q7–Q9) | Agent Zabbix, Restic avec VSS | Sauvegarde et restauration du contrôleur de domaine | OMV, rest-server, Zabbix | M7 Activité, M10 Recette |

**Chef de projet (M9).** Une personne tient le suivi (tâches 02 et 03). Proposition : le rôle 2 ou le rôle 5, ou un tour à chaque séance. Le brief prévoit des groupes de 3 ou 4 : signaler aux enseignants dès la première séance que le groupe compte cinq membres.

## Repères communs

### Plan d'adressage proposé

Proposition reprise du [comparatif M3](../livrables/M3-choix-solutions.md#proposition-darchitecture-réseau-liée-à-ces-choix), à figer dans la tâche 08. La passerelle de chaque VLAN est l'interface d'OPNsense en `.1`.

| VLAN | Zone | Réseau | Exemples d'adresses fixes |
|---|---|---|---|
| 10 | Postes utilisateurs | 10.20.10.0/24 | DHCP de .50 à .250 |
| 20 | Serveurs internes | 10.20.20.0/24 | [Plan M10](../livrables/M10-plan-reseau.md) · DC .10, BDD .20, fichiers .21, Zabbix .40, [proxy proposé .41](adr/ADR-0010-proxy.md) |
| 30 | DMZ | 10.20.30.0/27 | web et extranet .10, échange clients .11, messagerie .12 (zone à confirmer) |
| 40 | Administration | 10.20.40.0/27 | poste d'administration .10 |
| 50 | Sauvegarde et NAS | 10.20.50.0/27 | OMV .10, rest-server .11 |
| 60 | Gestion des équipements | 10.20.60.0/27 | Catalyst .2, hyperviseur .3 |
| — | Bloc public | 203.0.113.0/29 | routeur .1, WAN OPNsense .2, .3 à .6 pour les publications |
| — | Internet simulé | 198.51.100.0/24 | routeur .1, télétravailleur .10, client externe .20, serveur externe simulé .53 |

Domaine interne proposé : `ad.valdore-services.fr` (sous-domaine du domaine public, à confirmer dans la tâche 08). Domaine du correspondant externe simulé : `example.net`, réservé à cet usage par la RFC 2606.

### Machines virtuelles prévues

Dimensionnement indicatif, à ajuster dès que les ressources sont connues (tâche 01). Le brief autorise à regrouper des services sur une machine si le choix est justifié pour la sécurité et la disponibilité.

| VM | Zone | Système | vCPU | RAM | Disque | Tâche |
|---|---|---|---:|---:|---:|---|
| FW01 (OPNsense) | toutes | OPNsense 26.7 | 2 | 4 Go | 16 Go | 14 |
| SRV-DC01 (essai local uniquement) | Serveurs | Windows Server (évaluation) | 2 | 4 Go | 60 Go | 15 |
| SRV-FIC01 (Samba) | Serveurs | Linux | 1 | 2 Go | 20 Go + données | 22 |
| SRV-BDD01 | Serveurs | Linux | 1 | 2 Go | 20 Go | 26 |
| SRV-PRX01 (si proxy sur VM) | Serveurs | Linux | 1 | 1 Go | 16 Go | 28 |
| SRV-SUP01 (Zabbix) | Serveurs | Linux | 2 | 4 Go | 30 Go | 33 |
| DMZ-WEB01 | DMZ | Linux | 1 | 2 Go | 20 Go | 25, 27 |
| DMZ-MAIL01 (Modoboa) | DMZ | Linux | 4 | 4 Go | 20 Go | 23 |
| NAS01 (OpenMediaVault) | NAS | Debian/OMV | 1 | 2 Go | 16 Go + disque données | 31 |
| NAS-REST01 (rest-server) | NAS | Linux | 1 | 1 Go | 10 Go | 31 |
| PC-WIN01 | Postes | Windows 11 | 2 | 4 Go | 64 Go | 20 |
| PC-LNX01 | Postes | Linux avec bureau | 2 | 3 Go | 30 Go | 21 |
| EXT-TT01 (télétravailleur) | Internet simulé | Windows 11 ou Linux | 2 | 4 Go | 40 Go | 29 |
| EXT-CLI01 (client externe) | Internet simulé | Linux avec bureau | 1 | 2 Go | 20 Go | 25 |
| EXT-SRV01 (DNS et mail externes) | Internet simulé | Linux | 1 | 1 Go | 10 Go | 24 |

Total indicatif : environ 24 vCPU et 38 Go de RAM. Si l'hôte ne suffit pas, regrouper d'abord les VM Linux internes (BDD et proxy, par exemple) et noter la justification dans un ADR. Windows 11 exige un TPM 2.0 virtuel et le démarrage sécurisé : Proxmox et VirtualBox 7 les proposent.

### Où créer les VM

L'hôte dépend de l'[ADR de virtualisation](adr/ADR-0002-virtualisation.md) :

- **Proxmox VE** si l'école fournit un serveur dédié ;
- **VirtualBox** sur un poste de l'équipe sinon, puis VMware Workstation Pro si le trunk VLAN ne passe pas.

Avant que la maquette commune existe, chacun peut préparer son service dans une VM locale, sur un réseau virtuel interne, comme le prévoit le [plan de maquette](maquette-et-tests.md#tests-à-faire-en-local). On rejoue ensuite l'installation sur la maquette à partir de la procédure écrite.

### Ordre général

```text
01 ressources ─► 08 conception ─► 11 hyperviseur ─► 12 Catalyst ─► 13 routeur ─► 14 OPNsense
                                                                                    │
            ┌───────────────────────────────────────────────────────────────────────┘
            ▼
15 contrôleur de domaine ─► 16 comptes ─► 17 GPO ─► 18 DHCP/DNS ─► 20, 21 postes
            │
            ├─► 22 fichiers, 23 messagerie            (rôle 3)
            ├─► 25 web, 26 BDD, 27 échange clients    (rôle 4)
            ├─► 28 proxy, 29 VPN                      (rôle 1)
            └─► 31, 32 sauvegardes, 33 supervision    (rôle 5)
                                 │
                                 ▼
             36–39 exploitation, mesures, audit ─► 40 incidents ─► 41 recette ─► soutenance
```

## Tâches à démarrer tout de suite

Ces tâches n'ont pas de prérequis technique :

- **01, 02, 03** : organisation et suivi ;
- **04 à 07** : documentation, choix restants et ADR ;
- **08 et 10** : conception et référentiel de sécurité ;
- **15 et 16 en VM locale** : pour entrer tout de suite dans la technique, monter un contrôleur de domaine et le script de comptes sur son propre poste. Le travail sera rejoué sur la maquette.

---

## Phase 0 – Organisation

### Tâche 01 – Confirmer les ressources et le raccordement

- **Rôle** : 5, avec 1 · **Exigences** : R1, R2, S5, T1 · **Prérequis** : aucun · **Durée** : 1 h, en première séance
- **Objectif** : savoir sur quel matériel la maquette tourne, car tout le reste en dépend.
- **À faire** :
  1. Demander aux enseignants : l'hôte de virtualisation disponible (serveur de l'école ou poste), ses CPU, sa RAM et ses disques, l'accès à sa console, le nombre de cartes réseau physiques.
  2. Demander le câblage prévu vers le Catalyst 3750 et le routeur, les ports attribués et si un lien relie la maquette à un autre réseau.
  3. Relever la version d'IOS du Catalyst et du routeur (`show version`). Vérifier qu'elle permet SSH et SNMPv3 (image « k9 »).
  4. Vérifier que l'image OPNsense est disponible et fixer la version.
  5. Reporter les réponses dans le registre client ([M9](../livrables/M9-suivi-client.md)) et mettre à jour l'[ADR-0002](adr/ADR-0002-virtualisation.md) : statut « accepté » avec l'hôte retenu, ou repli sur poste.
- **Fini quand** : l'hôte, ses ressources et le câblage sont écrits dans le dépôt, et l'ADR-0002 est arbitré.

### Tâche 02 – Mettre en place le suivi du projet

- **Rôle** : chef de projet · **Exigences** : M9 · **Prérequis** : aucun · **Durée** : 2 h, puis 15 min par séance
- **Objectif** : disposer des outils de suivi demandés par M9.
- **À faire** :
  1. Créer un ticket GitHub par tâche de ce document, rattaché comme sous-ticket à sa mission (tickets #1 à #10). Ajouter les dépendances (« Blocked by »).
  2. Créer les cartes Trello correspondantes dans les quatre listes prévues.
  3. Détailler le tableau des exigences de [M9](../livrables/M9-suivi-client.md) : une ligne par exigence de R1 à T5, avec l'état (non commencée, en cours, réalisée, validée), la tâche liée et la preuve.
  4. Préparer le registre des échanges client (date, demande, décision, prise en compte).
- **Fini quand** : chaque tâche a son ticket et sa carte, et le tableau compte une ligne par exigence.

### Tâche 03 – Compte rendu de séance et point client (récurrente)

- **Rôle** : chef de projet, tous · **Exigences** : M9 · **Prérequis** : 02 · **Durée** : 15 min par séance
- **Objectif** : rendre compte au client à chaque séance, comme le demande M9.
- **À faire** :
  1. À chaque séance encadrée, faire un point de 5 minutes avec les enseignants : avancement, blocages, questions. Noter leurs demandes dans le registre.
  2. En fin de séance, compléter le compte rendu (travail réalisé et par qui, état des exigences, difficultés, suite). Le format est dans [M9](../livrables/M9-suivi-client.md#format-de-compte-rendu-à-reprendre-après-chaque-séance), avec un lien depuis le [README](../README.md).
  3. Ajouter la ligne du jour dans la [chronologie](chronologie.md), sans nom d'auteur.
- **Fini quand** : chaque séance a son compte rendu et sa ligne dans le registre client.

## Phase 1 – Documentation et choix

### Tâche 04 – Compléter le dossier documentaire M2

- **Rôle** : tous, une personne compile · **Exigences** : M2, Q6 · **Prérequis** : aucun · **Durée** : 1 h par personne
- **Échéance** : version 1 à la fin de la 2ᵉ séance encadrée.
- **Objectif** : couvrir chaque domaine avec des sources reconnues. Le [dossier actuel](../livrables/M2-dossier-documentaire.md) compte déjà 25 références.
- **À faire** : chacun ajoute 2 ou 3 références sur son domaine, au même format (référence complète, fiabilité, apport, exigences). Manquent en priorité :
  - OpenVPN et le serveur LDAP d'OPNsense (rôle 1) ;
  - le proxy retenu, un avis CERT-FR ou une CVE récente sur un composant exposé (rôle 1) ;
  - la distribution Linux et son calendrier de fin de support, l'application d'extranet, le service d'échange (rôle 4) ;
  - un benchmark CIS (Windows Server ou Linux) (rôles 2 et 4) ;
  - Samba en membre d'AD (rôle 3).

  Compléter aussi les sources écartées, avec la raison.
- **Fini quand** : chaque domaine du brief (réseau, annuaire, messagerie, sauvegarde, supervision, sécurité) a au moins deux références, avec ses mots-clés FR et EN.

### Tâche 05 – Arbitrer les ADR et préparer la revue M3

- **Rôle** : tous, animée par le rôle 5 · **Exigences** : M3, T1 · **Prérequis** : 01 · **Durée** : 2 h
- **Échéance** : revue orale de 10 minutes à mi-projet, avant le déploiement des services.
- **À faire** :
  1. Relire les cinq ADR proposés et trancher en équipe. Pour la messagerie, mettre d'abord à jour la note de ressources de Modoboa (4 CPU et 4 Go dans la doc courante) et celle de maintenance de Mailu, comme l'indique l'[ADR-0005](adr/ADR-0005-messagerie.md).
  2. Passer chaque ADR en « accepté » (dans le fichier et dans l'[index](adr/README.md)), ou le remplacer par un nouvel ADR.
  3. Préparer la revue de 10 minutes selon le plan de [M3](../livrables/M3-choix-solutions.md#présentation-au-client) : critères, cinq décisions, ressources, plan VLAN, questions au client.
- **Fini quand** : les ADR sont arbitrés et la revue est présentée, avec le retour du client noté dans le registre.

### Tâche 06 – Choisir l'extranet, l'échange clients et la distribution Linux

- **Rôle** : 4 · **Exigences** : V4, V5, S5, Q6, T1 · **Prérequis** : aucun · **Durée** : 3 h
- **Objectif** : trancher trois choix encore ouverts, chacun avec une matrice pondérée et un ADR.
- **À faire** :
  1. **Application d'extranet (V4)** : les clients s'authentifient et consultent leurs dossiers stockés en base de données. Comparer 2 ou 3 candidats (par exemple une petite application développée par le groupe, ou un logiciel libre avec portail client). Faire **valider le choix par les enseignants**, comme l'exige le brief.
  2. **Protocole d'échange de documents (V5)** : dépôt et récupération de gros fichiers, chiffrés et contrôlés. Comparer par exemple SFTP avec un compte isolé par client, ou une application web de partage en HTTPS.
  3. **Distribution Linux des serveurs (S5)** : comparer 2 ou 3 distributions sur la durée de support (Q6), les paquets disponibles pour Modoboa, Zabbix et Samba, et la documentation.
  4. Ajouter les trois matrices dans [M3](../livrables/M3-choix-solutions.md) et rédiger les ADR 0006 à 0008.
- **Fini quand** : trois ADR sont acceptés, et l'extranet est validé par les enseignants.

### Tâche 07 – Choisir le proxy, l'authentification VPN et l'autorité de certification

- **Rôle** : 1, avec 2 pour l'autorité de certification · **Exigences** : V7, R5, R6, Q4, Q10, T1 · **Prérequis** : aucun · **Durée** : 2 h
- **Objectif** : documenter les choix techniques que les tâches suivantes supposent, chacun dans son ADR.
- **À faire** :
  1. **Proxy (V7)** : comparer un proxy sur VM Linux (Squid, par exemple) et un plugin d'OPNsense. Vérifier l'état de maintenance du plugin proxy d'OPNsense (Q6) et la façon de consulter les traces.
  2. **Authentification OpenVPN** : certificat individuel et identifiants AD via LDAP, accès limité par groupe. Prévoir la double authentification en option (Q10).
  3. **Certificats (Q4)** : choisir l'autorité qui signe les certificats internes (OPNsense, AD CS ou une autorité OpenSSL dédiée).
- **Fini quand** : trois ADR sont acceptés et référencés dans l'index.

## Phase 2 – Conception

### Tâche 08 – Figer l'adressage, le schéma et la matrice des flux

- **Rôle** : 1, avec tous · **Exigences** : R1, T2, Q1, Q2 · **Prérequis** : 01 · **Durée** : 3 h, en séance 1 ou 2
- **Objectif** : obtenir le plan que tout le monde suit pour installer.
- **À faire** :
  1. Valider le [plan d'adressage](#plan-dadressage-proposé). Justifier le /24 des postes : 82 salariés + 25 %, soit environ 103, plus les imprimantes et la marge, dépasse 120 équipements.
  2. Fixer les noms de machines, le domaine interne et les adresses fixes. Décider de la zone de la messagerie : en DMZ, car le SMTP doit être joignable depuis l'extérieur.
  3. Dessiner le schéma réseau (draw.io, exporté en PNG et versionné) : VLAN, ports du Catalyst, interfaces d'OPNsense, routeur, Internet simulé.
  4. Écrire la **matrice des flux** : source, destination, port, justification. Par exemple :
     - postes vers DC en DNS et Kerberos ;
     - DMZ-WEB01 vers SRV-BDD01 sur le seul port de la base ;
     - Internet vers DMZ en HTTPS ;
     - aucun accès des postes à l'administration ni aux bases.
  5. Ranger le tout dans `docs/architecture/`.
- **Fini quand** : le schéma, l'adressage et la matrice des flux sont dans le dépôt et relus par toute l'équipe.

### Tâche 09 – Écrire le plan de déploiement M10

- **Rôle** : 5 · **Exigences** : M10 · **Prérequis** : 08 · **Durée** : 2 h
- **Échéance** : au début du déploiement.
- **À faire** : reprendre l'[ordre général](#ordre-général). Pour chaque étape, indiquer les prérequis, la durée estimée, le responsable et le point de contrôle (par exemple « le poste du VLAN 10 joint sa passerelle »). Rédiger dans `livrables/M10-plan-deploiement.md`.
- **Fini quand** : le plan est relu par les cinq rôles et chaque étape a un point de contrôle.

### Tâche 10 – Choisir le référentiel de sécurité

- **Rôle** : 1 · **Exigences** : T4, M8 · **Prérequis** : aucun · **Durée** : 2 h
- **À faire** :
  1. Retenir un référentiel : le [guide d'hygiène de l'ANSSI](https://messervices.cyber.gouv.fr/guides/guide-dhygiene-informatique) et les recommandations ANSSI pour l'AD, ou les benchmarks CIS, déjà cités dans M2.
  2. Faire un tableau de correspondance : mesure du référentiel, exigence Q concernée, tâche qui la met en œuvre, preuve.
  3. Rédiger l'ADR correspondant.
- **Fini quand** : l'ADR est accepté et le tableau est dans `docs/securite/`.

## Phase 3 – Socle réseau et virtualisation

### Tâche 11 – Installer l'hyperviseur et les réseaux virtuels

- **Rôle** : 5, avec 1 · **Exigences** : S5, R1 · **Prérequis** : 01, 08 · **Durée** : 3 h
- **Où** : l'hôte confirmé à la tâche 01.
- **À faire (cas Proxmox)** :
  1. Installer Proxmox VE dans une version supportée et placer son interface de gestion dans le VLAN 60.
  2. Créer un bridge `vmbr1` « VLAN aware » relié à la carte qui part vers le trunk du Catalyst. Les VM y reçoivent leur VLAN par le champ *VLAN Tag*, et la VM OPNsense reçoit le trunk sans tag.
  3. Créer un bridge `vmbr2` relié à la carte vers le routeur (WAN d'OPNsense), et un bridge pour l'Internet simulé si les VM externes tournent sur le même hôte.
  4. Créer des comptes nominatifs pour chaque membre (pas de `root` partagé, Q3 et Q5).
  5. Charger les ISO : OPNsense, Windows Server, Windows 11, distribution Linux retenue.
- **Cas VirtualBox** : réseaux internes par zone, et carte en pont avec sous-interfaces VLAN sur l'hôte pour atteindre le Catalyst. À tester avant tout le reste.
- **Fini quand** : deux VM de test placées dans le même VLAN se joignent, et deux VM de VLAN différents ne se joignent pas tant qu'OPNsense n'est pas installé.

### Tâche 12 – Configurer le Catalyst 3750

- **Rôle** : 1 · **Exigences** : R2, Q3, T3 · **Prérequis** : 08 · **Durée** : 2 h
- **Où** : le commutateur, par câble console.
- **À faire** :
  1. Sauvegarder la configuration d'origine (`show running-config`) dans `configs/catalyst/`.
  2. Créer les VLAN 10 à 60 avec leur nom (`vlan 10`, `name POSTES`, etc.).
  3. Configurer les ports d'accès par zone (`switchport mode access`, `switchport access vlan 10`) et le trunk vers l'hôte (`switchport trunk encapsulation dot1q`, `switchport mode trunk`, `switchport trunk allowed vlan 10,20,30,40,50,60`). Changer le VLAN natif vers un VLAN inutilisé.
  4. Garder le commutateur en niveau 2 (`no ip routing`) : OPNsense route entre les VLAN. Le justifier dans le schéma.
  5. Administration : `interface vlan 60` avec son adresse, `ip default-gateway 10.20.60.1`, SSH v2 seulement (`crypto key generate rsa modulus 2048`, `ip ssh version 2`, `transport input ssh` sur les VTY), compte local nominatif, `service password-encryption`, bannière, ports inutilisés désactivés.
  6. Activer SNMPv3 en lecture pour Zabbix (préparation de la tâche 33) et l'envoi des journaux.
  7. Exporter la configuration finale, sans les secrets, dans `configs/catalyst/`.
- **Fini quand** : `show vlan brief` et `show interfaces trunk` sont conformes au schéma et l'accès SSH ne fonctionne que depuis le VLAN 40.

### Tâche 13 – Configurer le routeur opérateur et l'Internet simulé

- **Rôle** : 1 · **Exigences** : R3 · **Prérequis** : 08 · **Durée** : 1 h 30
- **À faire** :
  1. Sauvegarder la configuration d'origine.
  2. Interface côté site : `203.0.113.1/29`. Interface côté Internet simulé : `198.51.100.1/24`.
  3. Ne déclarer aucune route vers `10.20.0.0/16` : le routeur ne voit que les adresses publiques, et OPNsense fait la translation.
  4. Sécuriser l'administration (SSH v2, compte nominatif) et préparer SNMPv3 et les journaux, comme sur le Catalyst.
  5. Versionner la configuration dans `configs/routeur/`.
- **Fini quand** : une VM placée sur `198.51.100.0/24` joint `203.0.113.1`.

### Tâche 14 – Déployer OPNsense : interfaces, règles et NAT

- **Rôle** : 1, avec 5 · **Exigences** : R4, Q1, Q2, Q3, Q7 · **Prérequis** : 11, 12, 13 · **Durée** : 4 h
- **Où** : VM FW01, une carte sur le trunk (`vmbr1`) et une carte WAN (`vmbr2`).
- **À faire** :
  1. Installer OPNsense dans la version fixée par l'[ADR-0001](adr/ADR-0001-pare-feu.md) (26.7). WAN en `203.0.113.2/29`, passerelle `203.0.113.1`.
  2. Créer une interface VLAN par zone (10 à 60) avec la passerelle en `.1`.
  3. Changer le mot de passe par défaut, créer des comptes nominatifs, limiter l'interface web au HTTPS depuis le VLAN 40 (Q3, Q5).
  4. Écrire les règles en suivant la matrice des flux, en refusant tout par défaut. Journaliser les refus.
  5. NAT sortant pour les zones internes. Redirections entrantes (publication) vers la DMZ uniquement : HTTPS du site et de l'extranet, service d'échange, SMTP de la messagerie, OpenVPN.
  6. Configurer le relais DHCP du VLAN 10 vers SRV-DC01, une fois la tâche 18 faite.
  7. Exporter la configuration (**System ‣ Configuration ‣ Backups**), retirer les secrets avec le [script d'expurgation](../configs/opnsense/README.md) et la versionner dans `configs/opnsense/`.
- **Fini quand** :
  - un poste du VLAN 10 ne joint ni l'interface d'OPNsense, ni le VLAN 60, ni les bases ;
  - le VLAN 40 joint l'interface d'OPNsense ;
  - depuis l'Internet simulé, `nmap 203.0.113.2` ne montre que les ports publiés.

## Phase 4 – Annuaire et postes

### Tâche 15 – Installer le contrôleur de domaine

- **Rôle** : 2 · **Exigences** : S1, V1, Q6 · **Prérequis** : 08, et 14 sur la maquette (aucun en VM locale) · **Durée** : 2 h
- **Où** : serveur physique `serveur-34` (nom Windows `Serv2K-25-HP`, rôle SRV-DC01), `10.20.20.10/24`. Le [ticket #29](https://github.com/RavenJB/SAE-S7/issues/29) porte le test depuis le VLAN 20.
- **À faire** :
  1. Installer Windows Server en version d'évaluation encore supportée, avec un nom fixe, une adresse fixe et les mises à jour.
  2. Ajouter les rôles AD DS et DNS, puis promouvoir une nouvelle forêt avec le domaine retenu (`ad.valdore-services.fr` proposé).
  3. Configurer les redirecteurs DNS vers le serveur DNS de l'Internet simulé (`198.51.100.53`, tâche 24).
  4. Activer la corbeille AD, utile pour le scénario de restauration d'un compte du §4.4.
  5. Suivre la [procédure M10](../livrables/M10-vms/README.md#2-contrôleur-de-domaine) et utiliser le [script d’installation](../livrables/M10-vms/powershell/M10-configurer-ad.ps1).
- **Fini quand** : `dcdiag` ne remonte pas d'erreur et `Resolve-DnsName` résout le nom du DC depuis un autre poste.

### Tâche 16 – Créer les unités d'organisation, les groupes et les comptes

- **Rôle** : 2 · **Exigences** : S1, S6, Q1, Q5, T5 · **Prérequis** : 15 · **Durée** : 3 h
- **À faire** :
  1. Unités d'organisation : une par service (Direction, Commercial, Conseil, Administration-RH-Finance, Communication), plus Informatique, Comptes-Admin, Comptes-Service, Groupes, Postes, Serveurs.
  2. Groupes nécessaires aux règles du §3.2 :
     - un groupe global par service, et des groupes d'accès par ressource (par exemple `GDL-RH-RW` et `GDL-RH-R` pour la lecture seule de la direction) ;
     - un groupe par projet pour les consultants affectés, et un groupe de lecture pour les commerciaux de ce client ;
     - `GG-VPN` pour les télétravailleurs.
  3. Comptes : au moins 20 comptes fictifs répartis sur les cinq services, au format `prenom.nom`, avec l'attribut `mail` rempli.
  4. Écrire le script PowerShell de création en masse à partir d'un CSV (`scripts/ad/New-ValdoreUsers.ps1` et `comptes-fictifs.csv`). Le mot de passe initial est généré et le changement est forcé à la première connexion (T5).
  5. Créer un compte LDAP de lecture par application (OPNsense, Modoboa et Zabbix), avec trois mots de passe distincts hors Git (Q5). Voir la [procédure AD et la matrice des droits](../livrables/procedures/ad.md).
- **Fini quand** : le script, rejoué sur un domaine vide, recrée tous les objets, et le tableau « groupe → ressource → droit » est dans la procédure.

### Tâche 17 – Écrire les GPO, la politique de mots de passe et les comptes d'administration

- **Rôle** : 2 · **Exigences** : S1, S2, Q3, Q5 · **Prérequis** : 16 · **Durée** : 3 h
- **À faire** :
  1. Politique de mots de passe : longueur minimale, verrouillage après plusieurs échecs, durée. La justifier par le référentiel choisi (tâche 10). Ajouter une politique plus stricte (FGPP) pour les comptes d'administration.
  2. Comptes d'administration séparés (`adm-prenom.nom`), membres des seuls groupes d'administration nécessaires. Les comptes courants n'ont aucun droit d'administration (Q3).
  3. GPO pour les postes :
     - verrouillage de l'écran ;
     - lecteurs réseau mappés selon le groupe (avec le rôle 3) ;
     - proxy imposé (avec le rôle 1, tâche 28) ;
     - pare-feu Windows actif ;
     - certificat de l'autorité interne déployé.
  4. Exporter les GPO (`Backup-GPO`) dans `configs/gpo/`. Voir la [procédure et les résultats côté serveur](../livrables/procedures/strategies-ad.md) du [ticket #37](https://github.com/RavenJB/SAE-S7/issues/37).
- **Fini quand** : sur un poste du domaine, `gpresult /r` montre les GPO appliquées et un compte courant ne peut pas ouvrir les outils d'administration.

### Tâche 18 – Configurer le DHCP et le DNS interne et public

- **Rôle** : 2, avec 1 · **Exigences** : V1 · **Prérequis** : 15, 14 · **Durée** : 2 h
- **À faire** :
  1. Installer le rôle DHCP sur SRV-DC01 et l'autoriser dans l'AD. Étendue `10.20.10.50–250`, avec passerelle `10.20.10.1`, DNS `10.20.20.10` et suffixe du domaine.
  2. Activer le relais DHCP du VLAN 10 sur OPNsense (tâche 14).
  3. Dans le DNS interne, créer la zone `valdore-services.fr` avec les adresses internes de la DMZ (`www`, `extranet`, `mail`, `fichiers`) : c'est la résolution des noms publics depuis l'intérieur. Les redirecteurs résolvent le reste.
  4. Ajouter dans Zabbix une alerte sur le remplissage de l'étendue : « étendue DHCP épuisée » fait partie des incidents possibles.
- **Fini quand** : le premier scénario du [plan de maquette](maquette-et-tests.md#premier-scénario-à-reproduire) passe : `ipconfig /all` est conforme, et un nom interne et un nom public sont résolus.

### Tâche 19 – Mettre en place la source de temps commune

- **Rôle** : 5 · **Exigences** : Q7 · **Prérequis** : 14, 15 · **Durée** : 1 h
- **À faire** :
  1. Choisir la source de référence de la maquette, isolée d'Internet. Par exemple, OPNsense ou le routeur servent de source, et le DC émulateur PDC s'y synchronise.
  2. Postes Windows : synchronisés par le domaine. Serveurs Linux : `chrony` vers la même source. Catalyst et routeur : `ntp server`.
  3. Vérifier les décalages : `w32tm /query /status`, `chronyc tracking`, `show ntp status`.
- **Fini quand** : toutes les machines ont moins d'une seconde d'écart, avec captures à l'appui. Kerberos et les journaux en dépendent.

### Tâche 20 – Intégrer le poste Windows 11 au domaine

- **Rôle** : 2 · **Exigences** : S2 · **Prérequis** : 17, 18 · **Durée** : 1 h 30
- **Où** : VM PC-WIN01, VLAN 10, adresse par DHCP, TPM virtuel activé.
- **À faire** : installer Windows 11 (licence de l'établissement ou évaluation). Joindre le domaine avec un compte délégué et placer le poste dans l'unité d'organisation Postes. Vérifier l'application des GPO et ouvrir une session avec un compte fictif.
- **Fini quand** : la sortie de `whoami` montre l'utilisateur du domaine, `gpresult` est conforme et les lecteurs réseau sont présents (après la tâche 22).

### Tâche 21 – Joindre le poste Linux à l'annuaire

- **Rôle** : 2 · **Exigences** : S3, S4 (souhaitable) · **Prérequis** : 18 · **Durée** : 2 h
- **Où** : VM PC-LNX01, VLAN 10, bureau graphique.
- **À faire** :
  1. Installer `realmd`, `sssd`, `adcli` et `krb5-user`, puis `realm join` au domaine avec un compte délégué (S4).
  2. Création du répertoire personnel à la première connexion (`pam_mkhomedir`), connexion graphique avec `prenom.nom`.
  3. Accès aux partages Samba avec le ticket Kerberos de la session (S3), monté automatiquement si possible (`pam_mount` ou `gio mount`).
- **Fini quand** : un compte AD ouvre une session graphique et ouvre son dossier personnel et le dossier de son service, mais pas les autres.

## Phase 5 – Services

### Tâche 22 – Créer les partages et les droits du §3.2

- **Rôle** : 3, avec 2 · **Exigences** : V2, S6, Q1 · **Prérequis** : 16 · **Durée** : 4 h
- **Où** : VM [`FIC-01`](../livrables/procedures/partages.md) (SRV-FIC01), VLAN 20, `10.20.20.21` selon le [plan M10](../livrables/M10-plan-reseau.md).
- **À faire** :
  1. Joindre Samba au domaine en membre (`security = ADS`, `realm join --membership-software=samba` ou `net ads join`). Choisir et documenter la correspondance des identifiants (`idmap`).
  2. Créer les partages : Commun, Personnels (`%U`), un par service (Commercial, Conseil, Communication), Direction, RH-Paie, Projets (un sous-dossier par projet).
  3. Appliquer les droits avec les groupes de la tâche 16 : Commun en lecture et écriture pour tous ; RH-Paie en écriture pour l'administration-RH-finance et en lecture seule pour la direction ; Projets en écriture pour les consultants affectés et en lecture pour les commerciaux du client. Utiliser les ACL Windows via Samba et l'énumération basée sur les droits (`access based share enum`).
  4. Activer l'audit des accès (module `full_audit`) pour la traçabilité.
  5. Écrire le tableau de test : pour chaque compte et chaque dossier, le droit attendu.
- **Fini quand** : le tableau de test est rejoué depuis Windows et depuis Linux, et un consultant n'accède pas aux dossiers RH (scénario du §4.4).

### Tâche 23 – Déployer la messagerie Modoboa

- **Rôle** : 3 · **Exigences** : V3, V10, Q4 · **Prérequis** : 05 (ADR messagerie accepté), 16, 18 · **Durée** : 5 h
- **Où** : VM DMZ-MAIL01, DMZ, `10.20.30.12`, 4 vCPU et 4 Go selon les prérequis courants.
- **À faire** :
  1. Installer Modoboa dans une version maintenue, pour le domaine `valdore-services.fr`.
  2. Certificat TLS signé par l'autorité choisie (tâche 07). IMAP et SMTP de soumission chiffrés, webmail en HTTPS.
  3. Authentification LDAP vers l'AD avec le compte de service en lecture seule. N'ouvrir que le flux LDAPS de DMZ-MAIL01 vers le DC (V10).
  4. Création des boîtes : la synchronisation LDAP de Modoboa est documentée pour OpenLDAP. Tester le comportement avec AD, sinon écrire un script qui crée les boîtes à partir des comptes AD (avec le rôle 2).
  5. Enregistrements DNS : MX et A `mail` dans les zones interne (tâche 18) et externe (tâche 24).
  6. Préparer l'export cohérent de la messagerie avant sauvegarde (tâche 32).
  7. Configurer le client mail sur PC-WIN01 (Thunderbird ou autre client libre).
- **Fini quand** : deux salariés échangent un courriel, l'un écrit à `contact@example.net`, et un salarié lit son courrier par webmail (scénario du §4.4).

### Tâche 24 – Simuler l'Internet : DNS public et correspondant externe

- **Rôle** : 4, avec 3 · **Exigences** : V1, V3, V4 · **Prérequis** : 13 · **Durée** : 2 h
- **Où** : VM EXT-SRV01, Internet simulé, `198.51.100.53`.
- **À faire** :
  1. Installer un serveur DNS (par exemple BIND ou Unbound, choix à noter dans un ADR) qui fait autorité sur `valdore-services.fr`, avec les adresses publiques `203.0.113.x`, et sur `example.net`.
  2. Installer un petit serveur mail pour `example.net` (par exemple Postfix et Dovecot) : c'est le correspondant externe des scénarios.
  3. Les machines de l'Internet simulé utilisent ce serveur comme DNS.
- **Fini quand** : depuis EXT-CLI01, `www.valdore-services.fr` se résout en adresse publique, et un courriel part de `example.net` vers un salarié.

### Tâche 25 – Publier le site vitrine et l'extranet

- **Rôle** : 4 · **Exigences** : V4, Q2, Q4 · **Prérequis** : 06 (extranet validé), 14, 26 · **Durée** : 5 h
- **Où** : VM DMZ-WEB01, DMZ, `10.20.30.10`.
- **À faire** :
  1. Installer le serveur web retenu, en HTTPS seulement : redirection depuis HTTP, certificats de `www` et `extranet`.
  2. Publier le site vitrine (pages statiques fictives).
  3. Installer l'extranet validé. Sa base est sur SRV-BDD01, avec un compte applicatif aux droits minimaux. Créer 2 ou 3 clients fictifs, chacun avec ses dossiers.
  4. Durcir : en-têtes de sécurité, pas de liste de répertoires, version du serveur masquée, mises à jour.
  5. Publier le HTTPS sur OPNsense (tâche 14) et préparer EXT-CLI01 pour les tests.
- **Fini quand** : depuis EXT-CLI01, le site s'affiche, un client se connecte à l'extranet et ne voit que ses propres dossiers.

### Tâche 26 – Héberger les bases de données internes

- **Rôle** : 4 · **Exigences** : V6, Q1, Q4 · **Prérequis** : 06, 14 · **Durée** : 2 h 30
- **Où** : VM `DB-01` (SRV-BDD01), VLAN 20, `10.20.20.20` selon le [plan M10](../livrables/M10-plan-reseau.md).
- **À faire** :
  1. Installer le moteur de base requis par l'extranet. Créer deux bases : `extranet` et `comptabilite` (données fictives).
  2. Un compte par application, limité à sa base, et un compte d'administration nominatif. Écoute réseau limitée aux sources prévues et connexions chiffrées si le moteur le permet.
  3. Règles OPNsense : seul DMZ-WEB01 joint la base extranet, seul le VLAN 40 joint l'administration. Aucun accès depuis les postes.
  4. Écrire le script de sauvegarde cohérente (`pg_dump` ou `mysqldump`) appelé avant Restic (tâche 32).
- **Fini quand** : une connexion depuis PC-WIN01 échoue, celle de l'extranet fonctionne, et le dump se restaure dans une base vide.

### Tâche 27 – Ouvrir l'échange de documents avec les clients

- **Rôle** : 4 · **Exigences** : V5, Q4, Q2 · **Prérequis** : 06, 14 · **Durée** : 3 h
- **Où** : DMZ, sur DMZ-WEB01 ou une VM dédiée, selon l'ADR.
- **À faire** : mettre en place le protocole retenu. Un espace isolé par client (par exemple SFTP avec un `chroot` par compte), un quota, des transferts chiffrés et une journalisation des dépôts. Prévoir comment un salarié récupère les fichiers déposés.
- **Fini quand** : depuis EXT-CLI01, un client dépose un fichier de plus de 100 Mo, ne voit pas l'espace d'un autre client, et le dépôt apparaît dans les journaux (scénario du §4.4).

### Tâche 28 – Mettre en place le proxy tracé

- **Rôle** : 1 · **Exigences** : V7, R6, Q7 · **Prérequis** : 07, 14, 17 · **Durée** : 3 h
- **Où** : [ADR-0010](adr/ADR-0010-proxy.md) · VM `PRX-01` (SRV-PRX01) proposée en `10.20.20.41` sur le VLAN 20. Confirmer l’adresse avant création. `10.20.20.40` est réservée à `SUP-01`.
- **À faire** :
  1. Installer le proxy. L'authentification par l'AD est un plus : elle permet de tracer l'utilisateur et pas seulement l'adresse.
  2. Interdire sur OPNsense la sortie web directe des postes : seul le proxy sort.
  3. Imposer le proxy aux postes par GPO (avec le rôle 2) et sur le poste Linux.
  4. Conserver les journaux d'accès et savoir y retrouver une visite (Q7). Ajouter un filtrage simple, par exemple une liste de domaines bloqués.
- **Fini quand** : un poste navigue vers un site de l'Internet simulé, la trace (heure, poste ou utilisateur, URL) apparaît dans les journaux, et l'accès direct sans proxy échoue.

### Tâche 29 – Déployer OpenVPN pour les télétravailleurs

- **Rôle** : 1, avec 2 · **Exigences** : R5, Q3, Q4, Q10 (souhaitable) · **Prérequis** : 07, 14, 16 · **Durée** : 4 h
- **Où** : `FW-01` et `TEL-01` (EXT-TT01) sur l’Internet simulé. Voir l’[ADR-0011](adr/ADR-0011-authentification-vpn.md).
- **À faire** :
  1. Dans OPNsense, déclarer l'AD comme serveur d'authentification LDAP (LDAPS, compte de service en lecture seule), limité au groupe `GG-VPN`.
  2. Coordonner avec la tâche 30 la création de l’autorité et des certificats LDAPS et VPN selon l’[ADR-0012](adr/ADR-0012-autorite-certification.md). Configurer le serveur OpenVPN avec un réseau de tunnel dédié (par exemple `10.20.70.0/24`), un chiffrement moderne, un certificat par utilisateur et les identifiants AD.
  3. Règles sur l'interface OpenVPN : accès au serveur de fichiers, à la messagerie et au DNS uniquement, aucun accès aux zones 40, 50 et 60.
  4. Installer le profil sur `TEL-01` avec le certificat nominatif et la clé privée locale. Si l’autorité est externe, vérifier que la procédure d’export ne requiert pas de copier les clés clientes sur le pare-feu.
  5. En option (Q10) : ajouter un second facteur (TOTP), avec son ADR.
- **Fini quand** : depuis EXT-TT01, le télétravailleur ouvre ses dossiers et sa messagerie, mais ni l'interface d'OPNsense ni le Catalyst (scénario du §4.4). La connexion apparaît dans les journaux.

### Tâche 30 – Chiffrer les échanges et déployer les certificats

- **Rôle** : 2, avec tous · **Exigences** : Q4, Q6 · **Prérequis** : 07, 15 · **Durée** : 2 h, puis au fil des services
- **À faire** :
  1. Mettre en place l'autorité de certification retenue et déployer son certificat racine sur les postes (GPO et magasin Linux).
  2. Émettre les certificats de chaque service (OPNsense, web, extranet, messagerie, Zabbix, OMV, rest-server, LDAPS du DC).
  3. Tenir un inventaire des certificats avec leur date d'expiration et l'alerte Zabbix associée : « certificat expiré » fait partie des incidents possibles.
- **Fini quand** : aucun service n'est accessible en clair, avec les captures à l'appui. La vérification Wireshark est faite en tâche 37.

## Phase 6 – Sauvegarde et supervision

### Tâche 31 – Installer le NAS et le dépôt de sauvegarde append-only

- **Rôle** : 5 · **Exigences** : V8, Q8, Q1 · **Prérequis** : 05 (ADR NAS accepté), 14 · **Durée** : 4 h
- **Où** : VM NAS01 (`10.20.50.10`) et VM NAS-REST01 (`10.20.50.11`), VLAN 50.
- **À faire** :
  1. Installer OpenMediaVault avec un disque de données séparé. Administration réservée au VLAN 40 et à l'équipe informatique.
  2. Sur NAS-REST01, installer rest-server avec les options `--append-only`, `--private-repos`, `--tls` et un quota `--max-size`. Créer un compte par machine sauvegardée. Le stockage est un espace limité du NAS.
  3. Prévoir un compte de maintenance distinct, gardé hors Git, seul autorisé à faire `forget` et `prune`.
  4. N'autoriser vers le VLAN 50 que les flux de sauvegarde (port de rest-server) et l'administration depuis le VLAN 40.
- **Fini quand** : un client crée une sauvegarde, et une tentative de suppression (`restic forget`) avec son compte est refusée (preuve pour Q8).

### Tâche 32 – Planifier les sauvegardes nocturnes et tester les restaurations

- **Rôle** : 5, avec 2, 3 et 4 · **Exigences** : V8, Q8, T5 · **Prérequis** : 31, 22, 23, 26 · **Durée** : 5 h
- **À faire** :
  1. **Contrôleur de domaine** (avec le rôle 2) : sauvegarde de l'état système par Windows Server Backup (`wbadmin start systemstatebackup`) vers un disque dédié du DC, puis envoi de ce disque par Restic vers rest-server. Vérifier le support exact de la cible dans la documentation Microsoft.
  2. **Fichiers** (avec le rôle 3) : Restic sur SRV-FIC01.
  3. **Bases** (avec le rôle 4) : dump, puis Restic.
  4. **Messagerie** (avec le rôle 3) : export cohérent, puis Restic.
  5. **Postes Windows** si besoin : Restic avec `--use-fs-snapshot` (VSS).
  6. **Configurations** : export d'OPNsense, du Catalyst et du routeur.
  7. Planifier entre 20 h et 7 h (tâches planifiées Windows, timers systemd). Conserver les mots de passe des dépôts hors Git et une copie de récupération des clés.
  8. Programmer `restic check` et envoyer le résultat des sauvegardes à Zabbix.
  9. Restaurations à démontrer : un dossier supprimé, un compte AD supprimé (corbeille AD puis état système), une base.
- **Fini quand** : une nuit complète de sauvegardes réussit, un dossier et un compte sont restaurés devant témoin, et la durée est notée pour M4.

### Tâche 33 – Superviser avec Zabbix

- **Rôle** : 5 · **Exigences** : V9, Q7, M4, M7 · **Prérequis** : 05 (ADR supervision accepté), 14 · **Durée** : 5 h
- **Où** : VM `SUP-01` (SRV-SUP01), VLAN 20, `10.20.20.40` selon le [plan M10](../livrables/M10-plan-reseau.md).
- **À faire** :
  1. Installer Zabbix 8.0 LTS, avec sa base et son interface en HTTPS. Comptes nominatifs, avec authentification LDAP si possible.
  2. Installer l'agent 2 sur les serveurs Windows et Linux et sur les postes. Ajouter SNMPv3 pour le Catalyst, le routeur et OPNsense.
  3. Sondes de service : HTTPS du site et de l'extranet, SMTP et IMAP, DNS, LDAP, rest-server, OpenVPN.
  4. Déclencheurs et alertes : service arrêté, disque plein, étendue DHCP presque pleine, certificat proche de l'expiration, comptes verrouillés en nombre, sauvegarde en échec. Notification par courriel vers une boîte de l'équipe informatique.
  5. Tableau de bord pour la soutenance : état des services, ressources, sessions VPN, durée des sauvegardes.
  6. Prévoir l'historique des métriques pour M4 et M7.
- **Fini quand** : l'arrêt volontaire d'un service déclenche une alerte visible en moins de 5 minutes (scénario du §4.4).

### Tâche 34 – Conserver et centraliser les journaux

- **Rôle** : 5 · **Exigences** : Q7, Q9 (souhaitable) · **Prérequis** : 19, 33 · **Durée** : 3 h
- **À faire** :
  1. Lister les journaux à garder : pare-feu, VPN, proxy, DC (ouvertures de session, verrouillages), web, messagerie, Samba.
  2. Fixer une durée de conservation et la justifier par le référentiel.
  3. En option (Q9) : un serveur de journaux dédié, avec ADR (par exemple rsyslog en réception), qui reçoit syslog d'OPNsense, du Catalyst, du routeur et des serveurs Linux, et les événements Windows par un agent.
- **Fini quand** : on retrouve en moins de 5 minutes la trace d'une connexion VPN, d'un échec de connexion AD et d'une visite web.

### Tâche 35 – Tenir l'inventaire des versions et des mises à jour

- **Rôle** : 5, avec tous · **Exigences** : Q6 · **Prérequis** : au fil des installations · **Durée** : 1 h, puis au fil des installations
- **À faire** : tenir un tableau avec chaque composant, sa version installée, sa date de fin de support, sa source (lien M2) et sa méthode de mise à jour (Windows Update, `apt`, mises à jour d'OPNsense). Le compléter à chaque installation.
- **Fini quand** : chaque VM et chaque équipement figure dans le tableau, sans version hors support.

## Phase 7 – Exploitation, mesures, audit

### Tâche 36 – Rédiger le cahier d'exploitation et les procédures courantes

- **Rôle** : 3, avec tous · **Exigences** : M5, T2, T3 · **Prérequis** : services en place · **Durée** : 6 h
- **Spécification** : [M5](../spec/M5-exploitation.spec.md).
- **À faire** :
  1. Cahier d'exploitation : inventaire des composants, comptes d'administration (sans mot de passe), tâches quotidiennes, hebdomadaires et mensuelles.
  2. Écrire **et exécuter** sur la maquette :
     - l'arrivée d'un salarié (compte, groupes, boîte, VPN) ;
     - son départ (désactivation, puis suppression) ;
     - un changement de service ;
     - la réinitialisation d'un mot de passe ;
     - la sauvegarde et la restauration de la configuration du Catalyst ou d'OPNsense ;
     - le contrôle des sauvegardes de la nuit.
  3. Créer le registre des interventions et des incidents : date, auteur, symptôme, cause, action, vérification.
- **Fini quand** : chaque procédure a été jouée une fois, avec sa trace dans le registre.

### Tâche 37 – Mesurer l'activité et analyser une capture (M7)

- **Rôle** : 5 · **Exigences** : M7, Q4 · **Prérequis** : 33, 34 · **Durée** : 5 h
- **Spécification** : [M7](../spec/M7-activite-disponibilite.spec.md).
- **À faire** :
  1. Définir une dizaine de métriques : disponibilité par service, temps de réponse, latence entre zones, sessions VPN, volume sur les partages, sites les plus consultés et requêtes bloquées, échecs d'authentification, flux refusés.
  2. Générer de l'activité (scripts de connexion et de navigation) et collecter pendant au moins une séance.
  3. Capture Wireshark commentée, par exemple d'une ouverture de session sur le domaine (Kerberos, LDAP signé) ou d'une connexion OpenVPN : protocoles utilisés et preuve du chiffrement.
  4. Présenter les premières mesures à l'oral en cours de projet, puis écrire le rapport.
- **Fini quand** : le rapport contient les valeurs, les tendances, les anomalies et les pistes transmises au rôle 4 pour M4.

### Tâche 38 – Mesurer et optimiser les performances (M4)

- **Rôle** : 4, avec 1 · **Exigences** : M4 · **Prérequis** : 33, 37 · **Durée** : 6 h
- **Spécification** : [M4](../spec/M4-performances.spec.md).
- **À faire** :
  1. Prendre une mesure de référence, maquette au repos.
  2. Réaliser au moins deux tests de charge :
     - débit à travers OPNsense entre deux VLAN et dans le VPN (`iperf3`), car OPNsense route tout et peut devenir le goulot ;
     - requêtes en nombre sur l'extranet (`ab` ou `wrk`) ;
     - copie de gros fichiers sur les partages.
  3. Identifier le facteur limitant, optimiser (par exemple vCPU d'OPNsense, cache web, options de transfert), puis mesurer de nouveau.
  4. Vérifier avec les durées de la tâche 32 que les sauvegardes tiennent entre 20 h et 7 h. Faire une projection à +25 % d'utilisateurs.
- **Fini quand** : le rapport présente les mesures avant et après, l'optimisation et la projection à trois ans.

### Tâche 39 – Auditer et sécuriser (M8)

- **Rôle** : 1, avec tous · **Exigences** : M8, T4, Q8 · **Prérequis** : services principaux en place · **Durée** : 8 h
- **Spécification** : [M8](../spec/M8-audit-securite.spec.md).
- **À faire** :
  1. Analyse de risques inspirée d'EBIOS RM : biens essentiels, scénarios (rançongiciel, hameçonnage, compte VPN compromis, fuite, panne serveur) et mesures qui y répondent.
  2. Audit, **uniquement sur la maquette** :
     - `nmap` depuis l'Internet simulé et depuis le VLAN 10 ;
     - Greenbone OpenVAS sur les serveurs ;
     - PingCastle sur l'AD ;
     - Lynis sur les serveurs Linux.
  3. Classer les vulnérabilités, corriger les plus graves avec le référentiel, puis relancer l'audit.
  4. Restaurer intégralement un serveur depuis les sauvegardes, chronométrer et comparer au délai de reprise du §3.3. Vérifier la protection des sauvegardes (Q8).
  5. Écrire le plan d'action pour ce qui reste : risque, mesure, priorité, effort.
- **Fini quand** : le rapport d'audit contient les résultats avant et après, le test de restauration et le plan d'action.

## Phase 8 – Incidents, recette, livrables

### Tâche 40 – Préparer la séance d'incidents

- **Rôle** : tous · **Exigences** : M5, V9 · **Prérequis** : 33, 34, 36 · **Durée** : 2 h, puis la dernière séance encadrée
- **À faire** :
  1. Pour chaque incident possible (service arrêté, disque plein, étendue DHCP épuisée, certificat expiré, compte verrouillé, règle de pare-feu modifiée), écrire une fiche réflexe : où le voir (alerte, journal), comment confirmer, comment corriger.
  2. S'entraîner en binôme : l'un provoque, l'autre détecte.
  3. Pendant la séance, chacun traite les incidents de son domaine et remplit le registre.
- **Fini quand** : chaque incident de la liste a sa fiche et une alerte ou un journal qui le révèle.

### Tâche 41 – Rédiger et dérouler la recette, puis le plan de bascule

- **Rôle** : 5, avec tous en binômes croisés · **Exigences** : M10 · **Prérequis** : tous les services · **Durée** : 6 h
- **Spécification** : [M10](../spec/M10-deploiement-recette.spec.md).
- **À faire** :
  1. Cahier de recette avec les dix scénarios du [§4.4](SAE_Cyber_Valdore_Services.md#44-critères-de-validation) : étapes, résultat attendu, résultat obtenu, preuve.
  2. Chaque membre teste le bloc d'un autre, pour des preuves plus crédibles. Corriger les écarts et rejouer.
  3. En option : reconstruire un serveur uniquement à partir de la documentation et des scripts, et chronométrer.
  4. Plan de bascule vers le site réel : étapes, risques, retour arrière.
- **Fini quand** : les dix scénarios passent avec leur preuve et le tableau des exigences est à jour.

### Tâche 42 – Préparer la formation (M6)

- **Rôle** : 2, avec 3 et 4 · **Exigences** : M6 · **Prérequis** : services en place · **Durée** : 6 h
- **Spécification** : [M6](../spec/M6-formation.spec.md).
- **À faire** :
  1. Guide salariés de 2 à 4 pages, illustré de captures de la maquette : première connexion, règles de mot de passe, dossiers, messagerie et webmail, VPN, bons réflexes, contact.
  2. Fiche clients : extranet, dépôt et récupération de documents (avec le rôle 4).
  3. Fiche de passation pour le futur administrateur (avec le rôle 3, à partir du cahier d'exploitation).
  4. Support d'une session de formation de 10 minutes, et répétition.
- **Fini quand** : les trois documents et le support sont relus par un membre qui n'a pas participé à leur rédaction.

### Tâche 43 – Rédiger l'executive summary et la slide en anglais (M1)

- **Rôle** : tous, une personne compile · **Exigences** : M1 · **Prérequis** : 41 · **Durée** : 1 h par personne
- **Spécification** : [M1](../spec/M1-presentation-anglais.spec.md).
- **À faire** : chacun écrit en anglais un paragraphe sur son domaine. La personne qui compile en fait une synthèse d'une à deux pages : contexte, architecture, sécurité, limites, suite. Chacun prépare une slide qu'il présente en anglais.
- **Fini quand** : le résumé est relu et la slide est répétée.

### Tâche 44 – Assembler le rapport final et la soutenance

- **Rôle** : tous, coordonnée par le chef de projet · **Exigences** : toutes les missions · **Prérequis** : 36 à 43 · **Durée** : 6 h
- **À faire** :
  1. Assembler les rapports : performance (M4), activité (M7), audit (M8), exploitation (M5), documentation complète (T2).
  2. Ajouter les annexes : M1, M2 final, M6.
  3. Préparer la soutenance : démonstration des scénarios, tableau de bord Zabbix, slide en anglais, session de formation, synthèse de l'audit.
  4. Vérifier que chaque membre a des traces dans les sept compétences essentielles : BC 2.2, 3.1, 3.2, 4.1, 4.3, 4.4 et 4.5.
- **Fini quand** : le rapport est rendu et la soutenance a été répétée en entier.

## Répartition récapitulative

| Rôle | Tâches pilotées | Tâches en appui |
|---|---|---|
| 1. Réseau et pare-feu | 07, 08, 10, 12, 13, 14, 28, 29, 39 | 01, 11, 18, 38 |
| 2. Annuaire et postes | 15, 16, 17, 18, 20, 21, 30, 42 | 07, 22, 23, 29, 32 |
| 3. Fichiers et messagerie | 22, 23, 36 | 24, 32, 42 |
| 4. Web et données | 06, 24, 25, 26, 27, 38 | 32, 42 |
| 5. Virtualisation, supervision, sauvegarde | 01, 05, 09, 11, 19, 31, 32, 33, 34, 35, 37, 41 | 14 |
| Tous | 03, 04, 40, 43, 44 | — |

Le rôle 5 pilote beaucoup de tâches, mais plusieurs sont courtes (19, 35) ou arrivent tard. Au début, quand le réseau bloque les autres, les rôles 2, 3 et 4 avancent en VM locale (tâches 15, 16, 22, 26) et le rôle 5 aide le rôle 1 sur OPNsense.
