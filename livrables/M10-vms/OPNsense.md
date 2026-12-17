# Configuration de `FW-01` dans OPNsense

`FW-01` route et filtre les échanges entre les VLAN, traduit les adresses vers l’Internet simulé et publie les services de la DMZ (R4, Q1, Q2, Q3, Q7). OPNsense 26.7 remplace pfSense CE depuis l’[ADR-0001](../../docs/adr/ADR-0001-pare-feu.md). Cette fiche correspond à la [tâche 14](https://github.com/RavenJB/SAE-S7/issues/31). Les adresses suivent le [plan réseau](../M10-plan-reseau.md#vlan-et-adresses).

Les chemins de menu sont ceux de la version 26.7. Les règles de pare-feu utilisent l’interface par défaut **Firewall ‣ Rules**. [Règles OPNsense](https://docs.opnsense.org/manual/firewall.html)

## Prérequis

- Proxmox est prêt, avec `vmbr0` compatible VLAN pour le trunk et `vmbr90` pour le transit WAN ([#27](https://github.com/RavenJB/SAE-S7/issues/27)).
- `vmbr90` a pour port la deuxième carte physique du rig, sans adresse IP. Cette carte est reliée par un câble dédié au routeur Cisco physique, hors du trunk et du Catalyst. Repérer son nom avec `ip -br link` sur l’hôte. Sans deuxième carte, ajouter un adaptateur USB-Ethernet.
- Le Catalyst transporte les VLAN 10 à 60 sur le trunk du rig ([#29](https://github.com/RavenJB/SAE-S7/issues/29)).
- Le routeur Cisco répond en `203.0.113.1` sur ce câble ([#30](https://github.com/RavenJB/SAE-S7/issues/30)). La VM Debian `RTR-01` ne le remplace que pour un essai sur un seul hôte, avec `vmbr90` sans port physique.
- La gestion de Proxmox passe sur `vmbr0.60` et le trunk passe en VLAN natif 999 avant l’affectation du VLAN 60 à `FW-01`. Sinon, le trafic non étiqueté de Proxmox et le VLAN 60 étiqueté du pare-feu se mélangent sur le trunk. OPNsense déconseille ce mélange. [État de la maquette, étape 4](../M10-etat-maquette.md) · [VLAN OPNsense](https://docs.opnsense.org/manual/how-tos/vlan_and_lagg.html)
- L’ISO complète `dvd` d’OPNsense 26.7 est chargée dans le stockage ISO de Proxmox. Elle contient l’installateur et s’installe sans réseau. Vérifier sa somme SHA-256 avec la valeur publiée. [Installation](https://docs.opnsense.org/manual/install.html)

## Créer la VM

Reprendre les ressources de l’[inventaire](machines.conf) : 2 vCPU, 4 096 Mio de RAM et 16 Gio de disque. Avec 2 048 Mio, l’installateur d’OPNsense 26.7 avertit que la copie du système sur le disque demande au moins 3 000 Mo de RAM. Relever la mémoire utilisée une fois OpenVPN en service.

| Carte Proxmox | Pont | Tag | Rôle dans OPNsense |
| --- | --- | --- | --- |
| `net0`, VirtIO | `vmbr90` | aucun | `WAN` |
| `net1`, VirtIO | `vmbr0` | aucun | Parent des VLAN, laissé non affecté |

Décocher le pare-feu Proxmox sur les deux cartes. Relever leurs adresses MAC dans l’onglet **Matériel**. Dans OPNsense, elles apparaissent sous les noms `vtnet0` et `vtnet1`.

## Installer

1. Démarrer sur l’ISO et se connecter en `installer` avec le mot de passe `opnsense`.
2. Choisir le clavier, l’installation UFS ou ZFS, puis le disque de la VM.
3. À l’étape **Root Password**, saisir un mot de passe propre à `FW-01`, généré pour la maquette et conservé hors du dépôt. Aucun mot de passe par défaut ne doit rester en place (Q5).
4. Terminer l’installation, retirer l’ISO et redémarrer.

## Affecter les interfaces

À la console, l’option `1) Assign interfaces` affecte `WAN` à `vtnet0`. Elle crée aussi le VLAN 40 sur `vtnet1` et l’affecte à `LAN`. L’option `2) Set interface IP address` donne ensuite `10.20.40.1/27` à `LAN` et `203.0.113.2/29` à `WAN`, avec `203.0.113.1` comme passerelle. Refuser le serveur DHCP proposé sur `LAN`.

Depuis `ADM-01` (VLAN 40, `10.20.40.10`), ouvrir `https://10.20.40.1`. Créer les autres VLAN dans **Interfaces ‣ Devices ‣ VLAN**, avec `vtnet1` comme parent. Les affecter ensuite dans **Interfaces ‣ Assignments**. Chaque interface reçoit une adresse IPv4 statique.

| VLAN | Périphérique | Interface | Description | IPv4 |
| --- | --- | --- | --- | --- |
| — | `vtnet0` | `WAN` | Transit vers le routeur Cisco | `203.0.113.2/29`, passerelle `203.0.113.1` |
| 40 | `vlan0.40` | `LAN` | `ADM` | `10.20.40.1/27` |
| 10 | `vlan0.10` | `OPT1` | `UTIL` | `10.20.10.1/24` |
| 20 | `vlan0.20` | `OPT2` | `SRV` | `10.20.20.1/24` |
| 30 | `vlan0.30` | `OPT3` | `DMZ` | `10.20.30.1/27` |
| 50 | `vlan0.50` | `OPT4` | `BAK` | `10.20.50.1/27` |
| 60 | `vlan0.60` | `OPT5` | `GEST` | `10.20.60.1/27` |

Sur `WAN`, garder **Block private networks** et **Block bogon networks** cochés. Le transit `203.0.113.0/29` est un réseau de documentation : si OPNsense le classe parmi les bogons, décocher seulement le blocage des bogons et le noter dans la recette.

## Sécuriser l’administration

1. Dans **System ‣ Access ‣ Groups**, créer le groupe `admins-fw` avec le privilège **All pages**. Créer ensuite un compte nominatif par membre de l’équipe informatique dans **System ‣ Access ‣ Users**, sur le modèle `prenom.nom-adm`. Chacun choisit son mot de passe selon la politique de la tâche 17. Ces comptes restent distincts des comptes d’usage courant (Q3). [Utilisateurs](https://docs.opnsense.org/manual/users.html)
2. Dans **System ‣ Access ‣ Servers**, sur `Local Database`, imposer la longueur minimale et la complexité de la politique de mots de passe (Q5).
3. Dans **System ‣ Settings ‣ Administration**, garder le protocole HTTPS, activer la redirection HTTP et limiter **Listen interfaces** à `LAN`. Laisser le serveur SSH désactivé. Si l’équipe l’active, limiter son écoute à `LAN`, refuser la connexion de `root` et refuser les mots de passe au profit des clés. [Administration](https://docs.opnsense.org/manual/settingsmenu.html)
4. Se connecter ensuite avec un compte nominatif. Réserver `root` à la console de secours.
5. Après avoir créé et testé la règle `ADM` ci-dessous, cocher **Disable anti-lockout** dans **Firewall ‣ Settings ‣ Advanced**. L’accès à l’interface ne dépend alors plus que des règles écrites.
6. Dans **System ‣ Settings ‣ General**, renseigner le nom `fw-01`, le domaine `ad.valdore-services.fr` et le DNS `10.20.20.10`. Dans **Services ‣ Network Time**, utiliser la source de temps de la tâche 19 (Q7).

## Alias

Créer les alias dans **Firewall ‣ Aliases**. Les règles restent lisibles et suivent la matrice des flux.

| Alias | Type | Contenu |
| --- | --- | --- |
| `DC_01` | Host | `10.20.20.10` |
| `FIC_01` | Host | `10.20.20.21` |
| `DB_01` | Host | `10.20.20.20` |
| `SUP_01` | Host | `10.20.20.40` |
| `WEB_01` | Host | `10.20.30.10` |
| `MAIL_01` | Host | `10.20.30.20` |
| `ADM_01` | Host | `10.20.40.10` |
| `BAK_01` | Host | `10.20.50.11` |
| `SERVEURS_SAUVEGARDES` | Host | `10.20.20.10`, `10.20.20.20`, `10.20.20.21`, `10.20.30.10`, `10.20.30.20` |
| `RESEAUX_INTERNES` | Network | `10.20.0.0/16` |
| `AD_TCP` | Port | `53`, `88`, `135`, `389`, `445`, `464`, `636`, `3268`, `3269`, `49152:65535` |
| `AD_UDP` | Port | `53`, `88`, `123`, `389`, `464` |
| `MAIL_CLIENT` | Port | `443`, `587`, `993` |
| `ZABBIX_AGENT` | Port | `10050` |
| `PORTS_ADMIN` | Port | `22`, `443`, `3389` |
| `PORTS_ADMIN_GEST` | Port | `22`, `443`, `8006` |

Les ports AD suivent la [liste Microsoft](https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/config-firewall-for-ad-domains-and-trusts). `ZABBIX_AGENT` correspond au port par défaut de l’agent Zabbix ([ADR-0004](../../docs/adr/ADR-0004-supervision.md)).

## Règles de filtrage

OPNsense bloque tout ce qui n’est pas autorisé. Dans **Firewall ‣ Settings ‣ Advanced**, garder **Default block** coché : les refus implicites sont journalisés. Supprimer la règle par défaut `LAN → any`. Les règles s’appliquent sur l’interface d’entrée, dans l’ordre du tableau. Cocher **Log** sur chaque règle de blocage. [Journaux](https://docs.opnsense.org/manual/logging_firewall.html)

Les flux en service dès la tâche 14 sont actifs. Les autres règles sont créées désactivées avec la mention `À activer : tâche NN`, puis activées quand le service est prêt. Les ports encore ouverts dans la matrice restent à fixer dans la tâche du service.

| # | Interface | Action | Source | Destination | Protocole et port | État |
| --- | --- | --- | --- | --- | --- | --- |
| A1 | `LAN` | Autoriser | `ADM_01` | `LAN address` | TCP `443` | Actif |
| A2 | `LAN` | Autoriser | `ADM_01` | `GEST net` | TCP `PORTS_ADMIN_GEST` | Actif |
| A3 | `LAN` | Autoriser | `ADM_01` | `RESEAUX_INTERNES` | TCP `PORTS_ADMIN` | Actif |
| A4 | `LAN` | Autoriser | `ADM net` | `DC_01` | TCP `AD_TCP`, UDP `AD_UDP` | Actif |
| U1 | `UTIL` | Bloquer et journaliser | `UTIL net` | `This Firewall` | tous | Actif |
| U2 | `UTIL` | Autoriser | `UTIL net` | `DC_01` | TCP `AD_TCP`, UDP `AD_UDP` | Actif |
| U3 | `UTIL` | Autoriser | `UTIL net` | `FIC_01` | Partage retenu | À activer : tâche 22 |
| U4 | `UTIL` | Autoriser | `UTIL net` | `MAIL_01` | TCP `MAIL_CLIENT` | À activer : tâche 23 |
| U5 | `UTIL` | Autoriser | `UTIL net` | Proxy de navigation | Port du proxy | À activer : tâche 28 |
| U6 | `UTIL` | Bloquer et journaliser | `UTIL net` | `RESEAUX_INTERNES` | tous | Actif |
| S1 | `SRV` | Autoriser | `DC_01` | `!RESEAUX_INTERNES` | TCP/UDP `53`, UDP `123` | Actif |
| S2 | `SRV` | Autoriser | `SUP_01` | `RESEAUX_INTERNES` | TCP `ZABBIX_AGENT`, ICMP | À activer : tâche de supervision |
| S3 | `SRV` | Autoriser | `SERVEURS_SAUVEGARDES` | `BAK_01` | Port de rest-server | À activer : tâche 31 |
| D1 | `DMZ` | Autoriser | `WEB_01` | `DB_01` | Port du moteur retenu | À activer : tâche 26 |
| D2 | `DMZ` | Autoriser | `DMZ net` | `DC_01` | TCP/UDP `53` | Actif |
| D3 | `DMZ` | Autoriser | `MAIL_01` | `!RESEAUX_INTERNES` | TCP `25` | À activer : tâche 23 |
| D4 | `DMZ` | Autoriser | `SERVEURS_SAUVEGARDES` | `BAK_01` | Port de rest-server | À activer : tâche 31 |
| D5 | `DMZ` | Bloquer et journaliser | `DMZ net` | `RESEAUX_INTERNES` | tous | Actif |
| G1 | `GEST` | Bloquer et journaliser | `GEST net` | tous | tous | Actif |
| B1 | `BAK` | Bloquer et journaliser | `BAK net` | tous | tous | Actif |

La règle U1 refuse au VLAN 10 l’interface web et SSH de `FW-01`. Le DHCP et le DNS du pare-feu restent servis, car OPNsense ajoute ses propres règles pour les services activés. La règle U6 bloque le VLAN 60, les bases et les autres zones. Les règles G1 et B1 empêchent la gestion et la sauvegarde d’initier des flux. Le refus implicite couvre les zones sans règle.

## NAT et publication

**Source NAT.** Dans **Firewall ‣ NAT ‣ Source NAT**, garder le mode automatique. OPNsense traduit alors toutes les interfaces internes vers `203.0.113.2`. Les règles de filtrage décident ensuite quelles zones sortent. [NAT](https://docs.opnsense.org/manual/nat.html)

**Destination NAT.** Dans **Firewall ‣ NAT ‣ Destination NAT**, créer les redirections sur `WAN`, destination `WAN address`. Choisir **Register rule** pour la règle de filtrage associée. Seuls les services de la DMZ sont publiés (Q2).

| Service | Protocole et port publics | Cible | État |
| --- | --- | --- | --- |
| Site vitrine et extranet | TCP `443` | `WEB_01:443` | À activer : tâche 25 |
| Échange de documents | TCP `443`, même port | `WEB_01:443`, qui relaie le nom d’hôte de l’échange | À activer : tâche 27 |
| SMTP entrant | TCP `25` | `MAIL_01:25` | À activer : tâche 23 |

L’adresse publique unique n’offre qu’un seul port `443`. `WEB_01` distingue donc les sites par leur nom. Si l’[ADR-0007](../../docs/adr/ADR-0007-echange-clients.md) place l’échange sur une VM dédiée, `WEB_01` le relaie en proxy inverse.

**OpenVPN.** OpenVPN tourne sur `FW-01` (**VPN ‣ OpenVPN ‣ Instances**, tâche 29). Il ne passe pas par une redirection : ajouter sur `WAN` une règle `Autoriser`, destination `WAN address`, UDP `1194`. Les règles de l’interface OpenVPN suivent les groupes de salariés de la matrice. [VPN OPNsense](https://docs.opnsense.org/manual/vpnet.html)

## DHCP du VLAN 10

En attendant la tâche 18, servir le VLAN 10 depuis `FW-01`. Dans **Services ‣ Dnsmasq DNS & DHCP ‣ General**, activer le service sur `UTIL`. Dans **DHCP ranges**, créer la plage `10.20.10.50` à `10.20.10.199` avec le domaine `ad.valdore-services.fr`. Dans **DHCP options**, ajouter l’option `dns-server` avec la valeur `10.20.20.10`. Dans **Hosts**, réserver `10.20.10.11` pour l’adresse MAC de `LINUX-01`. [DHCP Dnsmasq](https://docs.opnsense.org/manual/dnsmasq.html)

Une fois la tâche 18 terminée, désactiver Dnsmasq sur `UTIL`. Dans **Services ‣ DHCRelay ‣ Configuration**, relayer `UTIL` vers `DC_01` (`10.20.20.10`). Renouveler le bail de `PC-01` et vérifier dans **Live View** que la règle U1 ne bloque pas les requêtes DHCP. [Relais DHCP](https://docs.opnsense.org/manual/dhcrelay.html)

## Journaux

Le journal en direct se trouve dans **Firewall ‣ Log Files ‣ Live View**. Pour Q7, ajouter dans **System ‣ Settings ‣ Logging**, onglet **Remote**, une destination vers le collecteur retenu, une fois celui-ci en service.

## Exporter et versionner la configuration

1. Dans **System ‣ Configuration ‣ Backups**, télécharger `config.xml` sans mot de passe ni données RRD. Stocker cet export brut hors du dépôt.
2. Sur le poste d’administration, expurger l’export :

   ```powershell
   .\configs\opnsense\Expurger-ConfigOpnsense.ps1 -Source C:\Sauvegardes\config-fw-01.xml -Destination .\configs\opnsense\config-fw-01.xml
   ```

3. Relire le fichier produit, puis le commiter. Le script remplace les mots de passe, les clés privées, les clés OpenVPN, les clés d’API et les secrets par `[EXPURGÉ]`. Il refuse d’écrire la sortie si un motif de secret reste visible. [Configuration versionnée](../../configs/opnsense/README.md)

## Mise en service du 17 décembre 2026

`FW-01` est la VM 105 du rig. Sa configuration expurgée est versionnée dans [`configs/opnsense/config-fw-01.xml`](../../configs/opnsense/config-fw-01.xml).

| Élément | État |
| --- | --- |
| Interfaces | `WAN`, `LAN` (VLAN 40), `UTIL` (10), `SRV` (20), `DMZ` (30) et `BAK` (50) en service. `RTR-01` voit le WAN et `FW-01` joint `DC-01`. |
| VLAN 60 (`GEST`) et règle G1 | En attente du passage de la gestion Proxmox sur `vmbr0.60` et du trunk en VLAN natif 999. |
| Règles | 18 règles créées. U4, S2, D3 et la règle OpenVPN du WAN sont désactivées jusqu’à la mise en service de leur service. U3, U5, S3, D1 et D4 ne sont pas créées : leur port reste à fixer dans la tâche du service. |
| NAT | Source NAT automatique. Les redirections vers la DMZ restent à créer avec leurs services. |
| DHCP | Dnsmasq sert `UTIL`. Ses règles automatiques passent avant la règle U1. |
| Nom et DNS | `fw-01.ad.valdore-services.fr`, résolveur `10.20.20.10`. |
| Certificat de l’interface web | Régénéré le 17 décembre. Empreinte SHA-256 commençant par `4C:84:10:D1`. |

Mesures provisoires à lever :

- `ADM-01` n’existe pas encore. L’administration passe par une adresse temporaire de Proxmox sur le VLAN 40 (`10.20.40.29`, non enregistrée, perdue au redémarrage), avec un tunnel SSH vers `https://localhost:8443`. La règle anti-verrouillage reste donc active. La désactiver après la création d’`ADM-01` et le test de la règle A1.
- SSH est ouvert sur le LAN, par clé uniquement, pour le compte nominatif de configuration. Le sudo sans mot de passe pour `wheel, admins` est provisoire. Remettre **Sudo** sur « Ask password » et retirer la clé de configuration à la fin de la tâche.

Lors de la création des VLAN, la reconfiguration des seules nouvelles interfaces a retiré l’adresse du LAN. Un redémarrage de la VM a tout rétabli. Après la création de VLAN hors de l’interface web, redémarrer `FW-01` ou appliquer chaque interface depuis **Interfaces ‣ Assignments**.

## Recette

| Contrôle | Depuis | Commande ou action | Résultat attendu |
| --- | --- | --- | --- |
| Interface de `FW-01` refusée au VLAN 10 | `PC-01` | `curl -k -m 5 https://10.20.10.1` | Échec de connexion. Refus U1 dans **Live View** |
| VLAN 60 refusé au VLAN 10 | `PC-01` | `Test-NetConnection 10.20.60.3 -Port 8006` | `TcpTestSucceeded : False`. Refus U6 journalisé |
| Bases refusées au VLAN 10 | `PC-01` | `Test-NetConnection 10.20.20.20 -Port <port de la base>` | `False`. Refus U6 journalisé |
| Administration depuis le VLAN 40 | `ADM-01` | Ouvrir `https://10.20.40.1` avec un compte nominatif | Tableau de bord affiché |
| Ports publiés seulement | `TEL-01` | `nmap -Pn -p- 203.0.113.2`, puis `nmap -Pn -sU -p 1194 203.0.113.2` | Seuls les ports publiés du jour apparaissent ouverts |
| Configuration versionnée | Dépôt | `configs/opnsense/config-fw-01.xml` | Aucun mot de passe, aucune clé ni aucun hash en clair |

Conserver les sorties et les captures du journal dans le [cahier de recette M10](../M10-cahier-de-recette.md).

### Recette provisoire du 17 décembre 2026

`PC-01`, `ADM-01` et `TEL-01` n’existaient pas encore. Deux postes de test temporaires ont été créés dans des espaces de noms réseau de Proxmox, puis supprimés après les essais :

- un poste du VLAN 10, qui a obtenu son adresse du DHCP de `FW-01` ;
- un poste de l’Internet simulé en `198.51.100.99`, sur `vmbr91`, derrière `RTR-01`.

| Contrôle | Résultat | Règle relevée dans le journal |
| --- | --- | --- |
| DHCP du VLAN 10 | Bail `10.20.10.141`, passerelle `10.20.10.1`, domaine `ad.valdore-services.fr`, DNS `10.20.20.10` | Règles DHCP automatiques |
| Interface web et SSH de `FW-01` (`10.20.10.1` et `10.20.40.1`, ports 443 et 22), ping de la passerelle | Refusés | U1 |
| Proxmox `10.20.60.3:8006` et Catalyst `10.20.60.2:22` | Refusés | U6 |
| `DB-01` ports 5432 et 3306, `WEB-01` port 443, `DC-01` port 3389 | Refusés | U6 |
| Internet simulé `198.51.100.1:80` | Refusé | Refus par défaut |
| `DC-01` ports 389, 88, 445 et 53 en TCP | Autorisés | U2 |
| `nmap -Pn -p-` sur `203.0.113.2` | 65 535 ports TCP filtrés | Refus par défaut sur le WAN, 92 570 entrées |
| `nmap -sU` sur les ports UDP 53, 123, 161, 500, 1194 et 4500 | Aucune réponse : `open\|filtered` | Refus par défaut sur le WAN, 30 entrées |

Les contrôles depuis `ADM-01` et le contrôle du port OpenVPN ouvert sont à refaire quand ces services seront en place.
