# ADR-0012 – Choisir l’autorité de certification interne

**Statut** · proposé · **Date de proposition** · 2026-12-17

## Contexte et critères décisifs

Les clients de la maquette doivent vérifier l’identité des serveurs avant de transmettre des identifiants ou des données (Q4). OpenVPN doit aussi vérifier chaque télétravailleur. Les rôles 1 et 2 doivent pouvoir retirer un certificat compromis sans remplacer ceux des autres utilisateurs. Le rig dispose de [15,49 Gio de RAM](ADR-0008-linux.md#conséquences) et l’AD physique est prévu sur `serveur-42`.

## Options étudiées

| Option | Atouts | Limites |
| --- | --- | --- |
| OpenSSL dédié hors ligne (4,25/5) | Clé de signature isolée du réseau, profils adaptés à Linux, Windows et OpenVPN. Aucune VM permanente. | Émission, renouvellement et publication des révocations manuels. |
| Autorité interne pfSense (3,90/5) | Gestion du VPN et des révocations dans la même interface. | Une compromission du pare-feu pourrait exposer la clé qui signe aussi les services internes. |
| AD CS d’entreprise sur serveur distinct (4,05/5) | Modèles de certificats et intégration au domaine Windows. | Serveur Windows supplémentaire à maintenir, ressources et licence à confirmer. Gestion des clients hors domaine à prévoir. |

## Décision proposée et justification

Pour le petit échantillon de la **maquette isolée**, confier au rôle 2 une autorité dédiée avec `openssl ca`, sur un environnement sans carte réseau, démarré uniquement pour signer ou révoquer. Le rôle 1 importe le certificat public de cette autorité dans pfSense et configure le VPN. La clé de signature reste hors du pare-feu, du contrôleur de domaine et du dépôt.

OpenSSL décrit sa commande comme un outil de démonstration sans verrouillage concurrent. Une seule personne modifie le registre à la fois. Pour un déploiement réel ou si le suivi manuel devient impraticable, rouvrir le choix avec AD CS et une politique d’émission automatisée.

## Conséquences

1. **Émettre.** Générer les clés sur les machines destinataires et ne transférer à l’autorité que les demandes de signature. Vérifier l’identité, les noms et l’usage demandé. Imposer `CA:FALSE` aux certificats terminaux. Séparer `clientAuth` (CN du compte VPN) et `serverAuth` (noms DNS dans le SAN). Ne jamais recopier aveuglément les extensions demandées.
2. **Installer.** Commencer la tâche 30 avant la recette VPN. Pour LDAPS, générer la demande avec Schannel sur le contrôleur. Vérifier son nom AD réel avant signature, par exemple `dc-01.ad.valdore-services.fr` si le nom M10 est confirmé. Émettre ensuite les certificats OpenVPN, puis ceux des interfaces de gestion, du web, du courrier, de la base, de la supervision et des sauvegardes.
3. **Distribuer la confiance.** Contrôler l’empreinte de la racine par un canal indépendant. Déployer son certificat public par GPO sur Windows, dans les magasins Linux et sur les clients et services concernés, dont pfSense, `TEL-01` et `EXT-01` de la maquette. Limiter cette confiance aux machines de test. Pour OpenVPN, associer le profil à la clé locale du salarié, sans centraliser les clés clientes pour l’export.
4. **Révoquer.** Signer une première liste de révocation (CRL), même vide. L’importer au format PEM sous l’autorité externe dans **System → Certificates → Certificate Revocation** et la sélectionner sur le serveur OpenVPN. Après chaque révocation et avant `nextUpdate`, régénérer et remplacer la CRL importée. Vérifier séparément la prise en compte des révocations par chaque autre service.
5. **Assurer la reprise.** Conserver une sauvegarde chiffrée hors ligne de la clé de signature, de la configuration, de l’index, des compteurs et des certificats émis. Protéger séparément le secret de déchiffrement. Inventorier propriétaire, usage, numéro de série, nom et échéance. Prévoir des alertes Zabbix sur les certificats et la CRL. En cas de compromission de la racine, retirer sa confiance et réémettre toute la chaîne.

## Validation avant arbitrage

Faire confirmer par le rôle 2 la garde de la clé, la sauvegarde et le renouvellement des listes. Si personne ne peut actualiser la CRL dans le délai convenu, revoir l’option. En tâches 30 et 29, conserver uniquement les preuves publiques suivantes.

- Vérifier LDAPS avec `ldp.exe` sur 636 puis depuis pfSense. Un nom erroné ou une racine non approuvée doit faire échouer le contrôle.
- Ouvrir l’extranet depuis `EXT-01` avec la racine installée. Vérifier le nom et la chaîne sans ignorer d’alerte. Renouveler un certificat de test et constater le changement de série.
- Rejouer le [test de révocation du VPN](ADR-0011-authentification-vpn.md#validation-avant-arbitrage). Restaurer le registre sur une copie isolée et comparer les séries et révocations avant toute nouvelle émission.

## Références et décisions liées

[Choix 11 de M3](../../livrables/M3-choix-solutions.md#choix-11--autorité-de-certification) · [M2, R40 à R42](../../livrables/M2-dossier-documentaire.md#proxy-vpn-et-certificats) · [Sauvegarde](ADR-0003-nas-sauvegarde.md) · [Supervision](ADR-0004-supervision.md) · [Profils X.509 OpenSSL](https://docs.openssl.org/3.5/man5/x509v3_config/).
