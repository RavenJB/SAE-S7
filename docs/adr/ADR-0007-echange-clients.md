# ADR-0007 – Choisir le service d’échange de documents avec les clients

**Statut** · proposé · **Date de proposition** · 2026-12-15

## Contexte et critères décisifs

Un interlocuteur externe doit déposer et récupérer un document volumineux sans passer par la messagerie (V5). Le salarié affecté doit pouvoir le retrouver. L’équipe doit démontrer l’isolation des clients, le chiffrement et la traçabilité (Q1, Q2, Q4, Q7). La tâche 27 ajoute un quota et un essai au-delà de 100 Mo.

## Options étudiées

| Option | Atouts | Limites |
| --- | --- | --- |
| Nextcloud sur HTTPS (4,30/5) | Navigateur, droits de partage, quotas et journal d’audit. Réutilise la publication HTTPS. | Service PHP et base supplémentaires, mises à jour fréquentes, gestion de deux identités applicatives. |
| SFTP avec OpenSSH (3,60/5) | Faible consommation, chiffrement et répertoire isolé par compte. | Client SFTP à prévoir, quotas système et accès externe distinct du SSH d’administration. |

## Décision proposée et justification

Proposer **Nextcloud Server 35 sur HTTPS**, dans la dernière révision maintenue. Un lien depuis la fiche [Redmine](ADR-0006-extranet.md) ouvre `documents.valdore-services.fr`. L’utilisateur s’authentifie séparément. Le lien ne contient ni jeton public ni mot de passe. Le parcours au navigateur et la remise au salarié justifient le coût d’exploitation supplémentaire.

Sur `WEB-01`, isoler les deux applications par des comptes système, répertoires et hôtes virtuels distincts. Stocker les fichiers hors de la racine publique. Réserver sur `DB-01` une base et un rôle propres à Nextcloud avec connexion chiffrée. Le partage de VM économise de la mémoire, mais une panne de l’hôte web interrompt les deux services.

## Conséquences

- Pour la maquette, prévoir un propriétaire technique distinct par client, sans compte partagé entre personnes. Fixer un quota d’essai de 1 Gio par propriétaire. Les fichiers d’un dossier partagé sont normalement décomptés chez son propriétaire. Surveiller aussi le volume réel, les versions et la corbeille.
- Dans chaque espace, créer un dossier de dépôt et un dossier de remise. Le client peut déposer et relire ses fichiers et télécharger les livrables. Le salarié affecté récupère le dépôt, le contrôle et place les livrables dans la remise. Interdire les liens publics, les repartages et la création de partages par les clients. Utiliser uniquement des comptes nominatifs pour les échanges.
- Activer le journal `admin_audit`, synchroniser l’heure et contrôler la présence de l’identité, de l’action, du chemin et de la date. Sauvegarder ensemble la base, la configuration et les fichiers. Tester la restauration avec les droits d’origine.
- La maintenance de la branche 35 est annoncée jusqu’en septembre 2027. Suivre les correctifs mensuels et planifier la montée de version avant cette échéance. Si les deux services saturent `WEB-01`, réévaluer la mémoire puis SFTP avec comptes confinés, sans shell, et revoir la matrice des flux avant publication.

## Validation avant arbitrage

Faire valider le principe d’une seconde connexion et le budget de ressources. En tâche 27, réaliser les essais suivants avec des données fictives.

| Essai | Résultat et preuve attendus |
| --- | --- |
| Depuis `EXT-01`, A dépose 128 Mio, actualise, puis récupère le fichier. | Même empreinte SHA-256 avant et après. Conserver la capture et la ligne de journal correspondante. |
| Le salarié affecté récupère le fichier et publie le livrable. | A peut le lire. B et un salarié non affecté ne voient aucun contenu de A, même avec le lien. |
| A dépasse le quota disponible. | Le dépôt est refusé. Les autres espaces restent utilisables. |
| Refaire le transfert pendant la consultation de Redmine. | Relever mémoire, espace temporaire, durée et erreurs. Vérifier les limites du serveur web et de PHP. |

## Références et décisions liées

- [Comparatif M3, choix 7](../../livrables/M3-choix-solutions.md#choix-7--échange-de-documents) · [Recette M10](../../livrables/M10-cahier-de-recette.md) · [ADR-0008 – Linux](ADR-0008-linux.md).
- Nextcloud — [compatibilité](https://docs.nextcloud.com/server/stable/admin_manual/installation/system_requirements.html), [partage](https://docs.nextcloud.com/server/stable/admin_manual/configuration_files/file_sharing_configuration.html), [quotas](https://docs.nextcloud.com/server/stable/user_manual/en/files/quota.html), [gros fichiers](https://docs.nextcloud.com/server/stable/admin_manual/configuration_files/big_file_upload_configuration.html), [journalisation](https://docs.nextcloud.com/server/stable/admin_manual/configuration_server/logging_configuration.html) et [cycle de maintenance](https://github.com/nextcloud/server/wiki/Maintenance-and-Release-Schedule).
- OpenSSH — [confinement](https://man.openbsd.org/sshd_config#ChrootDirectory), [traces SFTP](https://man.openbsd.org/sftp-server) et [avis de sécurité](https://www.openssh.org/security.html).
