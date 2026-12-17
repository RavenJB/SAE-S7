# M10 – Cahier de recette de la maquette

Les dix tests suivent l’ordre du [§4.4 du cahier des charges](../docs/SAE_Cyber_Valdore_Services.md#44-critères-de-validation). Utiliser des comptes fictifs sur la maquette isolée. Après chaque essai, remplacer « À exécuter » par le résultat observé, noter la date et la version testée, puis joindre les preuves sans mots de passe ni secrets.

La [fiche du premier test](M10-premier-test-maquette.md) donne l’adressage du socle Proxmox et conserve les captures DHCP, HTTPS et filtrage réalisées dans Packet Tracer. Les résultats ci-dessous seront renseignés lors de la recette sur la maquette déployée.

## 01. Nouvel utilisateur sur Windows et Linux

**Étapes**

1. Créer un salarié fictif dans l’annuaire et l’ajouter aux groupes de son service. Préparer son dossier personnel et un dossier privé appartenant à un autre compte fictif.
2. Ouvrir une session sur `PC-01`, puis sur `LINUX-01`. Sur chaque poste, accéder aux partages avec le compte du salarié.
3. Créer un fichier de test dans le dossier commun et dans le dossier personnel, puis essayer d’ouvrir le dossier privé de l’autre compte.

**Résultat attendu** · Les deux sessions s’ouvrent. Le salarié peut écrire dans le dossier commun et dans son dossier personnel. L’accès au dossier privé de l’autre compte est refusé. [Règles d’accès du §3.2](../docs/SAE_Cyber_Valdore_Services.md#32-règles-daccès-aux-données)

**Preuves à garder** · Identité de la session sur chaque poste et captures des écritures réussies et du refus.

**Résultat obtenu** · À exécuter sur les deux postes. Le 17 décembre, les [contrôles locaux sur FIC-01](preuves-m10/22-partages-rig.md) ont validé les droits Linux des comptes existants. La création d’un nouveau salarié et les écritures depuis ses sessions Windows et Linux restent à vérifier.

## 02. DHCP et résolution des noms

**Étapes**

1. Raccorder `PC-01` au VLAN utilisateurs et laisser son interface en DHCP. Relever le bail avec `ipconfig /all`.
2. Résoudre `Serv2K-25-HP.ad.valdore-services.fr`, puis `www.valdore-services.fr` avec `Resolve-DnsName` depuis le même poste.

**Résultat attendu** · Le poste obtient une adresse de `10.20.10.50` à `10.20.10.199` en `/24`, la passerelle `10.20.10.1` et le DNS `10.20.20.10`. Le nom interne renvoie `10.20.20.10` et le nom public renvoie l’adresse publiée dans l’Internet simulé.

**Preuves à garder** · Sortie `ipconfig /all` et sorties des deux résolutions.

**Résultat obtenu** · À exécuter

## 03. Accès au dossier RH

**Étapes**

1. Ouvrir une session avec un compte RH fictif. Ouvrir le dossier RH, créer un fichier de test et le modifier.
2. Fermer cette session. Avec un compte consultant fictif, ouvrir le même partage et tenter de lire le fichier.

**Résultat attendu** · Le compte RH lit et modifie son fichier. Le consultant reçoit un refus d’accès au dossier RH.

**Preuves à garder** · Captures avec l’identité du compte RH et l’écriture réussie, puis avec l’identité du consultant et le refus.

**Résultat obtenu** · À exécuter depuis les postes. Le 17 décembre, les [droits locaux sur RH-Paie](preuves-m10/22-partages-rig.md#identités-et-autorisations-linux) correspondaient aux trois profils RH, direction et conseil. Conserver les captures et les traces SMB des accès au fichier témoin lors de la recette.

## 04. Messagerie interne, externe et webmail

**Étapes**

1. Envoyer un message de test depuis la boîte d’un salarié fictif vers celle d’un second salarié. Depuis la seconde boîte, lire le message et répondre.
2. Envoyer un autre message au correspondant de l’Internet simulé. Ouvrir sa boîte et vérifier la réception.
3. Se connecter au webmail avec l’un des comptes salariés et ouvrir le message de l’échange interne.

**Résultat attendu** · Les deux salariés reçoivent les messages de l’échange, le correspondant externe simulé reçoit le sien et le salarié peut lire le courriel depuis le webmail.

**Preuves à garder** · Messages reçus avec objet et horodatage dans les trois boîtes, puis capture de la lecture dans le webmail.

**Résultat obtenu** · À exécuter

## 05. Site vitrine, extranet et dépôt d’un document

**Étapes**

1. Depuis le poste client sur l’Internet simulé, ouvrir `https://www.valdore-services.fr`.
2. Ouvrir l’extranet et se connecter avec un compte client fictif. Consulter le dossier attribué à ce client.
3. Déposer un document fictif dans ce dossier. Actualiser la page et vérifier sa présence.

**Résultat attendu** · Le site vitrine est accessible en HTTPS. Après authentification, le client voit son dossier et retrouve le document déposé.

**Preuves à garder** · Captures du site vitrine, du dossier après authentification et du document présent après actualisation.

**Résultat obtenu** · À exécuter

## 06. Accès du télétravailleur par VPN

**Étapes**

1. Depuis `TEL-01` sur l’Internet simulé, ouvrir une connexion OpenVPN avec le profil et le compte d’un télétravailleur fictif.
2. Ouvrir un dossier auquel ce salarié a droit, puis lire un message de test dans sa boîte.
3. Tenter d’ouvrir l’interface d’administration du pare-feu depuis la même connexion VPN.

**Résultat attendu** · Le VPN connecte le salarié, qui accède à son dossier et à sa messagerie. L’interface d’administration reste inaccessible.

**Preuves à garder** · État de la connexion VPN, accès au dossier et au message, résultat du refus d’accès à l’administration.

**Résultat obtenu** · À exécuter

## 07. Cloisonnement du VLAN utilisateurs

**Étapes**

1. Vérifier que les services de base de données et les interfaces d’administration répondent depuis les zones qui y sont autorisées.
2. Depuis `PC-01` sur le VLAN utilisateurs, tester le port du service de base de données retenu et l’accès HTTPS à `10.20.40.1`.
3. Depuis le même poste, tenter d’ouvrir les interfaces de gestion du commutateur et du routeur prévues dans le plan réseau.

**Résultat attendu** · Les connexions vers la base, l’administration du pare-feu et la gestion des équipements réseau sont refusées depuis le VLAN utilisateurs.

**Preuves à garder** · Résultats des tests par destination et extraits horodatés des journaux de filtrage pour les refus journalisés.

**Résultat obtenu** · À exécuter

## 08. Navigation et traçabilité

**Étapes**

1. Depuis `PC-01`, ouvrir une page de test autorisée hébergée sur l’Internet simulé. Relever l’heure, l’adresse du poste et l’adresse du site.
2. Depuis la console d’administration de la solution de contrôle d’accès, retrouver l’événement correspondant.

**Résultat attendu** · La page se charge. La trace permet de retrouver l’heure, le poste source et la destination consultée.

**Preuves à garder** · Capture de la page ouverte et extrait du journal correspondant.

**Résultat obtenu** · À exécuter

## 09. Alerte de supervision à l’arrêt d’un service

**Étapes**

1. Vérifier qu’un service de test est disponible et que la supervision le signale comme opérationnel.
2. Arrêter ce service sur la maquette. Attendre le prochain contrôle prévu et relever l’alerte dans la supervision.
3. Redémarrer le service et vérifier son retour à l’état opérationnel.

**Résultat attendu** · L’arrêt déclenche une alerte horodatée qui identifie le service. Après le redémarrage, la supervision constate son rétablissement.

**Preuves à garder** · Capture de l’alerte et événement horodaté de rétablissement.

**Résultat obtenu** · À exécuter

## 10. Restauration d’un dossier et d’un compte AD

**Étapes**

1. Préparer un dossier contenant un fichier fictif et un compte AD de test avec un groupe témoin. Relever leur état initial et vérifier que le dossier figure dans la sauvegarde du NAS et que le mécanisme de récupération AD est prêt.
2. Supprimer uniquement ces deux objets de test. Restaurer le dossier depuis la sauvegarde et le compte avec la procédure AD retenue.
3. Ouvrir le fichier restauré et le comparer à l’original. Vérifier que le compte réapparaît avec le groupe attendu, puis essayer d’ouvrir une session avec ce compte.

**Résultat attendu** · Le dossier et le contenu du fichier sont récupérés. Le compte AD retrouve son appartenance au groupe et peut ouvrir une session.

**Preuves à garder** · Trace de restauration, comparaison du fichier et relevé du compte et de son groupe avant suppression et après restauration, avec une preuve de connexion.

**Résultat obtenu** · À exécuter
