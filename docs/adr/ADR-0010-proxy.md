# ADR-0010 – Contrôler et tracer la navigation des postes

**Statut** · proposé · **Date de proposition** · 2026-12-17

## Contexte et critères décisifs

La direction veut retrouver la destination consultée depuis un poste et pouvoir refuser une visite (R6, V7, Q7). Le proxy traite la navigation **sortante** des salariés. La publication de l’extranet en DMZ reste indépendante. Le logiciel doit recevoir des correctifs (Q6), y compris dans la maquette isolée.

## Options étudiées

| Option | Atouts | Limites |
| --- | --- | --- |
| Squid sur Debian 13 (4,30/5) | Journaux et mises à jour séparés du pare-feu. Une panne du proxy laisse le VPN disponible. | VM supplémentaire et règles à maintenir sur deux machines. |
| Paquet Squid sur pfSense CE (3,00/5) | Pas de VM supplémentaire. Administration sur le pare-feu. | [Netgate](https://docs.netgate.com/pfsense/en/latest/packages/list.html) le déprécie et recommande sa désinstallation pour des failles non corrigées. |

## Décision proposée et justification

Installer le paquet Debian `squid` en **proxy explicite**. Le navigateur lui adresse ses requêtes. Le pare-feu empêche la sortie directe. La dépréciation exclut le paquet pfSense au titre de Q6, même s’il apparaît encore dans le catalogue. Debian distribue le même logiciel amont. Vérifier la révision et les avis applicables avant chaque installation ou mise à jour.

Proposer `PRX-01` sur le VLAN 20, en `10.20.20.41/24`, passerelle `10.20.20.1`, DNS `10.20.20.10`. Le [plan M10](../../livrables/M10-plan-reseau.md) réserve déjà `10.20.20.40` à `SUP-01`. Confirmer la disponibilité de `.41` avant de compléter l’[inventaire](../../livrables/M10-vms/machines.conf) et le script Linux en tâche 28.

## Conséquences

- Imposer le proxy par stratégie de groupe (GPO) sous Windows et dans le navigateur Linux. Autoriser le VLAN 10 vers `PRX-01` sur TCP 3128. Conserver les accès internes prévus, dont le webmail. Refuser et journaliser les sorties web directes vers l’Internet simulé, y compris UDP 443 et IPv6 si actif.
- Pour la recette, seul le proxy sort vers le site de test sur TCP 80/443. Limiter Squid aux postes, aux destinations simulées autorisées et à `CONNECT` sur 443 pour les tunnels. Refuser les destinations internes, locales et de gestion avant toute autorisation, puis refuser le reste. Filtrer aussi sur la VM, car les échanges dans le VLAN 20 ne traversent pas pfSense.
- Configurer `access_log` vers `/var/log/squid/access.log`. Synchroniser l’heure, limiter la lecture aux administrateurs et prévoir une rotation (tâche 34). Relier l’IP au bail DHCP à l’heure de la visite. Cela identifie le poste. Une attribution nominative demanderait une authentification supplémentaire.

## Validation avant arbitrage

Prévoir 1 vCPU, 1 Gio de RAM et 16 Gio de disque pour un premier essai sans cache disque. Avec `FW-01`, `PC-01`, `DNS-EXT-01` et le proxy, compter 8 Gio de RAM sur le rig si le routeur et l’AD sont physiques. Contrôler le stockage et mesurer le pic mémoire. En cas de manque, décaler les autres essais ou réétudier une solution maintenue.

En tâche 28, créer deux noms de test sur le DNS simulé, par exemple `ok.example.net` et `refus.example.net` vers `198.51.100.53`. Depuis `PC-01` puis `LINUX-01`, relever l’IP et l’heure. Sur `PRX-01`, lancer `sudo tail -F /var/log/squid/access.log` et conserver les preuves du [scénario 08](../../livrables/M10-cahier-de-recette.md#08-navigation-et-traçabilité).

| Essai | Preuve attendue |
| --- | --- |
| Ouvrir `http://ok.example.net/essai` sans données sensibles. | Page reçue et ligne datée avec IP source, URL et résultat. |
| Ouvrir le site autorisé en HTTPS puis fermer la connexion. | Certificat valide et trace du tunnel `CONNECT ok.example.net:443`. Le chemin et le contenu restent chiffrés. |
| Demander le domaine interdit via le proxy. | Refus dans le journal Squid. |
| Désactiver le proxy sur un poste de test et réessayer la page autorisée. | Échec et refus dans le journal de filtrage de `FW-01`. Rétablir la configuration. |

## Références et décisions liées

[Choix 9 de M3](../../livrables/M3-choix-solutions.md#choix-9--proxy-de-navigation) · [M2, R36 à R38](../../livrables/M2-dossier-documentaire.md#proxy-vpn-et-certificats) · [Pare-feu](ADR-0001-pare-feu.md) · [Debian](ADR-0008-linux.md) · [Règles Squid](https://www.squid-cache.org/Doc/config/http_access/).
