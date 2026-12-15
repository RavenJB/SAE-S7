# ADR-0008 – Choisir la distribution Linux des serveurs

**Statut** · proposé · **Date de proposition** · 2026-12-15

## Contexte et critères décisifs

La maquette doit justifier le système et le dimensionnement de ses serveurs Linux (S5), assurer le suivi des correctifs (Q6) et rester sans achat (T1). Le périmètre couvre les VM de services généralistes. Proxmox, le pare-feu, le NAS spécialisé et le contrôleur de domaine conservent leurs plateformes propres.

## Options étudiées

| Option | Atouts | Limites |
| --- | --- | --- |
| Debian 13 (4,30/5) | Famille déjà prévue dans les scripts. Support complet jusqu’en août 2028, puis LTS jusqu’en juin 2030. | Couverture des paquets à vérifier au passage en LTS. |
| Ubuntu Server 24.04 LTS (4,15/5) | Maintenance standard de Main jusqu’en mai 2029 et documentation de jonction AD détaillée. | Adapter les images et la configuration réseau des VM. Vérifier séparément les paquets hors Main. |
| Debian 12 (3,50/5) | Même famille, versions plus anciennes disponibles pour une contrainte applicative. | Déjà en LTS, échéance en juin 2028. Migration à préparer plus tôt. |

## Décision proposée et justification

Proposer **Debian 13 amd64 en installation minimale**. Les trois distributions couvrent les logiciels étudiés. Le gain de 0,15 point sur Ubuntu suppose que les scripts de la maquette restent réutilisables. Tester en particulier la gestion des interfaces réseau sur l’image minimale. Si l’adaptation est équivalente, le score ne départage plus les deux distributions. Privilégier alors celle dont les paquets nécessaires restent couverts et dont l’installation se reproduit sur le rig.

Les versions de [Ruby](https://packages.debian.org/trixie/ruby) et [PHP](https://packages.debian.org/trixie/php) proposées dans Trixie, respectivement 3.3 et 8.4, figurent dans les plages annoncées par [Redmine 7.0](https://www.redmine.org/projects/redmine/wiki/RedmineInstall) et [Nextcloud 35](https://docs.nextcloud.com/server/stable/admin_manual/installation/system_requirements.html). L’installateur Modoboa reste en bêta. Prévoir un essai à part avant de figer le système de `MAIL-01`.

## Conséquences

**Relevé Proxmox du 15 décembre 2026.** La synthèse du nœud `pve` affiche Proxmox VE 9.3.1, 12 processeurs logiques et 15,49 Gio de mémoire, dont 1,75 Gio utilisés au moment du relevé. La capacité de `local-lvm` et les ISO disponibles restent à contrôler. Les valeurs suivantes sont des allocations prévues, sans mesure de charge applicative.

L’[inventaire M10](../../livrables/M10-vms/machines.conf) totalise 37 Gio de RAM pour 16 VM. Même en retirant `DC-01` et `RTR-01` quand le serveur AD et le routeur physiques sont utilisés, les 32 Gio restants dépassent la mémoire du rig. Préparer la démonstration V4/V5 avec le routeur Cisco et les cinq VM suivantes.

| Rôle pour la recette | vCPU | RAM en Gio | Disque virtuel en Gio |
| --- | ---: | ---: | ---: |
| FW-01, filtrage et publication | 2 | 2 | 16 |
| WEB-01, vitrine, extranet et transfert | 2 | 2 | 24 |
| DB-01, bases internes distinctes | 2 | 2 | 24 |
| DNS-EXT-01, résolution publique simulée | 1 | 1 | 16 |
| EXT-01, navigateur du client | 2 | 2 | 24 |
| **Total** | **9** | **9** | **104** |

Il reste théoriquement 6,49 Gio pour l’hôte, les surcoûts de virtualisation et les autres usages. La répartition sépare les applications exposées et les bases. Les deux services web partagent 2 Gio pour le premier essai. Si la mémoire manque, tester 4 Gio pour `WEB-01` après contrôle de la marge sur le nœud. Les 104 Gio logiques excluent les ISO, les instantanés et les sauvegardes. Contrôler le volume physique avant création. Cette sélection couvre le parcours externe et suppose la résolution interne disponible pour les applications. Elle ne dimensionne pas tout le SI.

## Validation avant arbitrage

- Confirmer l’image amd64 et son intégrité, les ressources du stockage, les interfaces et l’accès aux paquets dans le réseau isolé. Aucun raccordement externe sans validation enseignante.
- Vérifier les dépendances sur les images de test, la jonction Samba à l’AD, la messagerie et une alerte Zabbix lors de séances distinctes. Conserver versions, journaux de test et consommation observée. Revoir la décision si un service critique reste incompatible.
- Tenir un inventaire des sources et fins de support. Suivre les avis Debian et les dépôts applicatifs séparément. Tester les correctifs sur une copie sauvegardée, vérifier le service après mise à jour et réexaminer la couverture des paquets avant août 2028.

## Références et décisions liées

- [Comparatif M3, choix 8](../../livrables/M3-choix-solutions.md#choix-8--distribution-linux-des-serveurs), [compatibilité et cycles de support](../../livrables/M3-compatibilite-linux.md) et [plan réseau](../../livrables/M10-plan-reseau.md).
- [Virtualisation](ADR-0002-virtualisation.md), [supervision](ADR-0004-supervision.md), [messagerie](ADR-0005-messagerie.md), [extranet](ADR-0006-extranet.md) et [échange de documents](ADR-0007-echange-clients.md).
