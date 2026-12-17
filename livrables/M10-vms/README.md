# Préparer les VM d’essai du SAE

Le profil `Socle` prépare trois VM sur le rig et s’appuie sur un contrôleur physique distinct. Sur poste, les quatre machines sont virtualisées. Le profil `Complet` ajoute les autres rôles pour l’intégration. Les adresses suivent le [plan réseau d’intégration](../M10-plan-reseau.md) et la [maquette Packet Tracer](../Valdore-Services.pkt). Le pare-feu utilise OPNsense, retenu dans l’[ADR-0001](../../docs/adr/ADR-0001-pare-feu.md). Les choix OpenMediaVault avec Restic, Modoboa et Zabbix restent les propositions M3. [Premier test M10](../M10-premier-test-maquette.md) · [Choix M3](../M3-choix-solutions.md)

Les scripts sont rangés dans [`powershell/`](powershell/) et [`bash/`](bash/). Les trois scripts de création lisent le même inventaire, [`machines.conf`](machines.conf), à la racine du pack.

## Démarrage rapide sur Proxmox

Sur le rig `1476`, le [script de création](bash/Creer-VMs-Proxmox.sh) réserve l’identifiant de `DC-01` et garde le contrôleur hors de Proxmox. Le [serveur physique](#2-contrôleur-de-domaine) doit rejoindre le VLAN 20 via le Catalyst pour la recette. Les VM sont créées éteintes, sans ISO ni modification des ponts, du câblage ou du réseau de gestion.

| Profil | VM | RAM configurée | Disques virtuels hors EFI et TPM | Cartes de FW-01 |
| --- | --- | --- | --- | --- |
| `Socle` | 3, soit FW-01, PC-01 et ADM-01 | 10 Gio | 120 Gio | WAN, ADM, UTIL et SRV |
| `Complet` | 15 | 35 Gio | 476 Gio | WAN et trunk LAN |

La [PR #36](https://github.com/RavenJB/SAE-S7/pull/36) indique 16 Go de RAM et 66 Go sur `local-lvm`. Le provisionnement fin alloue du stockage à mesure des écritures. **Les deux profils dépassent le volume physique en capacité virtuelle.** Examiner l’espace libre avant de créer les VM et surveiller les données et métadonnées du volume avant chaque installation. Démarrer uniquement les services nécessaires. L’aperçu ne confirme pas que les disques tiendront sur le rig.

Depuis `livrables/M10-vms/`, afficher le plan et tester les raccordements hors ligne sous Bash 4 ou ultérieur.

```bash
bash ./bash/Creer-VMs-Proxmox.sh --plan
bash ./bash/Creer-VMs-Proxmox.sh --profil Complet --plan
bash ./bash/Test-Proxmox.sh
```

Le [test](bash/Test-Proxmox.sh) simule les commandes du nœud. Il contrôle les VLAN, les VMID, la conservation de la configuration existante et le refus d’un accès physique aux ponts isolés.

### Raccordement du rig

- `vmbr0` utilise `nic0` et le filtrage VLAN. En profil `Socle`, les cartes internes de `FW-01` portent les tags 40, 10 et 20. `PC-01` utilise le tag 10 et `ADM-01` le tag 40. Proxmox retire les étiquettes avant livraison aux invités.
- En profil `Complet`, la carte `net1` de `FW-01` transporte les VLAN 10, 20, 30, 40, 50 et 60 sur un trunk. Attribuer les VLAN dans le pare-feu. Les autres VM internes reçoivent chacune le tag de leur zone. [Plan réseau](../M10-plan-reseau.md#raccordement)
- La gestion `10.20.60.3/27` passe actuellement sans étiquette sur `vmbr0`. La [PR #39 sur OPNsense](https://github.com/RavenJB/SAE-S7/pull/39) prévoit `vmbr0.60` et un VLAN natif 999 sur le trunk. Garder le trunk du pare-feu hors service jusqu’à validation de cette migration avec [#29](https://github.com/RavenJB/SAE-S7/issues/29). Contrôler aussi le passage du VLAN 20 vers le port d’accès de `serveur-34`.
- `vmbr90` relie le WAN de `FW-01` à `RTR-01`. `vmbr91` relie l’autre carte du routeur aux machines de l’Internet simulé. Ces ponts n’ont ni port physique ni IP globale.

### Création sur le nœud

Copier le dossier `M10-vms/` sur le nœud. Depuis son shell, contrôler le plan, le stockage et les interfaces. L’identifiant 1001 reste libre pour conserver les numéros des VM suivantes. L’option `--vmid-depart` déplace toute la plage.

```bash
bash ./bash/Creer-VMs-Proxmox.sh --profil Socle --stockage local-lvm --verifier
```

Après validation du dimensionnement et des raccordements, exécuter en root sur le nœud dédié.

```bash
bash ./bash/Creer-VMs-Proxmox.sh --profil Socle --stockage local-lvm --appliquer
```

Une relance conserve les VM marquées `sae-s7-m10` si le nom correspond, si `scsi0` existe et si le raccordement des cartes concorde. Un conflit de VMID, de pont ou de VLAN arrête la préparation avant toute création. Le passage de `Socle` à `Complet` exige de revoir les cartes de `FW-01` et de sauvegarder sa configuration. Le script ne recâble aucune VM existante. [Manuel de qm](https://pve.proxmox.com/pve-docs/qm.1.html)

Monter les ISO et installer les systèmes depuis les consoles. Pour Windows 11 Pro, le script prévoit UEFI, Secure Boot et TPM 2.0. Prévoir aussi les pilotes VirtIO.

Copie chaque script de configuration sur la machine concernée, par exemple via une ISO de transfert, puis ouvre une console dans le dossier du script. Sur Windows, utilise Windows PowerShell 5.1 en administrateur.

### 1. Pare-feu et poste d’administration

Démarre `FW-01`. Associe ses cartes WAN, ADM, UTIL et SRV par adresse MAC et configure leurs IP d’après la fiche M10. Sur `ADM-01`, utilise Debian avec un environnement graphique et NetworkManager actif. Copie [Configurer-Linux.sh](bash/Configurer-Linux.sh), repère la carte avec `ip -br link` et remplace `ens18` par son nom si besoin.

```bash
sudo bash Configurer-Linux.sh ADM-01 ens18
```

Depuis `ADM-01`, ouvre `https://10.20.40.1`, puis configure le DHCP et les règles de filtrage. Suis les étapes de la [fiche OPNsense](OPNsense.md#règles-de-filtrage).

### 2. Contrôleur de domaine

`serveur-34` est l’étiquette physique. Le nom Windows du contrôleur est `Serv2K-25-HP`. La forêt `ad.valdore-services.fr` est déjà créée. Sur ce serveur, passe directement aux contrôles après redémarrage.

Pour une nouvelle installation sur un serveur autonome, copie [M10-configurer-ad.ps1](powershell/M10-configurer-ad.ps1). Repère avec `Get-NetAdapter` l’index de la carte dédiée au réseau serveurs.

```powershell
# Remplace 5 par l’index (ifIndex) de la carte serveurs.
.\M10-configurer-ad.ps1 -Etape Reseau -InterfaceIndex 5 -NomWindows (hostname)
.\M10-configurer-ad.ps1 -Etape Promotion -NomWindows (hostname)
```

Si le rôle AD DS nécessite un redémarrage avant la promotion, redémarre puis relance `Promotion`. Après la création de la forêt, configure le redirecteur DNS de l’Internet simulé et active la corbeille AD sur le contrôleur. Vérifie le domaine avant de confirmer l’activation, qui est irréversible.

```powershell
Set-DnsServerForwarder -IPAddress 198.51.100.53 -UseRootHint $false
Enable-ADOptionalFeature -Identity 'Recycle Bin Feature' -Scope ForestOrConfigurationSet -Target 'ad.valdore-services.fr'
```

#### Contrôles après redémarrage

Ouvre une session d’administration du domaine. L’étape `Recette` vérifie le DNS et crée `test.m10` uniquement si ce compte est absent.

```powershell
.\M10-configurer-ad.ps1 -Etape Recette -NomWindows (hostname)
Get-DnsServerForwarder | Select-Object IPAddress, UseRootHint
(Get-ADOptionalFeature -Identity 'Recycle Bin Feature').EnabledScopes
dcdiag /test:Advertising /test:Services /test:NetLogons /test:SysVolCheck /test:Replications /test:MachineAccount /q
```

Le redirecteur attendu est `198.51.100.53`, sans recours aux serveurs racines. La propriété `EnabledScopes` doit contenir `CN=Partitions,CN=Configuration,DC=ad,DC=valdore-services,DC=fr`. Le contrôle depuis le VLAN 20 relève du [ticket Catalyst #29](https://github.com/RavenJB/SAE-S7/issues/29).

Pour créer les unités d’organisation, les comptes et les groupes ou vérifier un import existant, suivre la [procédure AD de la tâche 16](../procedures/ad.md).

### 3. Poste Windows

Sur Windows 11 Pro, laisse en DHCP la carte reliée à `vmbr0` avec le tag 10 côté Proxmox. Copie [Configurer-PC01.ps1](powershell/Configurer-PC01.ps1), puis lance la jonction avec un compte habilité. Utilise le nom Windows du contrôleur dans les deux commandes.

```powershell
.\Configurer-PC01.ps1 -Etape Jonction -NomWindows (hostname) -NomControleur Serv2K-25-HP
```

Après le redémarrage, relance Windows PowerShell en administrateur et exécute la recette.

```powershell
.\Configurer-PC01.ps1 -Etape Recette -NomControleur Serv2K-25-HP
```

Ouvre ensuite une session avec `VALDORE\test.m10` et lance `whoami`. Garde la sortie du script et le refus HTTPS dans le journal pfSense. La [liste des preuves M10](../M10-premier-test-maquette.md#résultats-attendus-et-preuves) détaille les autres sorties à conserver.

## Sur l’hôte VMware Workstation Pro

Utiliser un poste Windows x64 autorisé avec VMware Workstation Pro 17 ou ultérieur et Git Bash. Lancer les commandes depuis `M10-vms/`. Préparer les ISO officielles et les comptes fictifs de la maquette. Debian est l’image d’essai pour les rôles Linux génériques. Installer un environnement graphique sur `ADM-01`, `LINUX-01`, `TEL-01` et `EXT-01`. Préparer une image Debian avec **NetworkManager** actif et les cartes gérées par celui-ci pour le script Linux.

1. Dans Git Bash, afficher le plan avec `bash ./bash/Creer-VMs-VMware.sh --profil Socle --plan` ou remplacer `Socle` par `Complet`.
2. Dans les paramètres réseau d’une VM VMware, ouvrir **LAN Segments** et créer les segments affichés. Le profil `Socle` utilise `SAE-S7-WAN`, `SAE-S7-ADM`, `SAE-S7-UTIL`, `SAE-S7-SRV` et `SAE-S7-DMZ`. Le profil `Complet` ajoute `SAE-S7-BAK`, `SAE-S7-GEST` et `SAE-S7-EXT`. Fermer Workstation pour enregistrer la liste sous `%APPDATA%\VMware\preferences.ini`. Le pare-feu fournit le DHCP sur `UTIL`. [Segments LAN VMware](https://sw5-prod-media-files.s3.eu-central-1.amazonaws.com/media/pdf/25/0e/0e/workstation-pro-15-user-guide.pdf#page=244) · [Correspondance des identifiants de segment](https://www.vgemba.net/vmware/Migrate-LAN-Segments/)
3. Créer les VM depuis Git Bash en adaptant les chemins des ISO.

```bash
bash ./bash/Creer-VMs-VMware.sh --profil Socle \
  --iso Server 'C:/ISO/WindowsServer.iso' \
  --iso Windows 'C:/ISO/Windows11.iso' \
  --iso Debian 'C:/ISO/Debian.iso' \
  --iso PareFeu 'C:/ISO/OPNsense.iso'
```

Les disques VMDK s’allouent à la demande. Les fichiers sont créés dans `~/Documents/Virtual Machines` par défaut. Utiliser `--dossier` pour un autre emplacement ou `--vdiskmanager` si VMware a été installé ailleurs. Ouvrir les `.vmx` dans Workstation via **File → Open**. Les options `--iso` sont facultatives. Ajouter le lecteur et son ISO depuis les paramètres matériels pour les VM créées sans image. Une relance avec `--profil Complet` ajoute les machines manquantes et conserve les VM déjà créées. Ajouter les cartes `BAK` et `GEST` à un pare-feu déjà créé avec `Socle`, puis les configurer. [Formats de disques VMware](https://knowledge.broadcom.com/external/article/302738/changing-a-monolithic-disk-to-a-split-di.html)

Avant l’installation de **Windows 11 Pro sur `PC-01`**, ouvrir la VM éteinte. Dans **Options → Access Control**, chiffrer la VM ou uniquement les fichiers nécessaires au TPM si l’option est disponible. Dans **Hardware → Add**, ajouter **Trusted Platform Module**. La VM est déjà configurée en UEFI avec Secure Boot. Conserver le mot de passe de chiffrement hors du dépôt. [Procédure Windows 11 sur VMware](https://knowledge.broadcom.com/external/article?legacyId=86207)

Faire valider tout raccordement externe par l’équipe enseignante. Sur un poste équipé de VirtualBox 7.2, le [script PowerShell VirtualBox](powershell/Creer-VMs.ps1) utilise le même inventaire. Depuis `M10-vms/`, afficher le plan avec `.\powershell\Creer-VMs.ps1 -Profil Socle -WhatIf`. [Contraintes du sujet](../../docs/SAE_Cyber_Valdore_Services.md#41-contraintes-imposées)

Sur VMware ou VirtualBox, installe aussi la VM Windows Server `DC-01` et reprends la [configuration depuis les consoles](#1-pare-feu-et-poste-dadministration). Utilise `-NomControleur DC-01` pour la jonction et la recette de `PC-01` si ce nom Windows est conservé. Les cartes utilisent alors les segments internes de l’hyperviseur choisi. [Jonction Microsoft](https://learn.microsoft.com/fr-fr/windows-server/identity/ad-ds/manage/join-computer-to-domain)

## Préparer les autres VM

Pour simuler le routeur Cisco avec `RTR-01` sur le rig, suivre la [procédure Proxmox de la tâche 13](routeur-operateur.md). Elle couvre les deux ponts isolés, l’installation Debian minimale et la recette de routage.

Le profil `Complet` relie les VM par segments isolés. Sur Proxmox, utiliser l’[inventaire](machines.conf) pour les ressources des VM et le [plan réseau](../M10-plan-reseau.md#raccordement) pour raccorder les cartes par VLAN. Pour le pare-feu, suivre la [fiche OPNsense](OPNsense.md#créer-la-vm) pour la carte WAN et le trunk. Une fois le VLAN 60 prêt, ajouter `--integration` à la commande de configuration d’`ADM-01` pour lui donner sa passerelle et le DNS interne.

Avec le contrôleur virtualisé sur poste, les 16 VM totalisent 39 Gio de RAM. Sur Proxmox, le profil `Complet` garde 15 VM et 35 Gio configurés.

Le [script Linux](bash/Configurer-Linux.sh) attribue le nom et l’IPv4 de chaque rôle Debian. Le copier dans la VM et l’exécuter depuis sa console, avec le nom de la carte trouvé via `ip -br link`. Le routeur virtuel reçoit deux cartes. Passer celle de `WAN` en premier, celle de `EXT` en second. [Configuration réseau NetworkManager](https://networkmanager.dev/docs/api/latest/nmcli-examples.html)

```bash
sudo bash Configurer-Linux.sh LINUX-01 enp0s3
sudo bash Configurer-Linux.sh RTR-01 enp0s3 enp0s8
```

| VM | Réseau de l’essai | IPv4 | Rôle à mettre en service |
| --- | --- | --- | --- |
| `LINUX-01` | `UTIL` | DHCP, attribution fixe `10.20.10.11` | Poste Linux, accès aux ressources partagées avec le compte du salarié |
| `RTR-01` | `WAN` et `EXT` | `203.0.113.1/29`, `198.51.100.1/24` | Remplace le routeur Cisco physique pour un essai sur un seul hôte. Inutile sur le rig raccordé au routeur. |
| `TEL-01` | `EXT` | `198.51.100.20/24` | Client télétravailleur, profil OpenVPN exporté depuis `FW-01` |
| `EXT-01` | `EXT` | `198.51.100.30/24` | Client externe pour la recette du site, de l’extranet et des échanges |
| `DNS-EXT-01` | `EXT` | `198.51.100.53/24` | DNS et site externe de test de l’Internet simulé |
| `WEB-01` | `DMZ` | `10.20.30.10/27` | Vitrine, extranet et service d’échange, selon les choix du groupe |
| `MAIL-01` | `DMZ` | `10.20.30.20/27` | Messagerie et webmail, essai Modoboa |
| `DB-01` | `SRV` | `10.20.20.20/24` | Bases de l’extranet et de la comptabilité |
| `FIC-01` | `SRV` | `10.20.20.21/24` | Partages de fichiers des salariés |
| `SUP-01` | `SRV` | `10.20.20.40/24` | Supervision Zabbix |
| `NAS-01` | `BAK` | `10.20.50.10/27` | OpenMediaVault, disque de données séparé pour les sauvegardes |
| `BAK-01` | `BAK` | `10.20.50.11/27` | Service Restic `rest-server` en ajout seul, stockage sur `NAS-01` |

Sur **NAS-01**, installer l’ISO OpenMediaVault. Utiliser `omv-firstaid` depuis la console pour fixer `10.20.50.10/27`, avec la passerelle `10.20.50.1` et le DNS `10.20.20.10`. Identifier le disque de données distinct de 80 Gio avant de le configurer dans OpenMediaVault. [Documentation OpenMediaVault](https://docs.openmediavault.org/en/stable/installation/index.html)

Le profil `Complet` fournit les VM, l’adressage et le routage local de base. Les rôles applicatifs de la dernière colonne restent à mettre en service, dont les bases, l’extranet, le VPN, la messagerie, le partage, les sauvegardes et la supervision. Ouvrir les flux nécessaires entre zones au moment de leur intégration et consigner les essais dans M10. [Exigences systèmes et services](../../docs/SAE_Cyber_Valdore_Services.md#43-exigences) · [Plan de recette](../../spec/M10-deploiement-recette.spec.md)
