# Quelles consignes aident à préparer le réseau M10 ?

**Le contexte métier B gagne selon la règle enregistrée.** Son score médian atteint 19/20 contre 16 pour la racine minimale. L’ensemble complet atteint 20. Son gain d’un point sur B reste inférieur aux deux points requis. La mesure porte sur la préparation d’une recette réseau, sur une seule tâche, avec trois répétitions par condition.

| Corpus | Candidats anonymes et scores sur 20 | Médiane | Jetons d’entrée médians |
| --- | --- | ---: | ---: |
| A · ensemble complet | F2 20, F3 19, F8 20 | 20 | 66 854 |
| B · domaine | F4 19, F5 19, F7 19 | 19 | 58 200 |
| C · racine minimale | F1 15, F6 16, F9 16 | 16 | 41 383 |

Les jetons additionnent les deux tours du client, consignes communes et cache compris. A a consommé 8 654 jetons d’entrée médians de plus que B. Aucun recul de la note médiane avec le texte supplémentaire. L’expérience mesure le coût et l’effet des ensembles. Elle ne permet pas d’attribuer un point à un fichier particulier ni de généraliser aux autres missions.

## Protocole et contrôle des fuites

Le [protocole initial](protocol.json) est enregistré dans `1b21e55`, avant les essais sur la base `ad55953`. Chaque candidat devait fournir le fichier JSON de référence des deux profils Proxmox pour le [ticket réseau](https://github.com/RavenJB/SAE-S7/issues/20). La première série a obtenu **0/20 pour les neuf participants**. Le client non interactif a refusé toutes les lectures Git. Les réponses d’erreur ne contenaient aucun livrable exploitable. Ces neuf résultats sont conservés à part.

La [modification enregistrée](protocol-broker.json) dans `708679f` a remplacé l’accès au shell pour les trois groupes. La deuxième série utilise neuf dépôts propres sans historique parent. Les arborescences diffèrent uniquement par les fichiers Markdown. Les scripts, configurations, CSV et attributs Git sont identiques. Les pièces binaires sont absentes des trois groupes. A offre les 48 Markdown et la documentation Markdown des deux packs demandés par le README d’origine. B offre la racine courte et les sept fichiers de domaine énumérés dans le protocole. C offre uniquement la racine minimale en plus des sources communes.

Le [lanceur](run.mjs) a ouvert deux sessions éphémères par répétition avec le modèle par défaut de Codex CLI. La première a demandé les fichiers depuis une liste de noms. La seconde a reçu la demande et les contenus correspondants extraits du commit, dans la limite de 12 fichiers et de 210 000 octets. Les calibrations ont vérifié le chargement d’un marqueur racine et l’absence de compétences personnelles dans le contexte minimal. Les noms et les consignes injectées sont comptés séparément du contenu demandé.

Le [contrôle des traces](blind.mjs) a vérifié 18 sessions distinctes, trois arbres, une seule empreinte des sources communes, les lectures et leurs empreintes. Aucune commande d’acteur ni demande rejetée dans cette série. L’instrumentation observe la livraison du fichier, sans prouver que chaque phrase a été utilisée. Les journaux bruts restent locaux.

Le juge indépendant `gpt-6.1-terra` a reçu neuf ajouts mélangés contenant uniquement les objets JSON normalisés, sans nom de branche, SHA, note de l’acteur ni condition. Les [16 sondes automatiques](../tools/probes.mjs) couvrent le format, les identités, les cartes, l’annuaire et la gestion. Les quatre points restants portent sur les préconditions de migration. Les [résultats par candidat](results.json) conservent les bits par critère dans l’ordre du protocole.

## Lectures et erreurs

L’[inventaire](inventory.tsv) donne le nombre d’ouvertures par groupe. Sur les 48 Markdown, la racine a été injectée, 12 fichiers ont été demandés et 35 autres n’ont jamais été ouverts. Parmi les 40 entrées de compétences externes, seul `engineering/tdd/SKILL.md` a été demandé, une fois. Le dépôt ne contenait aucun `SKILL.md`. Aucun paquet installé chez les contributeurs n’a été modifié.

Les six candidats A et B ont demandé le brief, le plan réseau, la fiche du premier essai et le guide des VM. Les trois C ont manqué le VLAN natif 999 et les garanties de récupération locale et de coordination du trunk. F1 a également rendu une valeur nulle. Seuls F2 et F8 ont prévu la vérification DNS requise depuis le VLAN 20 physique. Les [tests de migration](../tools/check.test.mjs) rejettent notamment le mauvais VLAN, une réponse DNS ambiguë, l’absence de console de secours et la bascule prématurée du pare-feu. Les contrôles hors ligne ne valident aucune installation réelle.

## Portée de la réduction

La racine passe de 2 212 à 257 octets. Les dix fiches de mission passent de 43 492 à 6 679 octets. Les consignes de compétences, les trois guides réservés aux agents, le modèle d’ADR et le guide de maquette redondant ont été retirés. Les fiches renvoient aux exigences originales et précisent les arbitrages humains. Les décisions, le cahier des charges, les preuves, les documents à évaluer et les liens publics des missions conservent leur fonction indépendamment des lectures d’un agent. La version finale, raccourcie et liée, n’a pas fait l’objet d’une quatrième condition.

L’[export](inventory.mjs) classe 5 975 fragments de la base par phrase ou cellule, avec leur chemin, leur ligne et leurs colonnes. D désigne une reprise de code ou de données, M une règle vérifiable en totalité ou en partie et J un arbitrage ou élément de preuve à interpréter. Le classement automatique par structure et motifs reste provisoire pour les phrases mixtes. Les titres, les citations et les données de référence peuvent aussi compter comme fragments. Les suppressions ont été examinées séparément. Les critères chiffrés sans relevé présent restent vérifiables sur un relevé fourni. La qualité d’une justification, d’une soutenance ou d’une preuve reste à apprécier.

## Reproduction

Depuis la racine, `node audit/inventory.mjs <dossier-hors-dépôt>` produit l’inventaire et le détail `claims.tsv` à partir du commit initial. Les [tests de cohérence](../tools/audit.test.mjs) recalculent les scores et la décision. Les [tests de mutation](../tools/probes.test.mjs) confrontent les deux aperçus Bash à la référence et injectent des erreurs.

Pour une nouvelle série sous Windows, utiliser [run.ps1](run.ps1) avec un chemin neuf hors dépôt et les répertoires des deux packs. Confier uniquement `judge.json` à un juge indépendant avec le barème enregistré. Enregistrer ses quatre décisions par candidat dans `marks.json`, puis lancer `node audit/score.mjs <dossier-de-série>`. Les résultats dépendent du modèle et des versions de packs disponibles.
