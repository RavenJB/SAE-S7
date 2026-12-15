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

Proposer **Debian 13 amd64 en installation minimale**. Son avance de 0,15 point sur Ubuntu dépend du réemploi des images et procédures, pondéré à 15 %. Debian obtient 5/5 et Ubuntu 3/5 sur ce critère. Si Ubuntu passe à 4/5, les deux distributions atteignent 4,30/5. À note de réemploi identique, Ubuntu devance Debian de 0,15 point. Tester la configuration des interfaces réseau sur les images minimales avant de confirmer ces notes.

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

Les cinq VM nécessitent 9 Gio en plus des 1,75 Gio déjà utilisés sur le nœud lors du relevé. La marge théorique avant les surcoûts de virtualisation est donc de **4,74 Gio** (15,49 − 1,75 − 9), à consommation initiale constante.

La répartition sépare les applications exposées et les bases. Les 104 Gio de disques virtuels excluent les ISO, les instantanés et les sauvegardes. Contrôler la capacité physique avant création. Ce scénario couvre uniquement le parcours externe et suppose que les applications disposent de la résolution DNS interne.

## Validation avant arbitrage

- Confirmer l’image amd64 et son intégrité, les ressources du stockage, les interfaces et l’accès aux paquets dans le réseau isolé. Aucun raccordement externe sans validation enseignante.
- Valider les 2 Gio de `WEB-01` sous charge. Pendant le [transfert de 128 Mio dans Nextcloud](ADR-0007-echange-clients.md#validation-avant-arbitrage), consulter la vitrine et un dossier Redmine. Relever le pic de mémoire de la VM, la mémoire disponible sur le nœud et les éventuelles erreurs. Si la mémoire de la VM est insuffisante, vérifier la marge réelle du nœud avant de refaire l’essai avec 4 Gio. Les cinq VM totaliseraient alors 11 Gio, pour une marge théorique de **2,74 Gio** (15,49 − 1,75 − 11).
- Vérifier les dépendances sur les images de test, la jonction Samba à l’AD, la messagerie et une alerte Zabbix lors de séances distinctes. Conserver versions, journaux de test et consommation observée. Revoir la décision si un service critique reste incompatible.
- Tenir un inventaire des sources et fins de support. Suivre les avis Debian et les dépôts applicatifs séparément. Tester les correctifs sur une copie sauvegardée, vérifier le service après mise à jour et réexaminer la couverture des paquets avant août 2028.

## Références et décisions liées

- [Comparatif M3, choix 8](../../livrables/M3-choix-solutions.md#choix-8--distribution-linux-des-serveurs), [compatibilité et cycles de support](../../livrables/M3-compatibilite-linux.md) et [plan réseau](../../livrables/M10-plan-reseau.md).
- [Virtualisation](ADR-0002-virtualisation.md), [supervision](ADR-0004-supervision.md), [messagerie](ADR-0005-messagerie.md), [extranet](ADR-0006-extranet.md) et [échange de documents](ADR-0007-echange-clients.md).
