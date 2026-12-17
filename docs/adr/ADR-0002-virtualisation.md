# ADR-0002 – Choisir la plateforme de virtualisation

**Statut** · Accepté le 11 décembre 2026 · Proposition du 26 novembre 2026

## Contexte et critères décisifs

La maquette doit héberger plusieurs VM, isoler leurs réseaux et se raccorder aux équipements Cisco (R1–R4, S5). L’isolation et la souplesse des VLAN pèsent le plus dans M3. Le rig `1476` est disponible pour l’équipe. Le [compte rendu du 11 décembre](../../livrables/M9-suivi-client.md#séance-de-travail-du-11-décembre-2026) consigne l’installation de Proxmox VE.

## Options étudiées

| Option | Atouts | Limites |
| --- | --- | --- |
| Proxmox VE (4,65/5) | Ponts Linux, VLAN 802.1Q et gestion centralisée des VM et de leurs sauvegardes. | Hôte dédié et accès d’administration nécessaires pour ce scénario. Prise en main plus exigeante. |
| VirtualBox (3,90/5) | Exploitation plus simple sur un poste selon M3, réseaux internes et ponts. | Passage du trunk VLAN jusqu’au Catalyst à vérifier avec la carte réseau et l’OS hôte. |
| VMware Workstation Pro (3,90/5) | Hyperviseur de poste de travail sans coût de licence, mieux noté que VirtualBox pour l’isolation et les VLAN. | Moins bien noté que VirtualBox pour les ressources et la simplicité sur poste dans le scénario étudié. |

## Décision et justification

Retenir **Proxmox VE** sur le rig `1476` pour les VM de la maquette. Le pont `vmbr0` sépare les réseaux internes par VLAN. Deux ponts internes isolent le transit WAN et l’Internet simulé. Le contrôleur de domaine physique `serveur-34` rejoint le VLAN 20 via le Catalyst. VirtualBox et VMware Workstation Pro restent disponibles pour les essais locaux.

## Conséquences

- Une panne du rig affecte plusieurs services et l’accès des VM à l’annuaire. Le contrôleur de domaine reste sur son propre hôte.
- Un repli sur poste change le câblage virtuel et les procédures de déploiement. Versionner ces procédures et les configurations pour rejouer la recette après une migration.

## Validation sur la maquette

La [PR #36](https://github.com/RavenJB/SAE-S7/pull/36) documente la séparation de deux VM Alpine sur `vmbr0`. Vérifier séparément le passage des VLAN sur le Catalyst, l’accès à `serveur-34` et la disponibilité de la console de secours avant toute évolution de la gestion. Les [profils M10](../../livrables/M10-vms/README.md#démarrage-rapide-sur-proxmox) dépassent la capacité physique du stockage en taille virtuelle. Suivre la consommation du volume et dimensionner chaque scénario avant démarrage.

## Références et décisions liées

- [Matrice M3 de virtualisation](../../livrables/M3-choix-solutions.md#choix-2--virtualisation--proxmox-ve-virtualbox-vmware-workstation-pro).
- [ADR-0001 – Pare-feu](ADR-0001-pare-feu.md) pour les interfaces et VLAN et [ADR-0003 – Sauvegarde](ADR-0003-nas-sauvegarde.md) pour le stockage dédié.
- [Guide Proxmox VE](https://pve.proxmox.com/pve-docs/pve-admin-guide.pdf), [manuel VirtualBox](https://download.virtualbox.org/virtualbox/7.2.10/UserManual.pdf) et [licence de VMware Workstation Pro](https://blogs.vmware.com/cloud-foundation/2024/11/11/vmware-fusion-and-workstation-are-now-free-for-all-users/).
