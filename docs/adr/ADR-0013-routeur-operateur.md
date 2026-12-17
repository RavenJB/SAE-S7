# ADR-0013 – Simuler le routeur opérateur dans Proxmox

**Statut** · proposé pour la maquette · **Date de proposition** · 2026-12-17

## Contexte et critères décisifs

La tâche 13 couvre R3, le routage entre le transit du site et l’Internet simulé. Le matériel actuellement disponible pour le groupe comprend un Catalyst de niveau 3. Le cahier des charges prévoit également un routeur Cisco. La variante virtuelle doit conserver le cloisonnement de la maquette et permettre à la tâche 14 de raccorder le WAN de `FW-01`.

## Options étudiées

| Option | Atouts | Limites |
| --- | --- | --- |
| Routeur Cisco dédié | Suit le cahier des charges et permet la recette IOS. | Matériel séparé indisponible pour le groupe. |
| Routage opérateur sur le Catalyst | Utilise le matériel présent. | Exige de revoir la configuration du commutateur et la séparation entre transit et LAN. |
| VM Debian `RTR-01` | Déjà prévue pour les essais. Deux ponts privés séparent l’opérateur du LAN et du réseau de gestion. | Nécessite un hôte Proxmox et une validation enseignante pour la recette R3 sur la variante. |

## Décision proposée et justification

Utiliser `RTR-01` pour l’intégration sur le rig. La VM route entre `203.0.113.0/29` et `198.51.100.0/24`. Le Catalyst assure la commutation du site et `FW-01` conserve le routage inter-VLAN et le NAT. Les adresses de transit restent celles du plan M10. [Plan M10](../../livrables/M10-plan-reseau.md)

## Conséquences

- Les deux ponts de la simulation restent internes à Proxmox, sans carte physique, adresse hôte ni passerelle.
- L’administration de la VM passe par la console Proxmox avec des comptes nominatifs. Les journaux Debian restent consultables depuis cette console. L’équipe doit confirmer le mode de supervision si elle souhaite conserver SNMPv3 sur la variante virtuelle.
- Une panne du rig affecte à la fois l’opérateur simulé et les VM qu’il héberge. Si un routeur Cisco devient disponible, conserver l’adressage et rejouer la recette avec le câblage physique.

## Validation avant arbitrage

Faire confirmer aux enseignants que l’essai sur Debian peut compter pour R3. Conserver la table de routage, la preuve de passage entre les deux ponts et la configuration sans secret. [Procédure et recette](../../livrables/M10-vms/routeur-operateur.md)

## Références et décisions liées

[Ticket #30](https://github.com/RavenJB/SAE-S7/issues/30) · [Cahier des charges §4.1](../SAE_Cyber_Valdore_Services.md#41-contraintes-imposées) · [Pare-feu](ADR-0001-pare-feu.md) · [Virtualisation](ADR-0002-virtualisation.md) · [Serveurs Linux](ADR-0008-linux.md).
