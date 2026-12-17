# Configuration d’OPNsense (`FW-01`)

Ce dossier contient la configuration expurgée de `FW-01` ([tâche 14](https://github.com/RavenJB/SAE-S7/issues/31)) et le script qui retire ses secrets. La procédure de déploiement se trouve dans la [fiche OPNsense](../../livrables/M10-vms/OPNsense.md).

| Fichier | Contenu |
| --- | --- |
| [`Expurger-ConfigOpnsense.ps1`](Expurger-ConfigOpnsense.ps1) | Remplace les secrets d’un export `config.xml` par `[EXPURGÉ]` |
| `config-fw-01.xml` | Configuration expurgée, ajoutée après le déploiement |

## Versionner une configuration

1. Dans **System ‣ Configuration ‣ Backups**, télécharger `config.xml` sans mot de passe. Garder cet export brut hors du dépôt, par exemple sur le poste d’administration.
2. Depuis la racine du dépôt, lancer le script avec Windows PowerShell 5.1 ou PowerShell 7 :

   ```powershell
   .\configs\opnsense\Expurger-ConfigOpnsense.ps1 -Source C:\Sauvegardes\config-fw-01.xml -Destination .\configs\opnsense\config-fw-01.xml
   ```

3. Relire le fichier produit, puis le commiter avec le numéro du ticket.

Le script remplace le contenu des éléments qui portent un secret. Il couvre les mots de passe et leurs hashes, les clés privées des certificats, les clés OpenVPN et WireGuard, les clés partagées, les clés d’API, les graines OTP, les clés SSH autorisées et les communautés SNMP. Les noms d’éléments viennent des modèles d’OPNsense 26.7 ([opnsense/core](https://github.com/opnsense/core/tree/stable/26.7/src/opnsense/mvc/app/models/OPNsense)). Une fois les éléments remplacés, le script cherche les blocs de clé privée et les hashes de mots de passe restants. S’il en trouve, il n’écrit rien et indique le motif à traiter. Il refuse aussi un fichier dont la racine n’est pas `<opnsense>`.

Une configuration expurgée ne se restaure pas telle quelle. Pour reconstruire `FW-01`, restaurer l’export brut conservé hors du dépôt, ou suivre la fiche OPNsense en ressaisissant les secrets.
