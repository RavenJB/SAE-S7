# Tâche 22 – Essais Samba du 17 décembre 2026

**Périmètre.** Deux environnements Debian 13 amd64 sous WSL, contrôleur Samba de test et serveur membre, dans un espace réseau privé sans interface physique ni route externe. Le client `smbclient` s'exécute dans l'environnement du membre. Les noms et les adresses de la maquette ont été reproduits dans cet espace isolé. Aucun essai de cette page ne vaut validation du rig, du Catalyst ou des postes clients.

## Préparation

- Le mode hors ligne de [New-ValdoreUsers.ps1](../../scripts/ad/New-ValdoreUsers.ps1) a fourni 25 identités et 26 groupes. Le domaine temporaire a repris leurs appartenances, y compris les groupes globaux imbriqués dans les groupes locaux de domaine. Les secrets éphémères n'ont pas été exportés.
- Samba `4.22.11-Debian-4.22.11+dfsg-0+deb13u3`. `testparm -s` a reconnu le rôle `ROLE_DOMAIN_MEMBER`. La jonction Kerberos a réussi. `net ads testjoin` a renvoyé `Join is OK` et `wbinfo -t` a validé le canal sécurisé.
- [partages.py](../configs/fic-01/partages.py) a créé puis vérifié 31 dossiers. Sur un arbre temporaire distinct, le contrôle a détecté une ACL élargie à tort sur RH-Paie. Une seconde initialisation a été refusée. Six variantes de CSV invalides ont été rejetées.

## Résultats SMB

Chaque compte a obtenu un ticket Kerberos distinct. Les comptes habilités ont déposé 29 témoins. [recette.py](../configs/fic-01/recette.py) a comparé leur contenu puis tenté une écriture dans chaque dossier sous SMB chiffré. Le script a retiré ses propres fichiers d'essai après chaque écriture réussie.

| Droit attendu | Lecture | Écriture | Combinaisons conformes | Écarts |
| --- | --- | --- | ---: | ---: |
| RW | Oui | Oui | 69 | 0 |
| RO | Oui | Non | 5 | 0 |
| Refus | Non | Non | 651 | 0 |
| **Total** | | | **725** | **0** |

Les 25 comptes comprennent les 20 salariés du CSV, le compte courant du support, son compte d'administration et les trois comptes LDAP. Les 29 cibles comprennent les 21 dossiers personnels, les deux projets et les six autres espaces. Les lignes ci-dessous indiquent le compte fictif, le chemin, le droit attendu, les résultats de lecture et d'écriture puis le verdict.

```text
julie.fournier;RH-Paie;RW;1;1;OK
helene.marchand;RH-Paie;RO;1;0;OK
lea.martin;RH-Paie;-;0;0;OK
lea.martin;Personnels/lea.martin;RW;1;1;OK
lea.martin;Personnels/julie.fournier;-;0;0;OK
nina.renaud;Projets/A-001;RO;1;0;OK
nina.renaud;Projets/B-001;-;0;0;OK
adm-ines.rivet;Commun;-;0;0;OK
```

Le compte de Léa ne voyait que son dossier dans Personnels et le projet A-001 dans Projets. Un essai SMB 2 et un accès anonyme ont échoué. Le journal `smbd_audit` a enregistré un refus d'ouverture et les opérations `pwrite_recv` et `pread_recv`. Le premier réglage limité aux opérations synchrones ne montrait pas ces transferts.

## Support d'installation

La signature Debian du fichier SHA512SUMS et le SHA-512 de l'ISO netinst 13.8.0 amd64 ont été vérifiés. APT a validé les deux index signés et résolu 134 paquets depuis la copie locale des dépôts. Les sept fichiers du dossier `kit` ont été comparés octet par octet après fabrication de l'ISO.

Sur un autre système Debian minimal vierge, [preparer.sh](../configs/fic-01/preparer.sh) a sauvegardé la configuration et installé les paquets sans réseau. Les contrôles du type de VM et de l'adresse ainsi que les appels à `systemctl` étaient simulés. APT n'a pas pu ouvrir son journal de terminal sans pseudo-terminal. L'installation a abouti, `dpkg --audit` n'a relevé aucune anomalie et `testparm` a seulement signalé l'absence du répertoire d'exécution de Samba avant démarrage.

Le contrôle local des droits POSIX a aussi été testé sous WSL sur une arborescence temporaire avec de vraies ACL et des identités simulées d’après le CSV des droits attendus. Les 725 vérifications ont réussi. Deux essais distincts ont permis de détecter le retrait du droit RH-Paie de Julie Fournier, puis l’ajout indu de ce droit à Léa Martin.

## Vérifications complémentaires de la revue

Sur l’arborescence temporaire, l’ajout du seul dossier personnel d’une salariée fictive supplémentaire a donné 32 dossiers conformes et 780 combinaisons POSIX sans écart (26 comptes, 30 chemins). Les identités et groupes étaient simulés. Une seconde création du même dossier a été refusée. Le contrôle initial du kit a également refusé une configuration Kerberos absente ou vide.

Depuis la racine du dépôt, `python3 -B tools/test_partages.py` rejoue cinq tests hors ligne. Ils vérifient la matrice de référence, l’ajout de la salariée et le cycle de vie du fichier d’essai avec des réponses SMB simulées. La modification et la relecture ont été ajoutées après les 725 essais SMB du laboratoire. Elles restent à rejouer sur les postes.

**Suivi de la maquette.** La [procédure](../procedures/partages.md) distingue les résultats du rig des essais isolés. Les accès depuis Windows et Linux et les [recettes 01 et 03](../M10-cahier-de-recette.md) restent à vérifier.
