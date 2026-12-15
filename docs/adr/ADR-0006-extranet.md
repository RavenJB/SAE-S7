# ADR-0006 – Choisir l’extranet de consultation des dossiers

**Statut** · proposé · **Date de proposition** · 2026-12-15

## Contexte et critères décisifs

Un client doit consulter ses dossiers après authentification depuis l’Internet simulé (V4). Les fiches restent en base interne (V6). Le site vitrine est public. Le portail doit limiter chaque client à ses dossiers et rester exploitable par une seule personne (Q1, Q2, Q4 à Q7, T1). Le choix de l’application exige la validation des enseignants.

## Options étudiées

| Option | Atouts | Limites |
| --- | --- | --- |
| Redmine 7.0 (4,20/5) | Projets privés, rôles, champs personnalisés et historique disponibles. | Vocabulaire à adapter, modules inutiles à désactiver et dépendances Ruby à maintenir. |
| Application Django 5.2 LTS (3,80/5) | Écrans limités au besoin métier, modèle de dossier libre. | Filtrage par client, tests d’autorisation, interface et migrations à maintenir par l’équipe. |

## Décision proposée et justification

Proposer **Redmine 7.0**, au dernier correctif maintenu. Créer un projet privé par organisme client et une demande de type « Dossier » par affaire. Par exemple, la fiche fictive `A-001` indique « Étude de mobilité », son état, sa dernière modification et le lien vers l’espace de transfert du projet. Les informations de suivi sont en base. Les pièces volumineuses passent par l’[échange de documents](ADR-0007-echange-clients.md).

Donner à chaque interlocuteur un compte individuel de consultation limité à son projet. Réserver la mise à jour des fiches aux salariés affectés. Désactiver l’inscription libre et les fonctions inutilisées. Si les enseignants demandent un parcours métier que Redmine ne permet pas, reprendre la comparaison avec le portail Django.

## Conséquences

- Sur `WEB-01` en DMZ, séparer la vitrine de `extranet.valdore-services.fr`. Publier le portail en HTTPS. Les clients externes ne reçoivent aucun compte dans l’AD des salariés.
- Sur `DB-01`, prévoir une base `extranet` distincte de la comptabilité et du service d’échange. PostgreSQL 17 est une cible commune aux deux applications, disponible [dans Debian 13](https://packages.debian.org/trixie/postgresql) et [maintenue jusqu’en novembre 2029](https://www.postgresql.org/support/versioning/). Confirmer le moteur en tâche 26 avant installation.
- N’autoriser le flux applicatif de `WEB-01` vers `DB-01` que sur le port du moteur retenu. Vérifier le certificat du serveur, limiter le rôle applicatif à sa base et séparer les opérations de migration. Prévoir un export nocturne et une restauration d’essai.
- Surveiller les [avis Redmine](https://www.redmine.org/projects/redmine/wiki/Security_Advisories). Le correctif 7.0.2 a notamment traité une divulgation de noms de projets privés. Refaire le test de séparation après mise à jour.

## Validation avant arbitrage

Présenter aux enseignants la [question de validation V4](../../livrables/M3-choix-solutions.md#validation-de-la-tâche-06). Reporter leur réponse datée et le lien vers la décision d’équipe avant de changer le statut. Aucune approbation n’est enregistrée ici.

Pour la recette des tâches 25 et 26, ouvrir la vitrine depuis `EXT-01`, puis vérifier que le portail demande une connexion. Le client A voit `A-001` et le client B voit uniquement `B-001`. Vérifier le refus d’accès croisé, y compris via le lien de la fiche. Conserver les captures et la preuve de lecture en base après mise à jour de la fiche par le salarié. Aucun poste client ne doit joindre directement la base.

## Références et décisions liées

- [Comparatif M3, choix 6](../../livrables/M3-choix-solutions.md#choix-6--extranet-clients) · [Exigences V4 et V6](../SAE_Cyber_Valdore_Services.md#services) · [Plan M10](../../livrables/M10-plan-reseau.md).
- [Projets privés](https://www.redmine.org/projects/redmine/wiki/RedmineProjectSettings), [rôles](https://www.redmine.org/projects/redmine/wiki/RedmineRoles), [prérequis Ruby et bases](https://www.redmine.org/projects/redmine/wiki/RedmineInstall), [sauvegarde](https://www.redmine.org/projects/redmine/wiki/RedmineBackupRestore) et [validation TLS PostgreSQL](https://www.postgresql.org/docs/17/libpq-ssl.html).
- [ADR-0003 – Sauvegarde](ADR-0003-nas-sauvegarde.md) et [ADR-0008 – Linux](ADR-0008-linux.md).
