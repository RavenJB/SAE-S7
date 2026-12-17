# Décisions d’architecture

Les ADR documentent les décisions de la maquette Valdoré Services. Les choix de la [mission M3](https://github.com/RavenJB/SAE-S7/issues/3) s’appuient sur le [comparatif pondéré](../../livrables/M3-choix-solutions.md). Pour la [mission M8](https://github.com/RavenJB/SAE-S7/issues/8), le [tableau de correspondance](../securite/README.md) relie les mesures de sécurité aux exigences et aux preuves attendues.

| ADR | Proposition | Statut | Date de proposition |
| --- | --- | --- | --- |
| [0001 – Pare-feu](ADR-0001-pare-feu.md) | Évaluer pfSense CE en premier, avec OPNsense en alternative. | Proposé | 2026-11-26 |
| [0002 – Virtualisation](ADR-0002-virtualisation.md) | Proxmox VE si l’école fournit un hôte dédié, VirtualBox en premier essai sur poste. | Proposé | 2026-11-26 |
| [0003 – NAS et sauvegarde](ADR-0003-nas-sauvegarde.md) | OpenMediaVault avec Restic et rest-server en mode append-only. | Proposé | 2026-11-26 |
| [0004 – Supervision](ADR-0004-supervision.md) | Zabbix 8.0 LTS. | Proposé | 2026-11-26 |
| [0005 – Messagerie](ADR-0005-messagerie.md) | Évaluer Modoboa en premier après mise à jour de la comparaison. | Proposé | 2026-11-26 |
| [0006 – Extranet](ADR-0006-extranet.md) | Redmine 7.0 avec un projet privé par client, à valider par les enseignants. | Proposé | 2026-12-15 |
| [0007 – Échange de documents](ADR-0007-echange-clients.md) | Nextcloud sur HTTPS, avec SFTP en repli. | Proposé | 2026-12-15 |
| [0008 – Serveurs Linux](ADR-0008-linux.md) | Debian 13 minimal sur les VM de services. | Proposé | 2026-12-15 |
| [0009 – Référentiel de sécurité](ADR-0009-referentiel-securite.md) | Guides ANSSI pour Q1 à Q10, benchmarks CIS en complément par produit. | Proposé | 2026-12-17 |

Pour proposer une décision, copier le [modèle d’ADR](template.md) dans `ADR-NNNN-sujet.md` avec le prochain numéro disponible, puis ajouter l’ADR à l’index. Après l’arbitrage, reporter le statut dans les deux fichiers. Si une décision acceptée doit être remplacée, rédiger un nouvel ADR, relier les deux et marquer l’ancien **Remplacé**.

## Intégration M10

| ADR | Proposition | Statut | Date de proposition |
| --- | --- | --- | --- |
| [0013 – Routeur opérateur](ADR-0013-routeur-operateur.md) | Utiliser la VM Debian RTR-01 entre les deux ponts isolés. | Proposé | 2026-12-17 |
