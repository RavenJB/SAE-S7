# Configuration de `FW-01` dans pfSense CE

Utiliser la console et le configurateur Web de la VM du SAE. L’installateur Netgate actuel télécharge pfSense CE en ligne. Faire l’installation sur une connexion autorisée, ou demander une image CE déjà installée. Une fois l’installation terminée, remettre les cartes sur les réseaux internes créés par le script avant de démarrer la maquette. [Installation Netgate](https://docs.netgate.com/pfsense/en/latest/install/install-pfsense.html)

## Affecter les interfaces

Dans la console de pfSense, associer les cartes par ordre et par adresse MAC. Les réseaux ci-dessous portent par défaut le préfixe `SAE-S7-`. Le script VMware les raccorde à des segments LAN isolés.

| Carte de la VM | Segment LAN | Interface pfSense | IPv4 statique |
| --- | --- | --- | --- |
| 1 | `WAN` | `WAN` | `203.0.113.2/29`, passerelle `203.0.113.1` avec `RTR-01` |
| 2 | `ADM` | `LAN` | `10.20.40.1/27` |
| 3 | `UTIL` | `OPT1`, renommer `UTIL` | `10.20.10.1/24` |
| 4 | `SRV` | `OPT2`, renommer `SRV` | `10.20.20.1/24` |
| 5 | `DMZ` | `OPT3`, renommer `DMZ` | `10.20.30.1/24` |

Dans le profil `Socle`, la passerelle WAN reste vide et le segment `WAN` reste isolé. Pour le profil `Complet`, `RTR-01` et les clients externes utilisent uniquement les réseaux documentaires du sujet. Les VLAN 802.1Q seront configurés sur le Catalyst lors de l’intégration physique. [Affectation des interfaces pfSense](https://docs.netgate.com/pfsense/en/latest/install/assign-interfaces.html)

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

La configuration M10 laisse le WAN sans redirection entrante. Le profil `Complet` ajoute les VM et leurs réseaux. Les ouvertures de flux par service, OpenVPN, le DNS public simulé et les redirections WAN se configurent lors de l’intégration de leurs services. Exporter ensuite la configuration depuis **Diagnostics → Backup & Restore** pour pouvoir la réappliquer à la même version. Stocker l’export avec les secrets hors du dépôt, garder uniquement une version expurgée sous Git. [Sauvegarde pfSense](https://docs.netgate.com/pfsense/en/latest/backup/backup.html)
