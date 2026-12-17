## Recette sur Proxmox · 17 décembre 2026 à 12 h 11

- `RTR-01` (VM 102, Debian 13) est en service sur le nœud `pve`, avec démarrage automatique.
- `vmbr90` relie le transit WAN à `203.0.113.1/29`. `vmbr91` relie l’Internet simulé à `198.51.100.1/24`. Les deux ponts sont actifs, sans port physique ni adresse hôte configurée.
- La table de routage de `RTR-01` contient uniquement `203.0.113.0/29` et `198.51.100.0/24`. Le transfert IPv4 est actif et `ip -4 route get 10.20.60.3` renvoie une destination réseau inaccessible.

| Départ | Destination | Résultat |
| --- | --- | --- |
| T13-TEST-EXT (104) | `198.51.100.1` | 3/3 |
| T13-TEST-EXT (104) | `203.0.113.1` | 3/3 |
| T13-TEST-EXT (104) | `203.0.113.3` (VM 103) | 3/3 |
| T13-TEST-WAN (103) | `198.51.100.20` (VM 104) | 3/3 |

La recette a également réussi après redémarrage de `RTR-01`. Les VM 103 et 104 ont ensuite été arrêtées pour libérer leurs adresses. L’administration de la VM 102 passe par l’agent invité Proxmox. SSH est désactivé sur le routeur.

Pour la tâche 14 (#31), le WAN de `FW-01` rejoint `vmbr90` avec `203.0.113.2/29` et `203.0.113.1` comme passerelle. L’accord des enseignants sur l’usage de Debian pour R3 reste à consigner. Configuration de référence dans la PR #35.

### Déploiement observé

Le routeur utilise l’image Debian 13 GenericCloud amd64 `20261209-2687`. L’empreinte SHA-512 de l’image a été vérifiée sur le poste et sur le rig. L’image et les trois supports NoCloud ont été transférés sous forme d’ISO via le stockage local. Les deux interfaces sont configurées par Cloud-Init, avec les noms `transit0` et `externe0`. L’agent invité Debian a été installé depuis le paquet officiel transféré hors ligne. Le routeur a 1 vCPU, 1 024 Mio de RAM et un disque de 12 Gio.

| Interface de la VM 102 | Pont | Adresse MAC |
| --- | --- | --- |
| `transit0` | `vmbr90` | `02:19:30:90:00:01` |
| `externe0` | `vmbr91` | `02:19:30:91:00:01` |

Les sorties des essais sont conservées sur le rig dans `/root/sae13/`. Le dernier essai a débuté à 12 h 11 min 59 s. Les services de résolution de noms de la VM écoutent uniquement sur la boucle locale. La sauvegarde du réseau de l’hôte précède l’ajout des ponts.
