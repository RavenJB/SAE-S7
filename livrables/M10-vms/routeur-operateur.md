# M10 – Mettre en service le routeur opérateur

La tâche 13 relie le réseau de transit au réseau Internet simulé. La procédure utilise `RTR-01` sur le rig Proxmox quand le groupe dispose uniquement du Catalyst. L’acceptation de cette variante pour R3 reste à consigner sur GitHub. [Ticket #30](https://github.com/RavenJB/SAE-S7/issues/30) · [ADR-0013](../../docs/adr/ADR-0013-routeur-operateur.md)

```text
TEL-01                      RTR-01                       FW-01
198.51.100.20/24 ─ vmbr91 ─ 198.51.100.1/24
                             203.0.113.1/29 ─ vmbr90 ─ 203.0.113.2/29
```

| Segment | Pont proposé | Connexions |
| --- | --- | --- |
| Internet simulé · `198.51.100.0/24` | `vmbr91` | `RTR-01`, `TEL-01`, puis `EXT-01` et `DNS-EXT-01` selon les essais |
| Transit WAN · `203.0.113.0/29` | `vmbr90` | `RTR-01` et carte WAN de `FW-01` |

## Préparer Proxmox

1. Dans le nœud du rig, vérifier les ponts existants, les changements réseau en attente, l’espace disponible et la présence de l’ISO Debian 13 amd64. Conserver une copie de la configuration réseau de l’hôte avant intervention.
2. Sous **Système → Réseau**, réutiliser `vmbr90` si c’est déjà le pont WAN isolé du premier essai. Créer le pont manquant pour chaque segment avec **Linux Bridge**, démarrage automatique, champs IPv4, IPv6, passerelles et ports du pont vides. Si un nom est occupé par une autre fonction, choisir un nom libre et le reporter dans la fiche de recette. Vérifier les changements en attente avant de les appliquer. [Extrait des ponts](../../configs/routeur/proxmox-bridges.interfaces) · [Guide réseau Proxmox](https://github.com/proxmox/pve-docs/blob/master/pve-network.adoc)
3. Créer `RTR-01` avec 1 vCPU, 1 024 Mio de RAM et 12 Gio de disque selon le pack M10. Utiliser un identifiant de VM libre. Affecter deux cartes VirtIO sans tag, la première au transit `vmbr90`, la seconde à l’Internet simulé `vmbr91`. Relever leurs adresses MAC dans l’onglet **Matériel**. La gestion du rig reste accessible via le pont de gestion. [Inventaire](machines.conf)
4. Installer Debian en mode minimal. Si l’installateur attend un serveur DHCP, choisir l’installation avec configuration réseau différée. Utiliser l’ISO d’installation locale et un compte nominatif. Garder la console Proxmox comme point d’administration du routeur. Prévoir un média d’installation contenant les paquets requis si l’ISO disponible en dépend.

## Configurer RTR-01

Dans la console de la VM, exécuter `ip -br link` et comparer les adresses MAC aux cartes vues dans Proxmox. Dans l’exemple, `ens18` est le transit et `ens19` l’Internet simulé.

- **Installation Debian minimale avec ifupdown** · Sauvegarder `/etc/network/interfaces` et examiner les éventuelles définitions dans `/etc/network/interfaces.d/`. Utiliser l’[exemple Debian](../../configs/routeur/interfaces.debian), adapté aux noms constatés. Conserver les définitions de boucle locale et vérifier que chaque carte ne possède qu’une définition active. Installer le [fichier sysctl](../../configs/routeur/90-sae-rtr-01.conf) sous `/etc/sysctl.d/`, puis redémarrer la VM depuis sa console.
- **Image avec NetworkManager** · Depuis la console, utiliser `sudo bash Configurer-Linux.sh RTR-01 ens18 ens19` avec les noms confirmés. Le script du pack configure les cartes dans l’ordre transit, Internet simulé et active le routage IPv4. Utiliser un seul gestionnaire pour les deux cartes. [Script fourni](bash/Configurer-Linux.sh)

Les deux sous-réseaux sont directement connectés. La VM utilise uniquement ces deux interfaces, sans route par défaut, DNS, DHCP serveur ni NAT. La commande `sysctl net.ipv4.ip_forward` doit renvoyer `1`. Les événements de démarrage et de réseau se consultent via `journalctl -b`. [Routage IPv4 Linux](https://docs.kernel.org/networking/ip-sysctl.html)

## Exécuter la recette

Utiliser `TEL-01` ou un client Debian de test sur `vmbr91` en `198.51.100.20/24`, avec passerelle `198.51.100.1`. Le DNS `198.51.100.53` intervient après sa mise en service. Pour contrôler le transfert de trafic avant la tâche 14, utiliser une VM de test reliée uniquement à `vmbr90` en `203.0.113.3/29` avec passerelle `203.0.113.1`, après avoir confirmé que l’adresse est libre. L’essai utilise des adresses IP et fonctionne sans DNS.

| Depuis | Contrôle | Résultat attendu |
| --- | --- | --- |
| `RTR-01` | `ip -br -4 addr`, `ip -4 route show table main`, `sysctl net.ipv4.ip_forward` | Les deux sous-réseaux connectés, le routage actif, aucune route par défaut ni route vers les réseaux `10.20.x.x`. |
| `TEL-01` | `ping -c 3 198.51.100.1` puis `ping -c 3 203.0.113.1` | Les deux IP du routeur répondent. |
| `TEL-01` | `ping -c 3 203.0.113.3` pendant que la VM de test côté transit est active et accepte ICMP | Réponse d’un **autre** hôte sur le transit. Ce trajet vérifie le transfert à travers le routeur. |
| `RTR-01` | `ip -4 route get 10.20.60.3` | Échec de résolution de route vers la gestion Proxmox. |
| Proxmox | Vérifier les paramètres des deux ponts et les cartes des VM | Aucun port physique sur les ponts. Les deux réseaux de test sont distincts du pont de gestion. |

Consigner le nom du nœud, la date et les sorties des essais sur le ticket #30. Les résultats du 17 décembre 2026 figurent dans la [recette de RTR-01](recette-rtr-01.md). Après l’essai, arrêter la VM de test et libérer `.3` pour les publications du site. Pour reprendre après une erreur de configuration de `RTR-01`, restaurer les fichiers sauvegardés depuis sa console.

## Transmettre à la tâche 14

Indiquer à Corentin le pont WAN retenu. `FW-01` reçoit `203.0.113.2/29` avec `203.0.113.1` comme passerelle amont. Le transit sert ensuite à tester les publications pfSense depuis l’Internet simulé. [Ticket #31](https://github.com/RavenJB/SAE-S7/issues/31) · [Fiche pfSense](pfSense-CE.md)
