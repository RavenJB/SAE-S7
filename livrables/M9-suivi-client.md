# M9 – Suivre le projet et rendre compte au client

État : suivi initial. Le dépôt Git est l’espace de travail ; GitHub Issues reste la source de vérité des tickets lorsque l’accès sera disponible.

## Séance de travail du 17 décembre 2026

L’[import des comptes et des groupes AD](https://github.com/RavenJB/SAE-S7/issues/24) a été testé en simulation puis exécuté sur `serveur-34`. La [procédure et les résultats](procedures/ad.md) couvrent l’organisation des 20 comptes fictifs, les droits par service et par projet et la création en masse (S1, S6, Q1, T5). Le second passage sur le serveur n’a apporté aucune modification.

Pour respecter Q5, pfSense, Modoboa et Zabbix disposent chacun d’une identité LDAP distincte. La lecture des comptes et des groupes a été vérifiée pour les trois identités. La création sur un annuaire vide simulé et le rejeu sans modification sur le domaine existant ont été acceptés pour la recette du ticket #24.

La [tâche 17](https://github.com/RavenJB/SAE-S7/issues/37) a séparé les comptes courant et administratif du support et limité la délégation au déverrouillage des salariés (Q3). Les [contrôles sur le serveur](procedures/strategies-ad.md) confirment les deux politiques de mots de passe (Q5) et les trois GPO. Aucun poste Windows n’est encore joint. Le contrôle des GPO sur poste (S2), les lecteurs réseau, le proxy et le certificat restent à valider avec les autres services.

## Séance du 17 décembre 2026 – Tâche 07

Jules Baron, avec l’aide de Codex, a préparé les [comparaisons M3](M3-choix-solutions.md#choix-9--proxy-de-navigation), les [ADR 0010 à 0012](../docs/adr/README.md#tâche-07--accès-et-certificats) et les [références M2](M2-dossier-documentaire.md#proxy-vpn-et-certificats) du [ticket #19](https://github.com/RavenJB/SAE-S7/issues/19). T1 reste en cours. Les contrôles documentaires ne valident pas le déploiement de R5, R6, V7, Q4, Q6, Q7 ou Q10.

Le plan M10 affecte `10.20.20.40` à la supervision. Confirmer `.41` pour le proxy et vérifier avec le rôle 2 le groupe VPN, le nom du contrôleur et la révocation des certificats. Consigner l’arbitrage d’équipe avant de fermer le ticket. Les essais sur la maquette relèvent des tâches 28 à 30.

## Séance de travail du 11 décembre 2026

Auteurs : Pierre Badelek et Corentin Meersseman.

Travail réalisé : raccordement en Ethernet du rig n° `1476` et d’un poste d’administration au Catalyst 3750 ; installation de Proxmox VE sur le rig avec l’adresse de gestion `10.20.60.3/27` ; vérification de l’accès au serveur par ping depuis le poste d’administration. Choix du rig `1476` et des paramètres d’installation consignés sur le [ticket #13](https://github.com/RavenJB/SAE-S7/issues/13). L’état détaillé et l’ordre de reprise sont dans l’[état de la maquette M10](M10-etat-maquette.md).

Exigences modifiées et preuves : S5 et T1 en cours (hôte de virtualisation installé, ADR-0002 encore à arbitrer). R2 non commencée : le Catalyst n’a pas encore de configuration. Preuve : ping du poste d’administration vers `10.20.60.3`, sans capture conservée.

Difficultés : le poste d’administration utilise `10.20.60.2`, adresse réservée à la gestion du Catalyst. Proxmox n’a ni accès Internet ni dépôt sans abonnement. La configuration initiale du Catalyst nécessite un câble console, sauf configuration existante ou configuration express sur un switch vierge.

Décisions et demandes client : hôte Proxmox sur le rig `1476`, Active Directory sur un serveur physique dédié (désormais `serveur-34`). Questions à poser aux enseignants : gestion du rig sur le réseau de l’école ou non, nombre de cartes réseau, ports attribués, réinitialisation et image IOS du Catalyst, accès Internet pour les mises à jour.

Prochaines étapes : passer le poste d’administration en `10.20.60.10/27` ; rendre `vmbr0` compatible VLAN ; configurer les VLAN, le port d’accès et le trunk du Catalyst ; déplacer la gestion de Proxmox sur `vmbr0.60` ; activer le dépôt sans abonnement ; créer `FW-01` ; passer l’ADR-0002 en « accepté ».

## Séance de travail du 26 novembre 2026

Auteurs à confirmer par le groupe : Codex a préparé les documents de travail sur la branche `codex/mission-03-choix-solutions`. Le ou les étudiants responsables de la séance n’ont pas été communiqués et doivent être ajoutés ici.

Travail effectué : lecture du brief et des spécifications ; création de la branche M3 ; rédaction d’une comparaison initiale de cinq familles de solutions et de propositions d’architecture ; création de cinq ADR proposés ; collecte commentée de références M2 ; création du présent suivi initial.

État des exigences : seuls les livrables documentaires M2/M3/M9 sont en cours de rédaction. Aucune exigence de déploiement n’est déclarée réalisée ou validée. Le choix de pare-feu, de virtualisation, de NAS/sauvegarde, de supervision et de messagerie est proposé, non encore accepté par le groupe ou l’enseignant. Les preuves de fonctionnement seront ajoutées après déploiement et recette.

Difficultés et points à confirmer : l’accès aux ressources CPU/RAM/disque et au serveur scolaire de virtualisation n’est pas encore connu ; l’image de pare-feu et le câblage du Catalyst 3750 ne sont pas confirmés ; les choix de solutions et le plan IP sont provisoires ; le registre GitHub Issues n’a pas pu être consulté pendant cette séance.

Prochaines étapes : relire et valider les notes et hypothèses M3 ; confirmer auprès de l’équipe enseignante les hôtes, ressources et interfaces disponibles ; vérifier les contraintes du domaine d’extranet et de messagerie de maquette ; créer ou retrouver les tickets GitHub de M3/M2/M9 dès que l’accès au dépôt de tickets est rétabli ; ajouter les noms d’auteurs, retours client et décisions de la prochaine séance.

## État initial des exigences

État accepté pour le tableau : non commencée, en cours, réalisée, validée. « Réalisée » signifie qu’un élément est construit ou documenté ; « validée » exige une preuve identifiée. À ce stade, les documents sont en cours et aucune exigence technique n’a de preuve de validation.

| Domaine | Exigences | État initial | Preuve |
|---|---|---|---|
| Réseau | R1–R6 | Non commencées | Aucune |
| Systèmes | S1–S6 | Non commencées | Aucune |
| Services | V1–V10 | Non commencées | Aucune |
| Sécurité | Q1–Q10 | Non commencées | Aucune |
| Qualité/exploitation | T1–T5 | T1 en cours ; autres non commencées | Comparatif provisoire M3 ; ADR proposés, à valider |
| Mission M2 | Dossier documentaire commenté | En cours | Première collecte dans `M2-dossier-documentaire.md` |
| Mission M3 | Matrices et décisions | En cours | Première version dans `M3-choix-solutions.md` et ADR proposés |
| Mission M9 | Compte rendu, exigences, demandes | En cours | Présent fichier et README |

## Registre des échanges avec le client

| Date | Demande ou retour | Décision | Prise en compte |
|---|---|---|---|
| À compléter | Aucun échange client consigné dans le dépôt à la date de cette version | À renseigner après le point client | En attente |

## Outil partagé et tickets

Le dépôt exige GitHub Issues comme source de vérité et Trello comme vue visuelle. L’outil et ses tickets sont à rattacher dès que l’accès est opérationnel. Lors de cette séance, la CLI `gh` n’était pas installée et l’intégration GitHub n’a pas permis de retrouver le dépôt ; aucun ticket n’est donc déclaré créé ni attribué. Ne pas utiliser ce tableau local comme substitut permanent aux issues.

## Format de compte rendu à reprendre après chaque séance

Date :
Auteurs :
Travail réalisé :
Exigences modifiées et preuves :
Difficultés :
Décisions et demandes client :
Prochaines étapes :
