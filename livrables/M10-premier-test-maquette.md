# M10 – Fiche du premier test de la maquette

Configuration proposée pour le [premier scénario](../docs/maquette-et-tests.md#premier-scénario-à-reproduire). Utiliser trois réseaux virtuels isolés et des comptes fictifs. Le pare-feu sert de passerelle entre les VLAN.

## Adressage et rôles

Domaine AD proposé `ad.valdore-services.fr` (NetBIOS `VALDORE`). `DC-01` héberge AD DS et le DNS de la zone. Son client DNS pointe vers sa propre adresse.

| VLAN | Sous-réseau | Pare-feu | Machine et configuration |
| --- | --- | --- | --- |
| 10 · Utilisateurs | `10.20.10.0/24` | `10.20.10.1` | `PC-01` (Windows 11 Pro) reçoit un bail du pare-feu dans la plage `10.20.10.50` à `10.20.10.199`, avec `10.20.10.1` comme passerelle et `10.20.20.10` comme DNS. |
| 20 · Serveurs | `10.20.20.0/24` | `10.20.20.1` | `DC-01` (Windows Server) utilise l’adresse fixe `10.20.20.10` et la passerelle `10.20.20.1`. |
| 40 · Administration | `10.20.40.0/27` | `10.20.40.1` | Pour le contrôle d’administration, raccorder temporairement `PC-01` à ce VLAN et lui attribuer `10.20.40.10/27`. |

## Flux autorisés

- `PC-01` → pare-feu sur le VLAN 10 pour DHCP (UDP client `68`, serveur `67`, avec réponse en sens inverse).
- VLAN 10 → `DC-01` uniquement pour DNS et AD. Autoriser `53`, `88`, `389` et `464` en TCP/UDP, `123` en UDP, `135`, `445` et `49152–65535` en TCP pour la jonction et l’ouverture de session sur des versions Windows récentes. [Ports AD selon Microsoft](https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/config-firewall-for-ad-domains-and-trusts)
- VLAN 40 → `10.20.40.1` en HTTPS (`443/TCP`), avec un compte d’administration nominatif. Refuser et journaliser l’accès à l’administration du pare-feu depuis le VLAN 10. Bloquer les autres flux par défaut. Avec pfSense CE, affecter `LAN` à l’administration et remplacer les règles permissives par défaut. [Règle anti-verrouillage pfSense](https://docs.netgate.com/pfsense/en/latest/config/advanced-admin.html#anti-lockout)

## Résultats attendus et preuves

| Action | Résultat attendu et preuve à conserver |
| --- | --- |
| Ouvrir `https://10.20.40.1` depuis le VLAN 40. | Interface accessible. Conserver une capture après connexion. |
| Rebrancher `PC-01` sur le VLAN 10 et réactiver le DHCP. | `ipconfig /all` montre un bail dans la plage prévue, la passerelle et le DNS attendus. |
| Exécuter `Resolve-DnsName dc-01.ad.valdore-services.fr`. | Le nom renvoie `10.20.20.10`. Conserver la sortie. |
| Créer le compte standard `test.m10` dans AD. Joindre le poste au domaine avec un compte autorisé, redémarrer et ouvrir une session avec `test.m10`. | `whoami` affiche `valdore\test.m10`. Conserver la sortie. |
| Tester `Test-NetConnection 10.20.40.1 -Port 443` depuis le VLAN 10. | `TcpTestSucceeded` vaut `False`. Conserver la sortie et le blocage dans le journal du pare-feu. |

Source dans le sujet · [§5.11 — Plan de déploiement et cahier de recette](../docs/SAE_Cyber_Valdore_Services.md#511-mission-m10--planifier-déployer-et-recetter-bc-43) et [§4.4 — Critères de validation](../docs/SAE_Cyber_Valdore_Services.md#44-critères-de-validation).

## Cahier de recette réseau du 9 décembre 2026

Les trois contrôles ci-dessous ont été exécutés dans Cisco Packet Tracer 9.0.1 sur la [maquette Valdoré Services](Valdore-Services.pkt), version `b07cc8c`. La recette sur les VM, notamment la jonction au domaine et le contrôle de l’interface d’administration du pare-feu, reste à réaliser.

| Test et procédure | Résultat attendu | Résultat observé | Verdict |
| --- | --- | --- | --- |
| **DHCP** · Sur `PC-WINDOWS` (VLAN 10), ouvrir *Desktop → IP Configuration* et relever les paramètres en mode DHCP. | Adresse de `10.20.10.50` à `10.20.10.199`, masque `/24`, passerelle `10.20.10.1`, DNS `10.20.20.10`. | Adresse `10.20.10.50`, masque `255.255.255.0`, passerelle et DNS conformes. | Réussi |
| **HTTPS public** · Depuis le navigateur de `CLIENT-EXTERNE`, ouvrir `https://www.valdore-services.fr`. | Le nom public permet de joindre le serveur web de la DMZ en HTTPS. | Le navigateur affiche la page « Packet Tracer 5.x » à l’URL demandée. | Réussi |
| **Filtrage inter-VLAN** · Envoyer un paquet ICMP au NAS (`10.20.50.10`, VLAN 50) depuis `PC-ADMIN` (VLAN 40), puis depuis `PC-LINUX` (VLAN 10). Répéter depuis chaque poste. | Le NAS répond à l’administration. Le ping depuis le VLAN utilisateurs échoue. | Dans l’ordre de la capture, les paquets 0 et 2 de l’administration échouent puis réussissent respectivement. Les paquets 1 et 3 du poste utilisateur échouent tous les deux. | Réussi au second essai pour l’administration, blocage observé aux deux essais pour les utilisateurs |

### Captures des essais

![PC-WINDOWS en mode DHCP avec son adresse, son masque, sa passerelle et son DNS](preuves-m10/01-dhcp.png)

![Page HTTPS du site public affichée sur CLIENT-EXTERNE](preuves-m10/02-https.png)

![Quatre essais ICMP vers le NAS dans la liste des événements Packet Tracer](preuves-m10/03-filtrage.png)
