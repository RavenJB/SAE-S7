# SAE-S7
Conception et déploiement d’un système d’information

Ce projet utilise les [skills de Matt Pocock](https://github.com/mattpocock/skills). Leur installation est un prérequis pour contribuer au développement.

Les [décisions d’architecture](docs/adr/README.md) suivent le skill [architecture-decision-records](https://github.com/wshobson/agents/blob/main/plugins/documentation-generation/skills/architecture-decision-records/SKILL.md) du plugin `documentation-generation` de la marketplace [`wshobson/agents`](https://github.com/wshobson/agents).

Le [plan de maquette et de test](docs/maquette-et-tests.md) décrit l’environnement commun, les essais locaux et les points à valider avant le développement.

`serveur-34` (nom Windows `Serv2K-25-HP`) héberge Active Directory et le DNS interne du domaine `ad.valdore-services.fr`. Le rig `1476` héberge les VM sous Proxmox VE. Le [guide M10](livrables/M10-vms/README.md#démarrage-rapide-sur-proxmox) décrit les profils, les VLAN et les contrôles avant création.

## Livrables des missions

- [M2 – Dossier documentaire commenté](livrables/M2-dossier-documentaire.md)
- [M3 – Comparaison et choix des solutions](livrables/M3-choix-solutions.md)
- [M7 – Activité et disponibilité du SI](livrables/M7-activite-disponibilite.md) · [Tableau de relevé](livrables/M7-releves.csv)
- [M8 – Analyse de risques de Valdoré Services](livrables/M8-analyse-risques.md)
- [M9 – Suivi du projet et échanges avec le client](livrables/M9-suivi-client.md)
- [M10 – Fiche du premier test de la maquette](livrables/M10-premier-test-maquette.md)
- [M10 – Plan réseau d’intégration](livrables/M10-plan-reseau.md)
- [M10 – Plan de déploiement de la maquette](livrables/M10-plan-deploiement.md)
- [M10 – Partages Samba sur FIC-01](livrables/procedures/partages.md) · [Droits attendus par compte et dossier](livrables/configs/fic-01/droits-attendus.csv)
- [M10 – Cahier de recette de la maquette](livrables/M10-cahier-de-recette.md)
- [M10 – Procédure de l’hyperviseur Proxmox](livrables/procedures/proxmox.md)

## Suivi du projet

[17 décembre 2026 · Tâche 07](livrables/M9-suivi-client.md#séance-du-17-décembre-2026--tâche-07) — Jules Baron, avec l’aide de Codex, a préparé trois propositions pour M3 (T1 en cours). L’adresse initialement envisagée pour le proxy est déjà réservée. Confirmer la nouvelle adresse et arbitrer les ADR 0010 à 0012 en équipe.

- [Rôles et tâches](docs/roles-et-taches.md) : répartition proposée et détail de chaque tâche.
- [Chronologie des travaux](docs/chronologie.md)
