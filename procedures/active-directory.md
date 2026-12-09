# Procédure – Contrôleur de domaine et annuaire

Tâches 15 ([#23](https://github.com/RavenJB/SAE-S7/issues/23)) et 16 ([#24](https://github.com/RavenJB/SAE-S7/issues/24)). Exigences S1, S6, V1, Q5, Q6, T5.

Deux scripts dans [`scripts/ad/`](../scripts/ad/) :

| Script | Rôle | Lancement |
|---|---|---|
| [`Install-ValdoreDC.ps1`](../scripts/ad/Install-ValdoreDC.ps1) | Transforme un Windows Server vierge en contrôleur de domaine, avec le DNS. | Trois fois de suite, une seule fois par serveur |
| [`New-ValdoreUsers.ps1`](../scripts/ad/New-ValdoreUsers.ps1) | Crée les unités d'organisation, les groupes, le compte de service et les comptes de [`comptes-fictifs.csv`](../scripts/ad/comptes-fictifs.csv). | Autant de fois que nécessaire |

## Valeurs par défaut

Elles suivent le plan d'adressage proposé, encore à figer dans la tâche 08 ([#20](https://github.com/RavenJB/SAE-S7/issues/20)). Chacune se change en paramètre du script, sans modifier le code.

| Paramètre | Valeur | Remarque |
|---|---|---|
| `-ComputerName` | `SRV-DC01` | La [fiche du premier test M10](../livrables/M10-premier-test-maquette.md) nomme la machine `DC-01` : nom à harmoniser. |
| `-IPAddress`, `-PrefixLength`, `-Gateway` | `10.20.20.10/24`, `10.20.20.1` | VLAN 20, zone serveurs |
| `-DomainName`, `-NetbiosName` | `ad.valdore-services.fr`, `VALDORE` | Une forêt ne se renomme pas : vérifier le nom avant la maquette. |
| `-DnsForwarder` | `198.51.100.53` | DNS de l'Internet simulé (tâche 24). `''` en VM locale isolée. |

## 1. Préparer le serveur (manuel)

1. Créer la VM : 2 vCPU, 4 Go de RAM, 60 Go de disque, une carte réseau sur le réseau des serveurs (en local, un réseau interne).
2. Installer Windows Server en version d'évaluation, avec l'expérience de bureau.
3. Appliquer les mises à jour (Q6).
4. **Prendre un instantané** « Windows vierge ». Il sert à rejouer les scripts depuis zéro.
5. Copier le dossier `scripts/ad/` sur le serveur, par exemple dans `C:\Valdore\`.

## 2. Installer le contrôleur de domaine

Dans une console PowerShell **ouverte en administrateur** :

```powershell
Set-ExecutionPolicy -Scope Process Bypass
cd C:\Valdore
.\Install-ValdoreDC.ps1
```

Relancer la même commande après chaque redémarrage :

| Lancement | Ce qui se passe |
|---|---|
| 1 | Adresse IP fixe, renommage, redémarrage |
| 2 | Rôles AD DS et DNS, création de la forêt. Le script demande le mot de passe du mode restauration (DSRM) : le noter dans le gestionnaire de mots de passe de l'équipe, jamais dans Git. Redémarrage automatique. |
| 3 | Ouvrir la session avec `VALDORE\Administrateur`. Client DNS sur lui-même, redirecteur DNS, corbeille AD, puis contrôles |

## 3. Remplir l'annuaire

```powershell
.\New-ValdoreUsers.ps1
```

Le script affiche ce qu'il crée et ne touche pas à ce qui existe. Les mots de passe initiaux des nouveaux comptes sont écrits dans `Documents\valdore-mots-de-passe-<date>.csv`. Le script refuse d'écrire ce fichier dans le dépôt. Remettre chaque mot de passe à son titulaire, puis supprimer le fichier. Le changement est imposé à la première connexion.

Pour un nouvel arrivant, ajouter une ligne au CSV et relancer le script.

### Format du CSV

Séparateur `;`, encodage UTF-8.

| Colonne | Contenu |
|---|---|
| `Prenom`, `Nom` | Avec accents. L'identifiant devient `prenom.nom` sans accent ni espace : `Pierre Le Gall` donne `pierre.legall`. |
| `Service` | `Direction`, `Commercial`, `Conseil`, `Administration-RH-Finance`, `Communication` ou `Informatique` |
| `Fonction` | Facultatif |
| `Projets` | Codes séparés par des virgules. Un consultant y écrit, un commercial y lit. |
| `VPN` | `oui` pour ajouter le compte au groupe `GG-VPN` |

## Structure créée

```text
ad.valdore-services.fr
└── Valdore
    ├── Direction, Commercial, Conseil, Administration-RH-Finance, Communication, Informatique   (comptes des salariés)
    ├── Comptes-Admin      (comptes adm-prenom.nom, tâche 17)
    ├── Comptes-Service    (svc-ldap)
    ├── Groupes
    ├── Postes
    └── Serveurs
```

Les groupes suivent le modèle **AGDLP** : un compte entre dans le groupe global (`GG-`) de son service. Ce groupe est membre de groupes d'accès en domaine local (`GDL-`), qui seuls reçoivent des droits sur les partages (tâche 22). Changer quelqu'un de service revient à changer un groupe, sans toucher aux droits des dossiers.

### Groupe → ressource → droit

| Groupe d'accès | Ressource (§3.2) | Droit | Membres |
|---|---|---|---|
| `GDL-Commun-RW` | Dossier commun | Lecture et écriture | Tous les `GG-` de service |
| `GDL-Direction-RW` | Dossiers de la direction | Lecture et écriture | `GG-Direction` |
| `GDL-Commercial-RW` | Dossier du service commercial | Lecture et écriture | `GG-Commercial` |
| `GDL-Conseil-RW` | Dossier du service conseil | Lecture et écriture | `GG-Conseil` |
| `GDL-Communication-RW` | Dossier du service communication | Lecture et écriture | `GG-Communication` |
| `GDL-RH-RW` | Dossiers RH et paie | Lecture et écriture | `GG-AdminRHFinance` |
| `GDL-RH-R` | Dossiers RH et paie | Lecture seule | `GG-Direction` |
| `GDL-PRJ-<code>-RW` | Dossier du projet | Lecture et écriture | `GG-PRJ-<code>-Consultants` |
| `GDL-PRJ-<code>-R` | Dossier du projet | Lecture seule | `GG-PRJ-<code>-Commerciaux` |
| `GDL-Sauvegardes-RW` | Sauvegardes | Lecture et écriture | `GG-Informatique` |
| `GG-VPN` | Accès OpenVPN (tâche 29) | Connexion | Comptes avec `VPN` à `oui` |

Le dossier personnel se règle par compte dans la tâche 22. Les outils d'administration sont réservés à l'informatique par les GPO et les comptes d'administration de la tâche 17.

### Compte de service

`svc-ldap`, dans `Comptes-Service`, sert à pfSense, Modoboa et Zabbix pour lire l'annuaire. Il n'est membre d'aucun groupe d'administration : les utilisateurs authentifiés lisent l'annuaire par défaut. Son mot de passe de 24 caractères n'expire pas et se range avec les autres secrets, hors Git. La tâche 17 lui interdira l'ouverture de session interactive.

## Contrôles et preuves

À joindre au ticket :

| Contrôle | Résultat attendu |
|---|---|
| `dcdiag /q` (fin du lancement 3) | Aucune ligne d'erreur |
| `Resolve-DnsName srv-dc01.ad.valdore-services.fr`, depuis un autre poste | `10.20.20.10` |
| `Get-ADUser -Filter * -SearchBase "OU=Valdore,DC=ad,DC=valdore-services,DC=fr" \| Measure-Object` | 23 comptes : 22 salariés et `svc-ldap` |
| `Get-ADGroupMember GDL-RH-R` | `GG-Direction` |
| `Get-ADOptionalFeature 'Recycle Bin Feature'` | `EnabledScopes` non vide |
| Restaurer l'instantané « Windows vierge » et relancer les deux scripts | Tout est recréé à l'identique (critère de la tâche 16) |
| Relancer `New-ValdoreUsers.ps1` une seconde fois | « Aucun nouveau compte » |

## Rejouer sur la maquette

Mêmes étapes sur la VM SRV-DC01 de l'hyperviseur, dans le VLAN 20, une fois les tâches 08 et 14 terminées. Seuls les paramètres changent si l'adressage ou le nom de domaine ont été modifiés.

Si un contrôleur existe déjà, par exemple celui du premier test M10, ne pas relancer `Install-ValdoreDC.ps1` : lancer seulement `New-ValdoreUsers.ps1`.
