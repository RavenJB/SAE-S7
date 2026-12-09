# M10 – Plan réseau d’intégration

Cible proposée pour la maquette Proxmox et Cisco, à relire en équipe dans le cadre du [ticket #20](https://github.com/RavenJB/SAE-S7/issues/20). Elle reprend les exigences R1 à R4 du [cahier des charges](../docs/SAE_Cyber_Valdore_Services.md#43-exigences) et le VLAN 50 utilisé dans l’[essai Packet Tracer](M10-premier-test-maquette.md#cahier-de-recette-réseau-du-9-décembre-2026).

## VLAN et adresses

`FW-01` porte la passerelle de chaque VLAN. Le domaine reste `ad.valdore-services.fr` et le DNS interne reste sur `DC-01`. Le DHCP du VLAN 10 distribue 150 adresses, ce qui couvre les 120 équipements demandés.

| VLAN | Zone | Sous-réseau | Passerelle | Machines et adresses |
| --- | --- | --- | --- | --- |
| 10 | Utilisateurs | `10.20.10.0/24` | `10.20.10.1` | `PC-01` et `LINUX-01` en DHCP, de `10.20.10.50` à `10.20.10.199`. DNS `10.20.20.10`. |
| 20 | Serveurs internes | `10.20.20.0/24` | `10.20.20.1` | `DC-01` en `10.20.20.10`, `FIC-01` en `10.20.20.20`, `DB-01` en `10.20.20.21`, `SUP-01` en `10.20.20.40`. |
| 30 | DMZ | `10.20.30.0/27` | `10.20.30.1` | `WEB-01` en `10.20.30.10`, `MAIL-01` en `10.20.30.20`. |
| 40 | Postes d’administration | `10.20.40.0/27` | `10.20.40.1` | `ADM-01` en `10.20.40.10`. |
| 50 | Sauvegarde | `10.20.50.0/27` | `10.20.50.1` | `NAS-01` en `10.20.50.10`, `BAK-01` en `10.20.50.11`. |
| 60 | Gestion des équipements | `10.20.60.0/27` | `10.20.60.1` | Gestion du Catalyst en `10.20.60.2`, gestion Proxmox en `10.20.60.3` après validation de l’accès de secours. |

Le NAS reste sur le VLAN 50 avec le service de sauvegarde. Les partages des salariés sont sur `FIC-01`, dans le VLAN serveurs. `DB-01` prend l’adresse `10.20.20.21` pour libérer `10.20.20.20` pour ce serveur de fichiers. Le masque `/27` de la DMZ reprend le plan M3 et conserve les adresses de `WEB-01` et `MAIL-01`. La supervision rejoint les serveurs internes. Les postes des administrateurs restent sur le VLAN 40 et les interfaces de gestion des équipements sur le VLAN 60. [Plan M3](M3-choix-solutions.md#proposition-darchitecture-réseau-liée-à-ces-choix)

Les scripts et la recette utilisent déjà `DC-01`, `PC-01`, `WEB-01` et `SUP-01`. Ces noms servent à l’intégration et correspondent aux rôles `SRV-DC01`, `PC-WIN01`, `DMZ-WEB01` et `SRV-SUP01` cités dans le [ticket #20](https://github.com/RavenJB/SAE-S7/issues/20#issuecomment-7549490557).

## Raccordement

| Liaison | Configuration cible |
| --- | --- |
| Catalyst ↔ Proxmox | Trunk 802.1Q sur le pont LAN compatible VLAN. Transporter les VLAN 10, 20, 30, 40, 50 et 60. Le Catalyst commute le trafic et utilise le VLAN 60 pour sa gestion. |
| Pont LAN Proxmox ↔ `FW-01` | Une carte virtuelle LAN en trunk, avec les interfaces VLAN dans le pare-feu. Le routage et le filtrage inter-VLAN passent par `FW-01`. |
| Pont LAN Proxmox ↔ autres VM | Attribuer à chaque carte le tag du VLAN de sa machine dans Proxmox. Une VM qui n’utilise qu’un VLAN reçoit son trafic sans tag. |
| `FW-01` ↔ routeur Cisco | Carte virtuelle WAN sur un segment de transit isolé. Pare-feu en `203.0.113.2/29` avec `203.0.113.1` comme passerelle. Routeur en `203.0.113.1/29`. |
| Routeur Cisco ↔ Internet simulé | Interface du routeur en `198.51.100.1/24`. `TEL-01` et `EXT-01` utilisent ce segment, avec `198.51.100.1` comme passerelle. `RTR-01` peut assurer ce rôle lors de l’essai sur un seul hôte. |

Le [premier essai isolé](M10-premier-test-maquette.md) utilise les ponts séparés déjà documentés. Lors du raccordement physique, passer au trunk LAN et conserver un segment WAN séparé. Confirmer les interfaces disponibles et les ports attribués avant de choisir le câblage WAN. La console locale doit rester accessible pour valider la gestion de l’hôte sur le VLAN 60. [Ticket #13](https://github.com/RavenJB/SAE-S7/issues/13) · [Guide réseau Proxmox](https://github.com/proxmox/pve-docs/blob/master/pve-network.adoc) · [Guide Catalyst 3750](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst3750/software/release/15-0_2_se/configuration/guide/scg3750/swvlan.html) · [Interfaces VLAN pfSense](https://docs.netgate.com/pfsense/en/latest/vlan/configuration.html)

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

Avant l’intégration des services, relever les ports physiques avec l’équipe enseignante, vérifier le passage des VLAN entre le Catalyst et l’hôte, puis rejouer le premier essai. Après la revue du plan par l’équipe, aligner l’inventaire et les réglages des VM sur les adresses ci-dessus. Consigner les résultats et les traces dans le [cahier de recette M10](M10-cahier-de-recette.md).
