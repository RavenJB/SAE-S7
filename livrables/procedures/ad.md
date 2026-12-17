# M10 – Comptes et groupes Active Directory

La [tâche 16, ticket #24](https://github.com/RavenJB/SAE-S7/issues/24) s’exécute après [la promotion du contrôleur](../M10-vms/README.md#2-contrôleur-de-domaine). Le domaine de recette est `ad.valdore-services.fr`. Sur la maquette, `serveur-34` porte le nom Windows `Serv2K-25-HP`.

## Préparer l’import

Copier [New-ValdoreUsers.ps1](../../scripts/ad/New-ValdoreUsers.ps1) et [comptes-fictifs.csv](../../scripts/ad/comptes-fictifs.csv) dans le même dossier. Lancer Windows PowerShell 5.1 depuis ce dossier. Le premier contrôle fonctionne hors ligne.

```powershell
$plan = .\New-ValdoreUsers.ps1
$plan.Unites
$plan.Comptes.Keys | Sort-Object
$plan.Groupes['GG-VPN']
```

Le CSV UTF-8 utilise le point-virgule. Utiliser des prénoms et noms fictifs sans accent ni espace, avec des traits d’union si besoin. L’identifiant `prenom.nom` doit être unique et tenir sur 20 caractères. Il sert à construire l’UPN dans `ad.valdore-services.fr` et le mail dans `valdore-services.fr`. La colonne `Projets` accepte `A-001`, `B-001` ou les deux séparés par une virgule. Seuls Conseil et Commercial reçoivent des projets. La valeur `Oui` dans `VPN` ajoute le salarié à `GG-VPN`.

Les 13 OU comprennent `Valdore`, sa branche `Utilisateurs` avec les cinq services et Informatique, puis `Groupes`, `Comptes-Admin`, `Comptes-Service`, `Postes` et `Serveurs` sous `Valdore`. Le compte de test `test.m10` reste hors import.

## Appliquer et vérifier

Sur le contrôleur du laboratoire, ouvrir une session habilitée à créer les objets AD et à protéger le dossier des accès initiaux. Conserver un relevé des groupes et membres avant modification. Contrôler les opérations proposées.

```powershell
.\New-ValdoreUsers.ps1 -Domaine | Format-Table
.\New-ValdoreUsers.ps1 -Appliquer -WhatIf
.\New-ValdoreUsers.ps1 -Appliquer -Verbose
@(.\New-ValdoreUsers.ps1 -Domaine).Count
```

Pour la reprise des comptes déjà créés lors du [déploiement initial](https://github.com/RavenJB/SAE-S7/issues/23), examiner les lignes `PremiereConnexion`. Sur cette maquette à contrôleur unique, remplacer la commande d’application par `.\New-ValdoreUsers.ps1 -Appliquer -InitialiserExistants -Verbose` pour imposer le changement aux seuls salariés sans ouverture de session enregistrée. Le mot de passe existant est conservé.

Une exécution qui crée des comptes produit un fichier texte `acces-initiaux.txt` sous un nouveau répertoire `C:\Program Files\SAE-M10\Acces-<identifiant>\` sur le DC. Seuls SYSTEM et les administrateurs y ont accès. Chaque ligne associe un identifiant à son propre mot de passe initial. Remettre chaque accès séparément, puis retirer le fichier après remise suivant la procédure d’exploitation. Ne jamais le joindre aux preuves ni le copier dans le dépôt. Après interruption, vérifier l’état des comptes dans AD avant d’utiliser les lignes du fichier.

Le script ajoute les objets et appartenances manquants. Il s’arrête en cas d’homonyme, de compte désactivé ou de membre inattendu dans un groupe géré. Vérifier la cause dans AD avant de reprendre. Supprimer une ligne du CSV ne révoque aucun droit automatiquement.

## Groupes et droits

Le [§3.2 du sujet](../../docs/SAE_Cyber_Valdore_Services.md#32-règles-daccès-aux-données) définit les accès. Les comptes rejoignent les groupes globaux `GG`. Les groupes locaux de domaine `DL` portent les droits à appliquer ensuite sur chaque ressource. L’import crée ces appartenances. La configuration des partages, des ACL et du VPN relève des services concernés.

| Groupe ou identité | Ressource | Droit attendu |
| --- | --- | --- |
| Les six groupes de service (dont `GG_IT_USAGERS`) et `GG_IT` → `DL_COMMUN_RW` | Commun | Lecture et écriture |
| SID individuel du salarié | Son dossier personnel | Lecture et écriture exclusives |
| `GG_DIR` → `DL_DIRECTION_RW` | Direction | Lecture et écriture |
| `GG_COM` → `DL_COMMERCIAL_RW` | Commercial | Lecture et écriture |
| `GG_CONSEIL` → `DL_CONSEIL_RW` | Conseil | Lecture et écriture |
| `GG_COMM` → `DL_COMMUNICATION_RW` | Communication | Lecture et écriture |
| `GG_RH` → `DL_RH_PAIE_RW` | RH et paie | Lecture et écriture |
| `GG_DIR` → `DL_RH_PAIE_RO` | RH et paie | Lecture seule |
| `GG_A-001_RW` → `DL_A-001_RW` | Projet A-001 | Lecture et écriture des consultants affectés |
| `GG_A-001_RO` → `DL_A-001_RO` | Projet A-001 | Lecture seule des commerciaux du client A |
| `GG_B-001_RW` → `DL_B-001_RW` | Projet B-001 | Lecture et écriture des consultants affectés |
| `GG_B-001_RO` → `DL_B-001_RO` | Projet B-001 | Lecture seule des commerciaux du client B |
| `GG_IT` → `DL_SAUVEGARDES_RW` | Sauvegardes | Lecture et écriture réservées à l’informatique |
| `GG_IT` → `DL_OUTILS_ADMIN` | Outils d’administration | Accès réservé à l’informatique, sans élévation de privilèges |
| `GG-VPN` | VPN pfSense | Connexion des télétravailleurs désignés |

Les comptes `svc-ldap-pfsense`, `svc-ldap-modoboa` et `svc-ldap-zabbix` sont séparés pour respecter Q5. Chaque application dispose de son propre secret, renouvelé séparément. Ces comptes ordinaires n’ont aucune délégation d’écriture ni appartenance aux groupes de ressources. Pour rechercher les salariés, utiliser la base `OU=Utilisateurs,OU=Valdore,DC=ad,DC=valdore-services,DC=fr`. Utiliser LDAPS lors du raccordement des applications et filtrer le VPN sur `GG-VPN`.

Le [binôme d'assistance de la tâche 17](strategies-ad.md) est défini hors CSV. Le groupe `GG_IT` reste vide. Le compte courant rejoint uniquement `GG_IT_USAGERS` et le compte dédié rejoint `GG_AD_DEVERROUILLAGE`.

## Recette reproductible

1. Hors ligne, lancer [Test-ValdoreUsers.ps1](../../scripts/ad/Test-ValdoreUsers.ps1) dans une nouvelle console PowerShell 5.1. Le test simule AD et les fichiers d’accès en mémoire.
2. Sur un domaine de recette neuf et isolé, appliquer le CSV fourni. Après ajout du support (#37), attendre 13 OU, 26 groupes de sécurité, 20 salariés du CSV, 2 comptes de support, 3 comptes LDAP et 56 appartenances directes. Tous les comptes humains doivent changer leur mot de passe au premier accès.
3. Relancer l’import. Le nombre d’opérations restantes doit être nul. Conserver la sortie sans secret et contrôler les appartenances avec les commandes ci-dessous.
4. Vérifier que `nina.renaud` peut lire A-001 uniquement, que `lea.martin` peut y écrire et que `lucie.garcia` reste hors VPN. Les essais effectifs sur les fichiers et le VPN attendent la mise en service de ces ressources.

```powershell
Get-ADGroupMember DL_A-001_RO -Recursive | Select-Object SamAccountName
Get-ADGroupMember DL_A-001_RW -Recursive | Select-Object SamAccountName
Get-ADGroupMember GG-VPN | Select-Object SamAccountName
Get-ADUser -Filter 'SamAccountName -like "svc-ldap-*"' -Properties memberOf |
    Select-Object SamAccountName, Enabled, memberOf
```

## Recette initiale de #24 sur serveur-34, avant la tâche 17

Le domaine contenait déjà les 20 salariés et 14 groupes. L’import a ajouté 3 OU, 10 groupes, 3 comptes LDAP et 20 appartenances. Les 20 salariés ont conservé leur identifiant interne (GUID) et leur mot de passe. Ils ont tous une adresse mail et doivent changer leur mot de passe à la première connexion. Le compte `test.m10` est resté actif.

| Contrôle sur le contrôleur | Résultat |
| --- | --- |
| Inventaire géré | 13 OU, 24 groupes, 53 appartenances directes, 20 salariés, 3 comptes LDAP |
| Membres de `GG-VPN` | 6 consultants |
| Lecture des projets A-001 et B-001 par les commerciaux | `nina.renaud` pour A, `julien.caron` pour B |
| Groupes RH et paie | 3 membres de la direction en lecture seule et 3 salariés du service RH en écriture |
| Rejeu de `-Appliquer` puis comparaison avec `-Domaine` | 0 opération et 0 écart |

Chaque identité LDAP a effectué une recherche signée et chiffrée depuis le DC. Chaque recherche a renvoyé 20 salariés et 24 groupes. Sur les branches `Utilisateurs` et `Groupes`, les attributs calculés `allowedAttributesEffective` et `allowedChildClassesEffective` n’ont indiqué aucun attribut modifiable ni aucune classe d’objet créable.

La recette du [ticket #24](https://github.com/RavenJB/SAE-S7/issues/24) accepte la création sur un annuaire vide simulé et le rejeu sur le domaine existant de `serveur-34`. La simulation a créé les 60 objets et les 53 appartenances attendus. Aucun domaine AD neuf n'a été déployé pour cet essai.
