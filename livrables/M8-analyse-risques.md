# M8 – Analyse de risques de Valdoré Services

**17 décembre 2026 · Analyse initiale soumise à relecture · [Mission M8, ticket #8](https://github.com/RavenJB/SAE-S7/issues/8)**

Trois décisions sont prioritaires avant la mise en service. Vérifier qu’un compte de sauvegarde ne peut pas altérer les copies existantes, démontrer l’étanchéité des espaces clients et RH, et prévoir comment restaurer les services si le rig devient indisponible. Le dernier point conditionne la reprise même lorsque les sauvegardes nocturnes réussissent.

## Périmètre et biens essentiels

L’analyse porte sur l’[architecture cible](M10-plan-reseau.md) et sur les conséquences pour les 82 salariés et leurs clients pendant la première année d’exploitation. Les scénarios sont des hypothèses. Les contrôles proposés seront réalisés sur la maquette isolée avec des comptes et des données fictifs. Aucun résultat d’audit ni délai de restauration mesuré n’est disponible dans cette analyse.

| Bien essentiel | Supports prévus | Événement redouté et conséquence métier |
| --- | --- | --- |
| Dossiers clients et études | Partages de `FIC-01`, extranet et dépôt sur `WEB-01`, base sur `DB-01`, courrier | Une collectivité reçoit les plans d’une autre ou une équipe livre une étude altérée. La confidentialité des dossiers et les engagements contractuels sont en jeu. |
| Données RH et paie | Dossier RH-Paie, groupes et comptes de l’annuaire sur `serveur-34` | Un salarié consulte une fiche de paie sans autorisation ou modifie les éléments de rémunération. Les personnes concernées subissent une divulgation ou une erreur de paie. |
| Disponibilité des services | Annuaire et DNS, pare-feu `FW-01`, messagerie `MAIL-01`, partages, hôte Proxmox et stockage | Les salariés, dont environ 35 télétravailleurs simultanés, ne peuvent plus ouvrir leurs dossiers ou transmettre les livrables. Un retard peut entraîner des pénalités. |

Le [niveau de service attendu](../docs/SAE_Cyber_Valdore_Services.md#33-volumétrie-et-niveau-de-service) fixe une perte maximale de **la journée de travail précédente**. La messagerie, les dossiers et l’annuaire doivent reprendre en **quelques heures**, les autres services en **une journée**. La direction doit préciser le nombre d’heures acceptable avant le test chronométré. Le créneau de sauvegarde de 20 h à 7 h ne définit pas le délai de reprise.

## Méthode de classement

La [mission M8](../spec/M8-audit-securite.spec.md) demande une analyse simplifiée inspirée d’[EBIOS Risk Manager de l’ANSSI](https://cyber.gouv.fr/securisation/analyse-des-risques/methode-ebios-rm/). Pour chaque menace intentionnelle, on relie l’acteur et son objectif à un événement redouté, puis aux mesures et aux preuves attendues. La panne accidentelle est traitée séparément comme risque de continuité. Les échelles ci-dessous sont proposées pour le projet.

| Niveau | Gravité de la conséquence (G) | Vraisemblance du scénario (V) |
| --- | --- | --- |
| 1 | G1 · Gêne locale et réversible, sans exposition de données sensibles. | V1 · Plusieurs conditions inhabituelles doivent se cumuler. |
| 2 | G2 · Un compte ou un service est touché, avec un périmètre limité et une reprise dans les délais. | V2 · Le scénario dépend d’une défaillance plausible ou d’un accès préalable dont la fréquence est inconnue. |
| 3 | G3 · Divulgation de données sensibles, perte au-delà de la tolérance ou interruption qui dépasse le délai métier. | V3 · Les occasions sont répétées dans l’usage courant et le scénario exige peu de conditions supplémentaires. |

| Gravité et vraisemblance | V1 | V2 | V3 |
| --- | --- | --- | --- |
| G3 | P2 | P1 | P1 |
| G2 | P3 | P2 | P1 |
| G1 | P3 | P3 | P2 |

**P1** demande un arbitrage avant la mise en service du périmètre concerné. **P2** demande une vérification pendant l’intégration, avant la recette finale. **P3** appelle un suivi à la prochaine revue. Ces priorités ordonnent les travaux. Toutes les exigences obligatoires restent applicables. Aucune réduction du risque n’est attribuée à une mesure dont l’efficacité reste à vérifier.

## Cinq scénarios et justification des priorités

| Scénario | Origine, déroulement et impact retenu | Gravité | Vraisemblance | Priorité |
| --- | --- | --- | --- | --- |
| M8-01 · Rançongiciel | Un groupe criminel cherche à extorquer l’entreprise. Les dossiers accessibles en écriture depuis un poste compromis sont chiffrés. Si les anciennes copies sont aussi altérées, les équipes perdent plusieurs jours de travail. | G3 · Perte supérieure à une journée de travail. | V2 · Le §3.2 prévoit l’écriture dans le dossier commun pour tous les salariés. La perte durable suppose aussi l’échec de la protection des copies. | P1 |
| M8-02 · Hameçonnage | Un fraudeur usurpe l’identité d’un correspondant pour prendre le contrôle d’une boîte et envoyer de fausses consignes à une équipe. Le cas retenu se limite au compte courant et à des échanges à rectifier, avec rétablissement du compte en quelques heures. | G2 · Perturbation circonscrite à une boîte, sans fuite sensible dans cette hypothèse. | V2 · Le courrier externe et le webmail offrent des occasions de tromper un salarié. La prise de contrôle suppose que le leurre aboutisse et que l’accès soit accepté. | P2 |
| M8-03 · Compromission d’un compte VPN | Un tiers utilise l’identité d’un télétravailleur pour accéder à distance aux ressources de son groupe. La session doit être interrompue et les accès du salarié rétablis. | G2 · La reprise intervient dans le délai prévu et aucune donnée sensible n’est divulguée dans ce cas. Si le tiers consulte un dossier sensible, retenir G3 comme pour M8-04. | V2 · Environ 35 accès simultanés sont prévus. L’admission du tiers dépend des facteurs exigés et de la révocation des accès. | P2 |
| M8-04 · Fuite de données | Un client consulte le dossier d’une autre collectivité à cause d’un partage trop large. En interne, un salarié non habilité peut de même consulter RH-Paie si les droits hérités sont excessifs. | G3 · Une fois des plans ou bulletins divulgués, retirer le droit ne récupère pas les copies. | V2 · Chaque nouveau projet et changement de groupe peut introduire une erreur d’habilitation. Les droits effectifs restent à tester. | P1 |
| M8-05 · Panne d’un serveur | Le rig `1476` tombe en panne. Si les VM et leurs sauvegardes ne sont accessibles que sur cet hôte, l’équipe perd simultanément les services et le moyen de les restaurer. | G3 · La remise en service des dossiers et du courrier peut dépasser quelques heures. | V2 · Une panne unique suffit dans le profil complet. La fréquence des pannes et la disponibilité d’un hôte de secours sont inconnues. | P1 |

**Pourquoi cinq cotations V2 ?** Le dossier décrit les usages et les dépendances, mais ne fournit pas de fréquence d’incident. Chaque scénario repose sur une condition plausible identifiée dans le tableau. La gravité départage donc les priorités initiales. Une revue devra notamment vérifier les deux hypothèses suivantes.

- Si le compte VPN compromis donne accès à des plans clients sensibles, même dans le cadre normal du travail de son titulaire, l’impact potentiel de M8-03 passe à G3. À vraisemblance égale, le traitement devient P1.
- Si une restauration complète sur une cible indépendante respecte les délais et la perte tolérée, réexaminer la gravité de M8-05. Une simple copie sur un autre disque du même hôte ne suffit pas à justifier une baisse.

Les scénarios peuvent se succéder. Une boîte compromise peut par exemple servir à usurper un échange client. En cas de divulgation, retenir la gravité de M8-04 sans additionner les niveaux. Une absence de preuve sur le second facteur ou sur les copies de secours ne suffit pas à conclure à leur absence.

## Mesures et contrôles à programmer

Dans les fiches suivantes, V1 à V10 désignent les services du cahier des charges. La colonne de vraisemblance du tableau précédent utilise sa propre échelle. Les identifiants des mesures renvoient aux [exigences du §4.3](../docs/SAE_Cyber_Valdore_Services.md#43-exigences) et au [référentiel de sécurité](../docs/securite/README.md). Le [plan M10](M10-plan-deploiement.md) et la [répartition des tâches](../docs/roles-et-taches.md) désignent les pilotes. Les numéros de recette renvoient au [cahier de recette](M10-cahier-de-recette.md).

### M8-01 · Préserver une copie exploitable

**Pilote · rôle 5 avec les rôles 2 à 4, tâches 22, 31, 32 et 35.** Limiter les écritures aux dossiers autorisés (S6, Q1), vérifier le support des versions et leur mise à jour dans l’inventaire (Q6) et sauvegarder chaque nuit les fichiers, l’annuaire, les bases et le courrier (V8). Séparer le compte de dépôt du compte de maintenance pour protéger les versions antérieures (Q8).

**Preuve attendue.** Sur un dépôt de test, montrer que le compte de dépôt peut ajouter une copie et que le remplacement et la suppression de la précédente sont refusés. Lors de la recette 10, restaurer le dossier et comparer l’empreinte du fichier fictif restauré à celle de l’original. Relever l’heure de la dernière copie exploitable et la perte de travail correspondante. Un dépôt protégé contre l’effacement reste tributaire de son support physique (M8-05).

### M8-02 · Limiter les conséquences d’un message frauduleux

**Pilote · rôle 2 avec les rôles 1, 3 et 5, tâches 17, 23, 28, 34, 36 et 42.** Séparer les identités d’administration et d’usage courant (Q3), appliquer la politique de mots de passe (Q5) et protéger l’authentification au webmail (Q4). Relier les traces de navigation et de messagerie (V7, Q7). Le [guide salarié M6](../docs/SAE_Cyber_Valdore_Services.md#57-mission-m6--former-les-utilisateurs-bc-45) doit indiquer comment signaler un message suspect.

**Preuve attendue.** À partir d’un exemple fictif sans collecte d’identifiants, faire identifier le canal de signalement et vérifier que le support peut retrouver l’événement horodaté. Avec un compte de test, vérifier le refus de l’administration et la fin d’accès après révocation. Les recettes 04 et 08 donnent les contrôles du courrier et de la navigation. Elles ne suffisent pas à démontrer le traitement d’un signalement.

### M8-03 · Contenir un accès distant usurpé

**Pilote · rôle 1 avec les rôles 2 et 5, tâches 17, 29, 30 et 34.** Attribuer des accès individuels, chiffrer le tunnel et limiter les destinations aux besoins du groupe (R5, Q1, Q3, Q4). Conserver les événements de connexion (Q7). Le second facteur VPN (Q10) est souhaitable. Consigner le choix et la justification si la protection repose sur un seul facteur.

**Preuve attendue.** Depuis `TEL-01`, vérifier l’accès du salarié à ses dossiers et au courrier, ainsi que le refus des interfaces de gestion (recette 06). En complément, révoquer l’accès du compte fictif et interrompre sa session active. Vérifier séparément que la session initiale ne donne plus accès aux dossiers ni au courrier et qu’une nouvelle connexion échoue. Joindre les traces horodatées de fin de session et de refus, sans code ni secret. Si Q10 est retenu, tester avant révocation la réussite avec les deux facteurs et le refus lorsque l’un ou l’autre manque.

### M8-04 · Isoler les espaces clients et RH

**Pilotes · rôles 3 et 4 avec le rôle 2, tâches 16, 22, 25 à 27 et 30.** Appliquer les [droits du §3.2](../docs/SAE_Cyber_Valdore_Services.md#32-règles-daccès-aux-données) aux groupes et aux espaces clients (S6, V2, V4, V5, Q1). Limiter la publication aux services nécessaires et chiffrer les transferts (Q2, Q4). Restreindre chaque compte applicatif à sa propre base. Réserver l’administration de `DB-01` aux administrateurs habilités, avec des comptes nominatifs depuis le VLAN 40 (V6, Q1, Q3).

**Preuve attendue.** Utiliser deux clients fictifs. Vérifier qu’un document reste accessible à son propriétaire et que l’autre client ne peut ni le lire ni le modifier. Sur RH-Paie, démontrer l’écriture par l’équipe administration-RH-finance, la lecture seule de la direction et le refus pour un consultant. Vérifier que l’extranet accède à sa base et que son compte ne peut pas lire la comptabilité. Comparer la réussite de l’administration autorisée depuis `ADM-01` au refus depuis `PC-01`. Joindre les droits effectifs et les résultats des recettes 03, 05 et 07.

### M8-05 · Reprendre sans dépendre du rig indisponible

**Pilote · rôle 5 avec les responsables des services, tâches 31 à 33 et 39.** Le [profil complet](M10-vms/machines.conf) place `NAS-01`, `BAK-01` et `SUP-01` sur le même rig que les services. Le [contrôleur physique](../docs/adr/ADR-0002-virtualisation.md) est distinct, mais l’accès entre VLAN dépend de `FW-01`. Vérifier où résident réellement les copies, les clés de récupération et les configurations (V8, Q8, T3). Prévoir un moyen d’alerte indépendant du rig (V9).

**Décision à prendre.** Identifier avec l’équipe enseignante un support indépendant et une cible de restauration disponibles sans achat. Si les moyens manquent, consigner le risque et la décision de la direction. Le [projet de sauvegarde](../docs/adr/ADR-0003-nas-sauvegarde.md) doit encore être validé.

**Preuve attendue.** Sur une cible isolée, chronométrer la restauration intégrale d’un serveur, par exemple `FIC-01`, depuis une copie accessible sans le rig. Inclure le rétablissement des dépendances nécessaires, puis vérifier l’ouverture des dossiers et les droits. Comparer la durée et la fraîcheur des données aux objectifs du §3.3. Joindre aussi les résultats de la restauration d’un dossier et d’un compte AD (recette 10). Si seule une restauration sur le rig est possible, mesurer sa durée et laisser la reprise après perte de l’hôte à confirmer.

**Alerte indépendante.** La recette 09 mesure la détection de l’arrêt d’un service lorsque `SUP-01` fonctionne. Pour couvrir la panne du rig, simuler sur la maquette une perte de signal vers un dispositif de supervision hébergé hors du rig. Relever les heures de perte du signal et de réception de l’alerte par l’équipe. Si aucun dispositif indépendant n’est disponible, consigner cette limite dans le plan d’action.

## Réévaluation après déploiement

Le rôle 1 coordonne la revue avec les cinq rôles lors de la [tâche 39](../docs/roles-et-taches.md#tâche-39--auditer-et-sécuriser-m8). Pour chaque scénario, joindre les preuves datées et anonymisées, les observations disponibles de [M7](https://github.com/RavenJB/SAE-S7/issues/7) et les résultats avant et après correction. Réestimer la gravité et la vraisemblance avec la même grille, puis motiver tout changement de priorité. Tant que les preuves manquent, le risque résiduel reste à évaluer.

Le rapport final de M8 consignera pour chaque écart restant la mesure proposée, sa priorité, l’effort estimé, le responsable et la décision de traitement. La revue de cette analyse laisse ouverts l’audit de la maquette et les essais de reprise du [ticket #8](https://github.com/RavenJB/SAE-S7/issues/8).
