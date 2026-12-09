# Préparer les VM d’essai du SAE

Le profil `Socle` prépare le premier scénario M10. Le profil `Complet` ajoute les machines des autres rôles avec un plan d’adressage d’essai. Les choix pfSense CE, OpenMediaVault avec Restic, Modoboa et Zabbix restent les propositions M3. [Premier test M10](../M10-premier-test-maquette.md) · [Choix M3](../M3-choix-solutions.md)

Les scripts sont rangés dans [`powershell/`](powershell/) et [`bash/`](bash/). Les deux scripts de création lisent le même inventaire, [`machines.conf`](machines.conf), à la racine du pack.

## Sur l’hôte VMware Workstation Pro

Utiliser un poste Windows x64 autorisé avec VMware Workstation Pro 17 ou ultérieur et Git Bash. Lancer les commandes depuis `M10-vms/`. Préparer les ISO officielles et les comptes fictifs de la maquette. Debian est l’image d’essai pour les rôles Linux génériques. Installer un environnement graphique sur `ADM-01`, `LINUX-01`, `TEL-01` et `EXT-01`. Préparer une image Debian avec **NetworkManager** actif et les cartes gérées par celui-ci pour le script Linux.

1. Dans Git Bash, afficher le plan avec `bash ./bash/Creer-VMs-VMware.sh --profil Socle --plan`. Pour le profil `Complet`, ajouter également le segment externe.
2. Dans les paramètres réseau d’une VM VMware, ouvrir **LAN Segments** et créer les segments affichés. Pour le `Socle`, ce sont `SAE-S7-WAN`, `SAE-S7-ADM`, `SAE-S7-UTIL`, `SAE-S7-SRV` et `SAE-S7-DMZ`. Pour le profil `Complet`, ajouter `SAE-S7-EXT`. Fermer Workstation pour enregistrer la liste sous `%APPDATA%\VMware\preferences.ini`. Les cartes sont affectées à ces segments privés, avec le DHCP du pare-feu fourni sur `UTIL`. [Segments LAN VMware](https://sw5-prod-media-files.s3.eu-central-1.amazonaws.com/media/pdf/25/0e/0e/workstation-pro-15-user-guide.pdf#page=244) · [Correspondance des identifiants de segment](https://www.vgemba.net/vmware/Migrate-LAN-Segments/)
3. Créer les VM depuis Git Bash en adaptant les chemins des ISO.

```bash
bash ./bash/Creer-VMs-VMware.sh --profil Socle \
  --iso Server 'C:/ISO/WindowsServer.iso' \
  --iso Windows 'C:/ISO/Windows11.iso' \
  --iso Debian 'C:/ISO/Debian.iso' \
  --iso PareFeu 'C:/ISO/pfSense.iso'
```

Les disques VMDK s’allouent à la demande. Les fichiers sont créés dans `~/Documents/Virtual Machines` par défaut. Utiliser `--dossier` pour un autre emplacement ou `--vdiskmanager` si VMware a été installé ailleurs. Ouvrir les `.vmx` dans Workstation via **File → Open**. Les options `--iso` sont facultatives. Ajouter le lecteur et son ISO depuis les paramètres matériels pour les VM créées sans image. Une relance avec `--profil Complet` ajoute les machines manquantes. Les `.vmx` déjà présents sont conservés. [Formats de disques VMware](https://knowledge.broadcom.com/external/article/302738/changing-a-monolithic-disk-to-a-split-di.html)

Avant l’installation de **Windows 11 Pro sur `PC-01`**, ouvrir la VM éteinte. Dans **Options → Access Control**, chiffrer la VM ou uniquement les fichiers nécessaires au TPM si l’option est disponible. Dans **Hardware → Add**, ajouter **Trusted Platform Module**. La VM est déjà configurée en UEFI avec Secure Boot. Conserver le mot de passe de chiffrement hors du dépôt. [Procédure Windows 11 sur VMware](https://knowledge.broadcom.com/external/article?legacyId=86207)

Faire valider tout raccordement externe par l’équipe enseignante. Sur un poste équipé de VirtualBox 7.2, le [script PowerShell VirtualBox](powershell/Creer-VMs.ps1) utilise le même inventaire. Depuis `M10-vms/`, afficher le plan avec `.\powershell\Creer-VMs.ps1 -Profil Socle -WhatIf`. [Contraintes du sujet](../../docs/SAE_Cyber_Valdore_Services.md#41-contraintes-imposées)

## Faire passer le premier test M10

1. **FW-01 et ADM-01.** Démarrer pfSense CE et affecter les interfaces à partir de la console. Copier [Configurer-Linux.sh](bash/Configurer-Linux.sh) dans `ADM-01`. Relever le nom de la carte avec `ip -br link`, puis lancer `sudo bash Configurer-Linux.sh ADM-01 enp0s3` en adaptant `enp0s3`. Ouvrir ensuite `https://10.20.40.1` et appliquer les paramètres de la [fiche pfSense](pfSense-CE.md).
2. **DC-01.** Installer Windows Server en version d’évaluation. Nommer Windows `DC-01` avant la promotion. Copier le [script AD](powershell/M10-configurer-ad.ps1) dans la VM. Dans Windows PowerShell 5.1 administrateur, utiliser `Get-NetAdapter` pour identifier l’index de la carte `SRV`. Exécuter `-Etape Reseau -InterfaceIndex <index> -NomWindows DC-01`, puis `-Etape Promotion -NomWindows DC-01`. Après redémarrage, utiliser `-Etape Recette -NomWindows DC-01` pour contrôler DNS et préparer `test.m10`.
3. **PC-01.** Installer l’édition Windows 11 Pro et laisser sa carte en DHCP sur `UTIL`. Copier [Configurer-PC01.ps1](powershell/Configurer-PC01.ps1) dans la VM. Depuis Windows PowerShell 5.1 administrateur, relever le nom courant avec `hostname` et utiliser la commande ci-dessous. Elle vérifie le bail et le DNS AD, joint `ad.valdore-services.fr`, attribue `PC-01` et redémarre la VM. [Jonction Microsoft](https://learn.microsoft.com/fr-fr/windows-server/identity/ad-ds/manage/join-computer-to-domain)

```powershell
# Remplacer NOM_INITIAL par le nom affiché par hostname.
.\Configurer-PC01.ps1 -Etape Jonction -NomWindows 'NOM_INITIAL'
```

Après redémarrage, exécuter `.\Configurer-PC01.ps1 -Etape Recette` en administrateur. Ouvrir ensuite une session avec `VALDORE\test.m10`, exécuter `whoami` et garder la sortie et l’entrée du journal pfSense qui montre le blocage de l’administration depuis `UTIL`. La recette sur le matériel du sujet vérifiera aussi le passage des VLAN et le routage via les équipements Cisco prêtés. [Preuves attendues](../M10-premier-test-maquette.md#résultats-attendus-et-preuves)

## Préparer les autres VM

Le [script Linux](bash/Configurer-Linux.sh) attribue le nom et l’IPv4 de chaque rôle Debian. Le copier dans la VM et l’exécuter depuis sa console, avec le nom de la carte trouvé via `ip -br link`. Le routeur virtuel reçoit deux cartes. Passer celle de `WAN` en premier, celle de `EXT` en second. [Configuration réseau NetworkManager](https://networkmanager.dev/docs/api/latest/nmcli-examples.html)

```bash
sudo bash Configurer-Linux.sh LINUX-01 enp0s3
sudo bash Configurer-Linux.sh RTR-01 enp0s3 enp0s8
```

| VM | Réseau de l’essai | IPv4 | Rôle à mettre en service |
| --- | --- | --- | --- |
| `LINUX-01` | `UTIL` | DHCP | Poste Linux, accès aux ressources partagées avec le compte du salarié |
| `RTR-01` | `WAN` et `EXT` | `203.0.113.1/29`, `198.51.100.1/24` | Routeur pour l’essai local de l’Internet simulé |
| `TEL-01` | `EXT` | `198.51.100.10/24` | Client télétravailleur, profil OpenVPN exporté depuis `FW-01` |
| `EXT-01` | `EXT` | `198.51.100.20/24` | Client externe pour la recette du site, de l’extranet et des échanges |
| `WEB-01` | `DMZ` | `10.20.30.10/24` | Vitrine, extranet et service d’échange, selon les choix du groupe |
| `MAIL-01` | `DMZ` | `10.20.30.20/24` | Messagerie et webmail, essai Modoboa |
| `DB-01` | `SRV` | `10.20.20.20/24` | Bases de l’extranet et de la comptabilité |
| `NAS-01` | `SRV` | `10.20.20.30/24` | OpenMediaVault, disque de données séparé, espace pour les sauvegardes |
| `BAK-01` | `SRV` | `10.20.20.31/24` | Service Restic `rest-server` en ajout seul, stockage sur `NAS-01` |
| `SUP-01` | `ADM` | `10.20.40.20/27` | Supervision Zabbix |

Sur **NAS-01**, installer l’ISO OpenMediaVault. Utiliser `omv-firstaid` depuis la console pour configurer l’IPv4 statique, passerelle `10.20.20.1`, DNS `10.20.20.10`. Administrer le disque de données depuis l’interface OpenMediaVault après avoir identifié le VDI distinct de 80 Gio. [Documentation OpenMediaVault](https://docs.openmediavault.org/en/stable/installation/index.html)

Le profil `Complet` fournit les VM, l’adressage et le routage local de base. Les rôles applicatifs de la dernière colonne restent à mettre en service, dont les bases, l’extranet, le VPN, la messagerie, le partage, les sauvegardes et la supervision. Ouvrir les flux nécessaires entre zones au moment de leur intégration et consigner les essais dans M10. [Exigences systèmes et services](../../docs/SAE_Cyber_Valdore_Services.md#43-exigences) · [Plan de recette](../../spec/M10-deploiement-recette.spec.md)
