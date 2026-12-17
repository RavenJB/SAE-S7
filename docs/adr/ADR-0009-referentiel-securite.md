# ADR-0009 – Choisir le référentiel de sécurité de la maquette

**Statut** · proposé · **Date de proposition** · 2026-12-17

## Contexte et critères décisifs

Valdoré Services doit justifier ses choix de sécurité par un référentiel reconnu (T4). L’équipe doit pouvoir relier chaque exigence Q à une mesure précise, à la tâche qui la met en œuvre et à une preuve reproductible pour l’audit M8. Le parc réunit Active Directory, Linux, Proxmox, le pare-feu et les équipements Cisco. Un seul administrateur assurera le suivi, sans achat supplémentaire.

## Options étudiées

| Option | Atouts pour la maquette | Limites |
| --- | --- | --- |
| Guides de l’ANSSI | Les mesures numérotées couvrent les comptes, le cloisonnement, les mises à jour, les journaux et la restauration. Le guide AD précise la délégation des droits. | Le guide général date de 2017. Chaque équipe technique doit vérifier les paramètres applicables à ses versions et documenter les écarts. |
| CIS Benchmarks comme référence principale | Les guides par produit détaillent les paramètres de durcissement, par exemple pour [Debian Linux](https://www.cisecurity.org/benchmark/debian_linux) et [Windows Server](https://www.cisecurity.org/benchmark/microsoft_windows_server). | Il faut maintenir plusieurs profils et compléter les contrôles par produit pour démontrer des scénarios transverses comme la restauration d’un service ou le cloisonnement de la DMZ. |

## Décision proposée et justification

Retenir le [guide d’hygiène de l’ANSSI](https://messervices.cyber.gouv.fr/guides/guide-dhygiene-informatique) comme référence commune. Ses mesures permettent de suivre un même objectif entre plusieurs équipements. Par exemple, pour Q2, la règle de publication de `FW-01`, la position de `WEB-01` en DMZ et le refus d’accès direct à `DB-01` concourent à une même vérification depuis l’Internet simulé.

Compléter ce socle avec les publications ANSSI sur [l’administration d’Active Directory](https://messervices.cyber.gouv.fr/guides/recommandations-pour-ladministration-securisee-des-si-reposant-sur-ad), [l’authentification](https://messervices.cyber.gouv.fr/documents-guides/anssi-guide-authentification_multifacteur_et_mots_de_passe.pdf) et [les sauvegardes](https://messervices.cyber.gouv.fr/guides/sauvegarde-des-systemes-dinformation). Consulter un benchmark CIS si un réglage nécessite une recommandation propre au produit. Dans ce cas, relever le produit, sa version, le profil et le numéro du contrôle utilisé.

## Conséquences

- Utiliser le [tableau de correspondance Q1 à Q10](../securite/README.md) pendant le déploiement et la recette. Les priorités viennent du cahier des charges. Une recommandation du guide ne change pas la priorité d’une exigence.
- Vérifier les réglages avec la documentation de la version installée. En cas d’écart, consigner le risque, la mesure compensatoire et la décision dans le suivi M8.
- Conserver les preuves datées sur la maquette isolée, avec des comptes fictifs. L’acceptation du référentiel ne valide ni les configurations ni les résultats des essais.

## Validation avant arbitrage

Faire relire la correspondance par l’équipe. Pour Q1 à Q8, vérifier que les tâches et les preuves couvrent chaque obligation. Pour Q9 et Q10, consigner si l’option sera mise en œuvre. Rouvrir le choix si une exigence obligatoire reste sans contrôle applicable ou si le client impose un autre référentiel.

Après accord explicite, inscrire la date et le lien vers la décision dans cet ADR et dans l’[index](README.md), puis mettre à jour le [ticket #22](https://github.com/RavenJB/SAE-S7/issues/22).

## Références et décisions liées

- [Cahier des charges, §4.3](../SAE_Cyber_Valdore_Services.md#43-exigences) · [Mission M8](../../spec/M8-audit-securite.spec.md) · [Dossier M2, références de sécurité](../../livrables/M2-dossier-documentaire.md#sécurité).
- [ADR-0001 – Pare-feu](ADR-0001-pare-feu.md) · [ADR-0003 – Sauvegarde](ADR-0003-nas-sauvegarde.md) · [ADR-0008 – Serveurs Linux](ADR-0008-linux.md).
