# M10 – État de la maquette physique

Point de reprise de l’installation sur le rig n° `1476` et le Catalyst 3750. Mettre ce fichier à jour à la fin de chaque séance. Les adresses suivent le [plan réseau d’intégration](M10-plan-reseau.md). [Ticket #13](https://github.com/RavenJB/SAE-S7/issues/13)

## État au 17 décembre 2026

| Élément | État | Détail |
| --- | --- | --- |
| Proxmox VE | Installé et à jour | `pve-manager/9.3.1`, noyau `7.0.14-34-pve`. Nom d’hôte `pve.sae`. [Procédure](procedures/proxmox.md) |
| Accès à Proxmox | Vérifié | Interface web et SSH joignables en `10.20.60.3` depuis le VLAN 60. |
| Réseau de Proxmox | Fait | `vmbr0` *VLAN aware* sur `nic0`. Ponts internes `vmbr90` (transit WAN isolé) et `vmbr91` (Internet simulé isolé). 8 ports réseau, seul `nic0` câblé. [Configuration](configs/proxmox/interfaces) |
| Dépôts et mise à jour | Faits | `pve-enterprise` désactivé, `pve-no-subscription` actif. Mise à jour par tunnel SSH le 15 décembre, puis proxy retiré. |
| Comptes | Créés | Groupe `admins` (`Administrator` sur `/`) avec `corentin`, `pierre`, `anthony`, `jules` et `hugo` en `@pve`. Mots de passe et double authentification à définir par chacun. |
| Isolation des VLAN | Vérifiée | Deux VM Alpine : même VLAN, le ping passe ; VLAN 10 et 20, aucune réponse. [Preuves](procedures/proxmox.md#6-contrôle--isolation-des-vlan) |
| VM | Test | `Alpine-1` (100, VLAN 10) et `Alpine-2` (101, VLAN 20), réutilisables pour tester le pare-feu. |
| Catalyst 3750 | En cours | Configuration en cours par la tâche 12 ([#29](https://github.com/RavenJB/SAE-S7/issues/29)). |
| Pare-feu `FW-01` | Non commencé | Produit à confirmer avant la tâche 14 ([#31](https://github.com/RavenJB/SAE-S7/issues/31)). |

Les étapes 1, 2, 6 et 7 de la reprise ci-dessous sont faites. L’étape 4 n’est plus nécessaire si `nic0` reste en accès VLAN 60 et qu’un second port porte le trunk, voir les [écarts de la procédure](procedures/proxmox.md#écarts-à-trancher).

## État au 11 décembre 2026

| Élément | État | Détail |
| --- | --- | --- |
| Câblage | Fait | Rig `1476` ↔ Catalyst 3750 en Ethernet. Poste d’administration temporaire ↔ Catalyst en Ethernet. |
| Proxmox VE | Installé | Gestion en `10.20.60.3/27` sur `vmbr0`, sans étiquette VLAN. Passerelle prévue `10.20.60.1` et DNS prévu `10.20.20.10`, pas encore joignables. Nom d’hôte prévu : `pve-01.ad.valdore-services.fr`, à vérifier dans l’interface. |
| Accès à Proxmox | Vérifié | Le ping du poste d’administration vers `10.20.60.3` répond. |
| Poste d’administration | Temporaire | Poste sous Arch Linux, configuré en `10.20.60.2`, sans passerelle. Cette adresse est réservée à la gestion du Catalyst : passer le poste en `10.20.60.10/27`. |
| Catalyst 3750 | Non configuré | Aucune configuration appliquée par l’équipe. Le ping passe, donc les deux ports sont dans le même VLAN, probablement le VLAN 1 par défaut. |
| Dépôts Proxmox | Non fait | Le dépôt `pve-enterprise` est actif par défaut et le dépôt `pve-no-subscription` reste à ajouter. |
| Accès Internet de Proxmox | Aucun | Prévu par un tunnel SSH temporaire, après accord des enseignants. |
| VM | Aucune | `FW-01` (OPNsense, [ADR-0001](../docs/adr/ADR-0001-pare-feu.md)) est la première VM à créer. |

## Reprise à la prochaine séance

Suivre cet ordre pour ne pas perdre l’accès à Proxmox.

1. **Poste d’administration.** Passer le poste en `10.20.60.10/27`, sans passerelle. Vérifier que `ping 10.20.60.3` répond.
2. **Pont compatible VLAN.** Dans l’interface web `https://10.20.60.3:8006`, ouvrir `pve-01` → Système → Réseau, cocher « Compatible VLAN » (*VLAN aware*) sur `vmbr0`, puis appliquer la configuration. Le ping doit toujours répondre.
3. **Catalyst.** Brancher le câble console (9600 bauds). Lire `show running-config` et demander aux enseignants s’il faut le réinitialiser. Repérer les ports avec `show interfaces status`, puis appliquer :
   - les VLAN 10, 20, 30, 40, 50 et 60, plus le VLAN 999 inutilisé ;
   - le port du poste d’administration en accès VLAN 60 ;
   - le port du rig en trunk : `switchport trunk encapsulation dot1q` avant `switchport mode trunk`, VLAN natif 999, VLAN autorisés 10 à 60 ;
   - `interface vlan 60` en `10.20.60.2 255.255.255.224`, SSH v2 avec un compte local fictif ;
   - `write memory`.

   Le ping vers Proxmox s’arrête alors : c’est attendu.
4. **Gestion de Proxmox sur le VLAN 60.** Depuis la console locale du rig, déplacer l’adresse sur `vmbr0.60` dans `/etc/network/interfaces`, puis lancer `ifreload -a` :

   ```text
   auto vmbr0
   iface vmbr0 inet manual
       bridge-ports <carte du rig>
       bridge-stp off
       bridge-fd 0
       bridge-vlan-aware yes
       bridge-vids 10 20 30 40 50 60

   auto vmbr0.60
   iface vmbr0.60 inet static
       address 10.20.60.3/27
       gateway 10.20.60.1
   ```

   Sans accès à la console locale, mettre temporairement `switchport trunk native vlan 60` à l’étape 3, puis faire cette étape plus tard.
5. **Contrôle.** Depuis le poste d’administration, `ping 10.20.60.3` et `ping 10.20.60.2` répondent, et l’interface web de Proxmox s’ouvre.
6. **Dépôts.** Dans Mises à jour → Dépôts, désactiver `pve-enterprise` et le dépôt Ceph enterprise, puis ajouter `No-Subscription`.
7. **Mises à jour.** Si les enseignants l’autorisent, ouvrir un tunnel depuis un poste relié à Internet avec `ssh -N -R 1080 root@10.20.60.3`. Sur Proxmox, créer `/etc/apt/apt.conf.d/99proxy-tunnel` avec `Acquire::http::Proxy "socks5h://127.0.0.1:1080";` et la même ligne pour `https`. Lancer la mise à jour, puis supprimer ce fichier et fermer le tunnel.
8. **Pare-feu.** Créer `FW-01` selon la [fiche OPNsense](M10-vms/OPNsense.md#créer-la-vm) : une carte sur `vmbr0` en trunk et une carte WAN sur `vmbr90`. Avant de raccorder le WAN, mettre la deuxième carte physique du rig en port de `vmbr90`, sans adresse IP, puis la câbler au routeur Cisco. Depuis la console d’OPNsense, `ping 203.0.113.1` doit répondre une fois le routeur configuré ([#30](https://github.com/RavenJB/SAE-S7/issues/30)).

## Questions pour les enseignants

- La gestion du rig doit-elle passer par une adresse du réseau de l’école ?
- Le rig possède-t-il une deuxième carte réseau ? La première porte le trunk vers le Catalyst, avec la gestion sur le VLAN 60. La deuxième est réservée au câble WAN vers le routeur Cisco.
- Quels ports du Catalyst et du routeur sont attribués à l’équipe ?
- Le Catalyst peut-il être réinitialisé ? Son image IOS est-elle une image `k9`, nécessaire pour SSH ?
- Proxmox peut-il accéder à Internet pour ses mises à jour, et par quel moyen ?
