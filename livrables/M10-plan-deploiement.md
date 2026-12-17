# M10 – Plan de déploiement de la maquette

**[Tâche 09 · #21](https://github.com/RavenJB/SAE-S7/issues/21) · Proposition du 17 décembre 2026 en attente de #20 et de la relecture des cinq rôles**

**Prochaine séance.** Faire valider le schéma et la matrice des flux révisés dans [#20](https://github.com/RavenJB/SAE-S7/issues/20). Vérifier ensuite le passage du VLAN 20 jusqu’à `serveur-34` et l’accès de secours au rig avant toute modification du trunk. Le [câblage virtuel a changé](https://github.com/RavenJB/SAE-S7/pull/41) depuis le 15 décembre. Le ticket #20 reste ouvert et bloque la validation de ce plan.

Les numéros, pilotes et durées reprennent la [répartition des tâches](../docs/roles-et-taches.md). Le premier rôle indiqué pilote l’intervention. Les durées estiment le travail pour une installation complète, hors attente des validations et des sauvegardes nocturnes. Pour un élément déjà installé, rejouer le contrôle avant d’envisager une modification. Les contrôles reportés à une étape ultérieure se font dès que la cible est disponible. Par exemple, vérifier les GPO sur le poste après sa jonction au domaine à l’étape 20.

| Rôle | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| Domaine | Réseau et pare-feu | Annuaire et postes | Fichiers et messagerie | Web et données | Virtualisation, supervision et sauvegarde |

Avant chaque intervention, sauvegarder la configuration et identifier le moyen de la restaurer. Travailler sur la maquette isolée avec des données fictives. Conserver la date, l’auteur, la cible, la modification et le résultat dans le ticket associé. Versionner la procédure et les exports expurgés des secrets. Si un contrôle échoue, suspendre les étapes qui en dépendent, rétablir la dernière configuration fonctionnelle si nécessaire et rejouer le contrôle.

## 1. Raccorder le rig et le réseau

Le [plan réseau](M10-plan-reseau.md) fixe les adresses. Le [guide Proxmox](M10-vms/README.md) distingue le profil `Socle` (trois VM et un contrôleur physique) du profil `Complet` (trunk sur le pare-feu). Vérifier la RAM et l’espace réellement disponibles avant chaque lot. Ne démarrer que les VM nécessaires aux contrôles. Si le [premier essai du socle](M10-premier-test-maquette.md) est réalisé, le faire sur le WAN isolé, sans passerelle amont. Vérifier les échanges avec l’annuaire existant. Les étapes 13 et 14 ci-dessous décrivent ensuite la cible intégrée.

| Étape | Prérequis | Rôles | Durée | Contrôles attendus |
| --- | --- | --- | --- | --- |
| 11 · [Proxmox sur le rig 1476](https://github.com/RavenJB/SAE-S7/issues/27) | 01, 08 | 5 + 1 | 3 h | Vérifier l’accès de gestion et l’isolation avant routage. Deux VM du même VLAN communiquent, deux VLAN distincts restent isolés. Contrôler que `vmbr90` et `vmbr91` n’ont ni port physique ni adresse globale. |
| 12 · [Catalyst 3750](https://github.com/RavenJB/SAE-S7/issues/29) | 08, rig prêt pour l’essai | 1 | 2 h | Contrôler le trunk et le port d’accès du VLAN 20. Depuis ce VLAN, interroger le DNS de `serveur-34` en `10.20.20.10`. Après migration, vérifier la gestion du Catalyst en `10.20.60.2` et du rig en `10.20.60.3`. |
| 13 · [Routeur et Internet simulé](https://github.com/RavenJB/SAE-S7/issues/30) | 08, profil complet prêt pour les VM après 11 et 12 | 1 | 1 h 30 | Depuis `TEL-01`, joindre `203.0.113.1` puis une machine du transit. Vérifier l’absence de route vers `10.20.0.0/16` sur le routeur et conserver sa table de routage. |
| 14 · [Pare-feu FW-01](https://github.com/RavenJB/SAE-S7/issues/31) | 11, 12, 13 | 1 + 5 | 4 h | Vérifier le WAN `203.0.113.2/29` via `203.0.113.1`, le NAT et le refus par défaut. Depuis `ADM-01`, ouvrir la gestion en HTTPS. Depuis le VLAN 10, vérifier le passage via `10.20.10.1` par une requête DNS autorisée vers `10.20.20.10`. Contrôler le refus de la gestion et du VLAN 60. Après 26, comparer l’accès autorisé à `DB-01` depuis `WEB-01` au refus journalisé depuis `PC-01` (recette 07). À chaque publication, contrôler depuis l’extérieur que seuls les services prévus répondent. |

**Passage au profil complet après 12 et avant 13**

1. Conserver l’accès aux consoles locales et sauvegarder le pont, le port du Catalyst, les cartes de `FW-01` et la configuration du pare-feu. Avec le rôle 1, coordonner la migration de la gestion non étiquetée vers `vmbr0.60` et le passage au VLAN natif 999 sur le trunk. Si le contrôle de gestion de l’étape 12 échoue, restaurer le pont et le port précédents.
2. Si `FW-01` existe déjà en profil `Socle`, prévoir son arrêt et remplacer les trois cartes internes étiquetées 40, 10 et 20 par un trunk sur `net1` relié à `vmbr0`. Conserver le WAN sur `vmbr90`. Le [script Proxmox](M10-vms/bash/Creer-VMs-Proxmox.sh) refuse un raccordement incompatible et ne convertit pas les cartes existantes.
3. Vérifier le profil avec `bash ./bash/Creer-VMs-Proxmox.sh --profil Complet --verifier` depuis `livrables/M10-vms/` sur le nœud. Préparer les VM du [profil complet](M10-vms/machines.conf) nécessaires à 13, dont `TEL-01` et, pour la variante virtuelle, `RTR-01`. À l’étape 14, affecter les six VLAN dans le pare-feu depuis sa console. Rejouer les tests des VLAN 10, 20 et 40. Si nécessaire, restaurer ensemble les cartes et la configuration du pare-feu.

Le [ticket #31](https://github.com/RavenJB/SAE-S7/issues/31) retient OPNsense à la place de pfSense CE pour l’installation hors ligne. La [procédure proposée](https://github.com/RavenJB/SAE-S7/pull/39) reste en revue. Pour l’essai virtuel, `RTR-01` relie le transit sur `vmbr90` à l’Internet simulé sur `vmbr91`. Consigner l’accord des enseignants sur [cette variante](https://github.com/RavenJB/SAE-S7/pull/35) avant de valider R3 à la place de l’essai Cisco.

## 2. Intégrer l’annuaire, les postes et les services réseau

L’[annuaire et les comptes](procedures/ad.md) existent sur le serveur physique `serveur-34` (nom Windows `Serv2K-25-HP`, rôle `DC-01`). Les essais en Ethernet direct ne prouvent pas le passage par le Catalyst. Conserver cette forêt et vérifier son intégration. Le rôle 4 peut préparer le DNS externe dès que le routeur fonctionne.

| Étape | Prérequis | Rôles | Durée | Contrôles attendus |
| --- | --- | --- | --- | --- |
| 15 · AD DS et DNS interne | 08, 14 pour l’intégration | 2 | 2 h | Vérifier `dcdiag` et la résolution de `Serv2K-25-HP.ad.valdore-services.fr` en `10.20.20.10` depuis une autre machine sur le réseau intégré. |
| 16 · Comptes et groupes | 15 | 2 | 3 h | Comparer les 20 salariés fictifs et leurs groupes au CSV. Contrôler sur une copie de test qu’un second import ne crée aucun doublon. |
| 17 · [GPO et administration](procedures/strategies-ad.md) | 16 | 2 | 3 h | Vérifier les stratégies de mots de passe et la délégation. Après 20, relever les GPO avec `gpresult /r` et tester le refus des outils d’administration pour un compte courant. |
| 24 · DNS et correspondant externes | 13, 11 pour les VM | 4 + 3 | 2 h | Depuis `EXT-01`, interroger `DNS-EXT-01` en `198.51.100.53` et résoudre `www.valdore-services.fr` vers l’adresse publique. Tester le correspondant après 23. |
| 18 · DHCP et résolution des noms | 15, 14, 24 pour le test public | 2 + 1 | 2 h | Renouveler le bail de `PC-01`. Vérifier avec `ipconfig /all` une adresse de `10.20.10.50` à `10.20.10.199` en `/24`, la passerelle `10.20.10.1` et le DNS `10.20.20.10`. Résoudre les deux noms de la recette 02. |
| 19 · Heure commune | 14, 15 | 5 | 1 h | Comparer l’heure de référence avec les postes, serveurs et équipements. Relever un écart inférieur à une seconde sur chacun. |
| 20 · Windows 11 | 17, 18 | 2 | 1 h 30 | Sur `PC-01`, ouvrir une session du domaine et vérifier `whoami` et les GPO. Après 22, contrôler les lecteurs réseau. |
| 21 · Poste Linux | 18 | 2 | 2 h | Vérifier le bail réservé de `LINUX-01` en `10.20.10.11` et l’ouverture de session. Après 22, accéder aux partages avec le compte du salarié (S3), même si la connexion centralisée au poste (S4) est écartée. |
| 30 · Certificats et chiffrement | 07, 15 | 2 + tous | 2 h puis par service | Installer la chaîne de confiance. Pour chaque service, conserver la preuve du chiffrement et vérifier le refus de l’authentification en clair. En TLS, valider le nom et le certificat. En SFTP, vérifier la clé d’hôte SSH. |

**DNS avant le test public de 18.** Faire confirmer dans [#20](https://github.com/RavenJB/SAE-S7/issues/20) le flux DNS de `DC-01` vers le redirecteur `198.51.100.53` (UDP et TCP 53). Après 24, vérifier depuis le contrôleur la réponse du redirecteur, puis interroger le DNS interne depuis `PC-01`.

**Transition DHCP à l’étape 18**

1. Préparer sur `serveur-34` une étendue Windows inactive de `10.20.10.11` à `10.20.10.199` en `/24`. Réserver `.11` à l’adresse MAC de `LINUX-01` et exclure `.12` à `.49`. Les 150 adresses dynamiques restent ainsi en `.50–.199` et la [réservation appartient à l’étendue Windows](https://learn.microsoft.com/fr-fr/troubleshoot/windows-server/networking/cant-add-dhcp-reservation).
2. Si le DHCP provisoire de `FW-01` est actif, relever les baux en cours et arrêter ce service. Éviter la réattribution des adresses encore utilisées avant d’activer l’étendue et le relais du VLAN 10 vers `10.20.20.10`.
3. Contrôler l’identité du serveur qui délivre les baux et vérifier les deux postes (18 et 21). En cas d’échec, désactiver le relais et l’étendue avant de rétablir le service provisoire.

## 3. Déployer les services par domaine

Attendre la [revue M3](https://github.com/RavenJB/SAE-S7/issues/17) et vérifier le statut des [décisions d’architecture](../docs/adr/README.md) pour chaque produit. Les rôles 3 et 4 peuvent avancer en parallèle. Appliquer le contrôle 30 avant d’ouvrir un service et n’autoriser que les flux prévus dans la [matrice](M10-plan-reseau.md#flux-à-mettre-en-service).

| Étape | Prérequis | Rôles | Durée | Contrôles attendus |
| --- | --- | --- | --- | --- |
| 22 · Partages sur `FIC-01` | 16, 20 et 21 pour les essais | 3 + 2 | 4 h | Sur les deux postes, tester l’écriture dans les dossiers autorisés, le refus sur un dossier privé tiers et l’accès en écriture au dossier RH pour un membre RH, avec refus pour un consultant (recettes 01 et 03). |
| 23 · Messagerie sur `MAIL-01` | 05, 16, 18, 24 | 3 | 5 h | Échanger un message entre salariés puis dans les deux sens avec `contact@example.net`. Lire le message dans le webmail en HTTPS (recette 04). |
| 26 · Bases sur `DB-01` | 06, 14 | 4 | 2 h 30 | Vérifier le flux applicatif depuis `WEB-01` et le refus depuis `PC-01`. Restaurer un export dans une base de test vide. |
| 25 · Site et extranet | 06, 14, 26, 24 | 4 | 5 h | Depuis `EXT-01`, afficher le site en HTTPS. Vérifier avec deux clients fictifs que chacun ne voit que ses dossiers (recette 05). |
| 27 · Échange de documents | 06, 14 | 4 | 3 h | Déposer un fichier de plus de 100 Mo, retrouver sa trace et vérifier le refus de lecture par l’autre client (recette 05). |
| 28 · Proxy | 07, 14, 17, 24 | 1 | 3 h | Depuis le VLAN 10, charger un site simulé, retrouver heure, source et destination dans le journal et vérifier le refus de sortie directe (recette 08). |
| 29 · OpenVPN | 07, 14, 16, 22 et 23 pour les essais | 1 + 2 | 4 h | Depuis `TEL-01`, accéder aux dossiers et au courrier autorisés. Vérifier le refus des interfaces de gestion et retrouver la connexion dans le journal (recette 06). |

## 4. Protéger les données et passer en recette

Ouvrir l’inventaire dès la première installation. Le rôle 5 peut préparer le stockage et la supervision après la revue M3 et la mise en service du pare-feu, pendant que les rôles 3 et 4 déploient les services.

| Étape | Prérequis | Rôles | Durée | Contrôles attendus |
| --- | --- | --- | --- | --- |
| 35 · Inventaire | Dès 11, à chaque installation | 5 + tous | 1 h puis suivi | Pour chaque équipement et VM, relever la version, la fin de support, la source M2 et la procédure de mise à jour. Remplacer toute version hors support avant validation. |
| 31 · NAS et dépôt de sauvegarde | 05, 14 | 5 | 4 h | Depuis un client de sauvegarde, écrire une copie de test et vérifier que ce compte ne peut pas la supprimer. Vérifier que le NAS est inaccessible depuis les postes. |
| 33 · Supervision | 05, 14 | 5 | 5 h | Contrôler les sondes, dont l’occupation de l’étendue DHCP après 18. Arrêter un service de test, constater une alerte en moins de cinq minutes, puis son rétablissement après redémarrage (recette 09). |
| 34 · Journaux | 19, 33 | 5 | 3 h | Contrôler rotation et conservation sur les équipements et services. Retrouver en moins de cinq minutes un échec AD, une visite web et une connexion VPN après 28 et 29, avec ou sans centralisation. |
| 32 · Sauvegardes et restaurations | 31, 22, 23, 26 | 5 + 2, 3, 4 | 5 h + une nuit d’observation | Vérifier les sauvegardes de l’annuaire, des fichiers, du courrier, des bases et des configurations entre 20 h et 7 h. Chronométrer la restauration d’un dossier et d’un compte fictif. Vérifier contenu, groupes et ouverture de session (recette 10). |
| 41 · Recette et bascule | Tous les services intégrés et contrôlés | 5 + tous | 6 h | Rejouer en binômes les dix scénarios du [cahier de recette](M10-cahier-de-recette.md). Joindre résultats et preuves, corriger les écarts et rejouer les essais concernés. Valider les dix scénarios avec leurs preuves et mettre à jour le tableau des exigences. Décrire les étapes de bascule, les risques et le retour arrière. |

## Relecture du plan

Reporter la validation du réseau dans [#20](https://github.com/RavenJB/SAE-S7/issues/20) avant de figer ce plan. Chaque rôle consigne son avis et les corrections nécessaires dans la PR ou le [ticket #21](https://github.com/RavenJB/SAE-S7/issues/21). Les contrôles ci-dessus décrivent des résultats attendus. Les preuves de simulation et les essais sur le rig doivent rester identifiables dans le cahier de recette.

- [ ] **1 · Réseau** — valider le raccordement, les règles et la transition DHCP.
- [ ] **2 · Annuaire** — vérifier la reprise de l’existant, les GPO et les essais sur postes.
- [ ] **3 · Fichiers et messagerie** — confirmer les droits et la dépendance au correspondant externe.
- [ ] **4 · Web et données** — vérifier la publication, l’ordre base puis extranet et l’isolation des clients.
- [ ] **5 · Virtualisation** — confirmer la capacité du rig, les durées, les sauvegardes et les preuves de recette.
