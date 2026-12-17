# Décisions d’architecture

Les ADR documentent les décisions de la maquette Valdoré Services. Les choix de la [mission M3](https://github.com/RavenJB/SAE-S7/issues/3) s’appuient sur le [comparatif pondéré](../../livrables/M3-choix-solutions.md). Pour la [mission M8](https://github.com/RavenJB/SAE-S7/issues/8), le [tableau de correspondance](../securite/README.md) relie les mesures de sécurité aux exigences et aux preuves attendues.

| ADR | Proposition | Statut | Date de proposition |
| --- | --- | --- | --- |
| [0001 – Pare-feu](ADR-0001-pare-feu.md) | OPNsense 26.7, installable hors ligne, à la place de pfSense CE. | Accepté le 2026-12-17 | 2026-11-26 |
| [0002 – Virtualisation](ADR-0002-virtualisation.md) | Proxmox VE sur le rig `1476`, annuaire sur `serveur-34`. | Accepté le 2026-12-11 | 2026-11-26 |
| [0003 – NAS et sauvegarde](ADR-0003-nas-sauvegarde.md) | OpenMediaVault avec Restic et rest-server en mode append-only. | Proposé | 2026-11-26 |
| [0004 – Supervision](ADR-0004-supervision.md) | Zabbix 8.0 LTS. | Proposé | 2026-11-26 |
| [0005 – Messagerie](ADR-0005-messagerie.md) | Proposer un essai Mailu avec ClamAV pour V3. Arbitrer V10 en équipe. | Proposé | 2026-11-26 |
| [0006 – Extranet](ADR-0006-extranet.md) | Redmine 7.0 avec un projet privé par client, à valider par les enseignants. | Proposé | 2026-12-15 |
| [0007 – Échange de documents](ADR-0007-echange-clients.md) | Nextcloud sur HTTPS, avec SFTP en repli. | Proposé | 2026-12-15 |
| [0008 – Serveurs Linux](ADR-0008-linux.md) | Debian 13 minimal sur les VM de services. | Proposé | 2026-12-15 |
| [0009 – Référentiel de sécurité](ADR-0009-referentiel-securite.md) | Guides ANSSI pour Q1 à Q10, benchmarks CIS en complément par produit. | Proposé | 2026-12-17 |

## Tâche 07 – Accès et certificats

| ADR | Proposition | Statut | Date de proposition |
| --- | --- | --- | --- |
| [0010 – Proxy](ADR-0010-proxy.md) | Squid sur Debian 13, sortie directe bloquée par pfSense. | Proposé | 2026-12-17 |
| [0011 – Authentification VPN](ADR-0011-authentification-vpn.md) | Certificat individuel, compte AD sur LDAPS et groupe `GG-VPN`. | Proposé | 2026-12-17 |
| [0012 – Autorité de certification](ADR-0012-autorite-certification.md) | Autorité OpenSSL dédiée hors ligne pour la maquette. | Proposé | 2026-12-17 |

## Proposer une décision

Pour proposer une décision, copier le [modèle d’ADR](template.md) dans `ADR-NNNN-sujet.md` avec le prochain numéro disponible, puis ajouter l’ADR à l’index. Après l’arbitrage, reporter le statut dans les deux fichiers. Si une décision acceptée doit être remplacée, rédiger un nouvel ADR, relier les deux et marquer l’ancien **Remplacé**.

## Intégration M10

| ADR | Proposition | Statut | Date de proposition |
| --- | --- | --- | --- |
| [0013 – Routeur opérateur](ADR-0013-routeur-operateur.md) | Utiliser la VM Debian RTR-01 entre les deux ponts isolés. | Proposé | 2026-12-17 |
