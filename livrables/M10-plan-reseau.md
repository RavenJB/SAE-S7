# M10 – Plan réseau d’intégration

Cible pour la maquette Proxmox et Cisco, à relire en équipe dans le cadre du [ticket #20](https://github.com/RavenJB/SAE-S7/issues/20). Les VLAN, les passerelles et les adresses déjà configurées suivent la [maquette Packet Tracer](Valdore-Services.pkt). Les rôles ajoutés complètent cette topologie pour couvrir les exigences R1 à R4 du [cahier des charges](../docs/SAE_Cyber_Valdore_Services.md#43-exigences).

## Schéma réseau

Le schéma représente la topologie cible. Les blocs verts regroupent les équipements par VLAN. Le rôle `DC-01` (AD et DNS) est assuré par le [serveur physique `serveur-34`](../docs/adr/ADR-0002-virtualisation.md). Le plan prévoit de raccorder ce serveur au VLAN 20 (`10.20.20.10`) et de gérer Proxmox sur le rig `1476` via le VLAN 60 (`10.20.60.3`).

Le dessin illustre `FW-01` avec pfSense CE. L’[ADR-0001](../docs/adr/ADR-0001-pare-feu.md) précise le statut du choix du pare-feu.

![Du réseau Internet simulé au routeur et à FW-01, puis aux six VLAN reliés au Catalyst 3750 par le pont vmbr0 de Proxmox](M10-architecture-reseau.png)

## VLAN et adresses

`FW-01` porte la passerelle de chaque VLAN. Le domaine reste `ad.valdore-services.fr` et le DNS interne reste sur `DC-01`. Le DHCP du VLAN 10 distribue 150 adresses, ce qui couvre les 120 équipements demandés.

| VLAN | Zone | Sous-réseau | Passerelle | Machines et adresses |
| --- | --- | --- | --- | --- |
| 10 | Utilisateurs | `10.20.10.0/24` | `10.20.10.1` | `PC-01` en DHCP de `10.20.10.50` à `10.20.10.199`. `LINUX-01` en DHCP avec une [attribution fixe](M10-vms/OPNsense.md#dhcp-du-vlan-10) à `10.20.10.11`. DNS `10.20.20.10`. |
| 20 | Serveurs internes | `10.20.20.0/24` | `10.20.20.1` | `DC-01` en `10.20.20.10`, `DB-01` en `10.20.20.20`, `FIC-01` en `10.20.20.21`, `SUP-01` en `10.20.20.40`. |
| 30 | DMZ | `10.20.30.0/27` | `10.20.30.1` | `WEB-01` en `10.20.30.10`, `MAIL-01` en `10.20.30.20`. |
| 40 | Postes d’administration | `10.20.40.0/27` | `10.20.40.1` | `ADM-01` en `10.20.40.10`. |
| 50 | Sauvegarde | `10.20.50.0/27` | `10.20.50.1` | `NAS-01` en `10.20.50.10`, `BAK-01` en `10.20.50.11`. |
| 60 | Gestion des équipements | `10.20.60.0/27` | `10.20.60.1` | Gestion du Catalyst en `10.20.60.2`, gestion Proxmox en `10.20.60.3` après validation de l’accès de secours. |

Le NAS reste sur le VLAN 50 avec le service de sauvegarde. Le serveur de base reprend l’adresse `10.20.20.20` de `SRV-BDD` dans Packet Tracer. Le nouveau serveur de fichiers `FIC-01` utilise `10.20.20.21`. En DMZ, le masque `/27` et l’adresse du serveur web reprennent les réglages de la maquette. La supervision rejoint les serveurs internes. Les postes des administrateurs restent sur le VLAN 40 et les interfaces de gestion des équipements sur le VLAN 60. [Plan M3](M3-choix-solutions.md#proposition-darchitecture-réseau-liée-à-ces-choix)

Les scripts et la recette utilisent déjà `DC-01`, `PC-01`, `WEB-01` et `SUP-01`. Ces noms servent à l’intégration et correspondent aux rôles `SRV-DC01`, `PC-WIN01`, `DMZ-WEB01` et `SRV-SUP01` cités dans le [ticket #20](https://github.com/RavenJB/SAE-S7/issues/20#issuecomment-7549490557).

## Raccordement

| Liaison | Configuration cible |
| --- | --- |
| Catalyst ↔ Proxmox | Trunk 802.1Q sur le pont LAN compatible VLAN. Transporter les VLAN 10, 20, 30, 40, 50 et 60. Le Catalyst commute le trafic et utilise le VLAN 60 pour sa gestion. |
| Catalyst ↔ `serveur-34` | Utiliser un port d’accès dans le VLAN 20 pour la carte dédiée à Active Directory. L’adresse prévue reste `10.20.20.10/24`. |
| Pont LAN Proxmox ↔ `FW-01` | Une carte virtuelle LAN en trunk, avec les interfaces VLAN dans le pare-feu. Le routage et le filtrage inter-VLAN passent par `FW-01`. |
| Pont LAN Proxmox ↔ autres VM | Attribuer à chaque carte le tag du VLAN de sa machine dans Proxmox. Une VM qui n’utilise qu’un VLAN reçoit son trafic sans tag. |
| `FW-01` ↔ routeur Cisco | Carte virtuelle WAN sur `vmbr90`. Ce pont a pour port la deuxième carte physique du rig, reliée au routeur par un câble dédié qui ne passe ni par le trunk ni par le Catalyst. Pare-feu en `203.0.113.2/29` avec `203.0.113.1` comme passerelle. Routeur en `203.0.113.1/29`. |
| Routeur Cisco ↔ Internet simulé | Interface du routeur en `198.51.100.1/24`. `TEL-01`, `EXT-01` et `DNS-EXT-01` utilisent respectivement `198.51.100.20`, `198.51.100.30` et `198.51.100.53`. Leur passerelle est `198.51.100.1` et leur DNS `198.51.100.53`. La VM Debian `RTR-01` remplace le routeur Cisco lors d’un essai sur un seul hôte, avec deux ponts isolés. [Procédure et recette de la variante virtuelle](M10-vms/routeur-operateur.md). |

Le [premier essai](M10-premier-test-maquette.md) utilise les ports virtuels de `vmbr0` avec un tag par carte côté Proxmox. Le profil `Complet` regroupe les VLAN internes sur le trunk de `FW-01`. Lors du raccordement physique, relier la deuxième carte du rig au routeur Cisco et l’ajouter comme port de `vmbr90`. Le WAN garde ainsi son propre lien physique. Une erreur de configuration du Catalyst ne peut alors pas faire passer de trafic entre le LAN et le WAN sans traverser `FW-01`. Confirmer avec l’équipe enseignante le port du routeur attribué à l’équipe. La [configuration du rig](https://github.com/RavenJB/SAE-S7/pull/36) place la gestion sur `vmbr0` sans étiquette. Avant d’activer le VLAN 60 sur le pare-feu, coordonner la migration de la gestion et du port du Catalyst dans [#29](https://github.com/RavenJB/SAE-S7/issues/29), avec accès à la console locale. Pour l’essai avec routeur virtuel, `vmbr90` et `vmbr91` restent internes au rig. [Ticket #13](https://github.com/RavenJB/SAE-S7/issues/13) · [Guide réseau Proxmox](https://github.com/proxmox/pve-docs/blob/master/pve-network.adoc) · [Guide Catalyst 3750](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst3750/software/release/15-0_2_se/configuration/guide/scg3750/swvlan.html)

## Flux à mettre en service

Conserver le refus par défaut entre les zones. Ajouter les autorisations au fur et à mesure du déploiement, avec une destination et un service précis.

| Source | Destination | Autorisation prévue |
| --- | --- | --- |
| VLAN 10 | `FW-01` sur VLAN 10 et `DC-01` | DHCP sur le pare-feu et DNS/AD vers le contrôleur. [Flux du premier essai](M10-premier-test-maquette.md#flux-autorisés) |
| VLAN 10 | `FIC-01` | Service de partage retenu. Appliquer les droits de lecture et d’écriture du sujet. |
| VLAN 10 | `MAIL-01` | Accès au webmail en HTTPS. Ajouter les ports de soumission et de consultation du courrier selon la solution retenue. |
| VLAN 10 | Internet simulé via le contrôle de navigation | Accès web selon la politique retenue, avec journalisation des connexions. |
| `ADM-01` | Pare-feu et équipements à administrer | HTTPS ou SSH selon le service de gestion, avec des comptes nominatifs. |
| `SUP-01` | Équipements et services supervisés | Sondes et collecte limitées aux cibles et aux ports de supervision documentés. |
| Serveurs à sauvegarder | `BAK-01` | Port du dépôt de sauvegarde retenu. Le NAS n’expose pas de partage aux postes utilisateurs. |
| Internet simulé | Pare-feu et services publiés en DMZ | OpenVPN sur le pare-feu et uniquement les services publiés, dont le site HTTPS et le SMTP entrant quand la messagerie est prête. |
| `WEB-01` | `DB-01` | Port de la base utilisée par l’extranet. Les postes utilisateurs n’ont pas d’accès direct à la base. |
| Clients OpenVPN | Dossiers et messagerie autorisés | Accès selon le groupe du salarié. Les interfaces d’administration restent inaccessibles via les profils utilisateurs. |

Avant l’intégration des services, relever les ports physiques avec l’équipe enseignante, vérifier le passage des VLAN entre le Catalyst et l’hôte, puis rejouer le premier essai. Utiliser l’[inventaire et les scripts du pack M10](M10-vms/README.md#préparer-les-autres-vm) pour configurer les VM. Consigner les résultats et les traces dans le [cahier de recette M10](M10-cahier-de-recette.md).
