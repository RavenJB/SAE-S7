# Configuration de `FW-01` dans pfSense CE

> **Remplacée.** Depuis le 17 décembre 2026, `FW-01` utilise OPNsense ([ADR-0001](../../docs/adr/ADR-0001-pare-feu.md)). Suivre la [fiche OPNsense](OPNsense.md). Cette fiche reste la trace du premier essai isolé.

Utiliser la console et le configurateur Web de la VM du SAE. L’installateur Netgate actuel télécharge pfSense CE en ligne. Faire l’installation sur une connexion autorisée, ou demander une image CE déjà installée. Une fois l’installation terminée, raccorder les cartes aux réseaux isolés avant de démarrer la maquette. [Installation Netgate](https://docs.netgate.com/pfsense/en/latest/install/install-pfsense.html)

## Affecter les interfaces

Pour le premier essai, associer les cartes par ordre et adresse MAC. Sur VMware et VirtualBox, les segments portent par défaut le préfixe `SAE-S7-`. Sur le rig, la carte WAN utilise `vmbr90` sans tag. Les cartes ADM, UTIL et SRV du profil `Socle` utilisent `vmbr0` avec les tags 40, 10 et 20 côté Proxmox. Elles reçoivent du trafic sans étiquette dans pfSense. [Fiche du premier essai](../M10-premier-test-maquette.md#correspondance-entre-packet-tracer-et-proxmox)

Le tableau décrit le montage par cartes distinctes. Sur Proxmox, le profil `Complet` utilise seulement deux cartes, WAN et trunk LAN. Suivre alors la [procédure d’intégration](#intégrer-les-autres-vlan).

| Carte de la VM | Segment LAN | Interface pfSense | IPv4 statique |
| --- | --- | --- | --- |
| 1 | `WAN` | `WAN` | `203.0.113.2/29`, passerelle `203.0.113.1` avec `RTR-01` |
| 2 | `ADM` | `LAN` | `10.20.40.1/27` |
| 3 | `UTIL` | `OPT1`, renommer `UTIL` | `10.20.10.1/24` |
| 4 | `SRV` | `OPT2`, renommer `SRV` | `10.20.20.1/24` |
| 5, hors premier essai Proxmox | `DMZ` | `OPT3`, renommer `DMZ` | `10.20.30.1/27` |
| 6, profil `Complet` | `BAK` | `OPT4`, renommer `BAK` | `10.20.50.1/27` |
| 7, profil `Complet` | `GEST` | `OPT5`, renommer `GEST` | `10.20.60.1/27` |

Dans le profil `Socle`, la passerelle WAN reste vide et le segment `WAN` reste isolé. Sur Proxmox, les quatre premières cartes suffisent pour cet essai. Avec le profil `Complet`, `RTR-01` et les clients externes utilisent les réseaux de l’Internet simulé. [Affectation des interfaces pfSense](https://docs.netgate.com/pfsense/en/latest/install/assign-interfaces.html)

## DHCP et filtrage du premier test

1. Depuis `ADM-01` (`10.20.40.10/27`), ouvrir `https://10.20.40.1`. Configurer un compte administrateur nominatif avec un mot de passe de maquette. Laisser le configurateur Web sur HTTPS. Conserver l’accès d’administration depuis `LAN`.
2. Dans **Services → DHCP Server**, activer le DHCP sur `UTIL` avec la plage `10.20.10.50` à `10.20.10.199`, le routeur `10.20.10.1`, le serveur DNS unique `10.20.20.10` et le domaine `ad.valdore-services.fr`. Garder les autres segments en adressage statique pour cet essai. [DHCP pfSense](https://docs.netgate.com/pfsense/en/latest/services/dhcp/)
3. Créer l’alias hôte `DC_M10` pour `10.20.20.10`. Créer les alias de ports `AD_TCP` (`53`, `88`, `135`, `389`, `445`, `464`, `49152:65535`) et `AD_UDP` (`53`, `88`, `123`, `389`, `464`). [Alias pfSense](https://docs.netgate.com/pfsense/en/latest/firewall/aliases-config.html) · [Ports Microsoft AD DS](https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/config-firewall-for-ad-domains-and-trusts)
4. Appliquer les règles ci-dessous sur l’interface d’entrée, dans l’ordre indiqué. Remplacer les règles `LAN → any` par les flux nécessaires à l’administration de l’essai. Laisser le refus implicite pour les flux restants. Vérifier l’accès depuis `ADM-01` avant de fermer la session Web. [Règles pfSense](https://docs.netgate.com/pfsense/en/latest/firewall/configure.html)

| Interface | Action | Source | Destination | Protocole et port |
| --- | --- | --- | --- | --- |
| `UTIL` | Bloquer et journaliser | `UTIL net` | `LAN address` | TCP `443` |
| `UTIL` | Autoriser | `UTIL net` | `DC_M10` | TCP `AD_TCP` |
| `UTIL` | Autoriser | `UTIL net` | `DC_M10` | UDP `AD_UDP` |
| `LAN` | Autoriser | `10.20.40.10` | `LAN address` | TCP `443` |

Le premier essai laisse le WAN sans redirection entrante. Exporter la configuration depuis **Diagnostics → Backup & Restore** avant de passer à l’intégration. Stocker l’export avec les secrets hors du dépôt et versionner uniquement une copie expurgée. [Sauvegarde pfSense](https://docs.netgate.com/pfsense/en/latest/backup/backup.html)

## Intégrer les autres VLAN

Sur Proxmox raccordé au Catalyst, conserver une carte WAN séparée et créer les VLAN 10, 20, 30, 40, 50 et 60 sur la carte LAN en trunk. Affecter `LAN` au VLAN 40 d’administration et `UTIL` au VLAN 10. Les passerelles sont celles du [plan réseau](../M10-plan-reseau.md#vlan-et-adresses). [Interfaces VLAN pfSense](https://docs.netgate.com/pfsense/en/latest/vlan/configuration.html)

Sur `UTIL`, garder la plage DHCP dynamique `10.20.10.50` à `10.20.10.199`. Ajouter une attribution fixe de `10.20.10.11` pour l’adresse MAC de `LINUX-01`. Le poste Linux conserve ainsi l’adresse de Packet Tracer tout en obtenant sa configuration par DHCP. [Attributions DHCP statiques](https://docs.netgate.com/pfsense/en/latest/services/dhcp/ipv4.html#static-mappings)

Lors de la publication HTTPS simulée, configurer `www.valdore-services.fr` à `10.20.30.10` côté DNS interne et à `203.0.113.2` sur `DNS-EXT-01`. Ouvrir les flux et les redirections à mesure que les services correspondants sont prêts.
