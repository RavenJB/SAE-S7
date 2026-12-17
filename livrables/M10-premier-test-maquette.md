# M10 – Fiche du premier test de la maquette

Le [premier test M10](../docs/maquette-et-tests.md#premier-scénario-à-reproduire) reprend les zones utilisateurs, serveurs et administration de la [maquette Packet Tracer](Valdore-Services.pkt). Sur le rig `1476` sous Proxmox VE, `FW-01` route et filtre les échanges entre ces zones. L’essai utilise des réseaux virtuels isolés et des comptes fictifs.

## Adressage et rôles

`DC-01` désigne le rôle AD DS et DNS du domaine `ad.valdore-services.fr` (NetBIOS `VALDORE`). Il est assuré par `serveur-34`, dont le nom Windows est `Serv2K-25-HP`. Configure `10.20.20.10` comme DNS sur le serveur et distribue cette même adresse à `PC-01` (Windows 11 Pro) par DHCP.

### Correspondance entre Packet Tracer et Proxmox

| VM ou interface | Équipement Packet Tracer | VLAN ou segment | IPv4 et préfixe | Passerelle par défaut | Raccordement du profil `Socle` |
| --- | --- | --- | --- | --- | --- |
| `FW-01` · WAN | `FW-SITE-IOS` | Liaison vers `R-OPERATEUR` | `203.0.113.2/29` | Aucune pour l’essai isolé | `vmbr90` |
| `FW-01` · ADM (`LAN` sur pfSense) | `FW-SITE-IOS` | 40 · Administration | `10.20.40.1/27` | Aucune | `vmbr0`, tag 40 |
| `FW-01` · UTIL | `FW-SITE-IOS` | 10 · Utilisateurs | `10.20.10.1/24` | Aucune | `vmbr0`, tag 10 |
| `FW-01` · SRV | `FW-SITE-IOS` | 20 · Serveurs | `10.20.20.1/24` | Aucune | `vmbr0`, tag 20 |
| `FW-01` · DMZ (hors premier essai) | `FW-SITE-IOS` | 30 · DMZ | `10.20.30.1/27` dans le plan cible | Aucune | VLAN 30 sur le trunk du profil `Complet` |
| `ADM-01` | `PC-ADMIN` | 40 · Administration | `10.20.40.10/27` | Aucune pour l’accès local au pare-feu | `vmbr0`, tag 40 |
| `serveur-34` (`DC-01`) | `DC-01-DNS` | 20 · Serveurs | `10.20.20.10/24` | `10.20.20.1` | Port d’accès VLAN 20 du Catalyst |
| `PC-01` | `PC-WINDOWS` | 10 · Utilisateurs | DHCP de `10.20.10.50` à `10.20.10.199`, en `/24` | `10.20.10.1` via DHCP | `vmbr0`, tag 10 |

Sur le pont `vmbr0` compatible VLAN, donne à chaque carte interne du profil `Socle` le tag indiqué dans le tableau. Les VM reçoivent le trafic sans étiquette. `vmbr90` isole le WAN. Avec le routeur simulé, la passerelle WAN devient `203.0.113.1` et `vmbr91` porte l’Internet simulé. Les deux ponts externes à la zone LAN restent sans port physique ni adresse IP globale.

L’accès au contrôleur physique nécessite le transport du VLAN 20 entre `nic0` et le Catalyst. Le [ticket #29](https://github.com/RavenJB/SAE-S7/issues/29) couvre ce contrôle. Un test entre deux VM sur le même pont ne suffit pas à le valider. Tout accès au réseau de l’établissement ou à Internet requiert l’accord de l’équipe enseignante.

Utilise `ADM-01` pour ouvrir l’interface du pare-feu. Si elle est indisponible, bascule temporairement la carte de `PC-01` sur le tag 40 de `vmbr0` et configure `10.20.40.10/27`. Rétablis le tag 10 et le DHCP avant la jonction au domaine.

Une fois les VM installées, suis le [démarrage rapide sur Proxmox](M10-vms/README.md#démarrage-rapide-sur-proxmox) pour configurer les systèmes invités. Le [plan réseau d’intégration](M10-plan-reseau.md) prévoit ensuite la DMZ en `/27` et reprend le NAS du VLAN 50 testé dans Packet Tracer. Applique ces réglages après la revue d’équipe. [Fiche pfSense pour l’essai isolé](M10-vms/pfSense-CE.md)

## Flux autorisés

- Active le DHCP sur le VLAN 10. Le client utilise le port UDP `68` et le pare-feu le port UDP `67`.
- Depuis le VLAN 10, ouvre uniquement les ports DNS et AD vers `DC-01` pour joindre le domaine et ouvrir une session. Autorise `53`, `88`, `389` et `464` en TCP/UDP, `123` en UDP, ainsi que `135`, `445` et `49152–65535` en TCP. [Ports AD selon Microsoft](https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/config-firewall-for-ad-domains-and-trusts)
- Depuis le VLAN 40, autorise l’administration en HTTPS (`443/TCP`) sur `10.20.40.1` avec un compte nominatif. Depuis le VLAN 10, bloque cet accès et enregistre le refus dans le journal. Garde le refus par défaut pour les autres flux. Avec pfSense CE, affecte `LAN` à l’administration et remplace les règles permissives par défaut. [Règle anti-verrouillage pfSense](https://docs.netgate.com/pfsense/en/latest/config/advanced-admin.html#anti-lockout)

## Résultats attendus et preuves

Ces contrôles restent à exécuter sur Proxmox.

| Action | Résultat attendu et preuve à conserver |
| --- | --- |
| Ouvrir `https://10.20.40.1` depuis le VLAN 40. | L’interface s’ouvre. Conserver une capture après connexion. |
| Démarrer `PC-01` en DHCP sur `vmbr0`, tag 10. | Conserver la sortie de `ipconfig /all` avec un bail dans la plage prévue, la passerelle `10.20.10.1` et le DNS `10.20.20.10`. |
| Exécuter `Resolve-DnsName Serv2K-25-HP.ad.valdore-services.fr`. | Le nom renvoie `10.20.20.10`. Conserver la sortie. |
| Créer le compte standard `test.m10` dans AD. Joindre le poste au domaine avec un compte autorisé, redémarrer et ouvrir une session avec `test.m10`. | `whoami` affiche `valdore\test.m10`. Conserver la sortie. |
| Tester `Test-NetConnection 10.20.40.1 -Port 443` depuis le VLAN 10. | `TcpTestSucceeded` vaut `False`. Conserver la sortie et le blocage dans le journal du pare-feu. |

Le [cahier de recette M10](M10-cahier-de-recette.md) couvre les dix [scénarios de validation (§4.4)](../docs/SAE_Cyber_Valdore_Services.md#44-critères-de-validation). Le cahier des charges précise les [livrables de M10 (§5.11)](../docs/SAE_Cyber_Valdore_Services.md#511-mission-m10--planifier-déployer-et-recetter-bc-43).

## Cahier de recette réseau du 9 décembre 2026

Le 9 décembre, l’équipe a réalisé les essais DHCP, HTTPS et filtrage dans Cisco Packet Tracer 9.0.1 sur la [maquette Valdoré Services](Valdore-Services.pkt), version `b07cc8c`.

| Test et procédure | Résultat attendu | Résultat observé | Verdict |
| --- | --- | --- | --- |
| DHCP. Sur `PC-WINDOWS` (VLAN 10), ouvrir *Desktop → IP Configuration* et relever les paramètres en mode DHCP. | Adresse de `10.20.10.50` à `10.20.10.199`, masque `/24`, passerelle `10.20.10.1`, DNS `10.20.20.10`. | Le poste reçoit `10.20.10.50` avec le masque `255.255.255.0`, la passerelle et le DNS attendus. | Réussi |
| HTTPS public. Depuis `CLIENT-EXTERNE`, ouvrir `https://www.valdore-services.fr`. | Le nom public mène au serveur web de la DMZ en HTTPS. | Le navigateur affiche la page « Packet Tracer 5.x » à l’adresse demandée. | Réussi |
| Filtrage inter-VLAN. Tester deux pings vers le NAS (`10.20.50.10`, VLAN 50) depuis chacun des postes `PC-ADMIN` (VLAN 40) et `PC-LINUX` (VLAN 10). | Le NAS répond à `PC-ADMIN`. Le ping depuis `PC-LINUX` échoue. | Le premier ping de `PC-ADMIN` échoue (paquet 0), puis le second passe (paquet 2). Les deux pings de `PC-LINUX` échouent (paquets 1 et 3). | Accès admin confirmé au second essai. Utilisateurs bloqués aux deux essais. |

### Captures des essais

![PC-WINDOWS en mode DHCP avec son adresse, son masque, sa passerelle et son DNS](preuves-m10/01-dhcp.png)

![Page HTTPS du site public affichée sur CLIENT-EXTERNE](preuves-m10/02-https.png)

![Quatre essais ICMP vers le NAS dans la liste des événements Packet Tracer](preuves-m10/03-filtrage.png)
