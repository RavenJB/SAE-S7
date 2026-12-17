# M3 – Revue des choix techniques

Support d’animation de dix minutes pour la [tâche 05](https://github.com/RavenJB/SAE-S7/issues/17). Consulter les [matrices pondérées](M3-choix-solutions.md) et les montrer pendant la revue. L’équipe valide les décisions et reporte les réponses des enseignants dans le [registre M9](M9-suivi-client.md#registre-des-échanges-avec-le-client).

## Déroulé oral

| Temps | Sujet | Message à présenter |
| --- | --- | --- |
| 0:00–1:00 | Besoin et méthode | Maquette isolée, sans achat, avec Active Directory et équipements Cisco. Chaque matrice compare deux ou trois candidats et calcule une note sur 5. Les contraintes éliminatoires priment sur le score. |
| 1:00–2:30 | Pare-feu | La matrice initiale donne 4,65 à pfSense CE et 4,60 à OPNsense. Le besoin d’installer hors ligne motive le passage à OPNsense dans la [PR #39](https://github.com/RavenJB/SAE-S7/pull/39). Vérifier son statut au moment de la présentation. |
| 2:30–3:30 | Virtualisation | Proxmox VE (4,65) a été accepté pour le rig 1476. Le serveur physique `serveur-34` héberge l’AD. Expliquer le cloisonnement des VM par VLAN et citer le test réalisé avec `RTR-01`. [ADR-0002](../docs/adr/ADR-0002-virtualisation.md) · [Recette #30](https://github.com/RavenJB/SAE-S7/issues/30#issuecomment-7808305768) |
| 3:30–5:00 | NAS et sauvegarde | OpenMediaVault et Restic obtiennent 4,45. L’ajout seul protège les copies contre l’effacement par le compte de dépôt. La preuve attendue est une restauration et un refus de suppression. [ADR-0003](../docs/adr/ADR-0003-nas-sauvegarde.md) |
| 5:00–6:00 | Supervision | Zabbix (4,80) regroupe sondes, tableaux de bord et alertes. Montrer l’essai attendu en coupant puis en rétablissant un service de la maquette. [ADR-0004](../docs/adr/ADR-0004-supervision.md) |
| 6:00–7:30 | Messagerie | Mailu et mailcow arrivent à égalité à 4,10, Modoboa à 4,00. À 4 Gio pour `MAIL-01`, proposer d’essayer Mailu avec antivirus pour V3. Si l’équipe privilégie l’intégration AD (V10), comparer le comportement de Modoboa sur les comptes et les boîtes. [ADR-0005](../docs/adr/ADR-0005-messagerie.md) |
| 7:30–8:30 | Ressources et VLAN | Montrer le [schéma M10](M10-plan-reseau.md#schéma-réseau). Le pare-feu filtre les flux entre postes (10), serveurs (20), DMZ (30), administration (40), sauvegarde (50) et gestion (60). Le rig dispose de 15,49 Gio de RAM. Prévoir des scénarios séparés, puisque le profil complet prévoit 37 Gio. [Relevé et hypothèses](../docs/adr/ADR-0008-linux.md#conséquences) |
| 8:30–10:00 | Décisions et questions | Faire confirmer les choix encore ouverts et noter les réserves. Soumettre aux enseignants l’extranet Redmine pour V4 et la variante Debian de `RTR-01` pour R3. |

## Décisions à consigner

| ADR | État au 17 décembre 2026 | Question ou preuve à obtenir |
| --- | --- | --- |
| [0001](../docs/adr/ADR-0001-pare-feu.md) | Proposition OPNsense dans la PR #39 | Confirmer l’arbitrage hors ligne et le dimensionnement de `FW-01`. |
| [0002](../docs/adr/ADR-0002-virtualisation.md) | Accepté le 11 décembre 2026 | Rappeler le choix Proxmox et l’hébergement physique de l’AD. |
| [0003](../docs/adr/ADR-0003-nas-sauvegarde.md) | Proposé | Valider le stockage disponible et les conditions du test de restauration et d’ajout seul. |
| [0004](../docs/adr/ADR-0004-supervision.md) | Proposé | Valider la version maintenue et la recette d’alerte sur le matériel du projet. |
| [0005](../docs/adr/ADR-0005-messagerie.md) | Matrice révisée, choix proposé | Valider la priorité entre V3, la mémoire et l’authentification AD souhaitable V10. |

Les choix 6 à 8 restent suivis dans [#18](https://github.com/RavenJB/SAE-S7/issues/18). Le proxy, l’authentification VPN et l’autorité de certification sont proposés dans la [PR #34](https://github.com/RavenJB/SAE-S7/pull/34), suivie dans [#19](https://github.com/RavenJB/SAE-S7/issues/19). Confirmer la compatibilité des réglages VPN avec le pare-feu effectivement retenu.

## Trace de la revue

| Information | À renseigner pendant la revue |
| --- | --- |
| Date et participants | |
| Décisions et responsables des essais | |
| Retour des enseignants sur V4 et R3 | |
| Réserves, actions et échéances | |

Après la revue, reporter chaque décision datée dans son ADR et dans l’index. Reporter le retour des enseignants dans M9 et ajouter les liens dans le ticket #17.
