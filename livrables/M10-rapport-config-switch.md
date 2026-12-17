# M10 – Rapport de configuration du Catalyst 3750

Séance du 17 décembre 2026. Tâche 12 de [roles-et-taches.md](../docs/roles-et-taches.md), étape 3 de l'[état de la maquette](M10-etat-maquette.md). Les adresses suivent le [plan réseau](M10-plan-reseau.md).

## Synthèse

| Élément | État |
| --- | --- |
| VLAN 10 à 60 et 999 | Créés |
| Trunk vers le rig 1476 (Fa5/0/3) | Fonctionne, VLAN natif 60 (provisoire) |
| Attribution des ports | Appliquée |
| Gestion du switch (`Vlan60`, `10.20.60.2/27`) | Active |
| Sécurisation (SSH v2, ACL, HTTP coupé) | Appliquée, mots de passe à saisir |
| Enregistrement (`write memory`) | Fait. Export sans secrets : [2026-12-17-running-config-finale.txt](../configs/catalyst/2026-12-17-running-config-finale.txt) |
| Test depuis le poste admin (ping, SSH) | **Pas encore fait** |

## Le switch

Relevé complet : [configs/catalyst/2026-12-17-releve-initial.txt](../configs/catalyst/2026-12-17-releve-initial.txt).

- Modèle WS-C3750-48PS-S, membre de pile n° 5. Les ports s'appellent donc `Fa5/0/1` à `Fa5/0/48` et `Gi5/0/1` à `Gi5/0/4`.
- Image `C3750-IPBASEK9-M` 12.2(50)SE4 : elle contient la cryptographie, donc SSH est possible.
- Les quatre ports Gigabit sont des emplacements SFP sans module. Le trunk vers le rig est donc en FastEthernet, à 100 Mb/s.
- Le switch était vierge : il démarrait sur l'assistant de configuration initiale, sans mot de passe, avec tous les ports en VLAN 1. Il n'y avait rien à effacer.

Connexion console : câble USB-série sur `/dev/ttyUSB0`, à 9600 bauds, 8N1, sans contrôle de flux. L'utilisateur doit être dans le groupe `uucp`.

## VLAN créés

Le switch est en `vtp mode transparent` et en niveau 2 (`no ip routing`).

| VLAN | Nom | Sous-réseau | Passerelle (FW-01) |
| --- | --- | --- | --- |
| 10 | UTILISATEURS | `10.20.10.0/24` | `10.20.10.1` |
| 20 | SERVEURS | `10.20.20.0/24` | `10.20.20.1` |
| 30 | DMZ | `10.20.30.0/27` | `10.20.30.1` |
| 40 | ADMIN | `10.20.40.0/27` | `10.20.40.1` |
| 50 | SAUVEGARDE | `10.20.50.0/27` | `10.20.50.1` |
| 60 | GESTION | `10.20.60.0/27` | `10.20.60.1` |
| 999 | NATIF-INUTILISE | – | – |

## Attribution des ports

Seuls les ports réellement branchés sont configurés. Les VM n'ont pas de port physique : elles passent par le trunk Fa5/0/3, avec le tag VLAN réglé sur leur carte réseau dans Proxmox.

| Port | Branchement | Mode | VLAN |
| --- | --- | --- | --- |
| Fa5/0/3 | Rig 1476, Proxmox `pve-01` | Trunk | 10 à 60, natif 60 |
| Fa5/0/4 | Switch de répartition de l'équipe (son port Fa5/0/11), postes de l'équipe | Accès | 60 |
| Fa5/0/5 | serveur-42, Active Directory (DC-01), MAC `ecb1.d765.f19d` | Accès | 20 |
| Fa5/0/1-2, Fa5/0/6-48, Gi5/0/1-4 | Inutilisés | Coupés | 999 |

Si serveur-42 devient un hyperviseur avec des VM dans plusieurs VLAN, il faudra passer Fa5/0/5 en trunk.

Réglages de l'AD sur serveur-42 : adresse `10.20.20.10/24`, passerelle `10.20.20.1`, DNS `10.20.20.10`. Tant que FW-01 n'existe pas, l'AD ne peut joindre que le VLAN 20.

Commandes appliquées : [01-config-initiale-vlan.txt](../configs/catalyst/01-config-initiale-vlan.txt), [02-attribution-ports.txt](../configs/catalyst/02-attribution-ports.txt), puis [04-reduction-ports.txt](../configs/catalyst/04-reduction-ports.txt), qui coupe les ports d'accès devenus inutiles, [05-switch-repartition-fa4.txt](../configs/catalyst/05-switch-repartition-fa4.txt), qui passe Fa5/0/4 en VLAN 60, et [07-ad-fa5.txt](../configs/catalyst/07-ad-fa5.txt), qui déplace l'AD sur Fa5/0/5, le port où il était déjà câblé. L'essai de trunk sur Fa5/0/4 ([06](../configs/catalyst/06-trunk-fa4-vlan20.txt)) a été annulé : le switch de répartition est un Cisco qui a négocié un trunk avec le VLAN natif 1, et le VLAN 60 a été bloqué.

## Trunk et routage entre VLAN

Le switch ne route pas. Un seul trunk suffit, celui vers le rig :

- Le trunk Fa5/0/3 transporte les VLAN 10 à 60 jusqu'au pont `vmbr0` de Proxmox, qui est compatible VLAN.
- FW-01 (pfSense) a une carte LAN en trunk sur `vmbr0`, avec une interface par VLAN. Chacune porte la passerelle en `.1` de son VLAN.
- Tout passage d'un VLAN à un autre traverse donc FW-01, qui filtre le trafic (exigence R4).

Exemple : la VM PC-01 (tag 10) envoie un paquet à DC-01 (VLAN 20). Le paquet part sur `vmbr0` étiqueté VLAN 10 et arrive à FW-01. FW-01 le filtre, puis le renvoie étiqueté VLAN 20. Si DC-01 tourne sur serveur-42, le paquet sort du rig par le trunk Fa5/0/3 et le switch le délivre sur Fa5/0/5.

Vérification :

```
SW-01#show interfaces trunk
Port        Mode             Encapsulation  Status        Native vlan
Fa5/0/3     on               802.1q         trunking      60
Port        Vlans in spanning tree forwarding state and not pruned
Fa5/0/3     10,20,30,40,50,60
```

FW-01 n'est pas encore créé, donc aucun routage entre VLAN ne fonctionne pour l'instant.

## Adresses de gestion (VLAN 60)

| Adresse | Équipement |
| --- | --- |
| `10.20.60.1` | FW-01, passerelle (pas encore créé) |
| `10.20.60.2` | Catalyst SW-01 |
| `10.20.60.3` | Proxmox `pve-01` |
| `10.20.60.10` à `.30` | Postes de l'équipe, en adresse fixe /27, sans passerelle |

Le VLAN 60 n'a pas de DHCP : chaque poste prend une adresse différente dans la plage `.10` à `.30`.

## Se connecter à Proxmox

1. Brancher le poste sur le switch de répartition de l'équipe, relié à **Fa5/0/4**.
2. Configurer le poste en `10.20.60.x/27`, sans passerelle. Sur le poste admin Arch Linux, c'est déjà fait (« Wired connection 1 », `10.20.60.10/27`) :
   ```bash
   nmcli connection up "Wired connection 1"
   ```
3. Vérifier :
   ```bash
   ping -c3 10.20.60.3
   ```
4. Ouvrir **https://10.20.60.3:8006** (utilisateur `root`, royaume Linux PAM, certificat autosigné), ou :
   ```bash
   ssh root@10.20.60.3
   ```

Ça fonctionne parce que Proxmox envoie encore sa gestion sans étiquette sur `vmbr0`. Le trunk a le VLAN natif 60, donc ce trafic arrive dans le VLAN 60, avec les postes.

## Sécurisation

Commandes : [03-securisation.txt](../configs/catalyst/03-securisation.txt). Aucun secret n'est versionné.

- SSH v2 uniquement, avec une clé RSA 2048 ; Telnet interdit sur les lignes VTY.
- ACL `ADMIN-SSH` : SSH autorisé uniquement depuis `10.20.40.0/27` (VLAN 40) et `10.20.60.0/27` (VLAN 60), refus journalisé pour le reste.
- `no ip http server` et `no ip http secure-server`.
- `service password-encryption`, bannière d'avertissement, déconnexion après 10 minutes d'inactivité.
- `interface Vlan1` coupée, ports inutilisés coupés et placés dans le VLAN 999.

À saisir à la main en console :

```
configure terminal
 enable secret <mot-de-passe-enable>
 username admin privilege 15 secret <mot-de-passe-admin>
 line con 0
  login local
 end
```

Accès SSH ensuite, depuis le VLAN 40 ou 60 :

```bash
ssh admin@10.20.60.2
```

## Écarts par rapport au plan

| Écart | Raison | Correction prévue |
| --- | --- | --- |
| VLAN natif 60 au lieu de 999 sur le trunk | Proxmox est encore sans étiquette sur `vmbr0` | Après le passage de la gestion sur `vmbr0.60` (étape 4 de l'état de la maquette), passer en `switchport trunk native vlan 999` |
| SSH autorisé depuis le VLAN 60 en plus du VLAN 40 | Les postes de l'équipe sont en VLAN 60 tant que FW-01 n'existe pas | Retirer la ligne VLAN 60 de l'ACL quand les postes admin seront en VLAN 40 |
| Postes de l'équipe en VLAN 60 | Seul moyen de joindre Proxmox sans FW-01 | Passer les postes admin en VLAN 40 quand FW-01 routera (rouvrir un port d'accès VLAN 40, ou passer le lien vers le switch de répartition en trunk) |
| Réseau extérieur dans le VLAN 60 | Derrière le switch de répartition (Fa5/0/4), une dizaine de machines et une racine spanning-tree lointaine (priorité 24576, VLAN 9, coût 2042) : ce switch est relié à un autre réseau, probablement celui de l'école | Débrancher le lien du switch de répartition vers ce réseau, ou passer Fa5/0/4 en trunk et isoler nos VLAN |

## Reste à faire

1. Isoler le switch de répartition du réseau extérieur (voir les écarts).
2. Saisir `enable secret` et le compte `admin`.
3. Refaire `write memory` après la saisie des mots de passe.
4. Tester depuis le poste admin : ping de `10.20.60.2` et `10.20.60.3`, SSH vers le switch, interface web de Proxmox. Joindre les sorties au [cahier de recette](M10-cahier-de-recette.md).
5. Vérifier que le switch de répartition n'est relié qu'aux postes de l'équipe, pas au réseau de l'école.
6. Décider par où FW-01 rejoint le routeur : par le Catalyst (VLAN 100 sur Fa5/0/2) ou par une 2e carte du rig.
7. Mettre à jour l'[état de la maquette](M10-etat-maquette.md) et faire le schéma draw.io.
