# M10 – Stratégies de groupe et assistance

La [tâche 17](https://github.com/RavenJB/SAE-S7/issues/37) concerne le domaine isolé `ad.valdore-services.fr` à contrôleur unique. Les deux scripts s’exécutent sous Windows PowerShell 5.1. Les commandes sans option fonctionnent hors ligne. Les commandes qui interrogent ou modifient AD se lancent sur le contrôleur avec les modules ActiveDirectory et GroupPolicy.

## Comptes et délégation

Le [provisionnement](ad.md) réserve deux identités fictives au support. Le CSV des salariés ne permet pas de renseigner des privilèges.

| Compte | Groupe direct | Usage |
| --- | --- | --- |
| `ines.rivet` | `GG_IT_USAGERS` | Usage courant et dossier commun |
| `adm-ines.rivet` | `GG_AD_DEVERROUILLAGE` | Déverrouillage d’un salarié, depuis le poste d’administration |

Le groupe d’assistance reçoit le droit d’écrire le seul attribut `lockoutTime` des utilisateurs descendants de Direction, Commercial, Conseil, Administration-RH-Finance et Communication. Il ne peut pas réinitialiser leurs mots de passe avec cette délégation. Les comptes informatiques, les administrateurs, les services et `test.m10` restent hors périmètre. Aucun des deux comptes ne rejoint `GG_IT`, les administrateurs du domaine ou un groupe de sauvegarde. Conserver les secrets initiaux séparément des preuves et changer chacun lors du premier accès.

## Politiques de mots de passe

| Paramètre | M10-Salaries | M10-Assistance |
| --- | --- | --- |
| Cibles | Les cinq groupes métier et `GG_IT_USAGERS` | `GG_AD_DEVERROUILLAGE` |
| Priorité | 20 | 10 |
| Longueur minimale | 14 caractères | 20 caractères |
| Historique et âge minimal | 24 mots de passe et 1 jour | 24 mots de passe et 1 jour |
| Durée maximale | 42 jours | 30 jours |
| Seuil et fenêtre | 10 échecs en 15 minutes | 5 échecs en 30 minutes |
| Verrouillage | 15 minutes | 30 minutes |
| Complexité et chiffrement réversible | Complexité active, chiffrement réversible désactivé | Idem |

Ces valeurs sont des choix de maquette. Le [référentiel de sécurité](../../docs/securite/README.md) renvoie au [guide ANSSI sur les mots de passe](https://messervices.cyber.gouv.fr/documents-guides/anssi-guide-authentification_multifacteur_et_mots_de_passe.pdf) pour limiter les essais (R10), adapter la robustesse au risque (R21) et définir le renouvellement (R24 à R26). La politique courante conserve la longueur et la durée du domaine existant. Une révision de l’expiration périodique suppose de valider les conditions de robustesse de R24. Le support a un seuil plus bas et un secret plus long en raison de sa délégation. Changer immédiatement tout secret compromis.

Les [stratégies affinées](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/get-started/adac/fine-grained-password-policies) ciblent des groupes globaux. Les paramètres par défaut du domaine, le compte Administrateur intégré et les trois identités LDAP restent hors de ces deux stratégies.

## GPO

| GPO | Lien direct sous Valdore | Paramètre vérifié |
| --- | --- | --- |
| M10 - Verrouillage des postes apres 15 min | `Postes` | `InactivityTimeoutSecs` à 900 secondes |
| M10 - Pare-feu des postes | `Postes` | [EnableFirewall](https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-gpfas/2100c552-7f37-4a7f-9fa0-2a864ab87212) à 1 pour Domaine, Privé et Public |
| M10 - Consoles des utilisateurs | `Utilisateurs` | [RestrictToPermittedSnapins](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-admx-mmc) à 1, aucun composant MMC autorisé |

La restriction MMC vise les sessions courantes. Une console vide peut encore s’ouvrir. Le contrôle porte sur l’accès aux composants d’administration. Les droits AD restent contrôlés par les groupes et les ACL.

## Exécuter et contrôler

Copier [les scripts et le CSV](../../scripts/ad/) dans un même dossier. Avant modification, sauvegarder les GPO existantes avec `Backup-GPO`, relever les liens par `Get-GPInheritance`, exporter les politiques en vigueur et conserver les ACL des cinq OU sur le serveur. Examiner chaque écart avant application.

```powershell
.\Test-ValdoreUsers.ps1
.\Test-ValdorePolicies.ps1
.\New-ValdoreUsers.ps1 -Domaine
.\New-ValdoreUsers.ps1 -Appliquer -Verbose
.\Set-ValdorePolicies.ps1 -Domaine
.\Set-ValdorePolicies.ps1 -Appliquer -WhatIf
.\Set-ValdorePolicies.ps1 -Appliquer
@(.\Set-ValdorePolicies.ps1 -Domaine).Count
Get-ADUserResultantPasswordPolicy -Identity ines.rivet
Get-ADUserResultantPasswordPolicy -Identity adm-ines.rivet
.\Set-ValdorePolicies.ps1 -Exporter (Join-Path $PWD 'GPO-37')
```

Le dernier export exige un dossier neuf. La commande sauvegarde uniquement les trois GPO vérifiées. En cas d’écart sur une stratégie existante, contrôler le rapport XML, les paramètres et les liens avant toute reprise. Le script refuse de lier une GPO préexistante qu’il trouve sans lien vers l’OU prévue.

## Résultats sur serveur-34 le 17 décembre 2026

Le serveur héberge un contrôleur de domaine Windows Server 2022. Le contrôle a donné les résultats suivants.

| Contrôle | Constat |
| --- | --- |
| Inventaire | 13 OU gérées, 26 groupes de sécurité, 25 comptes gérés et 56 appartenances directes |
| Politiques résultantes | 21 comptes courants sous M10-Salaries, `adm-ines.rivet` sous M10-Assistance |
| Exceptions | Aucune stratégie affinée pour l’Administrateur intégré ou les trois comptes LDAP. Les neuf paramètres contrôlés de la politique du domaine sont inchangés. |
| Délégation du groupe d’assistance | Écriture de `lockoutTime` héritée par les 20 salariés du CSV. Aucune règle pour le binôme support ou les trois identités LDAP. |
| GPO | Deux liens sous Postes et un lien sous Utilisateurs. Les trois profils de pare-feu sont activés dans la GPO. |
| Rejeu | Aucune opération de stratégie et aucun écart d’import |
| Poste de recette | Aucun poste joint. La vérification côté client reste à faire. |

L’[archive Backup-GPO](../../configs/gpo/M10-Postes-Utilisateurs.zip) contient les trois sauvegardes et leur manifeste. Son empreinte SHA-256, vérifiée sur le serveur et après copie, est `E932493F2D9DC9D8ED221A703A1018CC97A2FF4440F74DDDACFDD4F69D935FCA`. Décompresser l’archive dans un dossier vide pour consulter les sauvegardes dans la console de gestion des stratégies de groupe. Les liens, les délégations sur les OU et les stratégies affinées sont à contrôler séparément avec le script.

## Recette sur poste

1. Joindre un poste Windows de recette au domaine et placer son objet sous `OU=Postes,OU=Valdore,DC=ad,DC=valdore-services,DC=fr`. Ne pas utiliser le poste personnel.
2. Actualiser les stratégies, redémarrer puis ouvrir une session salariée. Relever `gpresult /r` pour l’utilisateur et, dans une console élevée, `gpresult /r /scope computer`. Contrôler le verrouillage après 15 minutes et `Get-NetFirewallProfile | Select-Object Name,Enabled`.
3. Tester le refus d’un composant MMC installé, par exemple `compmgmt.msc`. L’absence de RSAT seule ne constitue pas une preuve de refus. Tester séparément le déverrouillage d’un salarié fictif avec le compte d’assistance depuis un poste d’administration autorisé.
4. Valider les lecteurs par groupe avec le rôle 3 après la mise en service des partages (tâche 22). Obtenir les chemins UNC et les lettres convenus. Avec le rôle 1, valider l’adresse et le port du proxy (tâche 28), puis l’empreinte publique de la racine interne avant déploiement ([#19](https://github.com/RavenJB/SAE-S7/issues/19)). Conserver les preuves d’application côté poste.

## Retour arrière

Désactiver uniquement les nouveaux liens pare-feu et MMC, puis actualiser le poste de recette et contrôler les profils locaux. Préserver la GPO de verrouillage existante. Pour les deux politiques affinées, retirer leurs seules associations aux groupes de la maquette et contrôler les politiques résultantes. Pour la délégation, retirer uniquement la règle ajoutée pour le SID du groupe d’assistance, l’attribut `lockoutTime` et la classe utilisateur dans chaque OU. Comparer aux ACL initiales. Conserver les comptes et les sauvegardes pour investigation.
