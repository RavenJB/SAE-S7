# M7 – Activité et disponibilité du système d’information

**17 décembre 2026 · Préparation de la première séance · [Ticket #7](https://github.com/RavenJB/SAE-S7/issues/7) · [Tableau de relevé CSV](M7-releves.csv)**

La direction veut savoir quels services les salariés et les clients utilisent, depuis quelle zone et avec quelle qualité de service. Le premier relevé doit permettre de distinguer une lenteur côté application, une interruption de service et une perte de visibilité de la supervision.

**État des preuves.** Aucune série de mesures représentative ni capture de trafic M7 n’est jointe à ce jour. Les [captures du premier essai](M10-premier-test-maquette.md) illustrent une simulation Packet Tracer. Elles ne suffisent pas à établir la disponibilité sur une séance ou le chiffrement d’un échange sur le rig.

## 1. Vérifier les sources avant la séance

Le rôle 5 pilote la [tâche 37](../docs/roles-et-taches.md#tâche-37--mesurer-lactivité-et-analyser-une-capture-m7). Avant la collecte, contrôler les horloges (19), les sondes (33) et la conservation des journaux (34) du [plan de déploiement](M10-plan-deploiement.md). Sur chaque source, produire un événement témoin avec un compte fictif et vérifier qu’il est consultable avec son heure et sa provenance. Noter les sources absentes et les créneaux touchés.

| Source sur la maquette | État au vu du dépôt | Champs utiles et contrôle de départ |
| --- | --- | --- |
| Supervision sur `SUP-01` | [Zabbix proposé](../docs/adr/ADR-0004-supervision.md), collecte à confirmer | Exporter les points horodatés, l’état des sondes, les temps de réponse, les compteurs réseau et la charge CPU. Comparer un accès réussi avec le point correspondant. |
| Pare-feu `FW-01` | [Intégration OPNsense en cours](https://github.com/RavenJB/SAE-S7/issues/31) | Dans le journal de filtrage, retrouver un refus prévu par la recette 07. Relever zone source, destination, protocole, règle et décision. |
| Proxy et OpenVPN | Tâches 28 et 29 à vérifier | Retrouver la décision du proxy pour un domaine simulé. Comparer l’état des tunnels actifs aux heures de connexion et de déconnexion du VPN. |
| Annuaire sur `serveur-34` | [Annuaire déployé](procedures/ad.md), export de séance à vérifier | Consulter le journal Sécurité du contrôleur pour les événements d’authentification Kerberos. Vérifier la stratégie d’audit et relever heure, identifiant d’événement, compte fictif, origine et résultat. |
| Partages de `FIC-01` | Tâche 22 à vérifier | Rapprocher les opérations de lecture et d’écriture du journal de partage avec le relevé des copies terminées sur les postes. Vérifier le sens et la taille d’un fichier témoin. |
| Site et extranet sur `WEB-01` | Tâches 25 et 26 à vérifier | Distinguer les requêtes de la vitrine et les consultations authentifiées d’un dossier. Rapprocher l’heure, l’action, le résultat et l’identifiant de requête des journaux web et applicatifs. |
| Messagerie sur `MAIL-01` | Tâche 23 à vérifier | Rapprocher une ouverture du webmail et la réception d’un message fictif des journaux web et de distribution. Conserver le résultat et un identifiant pseudonymisé, sans objet ni contenu. |

Conserver les originaux dans l’espace de travail restreint de la maquette. La collecte locale suffit si la centralisation (Q9) est écartée. Pour chaque export, noter la période, le fuseau, le filtre et la présence de lacunes. Ne publier que des extraits anonymisés. Pour la durée de la séance, attribuer un alias distinct à chaque compte fictif et à chaque poste. Conserver la zone du [plan réseau](M10-plan-reseau.md) et le service concerné. Sans identité vérifiable, indiquer « inconnue » plutôt que de déduire une personne de l’adresse du poste.

## 2. Dix indicateurs à relever

Le [cahier des charges M7](../docs/SAE_Cyber_Valdore_Services.md#58-mission-m7--analyser-lactivité-et-la-disponibilité-du-si-bc-31) couvre le réseau, les systèmes, les accès aux données et la sécurité. Les seuils sont des **repères proposés pour la première séance**. Les ajuster avec le rôle 4 après observation du repos et de l’activité normale. Seul l’objectif d’alerte en moins de cinq minutes ci-dessous reprend directement le contrôle de la tâche 33. Une alerte appelle une vérification de la source et du contexte.

| ID et domaine | Indicateur et source | Calcul par cible | Signal à examiner |
| --- | --- | --- | --- |
| M7-01 · Systèmes | Disponibilité observée par service, sondes de `SUP-01` | Toutes les 30 s, tester chaque service disponible avec une opération définie à l’avance, par exemple une réponse DNS attendue ou une page HTTPS contenant le texte témoin. Calculer 100 × succès / contrôles exécutés (%). | Deux échecs consécutifs ou une sonde muette. Vérifier la chronologie des points bruts. Distinguer les deux situations. |
| M7-02 · Systèmes | Temps de réponse de la vitrine, de l’extranet et du webmail, historique des sondes HTTPS de `SUP-01` | Une requête toutes les 10 s par page depuis le même point autorisé pour cette page. Sur les succès, trier les durées et retenir la valeur au rang ⌈0,95 × nombre de succès⌉, à partir de 1 (p95 en ms). Sans succès, laisser le p95 vide. Compter aussi les erreurs à part. | p95 supérieur à 2 000 ms sur deux fenêtres consécutives. Vérifier aussi les échecs pour éviter de masquer les délais expirés. |
| M7-03 · Systèmes | Charge processeur, agents des serveurs suivis par `SUP-01` | Moyenne des pourcentages CPU occupés, un point par minute et par hôte. Isoler les VM de l’hôte Proxmox. | Moyenne supérieure à 85 % sur deux fenêtres consécutives. Comparer à M7-02. |
| M7-04 · Réseau | Débit sur le VLAN utilisateurs, compteurs de l’interface logique de `FW-01` | Relever les octets entrants et sortants chaque minute. Par sens, calculer 8 × variation des octets / secondes écoulées / 1 000 000 (Mbit/s). Garder le maximum par fenêtre. Écarter les intervalles dont une borne manque ou dont le compteur a diminué. Ne pas relier deux relevés séparés par un trou de collecte. | Plus de 80 % de la capacité de référence mesurée pour ce trajet. Si elle est inconnue, transmettre le pic à M4 sans conclure à une saturation. |
| M7-05 · Réseau | Sessions VPN simultanées, état OpenVPN sur `FW-01` | Compter les tunnels actifs toutes les 30 s et relever le maximum observé. Confronter les extrémités de la fenêtre au journal VPN. | Un tunnel subsiste après la déconnexion prévue ou le nombre dépasse celui des clients de test. Les 35 connexions du §3.3 sont une cible de dimensionnement. |
| M7-06 · Données | Volume utile transféré sur les partages, relevé de copie et journal de `FIC-01` | Additionner une fois par copie réussie les tailles en octets, diviser par 1 048 576 (Mio). Séparer lecture et écriture par profil. Conserver les échecs à part. | Écart avec la somme des fichiers témoins ou accès d’un profil non habilité. Une opération sans taille documentée ne vaut pas zéro. |
| M7-07 · Données | Consultations réussies d’un dossier extranet, journal applicatif de `WEB-01` | Compter les consultations abouties par alias client et zone. Exclure les sondes, ressources statiques et doublons de requête. | Une consultation réussie hors du périmètre du client ou absence de trace d’une consultation témoin. |
| M7-08 · Réseau | Requêtes web par domaine et décision, journal du proxy | Compter séparément les requêtes autorisées et refusées. Classer les trois domaines les plus demandés par nombre de requêtes autorisées sur la séance, en conservant toutes les lignes sources. Pour HTTPS, distinguer une ouverture de tunnel d’une visite de page. | Domaine interdit autorisé ou visite témoin introuvable. Contrôler V7 avec la recette 08. |
| M7-09 · Sécurité | Échecs de préauthentification Kerberos, journal Sécurité de `serveur-34` | Compter les [événements 4771](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4771) par alias, origine et code d’échec. Ne pas les assimiler à l’ensemble des connexions échouées. | Au moins trois événements en cinq minutes glissantes pour un même couple compte et poste, tous codes confondus. Vérifier les horodatages du journal, y compris à cheval sur deux fenêtres du CSV. |
| M7-10 · Sécurité | Refus journalisés par le pare-feu, journal de `FW-01` | Compter les entrées de blocage par règle, zone source et service destination. Exclure les copies du collecteur central. Plusieurs lignes peuvent concerner une même connexion. | Tout refus imprévu sur un flux métier autorisé ou absence de trace pour un refus témoin dont la journalisation est activée. |

Publier la **couverture** de chaque série périodique, soit 100 × points reçus / points attendus. Si aucun contrôle n’a été exécuté, la disponibilité est indéterminée. Ne pas extrapoler une séance en disponibilité annuelle.

## 3. Dérouler la séance et remplir le tableau

**Avant de démarrer**, relever la date, le profil Proxmox, les services actifs et leurs versions, les ressources allouées, les interfaces observées, les postes et le nombre de participants. Vérifier l’écart des horloges et la présence de l’historique sur chaque source. Utiliser uniquement des ressources de la maquette et des données fictives.

| Phase proposée | Durée | Activité et repères à noter |
| --- | --- | --- |
| Repos | 5 min | Laisser les sondes seules. Relever les compteurs initiaux et confirmer que les services répondent. |
| Activité | 20 min | Depuis `PC-01` et `LINUX-01`, ouvrir des sessions, copier des fichiers de taille connue et consulter le webmail. Depuis `EXT-01`, consulter l’extranet. Depuis `TEL-01`, ouvrir puis fermer le VPN. Noter les heures, utilisateurs simulés et volumes prévus. |
| Recette | 10 min | Rejouer les scénarios 08 et 09 ci-dessous avec les responsables des services. Marquer l’arrêt volontaire et les refus attendus pour les distinguer d’un incident spontané. |
| Retour au repos | 5 min | Vérifier le rétablissement du service et la fermeture des tunnels. Exporter les séries et journaux sur toute la période. Prolonger la séance si la reprise n’est pas observée. |

### Règles de saisie

Copier le [modèle CSV](M7-releves.csv). Découper les phases en fenêtres de cinq minutes alignées sur le début de la séance. Saisir les bornes en ISO 8601 avec décalage horaire, début inclus et fin exclue. Pour chaque fenêtre, créer une ligne par indicateur, cible et dimension (sens, décision ou règle). Remplacer les libellés génériques par les valeurs observées.

- Distinguer les lignes par zone, poste et compte lorsque la mesure dépend de l’origine. Pour M7-09, inscrire dans `source` le contrôleur qui produit le journal, dans `poste_origine` l’alias du poste, dans `profil_fictif` celui du compte et dans `dimension` le code d’échec. Si le compte ou le poste est inconnu, conserver le décompte séparément sans regrouper les inconnus pour le seuil.
- Pour M7-01 et M7-02, vérifier que `succes + echecs = points_recus`. Un délai expiré compte comme échec. Pour M7-04, compter les intervalles valides entre deux lectures. Une fenêtre complète attend dix points pour M7-01 et M7-05, trente pour M7-02, cinq pour M7-03 et cinq intervalles pour M7-04 (six lectures avec les deux bornes).
- Renseigner `preuve` avec la référence de l’export expurgé et noter les lacunes dans `observation`. Pour les journaux sans fréquence fixe, laisser les effectifs de points vides. Un décompte nul sur toute la fenêtre suppose une source active et complète.

Remplacer `a_relever` selon les données disponibles. Utiliser `mesure` pour une collecte complète, `partiel` pour une observation incomplète, `indisponible` quand aucune observation exploitable ne reste et `sans_objet` si la mesure ne s’applique pas. Saisir le résultat calculable même s’il vaut zéro. Laisser la valeur vide si elle est indéterminée et préciser pourquoi, par exemple pour un p95 sans succès.

**Exemples fictifs de saisie pour M7-01**, sur dix contrôles attendus.

| Succès | Échecs | Points reçus | Couverture | Disponibilité observée | Statut |
| --- | --- | --- | --- | --- | --- |
| 0 | 9 | 9 | 90 % | 0 % | `partiel` |
| 9 | 0 | 9 | 90 % | 100 % | `partiel` |
| 0 | 0 | 0 | 0 % | Valeur vide | `indisponible` |

Pour comparer deux phases, recalculer la disponibilité à partir des totaux de succès et de contrôles, et le p95 à partir des durées individuelles. Ne pas faire la moyenne des pourcentages ou des p95. Présenter séparément la fenêtre d’arrêt volontaire.

### Fiche de séance à compléter

| Séance | Date et fuseau | Profil, versions et ressources | Sources vérifiées et écarts d’horloge | Participants, postes, fichiers et volumes | Incidents, arrêts prévus et lacunes |
| --- | --- | --- | --- | --- | --- |
| À identifier dans le CSV | À relever | À relever | À relever | À relever | À relever |

## 4. Preuves à recueillir

### Navigation et alerte

| Contrôle | Vérification sur la maquette | Éléments à joindre | État |
| --- | --- | --- | --- |
| V7 · [Recette 08](M10-cahier-de-recette.md#08-navigation-et-traçabilité) | Depuis `PC-01`, ouvrir une page autorisée sur l’Internet simulé. Retrouver l’heure, la source et la destination dans le proxy. | Page chargée, extrait de journal correspondant et ligne M7-08. | À exécuter |
| V9 · [Recette 09](M10-cahier-de-recette.md#09-alerte-de-supervision-à-larrêt-dun-service) | Choisir un service de test réversible avec le responsable. Confirmer l’état initial, relever l’heure d’arrêt, celle de l’alerte visible, celle du redémarrage et celle du retour au vert. Rétablir le service même si l’alerte manque. | Alerte identifiant le service, délai entre arrêt et alerte, preuve du rétablissement et série M7-01. Signaler toute alerte absente ou reçue en 5 min ou plus. | À exécuter |

### Q4 · Capture commentée de l’extranet

Étudier un seul échange entre le poste fictif `EXT-01` et l’extranet du client de test. Dans Wireshark, limiter la capture à cet échange sur l’interface du poste de la maquette. Ouvrir une nouvelle connexion, consulter le dossier fictif et arrêter la capture. Garder la capture brute hors du dépôt. Ne joindre aucun identifiant, cookie, secret de session ou contenu client.

| Élément à commenter | Relevé attendu | État |
| --- | --- | --- |
| Contexte | Heure, point de capture, extrémités anonymisées, action et référence du journal applicatif M7-07. | À relever |
| Protocoles | Numéros des trames, transport réellement observé, négociation et version retenue si visible. Distinguer l’offre du client de la sélection du serveur. | À relever |
| Conclusion | Rapprocher l’échange de la validation du certificat côté client et du résultat applicatif. Indiquer ce que les trames établissent et les limites de l’observation. | À conclure |

Le port 443 seul ne prouve pas le chiffrement. Pour TLS 1.3, la présence de trames étiquetées `Application Data` peut aussi correspondre à des messages de négociation chiffrés. Si la capture est incomplète, conserver la mention « indéterminé » et refaire l’essai. Ce contrôle concerne le trajet du client à l’extranet. La liaison de l’application à la base nécessite une preuve distincte dans le [référentiel M8](../docs/securite/README.md). [Wireshark, TLS](https://wiki.wireshark.org/TLS) · [RFC 8446, §5.2](https://www.rfc-editor.org/rfc/rfc8446.html#section-5.2)

## 5. Interpréter les premiers résultats et les transmettre

Lors du point oral, présenter la période et la couverture, une comparaison repos/activité, un événement expliqué et une action à décider. Signaler les limites liées au nombre d’utilisateurs, aux sources manquantes et aux arrêts provoqués. Pour chaque observation, compléter le tableau suivant avec les références du CSV et des preuves.

| Destinataire | Question à trancher | Valeurs, tendance et hypothèse à vérifier | Décision et date de transmission |
| --- | --- | --- | --- |
| [M4 · Performances](https://github.com/RavenJB/SAE-S7/issues/4) | Une hausse du p95 coïncide-t-elle avec la charge CPU ou le débit lors des copies ? Rejouer la même activité en ne faisant varier qu’un facteur. | À mesurer | En attente |
| [M8 · Sécurité](M8-analyse-risques.md) | Les échecs AD et les refus coïncident-ils avec les essais déclarés ? Rapprocher les horaires des traces VPN et du proxy avant de qualifier un incident. | À examiner | En attente |
| [M9 · Suivi client](https://github.com/RavenJB/SAE-S7/issues/9) | Quels services ont été utilisés, depuis quelles zones, et combien de temps a duré l’incident de test ? Distinguer indisponibilité et absence de mesure. | À documenter | En attente |

Avant validation de la [mission M7](../spec/M7-activite-disponibilite.spec.md), joindre les relevés d’au moins une séance représentative, les résultats V7 et V9, la capture commentée Q4, les conclusions et la trace des échanges avec les autres missions.
