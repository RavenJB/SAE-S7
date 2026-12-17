# ADR-0005 – Choisir la messagerie de la maquette

**Statut** : proposé · **Date de proposition** : 2026-11-26

## Contexte et critères décisifs

Chaque salarié doit pouvoir échanger du courrier avec une adresse `prenom.nom@valdore-services.fr` via un client ou le webmail, y compris avec un correspondant sur l’Internet simulé (V3). Les critères les plus discriminants sont les ressources, l’exploitation et l’intégration à l’AD. L’authentification via l’annuaire est souhaitable (V10) et les logiciels déployés doivent rester maintenus (Q6).

## Options étudiées

| Option | Atouts | Limites |
| --- | --- | --- |
| Modoboa (4,00/5) | Console d’administration intégrée et authentification LDAP documentée. | La documentation courante indique 4 CPU, 4 Go de RAM et 10 Go de disque. Le cycle de vie des comptes locaux doit être vérifié avec AD. |
| Mailu 2024.06 (4,10/5) | Suite conteneurisée, bien notée pour les ressources dans M3. La branche stable documentée est 2024.06. | 3 Go de RAM et 1 Go de swap avec ClamAV. Intégration AD à confirmer. |
| mailcow (4,10/5) | Intégration LDAP/AD et sauvegarde documentées. | La configuration par défaut demande au moins 6 Gio de RAM et 1 Gio de swap. |

## Décision proposée et justification

Proposer **Mailu 2024.06 avec ClamAV** pour le premier essai V3. Mailu et mailcow obtiennent 4,10/5. Les prérequis par défaut de mailcow dépassent les 4 Gio alloués à la VM. La branche stable de Mailu reçoit des correctifs, dont [2024.06.79](https://github.com/Mailu/Mailu/releases/tag/2024.06.79). Si l’intégration AD souhaitable (V10) devient prioritaire pour l’équipe, essayer aussi Modoboa via LDAPS et relever la consommation réelle. Consigner le choix après la revue.

## Conséquences

- Prévoir une procédure de création, modification et désactivation des boîtes. L’authentification LDAP et la synchronisation des comptes sont deux fonctions distinctes. La synchronisation optionnelle est documentée avec OpenLDAP. Son comportement avec Active Directory reste à vérifier.
- Maintenir le courrier dans les réseaux autorisés de la maquette, prévoir TLS et des exports restaurables. Un changement de solution peut imposer une reprise des boîtes et de la configuration de messagerie.

## Validation avant arbitrage

Mesurer le pic de RAM de MAIL-01 pendant la recette et consigner les versions réellement essayées. Tester SMTP interne et vers un correspondant externe simulé, IMAP, webmail, TLS et restauration d’une boîte. Pour l’intégration AD, vérifier la connexion LDAP chiffrée et le comportement après modification ou désactivation du compte.

## Références et décisions liées

- [Matrice M3 de messagerie](../../livrables/M3-choix-solutions.md#choix-5--messagerie--modoboa-mailu-mailcow) et [dossier M2, R23 à R25](../../livrables/M2-dossier-documentaire.md#messagerie).
- [ADR-0001 – Pare-feu](ADR-0001-pare-feu.md) pour les flux autorisés et [ADR-0003 – Sauvegarde](ADR-0003-nas-sauvegarde.md) pour les exports et la restauration.
- [Prérequis Modoboa](https://modoboa.readthedocs.io/en/latest/installation/requirements.html), [configuration LDAP Modoboa](https://modoboa.readthedocs.io/en/latest/configuration.html#ldap), [version stable Mailu](https://mailu.io/2024.06/setup.html#pick-a-mailu-version) et [prérequis mailcow](https://docs.mailcow.email/getstarted/prerequisite-system/).
