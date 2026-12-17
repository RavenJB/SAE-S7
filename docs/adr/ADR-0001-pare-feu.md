# ADR-0001 – Choisir le pare-feu de la maquette

**Statut** : accepté · **Date de proposition** : 2026-11-26 · **Date de décision** : 2026-12-17

## Contexte et critères décisifs

Le cahier des charges limite le choix à OPNsense et pfSense CE, sans achat. Le pare-feu doit cloisonner les VLAN avec le Catalyst 3750, publier les seuls services prévus, journaliser les accès et fournir OpenVPN aux télétravailleurs (R4–R6, Q1–Q4, Q7). Les ressources allouables restent à confirmer.

La VM `FW-01` s’installe sur le rig n° `1476` (Proxmox VE), dans une maquette isolée des réseaux extérieurs. L’image d’installation doit donc fonctionner sans accès à Internet. [Ticket #31](https://github.com/RavenJB/SAE-S7/issues/31)

## Options étudiées

| Option | Atouts | Limites |
| --- | --- | --- |
| pfSense CE (4,65/5) | Filtrage, NAT, OpenVPN, VLAN et documentation d’exploitation détaillée. | L’installateur Netgate télécharge pfSense CE en ligne pendant l’installation. Il faut une connexion autorisée sur le rig ou une image déjà installée. Netgate publie un minimum d’installation de 1 Go de RAM et 8 Go de disque. |
| OPNsense (4,60/5) | Même couverture fonctionnelle attendue, historique des changements et meilleure note de sécurité et maintenance dans M3. L’image complète `dvd` contient l’installateur et s’installe sans réseau. | Les 4 Go de RAM indiqués par OPNsense correspondent au profil raisonnable pour l’ensemble des fonctions standard. Note de documentation plus basse dans M3. |

## Décision et justification

Déployer **OPNsense 26.7** sur `FW-01`. Le 26 novembre, l’ADR proposait d’évaluer pfSense CE en premier, sous réserve de confirmer l’image disponible. Cette réserve n’est pas levée : l’installateur Netgate a besoin d’un accès en ligne que la maquette isolée n’offre pas. L’ADR prévoyait OPNsense comme alternative dans ce cas.

L’écart de 0,05 point de la matrice M3 ne compense pas cette contrainte d’installation. Les deux produits ont la même note pour le filtrage, le NAT, OpenVPN et les VLAN. OPNsense garde l’avantage en sécurité et maintenance. La branche 26.7 est la seule version maintenue au moment de la décision, avec un correctif 26.7.11 publié le 8 décembre 2026. [Versions OPNsense](https://endoflife.date/opnsense) · [Image 26.7](https://pkg.opnsense.org/releases/26.7/README)

## Conséquences

- Le filtrage entre zones reste centralisé sur `FW-01`, avec les flux autorisés documentés. L’administration est nominative, les journaux sont conservés et la configuration est sauvegardée.
- Un seul pare-feu porte le routage inter-VLAN et le VPN dans la maquette. Son indisponibilité coupe ces accès.
- La fiche pfSense CE du premier essai est remplacée par la [fiche OPNsense](../../livrables/M10-vms/OPNsense.md). Les règles du premier essai sont transposées dans les menus OPNsense.
- La configuration versionnée suit le format `config.xml` d’OPNsense, expurgée de ses secrets avant l’ajout au dépôt.
- `FW-01` reçoit 4 Go de RAM dans l’[inventaire des VM](../../livrables/M10-vms/machines.conf). Avec 2 Go, l’installateur d’OPNsense 26.7 avertit que la copie du système sur le disque demande au moins 3 000 Mo. Le rig dispose de 16 Go. Mesurer la mémoire utilisée une fois les règles, le NAT et OpenVPN en service.

## Validation

Vérifier sur `FW-01` le trunk VLAN, l’isolation des zones, la publication des seuls services prévus, l’export des journaux et les droits du télétravailleur. Ces preuves sont les critères de fin du [ticket #31](https://github.com/RavenJB/SAE-S7/issues/31) et des scénarios du [cahier de recette M10](../../livrables/M10-cahier-de-recette.md). Mesurer le débit OpenVPN en charge dans M4. Rouvrir la décision si OPNsense ne tient pas ces essais avec la mémoire allouable sur le rig.

## Références et décisions liées

- [Matrice M3 du pare-feu](../../livrables/M3-choix-solutions.md#choix-1--pare-feu--opnsense-ou-pfsense-ce) et [architecture réseau proposée](../../livrables/M3-choix-solutions.md#proposition-darchitecture-réseau-liée-à-ces-choix).
- [ADR-0002 – Virtualisation](ADR-0002-virtualisation.md) pour le raccordement des VLAN et [ADR-0004 – Supervision](ADR-0004-supervision.md) pour le suivi du pare-feu.
- [Installation OPNsense](https://docs.opnsense.org/manual/install.html), [dimensionnement OPNsense](https://docs.opnsense.org/manual/hardware.html), [VPN OPNsense](https://docs.opnsense.org/manual/vpnet.html), [installation pfSense CE](https://docs.netgate.com/pfsense/en/latest/install/install-pfsense.html) et [minimums pfSense](https://docs.netgate.com/pfsense/en/latest/hardware/minimum-requirements.html).
