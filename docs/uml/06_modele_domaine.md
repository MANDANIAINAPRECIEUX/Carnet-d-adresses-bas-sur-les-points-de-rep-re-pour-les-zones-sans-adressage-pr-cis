# 5.6 Modélisation du domaine

> **Notes de travail (à ne pas copier dans le mémoire)**
> - **Indépendance technique (correction 3.1)** : le cours demande un modèle du domaine écrit avec le vocabulaire métier et indépendant des choix techniques. Les attributs sont donc en français (camelCase), avec des types neutres (Chaîne, Entier, Réel, Booléen, DateHeure) et des énumérations métier. Le dictionnaire des données (5.2) garde les noms réels des colonnes. Le **Tableau 30** relie, en un seul endroit, l'analyse (domaine), la base (dictionnaire) et la conception (code Dart).
> - **Passage à la conception (3.3)** : les sections 6.2 à 6.6 utilisent les vrais noms du code (`Address`, `Landmark`, `models::RouteStep`, `ShareLink`…). Le Tableau 30 présente ce renommage.
> - **Classe Utilisateur** : fondée sur la table `profiles` (S:4-13). Le code Dart n'a pas de classe de profil : le profil est lu directement comme une ligne de table (`share_link_sheet.dart:292-298` ; `share_notifications.dart:208-221`).
> - **Identifiants et clés étrangères** : absents de ce modèle d'analyse. Une clé étrangère y est représentée par une association.
> - **Exclusions** : `addresses.updated_at`, `profiles.avatar_url` et `profiles.updated_at` (non exploités) ; la table `address_permissions` (Q4).
> - **UtilisationDeLien** (Q3) : elle regroupe `share_link_redemptions.redeemed_at` et `share_link_uses.used_at`, écrits au même instant par `redeem_share_link` (D:486-493).
> - **Compositions** : justifiées par les `ON DELETE CASCADE` (D:699, D:709, D:769).

## Texte pour le mémoire

Le modèle du domaine constitue la première version du diagramme de classes. Il représente les concepts métier de l'application avec leurs attributs et leurs associations, sans aucune opération et indépendamment des choix techniques de réalisation. La Figure 20 le présente.

*[Figure]*

Figure 20 : Modèle du domaine

Le Tableau 29 décrit les associations du modèle du domaine et leurs multiplicités.

Tableau 29 : Associations du modèle du domaine

| Association | Classe A (multiplicité, rôle) | Classe B (multiplicité, rôle) | Nature | Justification |
|---|---|---|---|---|
| possède | Utilisateur (1, propriétaire) | Adresse (0..*, adresses) | Association | Une adresse a un seul propriétaire (RG8). |
| comporte | Adresse (1) | Repère (0..*, repères) | Composition | Un repère n'existe que dans son adresse et disparaît avec elle (RG18, RG15). |
| comporte | Adresse (1) | Étape (0..*, étapes) | Composition | Une étape n'existe que dans son adresse et disparaît avec elle (RG23, RG15). |
| s'appuie sur | Étape (0..*) | Repère (0..1) | Association | Une étape peut citer un repère de la même adresse et survit à sa suppression (RG25). |
| met en favori | Utilisateur (0..*) | Adresse (0..*, favoris) | Association porteuse de la classe-association Favori | L'association porte la date d'ajout ; un même couple utilisateur–adresse est unique (RG26, RG27). |
| crée | Utilisateur (1, créateur) | LienDePartage (0..*, liensCréés) | Association | Le créateur d'un lien est l'utilisateur connecté (RG34). |
| est partagée par | Adresse (1) | LienDePartage (0..*, liens) | Composition | Un lien concerne une seule adresse et disparaît avec elle (RG15). |
| utilise | Utilisateur (0..*, destinataires) | LienDePartage (0..*, liensUtilisés) | Association porteuse de la classe-association UtilisationDeLien | Une personne consomme au plus une place par lien (RG39). |

Le passage de l'analyse à la base de données puis à la conception conserve chaque information, sous un nom adapté à chaque niveau. Le Tableau 30 établit cette correspondance.

Tableau 30 : Correspondance entre le domaine, la base de données et le code

| Domaine (classe.attribut : type) | Base de données (table.colonne : type) | Code Dart (classe.champ : type) |
|---|---|---|
| Utilisateur.nom : Chaîne | profiles.name : text | — (pas de classe Dart) |
| Utilisateur.email : Chaîne | profiles.email : text | — |
| Utilisateur.dateCréation : DateHeure | profiles.created_at : timestamptz | — |
| Adresse.nom : Chaîne | addresses.name : text | Address.name : String |
| Adresse.description : Chaîne [0..1] | addresses.description : text | Address.description : String? |
| Adresse.localité : Chaîne [0..1] | addresses.locality : text | Address.locality : String? |
| Adresse.visibilité : Visibilité | addresses.visibility : visibility_enum | Address.visibility : AddressVisibility |
| Adresse.latitude : Réel | addresses.latitude : double precision | Address.latitude : double |
| Adresse.longitude : Réel | addresses.longitude : double precision | Address.longitude : double |
| Adresse.typeRepérage : TypeRepérage | addresses.gps_type : gps_type_enum | Address.gpsType : GpsType |
| Adresse.urlPhoto : Chaîne [0..1] | addresses.photo_url : text | Address.photoUrl : String? |
| Adresse.dateCréation : DateHeure | addresses.created_at : timestamptz | Address.createdAt : DateTime? |
| Repère.nom : Chaîne | landmarks.name : text | Landmark.name : String |
| Repère.description : Chaîne [0..1] | landmarks.description : text | Landmark.description : String? |
| Repère.urlPhoto : Chaîne [0..1] | landmarks.photo_url : text | Landmark.photoUrl : String? |
| Repère.latitude : Réel [0..1] | landmarks.latitude : double precision | Landmark.latitude : double? |
| Repère.longitude : Réel [0..1] | landmarks.longitude : double precision | Landmark.longitude : double? |
| Repère.rang : Entier | landmarks.position_order : integer | Landmark.positionOrder : int |
| Repère.dateCréation : DateHeure | landmarks.created_at : timestamptz | — (non lu par le modèle Dart) |
| Étape.numéroOrdre : Entier | route_steps.step_order : integer | models::RouteStep.stepOrder : int |
| Étape.consigne : Chaîne | route_steps.instruction : text | models::RouteStep.instruction : String |
| Étape.distance : Réel [0..1] | route_steps.distance : double precision | models::RouteStep.distance : double? |
| Étape.direction : Chaîne [0..1] | route_steps.direction : text | models::RouteStep.direction : String? |
| Étape.dateCréation : DateHeure | route_steps.created_at : timestamptz | — (non lu par le modèle Dart) |
| LienDePartage.jeton : Chaîne | share_links.token : text | ShareLink.token : String |
| LienDePartage.statut : StatutLien | share_links.status : link_status_enum | ShareLink.status : ShareLinkStatus |
| LienDePartage.dateExpiration : DateHeure [0..1] | share_links.expires_at : timestamptz | ShareLink.expiresAt : DateTime? |
| LienDePartage.nombreMaxPersonnes : Entier [0..1] | share_links.max_uses : integer | ShareLink.maxUses : int? |
| LienDePartage.dateCréation : DateHeure | share_links.created_at : timestamptz | ShareLink.createdAt : DateTime |
| LienDePartage.dateRévocation : DateHeure [0..1] | share_links.revoked_at : timestamptz | ShareLink.revokedAt : DateTime? |
| LienDePartage./expiré : Booléen | (calculé à partir de expires_at) | ShareLink.isExpired : bool (accesseur) |
| LienDePartage./nombreUtilisations : Entier | (comptage de share_link_redemptions) | ShareLink.usedCount : int |
| Favori.dateAjout : DateHeure | favorites.created_at : timestamptz | — (seul address_id est lu) |
| UtilisationDeLien.dateUtilisation : DateHeure | share_link_redemptions.redeemed_at et share_link_uses.used_at : timestamptz | — (lu sous forme de ligne : `used_at`) |
| Visibilité {PUBLIQUE, PRIVÉE} | visibility_enum {PUBLIC, PRIVATE} | AddressVisibility {public, private} |
| TypeRepérage {EXACT, POINT_D_ACCÈS} | gps_type_enum {EXACT, ACCESS_POINT} | GpsType {exact, accessPoint} |
| StatutLien {ACTIF, EXPIRÉ, RÉVOQUÉ} | link_status_enum {ACTIVE, EXPIRED, REVOKED} | ShareLinkStatus {active, expired, revoked} |

> Note de travail : sources du Tableau 30.
> - Colonnes : S:4-106 et D:828-845.
> - Champs Dart : `lib/models/address.dart:1-15,27-39`, `lib/models/landmark.dart:2-9`, `lib/models/route_step.dart:2-8`, `lib/models/share_link.dart:76,102-112,158-165`.
> - `models::RouteStep` désigne `lib/models/route_step.dart`, à distinguer de `route_service::RouteStep` (`lib/core/route_service.dart:6`), qui représente une manœuvre calculée par OSRM et n'a pas d'équivalent dans le domaine.

## (a) Éléments à placer dans Visual Paradigm

### Classes et attributs (aucune opération)

| Classe | Attributs (`nom : type [multiplicité] = défaut`) |
|---|---|
| Utilisateur | nom : Chaîne ; email : Chaîne ; dateCréation : DateHeure |
| Adresse | nom : Chaîne ; description : Chaîne [0..1] ; localité : Chaîne [0..1] ; visibilité : Visibilité = PRIVÉE ; latitude : Réel ; longitude : Réel ; typeRepérage : TypeRepérage = EXACT ; urlPhoto : Chaîne [0..1] ; dateCréation : DateHeure |
| Repère | nom : Chaîne ; description : Chaîne [0..1] ; urlPhoto : Chaîne [0..1] ; latitude : Réel [0..1] ; longitude : Réel [0..1] ; rang : Entier = 0 ; dateCréation : DateHeure |
| Étape | numéroOrdre : Entier ; consigne : Chaîne ; distance : Réel [0..1] ; direction : Chaîne [0..1] ; dateCréation : DateHeure |
| LienDePartage | jeton : Chaîne ; statut : StatutLien = ACTIF ; dateExpiration : DateHeure [0..1] ; nombreMaxPersonnes : Entier [0..1] ; dateCréation : DateHeure ; dateRévocation : DateHeure [0..1] ; /expiré : Booléen ; /nombreUtilisations : Entier |
| Favori (classe-association) | dateAjout : DateHeure |
| UtilisationDeLien (classe-association) | dateUtilisation : DateHeure |

### Énumérations (stéréotype « enumeration »)

| Énumération | Valeurs |
|---|---|
| Visibilité | PUBLIQUE, PRIVÉE |
| TypeRepérage | EXACT, POINT_D_ACCÈS |
| StatutLien | ACTIF, EXPIRÉ, RÉVOQUÉ |

### Associations, contraintes et notes

- Associations : voir le Tableau 29. Tracer un losange plein côté Adresse pour les trois compositions, et relier chaque classe-association à son association par un trait pointillé.
- Note sur LienDePartage : `/expiré = dateExpiration renseignée et dateExpiration <= date courante (RG37)` ; `/nombreUtilisations = nombre d'UtilisationDeLien du lien`.
- Contrainte sur « s'appuie sur » : `{le repère appartient à la même adresse}` (RG25).
- Dans Visual Paradigm, espacer les associations « crée » et « utilise », dont les multiplicités se touchent sur le rendu PlantUML.

## (b) PlantUML

`docs/uml/plantuml/06_modele_domaine.puml` ; rendu vérifié : `docs/uml/rendu/06_modele_domaine.png`.

## Vérification de cohérence

| Contrôle | Résultat |
|---|---|
| Chaque attribut du domaine a une colonne du dictionnaire | Oui (Tableau 30), sauf les attributs dérivés `/expiré` et `/nombreUtilisations` |
| Chaque table retenue a une classe | Oui ; `share_link_uses` est fusionnée dans UtilisationDeLien (Q3) |
| Aucune opération, aucun type technique | Oui (types neutres, énumérations métier) |
