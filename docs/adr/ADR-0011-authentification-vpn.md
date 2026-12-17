# ADR-0011 – Authentifier les télétravailleurs sur OpenVPN

**Statut** · proposé · **Date de proposition** · 2026-12-17

## Contexte et critères décisifs

Le sujet impose OpenVPN sur le pare-feu. Environ 35 salariés doivent pouvoir travailler simultanément à distance (R5). Le [ticket #19](https://github.com/RavenJB/SAE-S7/issues/19) demande de vérifier le certificat personnel, le compte Active Directory (AD) et l’autorisation du groupe. Les droits sur les données restent ceux du §3.2 (Q1, Q3, Q4).

## Options étudiées

| Option | Atouts | Limites |
| --- | --- | --- |
| Certificat individuel et AD sur LDAPS (4,70/5) | Lie une clé personnelle à un compte autorisé. Retrait du groupe et révocation possibles séparément. | Dépend de l’annuaire et du suivi des certificats. |
| Certificat seul (2,35/5) | Fonctionne sans interroger l’AD. | Le retrait du groupe ne bloque pas la connexion. |
| AD sur LDAPS seul (4,15/5) | Gestion centralisée des comptes et des groupes. | Un mot de passe divulgué peut suffire avec le profil commun. |

## Décision proposée et justification

Sur `FW-01`, choisir **Remote Access (SSL/TLS + User Auth)**. Avec LDAP, [l’assistant Netgate](https://docs.netgate.com/pfsense/en/latest/recipes/openvpn-ra.html) propose initialement le mode `User Auth`. Modifier le mode et vérifier les règles avant d’ouvrir l’accès.

1. Sur le client, vérifier la chaîne, l’usage serveur et le nom attendu du serveur VPN et exiger un certificat client individuel. Activer `Client Certificate Key Usage Validation` et `Strict User-CN Matching`. Le nom commun (CN) doit correspondre au login AD court (`sAMAccountName`, par exemple `prenom.nom`). Sélectionner la liste de révocation dans `Peer Certificate Revocation List`.
2. Interroger le contrôleur du domaine par son nom DNS complet sur TCP 636 (LDAPS). Vérifier son certificat avec l’autorité interne. Utiliser un compte de lecture sans privilège administratif. Proposer au rôle 2 un secret propre à pfSense pour éviter son partage avec les autres services (Q5).
3. Dans `Extended Query`, restreindre l’accès aux membres directs de `GG-VPN`. Exemple issu de l’organisation prévue en [#24](https://github.com/RavenJB/SAE-S7/issues/24) à confirmer avec `(Get-ADGroup GG-VPN).DistinguishedName` avant saisie.

```text
memberOf=CN=GG-VPN,OU=Groupes,OU=Valdore,DC=ad,DC=valdore-services,DC=fr
```

## Conséquences

- Depuis `TEL-01` sur l’Internet simulé, joindre le service OpenVPN de `FW-01` (`203.0.113.2`, UDP 1194 proposé). Réserver un réseau de tunnel distinct, par exemple `10.20.70.0/24`, après vérification des plages existantes.
- Sur l’interface OpenVPN, supprimer toute autorisation générale de l’assistant. Autoriser uniquement DNS vers `DC-01` (TCP/UDP 53), SMB vers `FIC-01` (TCP 445) et webmail vers `MAIL-01` (TCP 443). Refuser le reste, notamment les VLAN 40, 50 et 60 et la gestion du pare-feu. Les droits Samba et applicatifs déterminent ensuite les dossiers et boîtes accessibles. Vérifier l’ouverture d’un partage avec une session neuve. Si le client doit obtenir un ticket Kerberos, documenter et faire valider le flux strictement nécessaire vers le contrôleur avant d’élargir les règles.
- Si l’AD est indisponible, refuser les nouvelles connexions. Lors d’un départ, retirer le compte de `GG-VPN`, désactiver le compte, révoquer le certificat, actualiser la liste et couper la session active.
- **Q10, souhaitable.** La clé privée prouve la possession et le mot de passe la connaissance. Ne pas enregistrer le mot de passe dans le profil. Vérifier l’indépendance des facteurs et les deux refus séparés avant de conclure. Si l’équipe souhaite un code temporaire (TOTP) sur appareil distinct, prévoir en tâche 29 un ADR et un essai du mécanisme compatible avec l’AD, y compris la récupération après perte.

## Validation avant arbitrage

Avec le rôle 2, confirmer le nom du contrôleur, le groupe, le compte de lecture et les certificats de la tâche 30. En tâche 29, compléter le [scénario 06](../../livrables/M10-cahier-de-recette.md#06-accès-du-télétravailleur-par-vpn) depuis `TEL-01` (`198.51.100.20`). Conserver les journaux horodatés de **Status → System Logs → OpenVPN** et les refus de filtrage, sans secret.

| Essai avec comptes fictifs | Résultat attendu |
| --- | --- |
| A est autorisé et présente sa clé, son certificat et son mot de passe. | Tunnel établi, dossier de A et webmail accessibles. Dossier privé de B et interfaces de gestion inaccessibles. |
| Retirer le certificat, puis refaire avec certificat et mot de passe incorrect. | Refus dans les deux cas. |
| Présenter le certificat de A et les identifiants de B, tous deux membres. | Refus pour identité incohérente. |
| Retirer A du groupe puis tenter une nouvelle connexion. | Refus malgré les justificatifs valides. |
| Réintégrer A, vérifier le succès, puis révoquer son certificat et actualiser la liste. | Après déconnexion, A échoue et B reste autorisé. |

## Références et décisions liées

[Choix 10 de M3](../../livrables/M3-choix-solutions.md#choix-10--authentification-openvpn) · [M2, R39 à R41](../../livrables/M2-dossier-documentaire.md#proxy-vpn-et-certificats) · [Pare-feu](ADR-0001-pare-feu.md) · [Autorité interne](ADR-0012-autorite-certification.md) · [Journaux OpenVPN](https://docs.netgate.com/pfsense/en/latest/monitoring/logs/openvpn.html).
