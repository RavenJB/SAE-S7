# Procédure – Hyperviseur Proxmox VE du rig 1476

Procédure reproductible de la [tâche 11](../../docs/roles-et-taches.md#tâche-11--installer-lhyperviseur-et-les-réseaux-virtuels) (exigences S5 et R1, consigne T2). Elle décrit l’installation telle qu’elle a été faite sur le rig n° `1476` et les contrôles qui la valident. Les adresses suivent le [plan réseau M10](../M10-plan-reseau.md). [Ticket #27](https://github.com/RavenJB/SAE-S7/issues/27)

## Matériel et versions

| Élément | Valeur |
| --- | --- |
| Hôte | Rig n° `1476` fourni par l’école : 12 cœurs Xeon E5-2620 v3, 16 Go de RAM, volume RAID de 137 Go, amorçage BIOS (Legacy) |
| Cartes réseau | 8 ports en deux cartes : `nic0` à `nic3` (`enp2s0f0` à `enp2s0f3`) et `nic4` à `nic7` (`enp4s0f0` à `enp4s0f3`). Seul `nic0` est câblé au Catalyst 3750. |
| Proxmox VE | `pve-manager/9.3.1`, noyau `7.0.14-34-pve` après la mise à jour du 15 décembre 2026 |
| Nom d’hôte | `pve.sae` (le plan prévoyait `pve-01.ad.valdore-services.fr`, voir [Écarts](#écarts-à-trancher)) |
| Stockage | `local` (43 Go) pour les ISO et sauvegardes, `local-lvm` (66 Go, LVM-Thin) pour les disques des VM |

## 1. Installation

Installer Proxmox VE depuis l’ISO officielle avec les paramètres suivants :

| Champ de l’installeur | Valeur |
| --- | --- |
| Carte de gestion | `nic0` |
| Adresse | `10.20.60.3/27` (VLAN 60, gestion des équipements) |
| Passerelle | `10.20.60.1` (`FW-01`, pas encore en service) |
| DNS | `10.20.20.10` (`DC-01`, pas encore joignable depuis Proxmox) |

L’interface web répond sur `https://10.20.60.3:8006` depuis un poste du VLAN 60. Le port du Catalyst relié à `nic0` doit transmettre le VLAN 60 sans étiquette : port en accès VLAN 60, ou trunk avec VLAN natif 60. Sinon, Proxmox devient injoignable dès que le Catalyst est configuré (tâche 12, [#29](https://github.com/RavenJB/SAE-S7/issues/29)).

## 2. Réseau

Configuration versionnée : [`configs/proxmox/interfaces`](../configs/proxmox/interfaces), copie de `/etc/network/interfaces`.

| Pont | Carte | Rôle | Réglages |
| --- | --- | --- | --- |
| `vmbr0` | `nic0` | Gestion de Proxmox et VLAN des VM | `10.20.60.3/27`, *VLAN aware* (`bridge-vids 2-4094`). Chaque VM reçoit son VLAN par le champ *VLAN Tag* de sa carte. |
| `vmbr90` | aucune | Transit WAN isolé entre `FW-01` et le routeur simulé | Pont interne, sans IP (profil « essai isolé » de la [fiche du premier test](../M10-premier-test-maquette.md)) |
| `vmbr91` | aucune | Internet simulé isolé | Pont interne, sans IP |

Pour rendre un pont compatible VLAN : `pve` → **System → Network** → sélectionner le pont → **Edit** → cocher **VLAN aware** → **OK** → **Apply Configuration**. Vérifier ensuite que l’interface web répond toujours.

Le raccordement définitif du trunk et du WAN physique reste à décider avec la tâche 12, voir [Écarts](#écarts-à-trancher).

## 3. Dépôts et mise à jour

1. **Dépôts.** Dans `pve` → **Updates → Repositories**, désactiver `pve-enterprise` et Ceph `enterprise`, puis activer `pve-no-subscription`. Sans abonnement, le dépôt enterprise fait échouer `apt update` avec une erreur 401.
2. **Accès Internet temporaire.** Proxmox n’a pas d’accès Internet. Depuis un poste qui a à la fois Internet (Wi-Fi) et le VLAN 60 (Ethernet), et avec l’accord des enseignants, ouvrir un tunnel SOCKS distant qui donne aussi un shell :

   ```powershell
   ssh -R 1080 root@10.20.60.3
   ```

   Si le message `remote port forwarding failed for listen port 1080` s’affiche, un ancien tunnel occupe le port. Le repérer avec `ss -ltnp | grep 1080`, puis arrêter le `pid` indiqué (`kill <pid>`), et non la valeur de la colonne `Send-Q`.
3. **Proxy APT.** Dans cette session :

   ```bash
   echo 'Acquire::http::Proxy "socks5h://127.0.0.1:1080";'  > /etc/apt/apt.conf.d/99proxy-tunnel
   echo 'Acquire::https::Proxy "socks5h://127.0.0.1:1080";' >> /etc/apt/apt.conf.d/99proxy-tunnel
   curl -sI --socks5-hostname 127.0.0.1:1080 http://deb.debian.org | head -1
   ```

4. **Mise à jour.** Sur Proxmox, utiliser `full-upgrade`, jamais `upgrade` seul :

   ```bash
   apt update
   apt full-upgrade
   ```

5. **Nettoyage.** Supprimer `/etc/apt/apt.conf.d/99proxy-tunnel`, fermer le tunnel, puis redémarrer si un nouveau noyau a été installé. Contrôler avec `uname -r` et `pveversion`.

## 4. Comptes nominatifs

Aucun compte partagé : `root@pam` reste réservé aux opérations exceptionnelles (Q3, Q5).

```bash
pveum group add admins
pveum acl modify / --groups admins --roles Administrator
pveum user add corentin@pve --groups admins --firstname Corentin --lastname Meersseman
# idem pour pierre@pve, anthony@pve, jules@pve et hugo@pve
```

Chaque membre définit son mot de passe (**Datacenter → Permissions → Users → Password**, ou `pveum passwd <id>@pve`), puis active sa double authentification (**Datacenter → Permissions → Two Factor → Add → TOTP**). À la connexion, choisir le realm **Proxmox VE authentication server**.

## 5. Images ISO

Envoyer les ISO depuis le navigateur du poste d’administration : **`local` → ISO Images → Upload**. Proxmox n’a pas besoin d’Internet pour cela.

| ISO | Usage | État au 17 décembre |
| --- | --- | --- |
| `alpine-virt-3.25.1-x86_64.iso` | VM de test réseau | Chargée |
| Pare-feu (`FW-01`) | Tâche 14 ([#31](https://github.com/RavenJB/SAE-S7/issues/31)) | À charger après la décision sur le produit |
| Windows 11 | Poste `PC-01` (tâche 20) | À charger |
| Distribution Linux retenue | Poste Linux (tâche 21) | À charger |

Windows Server n’est pas nécessaire sur Proxmox : `DC-01` tourne sur le serveur physique `serveur-42` ([#23](https://github.com/RavenJB/SAE-S7/issues/23)).

## 6. Contrôle : isolation des VLAN

Créer deux VM Alpine démarrées depuis l’ISO, sans installation : 1 cœur, 256 Mo de RAM, disque de 1 Go, carte VirtIO sur `vmbr0`, pare-feu Proxmox décoché.

| VM | Adresse | VLAN |
| --- | --- | --- |
| `Alpine-1` (100) | `10.20.10.201/24` | 10 |
| `Alpine-2` (101) | `10.20.10.202/24` | 10, puis 20 |

Dans chaque console, après connexion en `root` sans mot de passe :

```sh
ip link set eth0 up
ip addr add 10.20.10.201/24 dev eth0   # 10.20.10.202 sur Alpine-2
```

Les consoles des VM sont en clavier QWERTY. `setup-keymap fr fr` passe en AZERTY. Depuis l’hôte, les scripts [`vmtype.py`](../configs/proxmox/vmtype.py) (frappe d’une commande au clavier US par `qm sendkey`) et [`vmshot.py`](../configs/proxmox/vmshot.py) (capture PNG de la console par `qm monitor`) permettent aussi de piloter une VM sans copier-coller.

| Essai | Commande depuis `Alpine-1` | Résultat attendu | Résultat du 17 décembre 2026 |
| --- | --- | --- | --- |
| Même VLAN (10 et 10) | `ping -c 4 10.20.10.202` | Réponses | 4/4 reçus, 0 % de perte, environ 0,5 ms. [Capture](../preuves-m10/11-isolation-vlan-meme-vlan.png) |
| VLAN différents (10 et 20), même sous-réseau IP | Passer la carte d’`Alpine-2` en VLAN 20 (`qm set 101 --net0 virtio=<MAC>,bridge=vmbr0,tag=20`), puis `ping -c 4 10.20.10.202` | Aucune réponse | 0/4 reçu, 100 % de perte. [Capture](../preuves-m10/12-isolation-vlan-vlan-different.png) |

`bridge vlan show` sur l’hôte confirme `tap100i0` en VLAN 10 et `tap101i0` en VLAN 20. Le second essai montre que seul le VLAN sépare les deux VM, puisqu’elles partagent le même sous-réseau IP.

## Écarts à trancher

- **Nom d’hôte.** `pve.sae` au lieu de `pve-01.ad.valdore-services.fr`. À aligner sur le plan ou à reporter dans le plan.
- **Trunk et WAN physiques.** Avec 8 ports disponibles, garder `nic0` en accès VLAN 60 pour la gestion, câbler `nic1` en trunk vers le Catalyst (`vmbr1`, *VLAN aware*, sans IP) et réserver `nic4` au WAN vers le routeur (`vmbr2`, sans IP). La gestion ne dépend plus alors du trunk. À valider avec la tâche 12 ([#29](https://github.com/RavenJB/SAE-S7/issues/29)) avant de modifier le câblage.
- **Mots de passe et double authentification** des comptes nominatifs, à définir par chaque membre.
