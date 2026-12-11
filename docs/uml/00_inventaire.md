# Phase 1 : inventaire du projet « Carnet d'adresses par repères »

> Document de travail pour l'étudiant, pas un texte à copier tel quel dans le mémoire.
> Légende : **[OBSERVÉ]** = lu directement dans le code ou dans une migration ; **[DÉDUIT]** = conclu à partir de l'usage dans le code, sans définition explicite dans le dépôt.
> Les sources sont données sous la forme `chemin/fichier:ligne`, relatives à la racine du dépôt.
> Le fichier `FONCTIONNALITES.md` (audit du 2026-12-08) a été lu, mais n'a pas servi de source : certains de ses numéros de ligne et de ses valeurs sont dépassés (par exemple, il donne `applicationId = com.pokanel.carnet`, alors que `android/app/build.gradle.kts:19` contient `com.example.carnet_adresses_repere`). Toutes les références de ce document ont été vérifiées dans le code actuel.

---

## 1. Stack technique

| Élément | Valeur | Source | Statut |
|---|---|---|---|
| Langage client | Dart, SDK `>=3.3.0 <4.0.0` (le lock exige `>=3.12.0`) | `pubspec.yaml:6-7`, `pubspec.lock` (section `sdks`) | [OBSERVÉ] |
| Framework client | Flutter 3.47.2, canal stable (le lock exige `>=3.44.0`) | `.metadata:7-8`, `flutter --version` | [OBSERVÉ] |
| Plateformes générées | Android (cible principale), iOS, Web, Linux, macOS, Windows | dossiers `android/`, `ios/`, `web/`, `linux/`, `macos/`, `windows/` | [OBSERVÉ] |
| Backend | **Supabase** (Backend-as-a-Service) : PostgreSQL, PostgREST, Auth (GoTrue), Storage, Realtime | `lib/core/supabase_client.dart:36-49`, `pubspec.yaml:14` | [OBSERVÉ] |
| SDK Supabase | `supabase_flutter` 2.17.2 (postgrest 2.9.1, gotrue 2.27.2, storage_client 2.8.0, realtime_client 2.13.0) | `pubspec.lock` | [OBSERVÉ] |
| SGBD | PostgreSQL (hébergé par Supabase), logique serveur en **PL/pgSQL** (fonctions `SECURITY DEFINER`) et sécurité par **RLS** | `supabase/migrations/*.sql` | [OBSERVÉ] |
| Navigation | `go_router` 14.8.1 | `lib/core/router.dart` | [OBSERVÉ] |
| Carte | `flutter_map` 8.3.2 + `latlong2` 0.10.1, tuiles **MapTiler** | `lib/widgets/carte_widget.dart:10,96` | [OBSERVÉ] |
| Géolocalisation | `geolocator` 14.0.2, `permission_handler` 11.4.0 | `lib/features/address_create/address_form_screen.dart:134-180` | [OBSERVÉ] |
| Photos | `image_picker` 1.2.3 | `lib/core/photo_picker_service.dart` | [OBSERVÉ] |
| Connexion Google | `google_sign_in` 7.2.0 | `lib/services/google_auth_service.dart:9-29` | [OBSERVÉ] |
| Partage système | `share_plus` 10.1.4 | `lib/features/address_detail/widgets/share_link_sheet.dart:145-149` | [OBSERVÉ] |
| Appels HTTP (itinéraire) | `http` 1.6.0 vers OSRM | `lib/core/route_service.dart:377,403` | [OBSERVÉ] |
| Liens entrants | `app_links` 7.2.1 | `lib/main.dart:129-149` | [OBSERVÉ] |
| Préférences locales | `shared_preferences` 2.5.5 (thème, dernière notification, visite guidée) | `lib/core/theme/theme_mode_controller.dart:15,29`, `lib/core/share_notifications.dart:59` | [OBSERVÉ] |
| Ouverture d'URL externes | `url_launcher` 6.3.3 (Google Maps, mailto) | `lib/core/navigation_launcher.dart:31`, `lib/features/help/support.dart:44` | [OBSERVÉ] |
| Gestion d'état | `setState` dans des `StatefulWidget` ; **`flutter_riverpod` est déclaré mais jamais utilisé** (aucun import dans `lib/`) | `pubspec.yaml:32` | [OBSERVÉ] |
| Tests | `flutter_test`, 14 fichiers dans `test/` | `test/` | [OBSERVÉ] |
| Outils | VS Code / Android Studio (`.idea/`), Git, Gradle Kotlin DSL | `android/*.gradle.kts` | [OBSERVÉ] |

## 2. Architecture réelle

### 2.1 Style d'architecture

L'application suit une architecture **client–serveur à deux niveaux de type « client riche + BaaS »** :

- **Client** [OBSERVÉ] : application Flutter qui regroupe la présentation (écrans et feuilles modales) et la logique applicative. Les classes `State` des écrans appellent **directement** Supabase (`supabase.from('…')`, `supabase.rpc('…')`). Seul un petit nombre d'accès est factorisé dans `lib/core/` (favoris, liens, suppression d'adresse, stockage des photos).
- **Serveur** [OBSERVÉ] : Supabase, qui expose PostgreSQL via une API REST générée (PostgREST), l'authentification, le stockage de fichiers et le temps réel. Les règles métier critiques du partage sont **côté base**, dans des fonctions PL/pgSQL (`create_share_link`, `redeem_share_link`, `revoke_share_link`, `get_my_shared_addresses`).
- **Il n'existe pas de couche « contrôleur » ni « service » séparée** [OBSERVÉ]. Pour les sections 6.2 et 6.3, le rôle de « contrôle » sera tenu par les classes `_XxxScreenState` (méthodes `_save`, `_loadAll`…) et par les fonctions de `lib/core/`. Ce point est à valider (voir la question Q9).
- Correspondance avec le patron BCE (Boundary-Control-Entity) [DÉDUIT] :
  - dialogue = widgets `*Screen` / `*Sheet` ;
  - contrôle = `State` + `lib/core/*` + fonctions RPC ;
  - entité = `lib/models/*` + tables PostgreSQL.

### 2.2 Arborescence commentée

```text
carnet_adresses_repere/
├── lib/
│   ├── main.dart                 Point d'entrée : init Supabase, liens entrants, thème
│   ├── core/                     « Noyau » : routeur, accès Supabase factorisés, services
│   │   ├── router.dart           Routes go_router + garde d'authentification (computeRedirect)
│   │   ├── supabase_client.dart  Initialisation Supabase + ensureProfile()
│   │   ├── favorites.dart        Accès table favorites
│   │   ├── share_links.dart      Lecture share_links + compteur share_link_redemptions
│   │   ├── shared_with_me.dart   RPC get_my_shared_addresses / redeem_share_link
│   │   ├── share_notifications.dart  Notification au propriétaire (ouvertures de ses liens)
│   │   ├── address_actions.dart  Suppression d'adresse (+ photos)
│   │   ├── photo_storage.dart    Suppression de fichiers du bucket « photos »
│   │   ├── photo_picker_service.dart  Appareil photo / galerie + permission caméra
│   │   ├── route_service.dart    Calcul d'itinéraire (API OSRM)
│   │   ├── navigation_launcher.dart  Ouverture de Google Maps
│   │   ├── screen_security.dart  Blocage des captures (Android FLAG_SECURE)
│   │   └── theme/                Thème clair/sombre persistant
│   ├── features/                 Un dossier par famille fonctionnelle (écrans = dialogues)
│   │   ├── auth/                 Connexion, inscription, code e-mail, mot de passe
│   │   ├── welcome/              Accueil (tableau de bord)
│   │   ├── home/                 Liste « Mes adresses » (temps réel)
│   │   ├── address_create/       Formulaire d'adresse + assistant repères/étapes
│   │   ├── address_detail/       Fiche d'adresse, feuilles repère/étape/partage, trajet
│   │   ├── navigation/           Guidage GPS intégré
│   │   ├── search/               Recherche
│   │   ├── favorites/            Favoris
│   │   ├── share/                Ouverture de lien, « Partagées avec moi »
│   │   └── help/                 Centre d'aide (contenu statique local) et support
│   ├── models/                   Classes d'entités (Address, Landmark, RouteStep, ShareLink, SharedAddressEntry)
│   ├── services/                 google_auth_service.dart
│   ├── ui/                       Composants d'interface communs
│   └── widgets/                  Carte, marqueurs, sélecteur de position
├── supabase/migrations/          5 migrations SQL (partage uniquement)
├── android/ ios/ web/ …          Projets natifs
├── test/                         Tests unitaires et de widgets
└── assets/sounds/                Son de notification
```

## 3. Modèle de données

> **Mise à jour après réception du schéma réel** : `docs/references/schema.sql` (S:n) et `docs/references/schema_details.md` (D:n). La base en ligne fait foi. Le détail colonne par colonne (types, tailles, contraintes, sources) est dans `02_dictionnaire_donnees.md` ; cette section résume la structure et liste les écarts avec la reconstitution de la phase 1.

### 3.1 Tables

Toutes les informations de ce tableau sont [OBSERVÉ].

| Table | Rôle | Clé primaire | Clés étrangères (ON DELETE) | Autres contraintes |
|---|---|---|---|---|
| `profiles` | Utilisateur de l'application | `id` | `id` → `auth.users` (CASCADE) | `name`, `email` NOT NULL |
| `addresses` | Adresse | `id` (`uuid_generate_v4()`) | `owner_id` → `profiles` (CASCADE) | CHECK latitude [-90, 90] et longitude [-180, 180] ; enums `visibility_enum` et `gps_type_enum` |
| `landmarks` | Repère | `id` | `address_id` → `addresses` (CASCADE) | `position_order` NOT NULL, défaut 0 ; **aucun** CHECK sur les coordonnées |
| `route_steps` | Étape | `id` | `address_id` → `addresses` (CASCADE) ; `landmark_id` → `landmarks` (SET NULL) | **UNIQUE (`address_id`, `step_order`)** |
| `favorites` | Favori (pivot) | `id` | `user_id` → `profiles` (CASCADE) ; `address_id` → `addresses` (CASCADE) | **UNIQUE (`user_id`, `address_id`)** |
| `share_links` | Lien de partage | `id` | `address_id` → `addresses` (CASCADE) ; `created_by` → `profiles` (CASCADE) | `token` UNIQUE, défaut `encode(gen_random_bytes(16), 'hex')` ; CHECK `max_uses` ; enum `link_status_enum` |
| `share_link_redemptions` | Utilisation (places consommées) | `id` | `share_link_id` → `share_links` (CASCADE) ; `user_id` → **`auth.users`** (CASCADE) | UNIQUE (`share_link_id`, `user_id`) |
| `share_link_uses` | Ouverture (historique, notifications) | `id` | `share_link_id` → `share_links` (CASCADE) ; `used_by` → **`profiles`** (SET NULL) | Unicité (`share_link_id`, `used_by`) par index (voir l'écart n° 3) |
| `address_permissions` | Droit de consultation (exclu des diagrammes, Q4) | `id` | `address_id` → `addresses` (CASCADE) ; `user_id` → `profiles` (CASCADE) | UNIQUE (`address_id`, `user_id`) ; colonne `permission` de type `permission_enum` (VIEW) |

**Enums** (D:828-845) : `visibility_enum` (PUBLIC, PRIVATE), `gps_type_enum` (EXACT, ACCESS_POINT), `link_status_enum` (ACTIVE, EXPIRED, REVOKED), `permission_enum` (VIEW).

**Bucket Storage `photos`** : `photos/<addressId>/cover_<horodatage>.<ext>` pour une adresse (`address_form_screen.dart:188-190`), `photos/<addressId>/<horodatage>.<ext>` pour un repère (`landmark_form_sheet.dart:164-169`). Ses politiques ne figurent pas dans les fichiers fournis.

**Données locales** (SharedPreferences, sans valeur métier) : `theme_mode`, `share_open_last_seen_<userId>`, drapeau de visite guidée, avis sur les articles d'aide.

### 3.2 Écarts avec la reconstitution de la phase 1 et avec les migrations du dépôt

| N° | Constat dans la base en ligne | Ce que disaient la phase 1 ou les migrations | Source |
|---|---|---|---|
| 1 | `addresses.owner_id`, `favorites.user_id` et `share_links.created_by` référencent **`profiles`** | La phase 1 supposait `auth.users` | S:28,62,87 |
| 2 | `share_link_uses.used_by` → `profiles`, **ON DELETE SET NULL** | Migration `20261021…sql:10` : `auth.users`, ON DELETE CASCADE (table déjà existante, donc non recréée) | S:97 ; D:804 |
| 3 | L'unicité (`share_link_id`, `used_by`) de `share_link_uses` n'est pas une contrainte de `pg_constraint` | La migration crée un **index** unique `idx_share_link_uses_unique` ; son existence est [DÉDUIT] à partir de l'`ON CONFLICT` de `redeem_share_link` | `20261021…sql:50-51` ; D:493 |
| 4 | `share_link_uses.id` : défaut `uuid_generate_v4()` | Migration : `gen_random_uuid()` | S:91 |
| 5 | `route_steps` a une contrainte **UNIQUE (`address_id`, `step_order`)** | Inconnue en phase 1 | D:714 |
| 6 | `route_steps.landmark_id` → **ON DELETE SET NULL** | Inconnu | D:719 |
| 7 | `favorites` possède un `id` et une contrainte UNIQUE (`user_id`, `address_id`) | PK supposée composite | S:57-64 ; D:739 |
| 8 | Colonnes non exploitées par l'application : `addresses.updated_at`, `profiles.avatar_url`, `profiles.updated_at` ; aucun déclencheur ne met `updated_at` à jour | Inconnues | S:8,10,25 ; D:1002-1008 |
| 9 | `profiles.name` et `profiles.email` sont NOT NULL ; le profil est créé par le déclencheur `on_auth_user_created` → `handle_new_user` | La phase 1 supposait des colonnes facultatives et une création par `ensureProfile()` | S:6-7 ; D:297-307, D:1004-1006 |
| 10 | `address_permissions` a une colonne `permission` (`permission_enum`), une contrainte UNIQUE et des politiques RLS | Phase 1 : seulement `address_id`, `user_id`, `revoked_at` | S:65-75 ; D:747-764, D:849-863 |
| 11 | Le statut `EXPIRED` n'est écrit que par `get_address_by_token` (fonction ancienne, supprimée par la migration `20261211_000001`) | — | D:96-101 |

### 3.3 Relations (multiplicités [OBSERVÉ] par les clés étrangères et les UNIQUE)

| Relation | Multiplicité | Source |
|---|---|---|
| Utilisateur (`profiles`) **possède** Adresse | 1 — 0..* | `addresses.owner_id` NOT NULL |
| Adresse **comporte** Repère (composition) | 1 — 0..* | `landmarks.address_id` NOT NULL, CASCADE |
| Adresse **comporte** Étape (composition) | 1 — 0..* | `route_steps.address_id` NOT NULL, CASCADE |
| Étape **s'appuie sur** Repère | 0..* — 0..1 | `route_steps.landmark_id` nullable, SET NULL |
| Utilisateur **met en favori** Adresse (classe-association Favori) | 0..* — 0..* | `favorites` + UNIQUE |
| Utilisateur **crée** Lien de partage | 1 — 0..* | `share_links.created_by` |
| Adresse **est partagée par** Lien de partage | 1 — 0..* | `share_links.address_id` |
| Utilisateur **utilise** Lien de partage (classe-association Utilisation de lien, Q3) | 0..* — 0..* | `share_link_redemptions` (+ `share_link_uses`) |

### 3.4 Sécurité de la base : RLS, déclencheurs, fonctions et droits

**RLS** (D:847-1000) [OBSERVÉ] :

| Table | Lecture | Écriture |
|---|---|---|
| `addresses` | propriétaire, ou `has_address_access` (PUBLIC, propriétaire, ou permission non révoquée) | insertion, modification et suppression par le seul propriétaire (`owner_id = auth.uid()`) |
| `landmarks`, `route_steps` | `has_address_access(address_id)` | `is_owner(address_id)` |
| `favorites` | `user_id = auth.uid()` | insertion si `user_id = auth.uid()` **et** `has_address_access` ; suppression de ses propres favoris |
| `profiles` | tout utilisateur connecté | modification de son propre profil ; **aucune politique d'insertion** |
| `share_links` | créateur | créateur, s'il est propriétaire de l'adresse (l'insertion directe est en outre révoquée par la migration `20261104_000002`) |
| `share_link_redemptions`, `share_link_uses` | l'utilisateur concerné, ou le créateur du lien | aucune politique d'écriture : seules les fonctions `SECURITY DEFINER` écrivent |
| `address_permissions` | l'utilisateur concerné ou le propriétaire de l'adresse | propriétaire |

Observations (état du 11/12/2026, avant la migration `20261211_000002`) :

- La plupart des politiques visent le rôle `{public}`, qui inclut `anon`. Une adresse PUBLIC, avec ses repères et ses étapes, est donc lisible par l'API REST **sans connexion**, avec la clé `anon` présente dans l'application.
- `profiles_select_authenticated` permet à tout utilisateur connecté de lire le nom **et l'adresse électronique** de tous les autres utilisateurs.
- Ces deux points sont corrigés par la migration `20261211_000002_durcissement_rls.sql` (voir « Droits »).

**Déclencheurs** (D:1002-1008) [OBSERVÉ] : un seul, `on_auth_user_created` (`AFTER INSERT ON auth.users`), qui exécute `handle_new_user` : création du profil avec `name` = métadonnée `name` ou, à défaut, la partie de l'e-mail avant « @ ».

**Fonctions** (13 dans `public`, D:21-643) [OBSERVÉ] :

| Fonction | Rôle | Appelée par l'application |
|---|---|---|
| `create_share_link`, `redeem_share_link`, `revoke_share_link`, `get_my_shared_addresses` | Fonctions actuelles du partage | Oui |
| `is_owner`, `has_address_access`, `has_permission` | Fonctions utilisées par la RLS | Indirectement |
| `handle_new_user` | Fonction du déclencheur de création du profil | Non (déclencheur) |
| `rls_auto_enable` | Déclencheur d'événement qui active la RLS sur toute nouvelle table de `public` | Non |
| `get_address_by_token`, `get_shared_address_by_link`, `get_shared_address_full`, `record_share_open` | **Anciennes fonctions du partage** | **Non** : vérifié dans tout le dépôt, où elles n'apparaissent que dans les migrations qui les définissent ou les révoquent |

**Droits** (D:645-663) : problème constaté et durcissement réalisé pendant la vérification.

- **Problème** : `get_address_by_token(p_token text)` est `SECURITY DEFINER` et exécutable par `anon` et `authenticated` (D:652). Toute personne qui possède un jeton, même sans compte, obtient le nom, la description, les coordonnées et le type de repérage de l'adresse (D:103-109). La fonction ne contrôle ni la connexion, ni le nombre de personnes autorisées (`max_uses`), ni l'historique d'utilisation : elle **contourne les règles RG38 et RG39**, que `redeem_share_link` applique sous verrou. Elle **modifie** en outre la table (`status = 'EXPIRED'`, D:96-101), et elle est la seule à écrire ce statut.
- **Autres fonctions anciennes** : `get_shared_address_by_link` reste exécutable par `authenticated` (D:654). `get_shared_address_full` et `record_share_open` ne sont plus exécutables (D:655, D:660), mais elles restent dans la base.
- **Correction** : la migration `supabase/migrations/20261211_000001_drop_legacy_share_functions.sql` supprime ces quatre fonctions (`DROP FUNCTION IF EXISTS` avec leurs signatures exactes : `(text)`, `(uuid)`, `(text)`, `(text)`). Aucune politique RLS ni aucune autre fonction ne dépend d'elles. **Exécutée par l'étudiant le 11/12/2026.** Depuis, plus aucune fonction n'écrit `EXPIRED` : l'expiration se déduit uniquement de `expires_at` (RG37).
- **Second durcissement (RLS)** : la migration `supabase/migrations/20261211_000002_durcissement_rls.sql` (**à exécuter par l'étudiant**) apporte deux changements.
  - Elle réserve les politiques `addresses_select`, `landmarks_select` et `steps_select` au rôle `authenticated`.
  - Elle remplace `profiles_select_authenticated` par `profiles_select_own_or_link_openers` : lecture de son propre profil, et du profil des personnes qui ont ouvert ses liens.
  - Seules deux lectures de `profiles` existent dans l'application, et toutes deux restent autorisées. L'historique d'un lien (`share_link_sheet.dart:295`, intégration `profiles(name, email)` depuis `share_link_uses`) et la notification (`share_notifications.dart:212`) lisent tous deux le profil d'une personne ayant ouvert un lien de l'utilisateur. `get_my_shared_addresses` et `redeem_share_link` sont `SECURITY DEFINER` et ne sont pas concernées.
- **Remarque** : les autres fonctions restent exécutables par `anon` alors que les migrations faisaient `REVOKE … FROM public`. Supabase accorde en effet `EXECUTE` explicitement aux rôles `anon` et `authenticated`, et un `REVOKE FROM public` ne retire pas ces droits explicites. C'est sans risque pour `create_share_link`, `redeem_share_link`, `revoke_share_link` et `get_my_shared_addresses`, qui vérifient `auth.uid()`. Les fonctions `has_address_access`, `has_permission` et `is_owner` ne renvoient qu'un booléen.

## 4. Rôles et authentification

- **Aucune table de rôles, aucun rôle « administrateur »** [OBSERVÉ] : aucune occurrence de rôle applicatif dans `lib/` ni dans les migrations. Les seuls rôles sont ceux de PostgreSQL / Supabase : `anon` (non connecté) et `authenticated` (connecté), utilisés dans les `GRANT` des migrations, par exemple `20261104_000001…sql:345`.
- **Garde d'authentification (équivalent d'un middleware)** [OBSERVÉ] : `computeRedirect` (`lib/core/router.dart:160-213`).
  - Non connecté : seules `/login`, `/confirm-email` et `/reset-code` sont accessibles. Toute autre route redirige vers `/login` (`router.dart:186-188`).
  - Un lien `/a/:token` ouvert sans session est mémorisé, puis rouvert après connexion (`router.dart:181-184,190-195`).
  - Un utilisateur connecté qui arrive sur `/login` est redirigé vers `/bienvenue` (`router.dart:207-210`). **Un utilisateur connecté ne peut donc plus s'inscrire ni se connecter** : cela justifie de séparer les acteurs « Visiteur » et « Utilisateur », sans généralisation entre eux.
  - La réinitialisation du mot de passe force `/reset-password` (`router.dart:175-177`).
- **Rôle « propriétaire »** (contrôle par enregistrement, pas un rôle de compte) [OBSERVÉ] :
  - côté interface : `_isOwner` (`address_detail_screen.dart:60-61`) affiche Partager, Modifier et Supprimer (`:448-480`) ainsi qu'« Ajouter un repère » (`:584`) ;
  - côté base : `create_share_link` vérifie `owner_id = auth.uid()` (`20261104_000002…sql:40-47`) et `revoke_share_link` vérifie `created_by = auth.uid()` (`20261104_000001…sql:274-279`) ;
  - pour les tables de base, la RLS de la base en ligne impose le même contrôle [OBSERVÉ] : écriture réservée au propriétaire sur `addresses`, `landmarks`, `route_steps` et `share_links` (voir la section 3.4 et D:865-999).
- **Rôle « destinataire »** [OBSERVÉ] : compte connecté qui ouvre un lien d'un autre utilisateur (`redeem_share_link`, `is_owner = false`, `20261104_000001…sql:145-178`).
- **Méthodes d'authentification** [OBSERVÉ] :
  - e-mail + mot de passe (`auth_screen.dart:41-63`) ;
  - confirmation de l'inscription par code OTP (`confirm_email_screen.dart:33-34,49`) ;
  - Google, natif sur mobile (`google_auth_service.dart:9-29`) et OAuth sur le web (`google_sign_in_button.dart:28-36`) ;
  - réinitialisation du mot de passe par code OTP (`reset_code_screen.dart:52-58`) ou par lien profond (`main.dart:129-133`), puis `updateUser` (`reset_password_screen.dart:39-47`) ;
  - déconnexion (`ui/app_menu_button.dart:109`) ;
  - session JWT gérée par Supabase avec rafraîchissement (`main.dart:116-124`).

## 5. Fonctionnalités : routes et écrans

| Route / point d'entrée | Écran (dialogue) | Méthode(s) principale(s) | Accès Supabase | Autorisé à | Source |
|---|---|---|---|---|---|
| `/login` | `AuthScreen` | `_submit`, `_forgotPassword` | `auth.signUp`, `auth.signInWithPassword`, `auth.resetPasswordForEmail` | Visiteur | `router.dart:257-263` ; `auth_screen.dart:34-132` |
| `/login` (bouton Google) | `GoogleSignInButton` | `signInWithGoogle` | `auth.signInWithIdToken` / `signInWithOAuth` | Visiteur | `google_sign_in_button.dart:28-39` |
| `/confirm-email` | `ConfirmEmailScreen` | vérification, renvoi | `auth.verifyOTP(signup)`, `auth.resend` | Visiteur | `router.dart:280-288` ; `confirm_email_screen.dart:33,49` |
| `/reset-code` | `ResetCodeScreen` | vérification, renvoi | `auth.verifyOTP(recovery)`, `auth.resetPasswordForEmail` | Visiteur | `router.dart:264-272` ; `reset_code_screen.dart:52,78` |
| `/reset-password` | `ResetPasswordScreen` | enregistrement | `auth.updateUser` | Visiteur en récupération | `router.dart:273-279` ; `reset_password_screen.dart:39` |
| `/bienvenue` (onglet) | `WelcomeScreen` | `_loadAddresses`, `_loadFavorites`, `_loadShareLinks` | `addresses` select, `share_links` + `share_link_redemptions` | Utilisateur | `router.dart:294-300` ; `welcome_screen.dart:162-258` |
| `/` (onglet) | `HomeScreen` | flux temps réel | `addresses` `.stream()` filtré par `owner_id` | Utilisateur | `router.dart:301-307` ; `home_screen.dart:36-39` |
| `/address/create` | `AddressFormScreen` | `_save`, `_captureGps`, `_uploadPhotoIfNeeded` | `addresses` insert + update `photo_url`, Storage `photos` upload | Utilisateur | `router.dart:374-380` ; `address_form_screen.dart:197-274` |
| `/address/:id/steps` | `StepWizardScreen` | `_loadLandmarks`, `_addLandmark`, `_addStep`, `_finish` | `landmarks` select, `route_steps` insert | Propriétaire | `router.dart:390-399` ; `step_wizard_screen.dart:53-157` |
| `/address/:id` | `AddressDetailScreen` | `_loadAll`, `_toggleFavorite`, `_deleteAddress`, `_deleteLandmark`, `_deleteStep` | `addresses`, `landmarks`, `route_steps` select/delete ; `favorites` | Utilisateur (lecture) / Propriétaire (actions) | `router.dart:400-408` ; `address_detail_screen.dart:75-323,383-480` |
| `/address/:id/edit` | `AddressFormScreen(existingAddress)` | `_save` (mode édition) | `addresses` update, Storage upload/remove | Propriétaire | `router.dart:381-389` ; `address_form_screen.dart:208-234` |
| feuille modale (fiche) | `LandmarkFormSheet` | `_save`, `_confirmerEloignement`, `_positionEstValide` | `landmarks` insert/update, Storage | Propriétaire | `landmark_form_sheet.dart:26,267-390` |
| feuille modale (fiche) | `RouteStepFormSheet` | `_save` | `route_steps` insert/update | Propriétaire | `route_step_form_sheet.dart:8,66-93` |
| feuille modale (fiche) | `ShareLinkSheet` | `_loadLinks`, `_createLink`, `_shareToken`, `_revoke`, `_showAccessLog` | RPC `create_share_link`, `revoke_share_link` ; `share_links`, `share_link_redemptions`, `share_link_uses` | Propriétaire | `share_link_sheet.dart:65-298` |
| section de la fiche | `TrajetSection` / `TrajetBoutons` | `_calculerItineraire`, `_ouvrirGuidage`, `_naviguerExterne` | OSRM (HTTP), Google Maps (URL) | Utilisateur | `trajet_widgets.dart:119-275` |
| écran poussé (sans route) | `NavigationScreen` | suivi GPS (`getPositionStream`) | OSRM | Utilisateur | `navigation_screen.dart:120-150` |
| `/search` (onglet) | `SearchScreen` | `_runQuery` | `addresses` (filtres nom/localité, périmètre), `landmarks` (nom/description) | Utilisateur | `router.dart:308-314` ; `search_screen.dart:91-157` |
| `/favorites` (onglet) | `FavoritesScreen` | `_fetchFavorites`, `_remove` | `favorites`, `addresses` | Utilisateur | `router.dart:315-321` ; `favorites_screen.dart:41-80` |
| `/share/open` (onglet) | `RedeemShareScreen` | `_extractToken`, `_open` | RPC `redeem_share_link` | Utilisateur (destinataire) | `router.dart:322-328` ; `redeem_share_screen.dart:37-60` |
| `/a/:token` (lien entrant) | `SharedLinkScreen` | `_redeem` | RPC `redeem_share_link` | Utilisateur (destinataire) | `router.dart:332-340` ; `shared_link_screen.dart:87-128` |
| `/shared` | `SharedWithMeScreen` | `_load`, `_toggleExpand` | RPC `get_my_shared_addresses`, `redeem_share_link` | Utilisateur (destinataire) | `router.dart:342-348` ; `shared_with_me_screen.dart:50-96` |
| `/aide`, `/aide/categorie/:categorie`, `/aide/:id` | `HelpCenterScreen`, `HelpCategoryScreen`, `HelpArticleScreen` | recherche locale | aucun (contenu statique) | Utilisateur | `router.dart:349-373` |
| bouton « Contacter le support » | `contactSupport` | e-mail pré-rempli | `mailto:` | Utilisateur | `lib/features/help/support.dart:9,38-60` |
| menu ⋮ | `AppMenuButton` | `_confirmLogout` | `auth.signOut` | Utilisateur | `ui/app_menu_button.dart:61-109` |
| événement de connexion | `initShareOpenNotifications` | `_notifyPendingShareOpens` | `share_link_uses`, `share_links`, `addresses`, `profiles` | Système (déclenché automatiquement) | `core/share_notifications.dart:20-124` |

**Fonctions SQL (RPC) du dépôt** [OBSERVÉ] :

| Fonction | Rôle | Statut |
|---|---|---|
| `create_share_link(p_address_id, p_max_uses = 1, p_duration_minutes = 1440)` | Crée un lien de partage | Seule voie de création : `INSERT` direct révoqué (`20261104_000002…sql:13-82`) |
| `redeem_share_link(p_token)` | Contrôle l'existence, la révocation, l'expiration et la limite du lien, puis consomme une place sous verrou | `20261104_000001…sql:92-257` |
| `revoke_share_link(p_link_id)` | Révoque un lien | `:260-287` |
| `get_my_shared_addresses()` | Liste les adresses partagées avec l'utilisateur | `:290-341` |
| `get_shared_address_full`, `record_share_open` | Anciennes fonctions | Révoquées, plus appelées par l'application (`:354-357`) |

## 6. Systèmes externes (candidats acteurs secondaires « système »)

| Système | Usage | Source | Proposition |
|---|---|---|---|
| **Google (service d'identité)** | Connexion avec un compte Google | `services/google_auth_service.dart:4-28` | Acteur secondaire « système » de « S'authentifier » |
| **Service de messagerie e-mail** (envoi par Supabase Auth) | Envoi du code de confirmation et du code de réinitialisation | `auth_screen.dart:41,118` ; `confirm_email_screen.dart:49` | Acteur secondaire « système » de « Créer un compte » et « Réinitialiser son mot de passe » |
| **OSRM** (`router.project-osrm.org`) | Calcul d'itinéraire en voiture, délai d'attente de 15 s | `core/route_service.dart:160,377,403` | Acteur secondaire « système » de « Calculer un itinéraire » et « Suivre le guidage » |
| **Google Maps** (application externe) | Navigation externe, 9 points de passage au maximum | `core/navigation_launcher.dart:15-34` | Acteur secondaire « système » de « Ouvrir la navigation dans Google Maps » |
| **GPS de l'appareil** | Capture de position, guidage | `address_form_screen.dart:168` ; `navigation_screen.dart:130-150` | À décider (Q6) : acteur secondaire « système » ou simple composant du poste client |
| **MapTiler** | Tuiles de carte (plan et satellite) | `widgets/carte_widget.dart:10,96` | Proposé **uniquement dans le diagramme de déploiement** (service d'affichage, pas d'interaction métier) |
| **Messagerie de l'appareil (mailto) / feuille de partage Android** | Support, envoi du lien | `support.dart:44` ; `share_link_sheet.dart:147` | À décider (Q6) ; proposé comme acteur secondaire seulement pour « Contacter le support » |
| **GitHub Pages** (`mampionona-rakotovao.github.io`) | Domaine des liens de partage (App Link Android) | `share_link_sheet.dart:39` ; `AndroidManifest.xml:56-64` | Déploiement uniquement ; les fichiers du site ne sont pas dans le dépôt (Q7) |

**Supabase n'est pas proposé comme acteur** : c'est le serveur du système lui-même (base de données, authentification, stockage). Il fait donc partie du périmètre et apparaîtra comme nœud du diagramme de déploiement.

## 7. Déploiement

| Élément | Valeur | Source | Statut |
|---|---|---|---|
| Poste client | Smartphone Android ; **APK distribué directement** aux utilisateurs (réponse Q11). La version web est possible techniquement (`flutter build web`) mais **non déployée** (Q11). Signature de diffusion préparée (`android/app/build.gradle.kts`, `android/key.properties`, branche `corrections-memoire`). | `README.md:134-140` ; réponse de l'étudiant | [OBSERVÉ] |
| Identifiant Android | `com.example.carnet_adresses_repere` ; **la version release est signée avec la clé de debug** | `android/app/build.gradle.kts:8,19,36` | [OBSERVÉ] |
| Serveur applicatif + BD | Supabase Cloud `https://fruewgugbnugatjaxvyb.supabase.co` (PostgreSQL + PostgREST + Auth + Storage + Realtime) | `lib/core/supabase_client.dart:38` | [OBSERVÉ] |
| Protocoles | HTTPS (REST PostgREST, Auth, Storage) ; WebSocket sécurisé (WSS) pour Realtime (`.stream()`) ; PostgreSQL 5432 interne à Supabase | `home_screen.dart:37` | [DÉDUIT] |
| Secrets | URL et clé `anon` Supabase **en dur** dans le code ; clé MapTiler passée par `--dart-define-from-file=dart_defines.json` (ignoré par Git) | `supabase_client.dart:38-39` ; `.gitignore` ; `README.md:96-122` | [OBSERVÉ] |
| Liens profonds | `carnetadresses://reset-password`, `https://mampionona-rakotovao.github.io/a/<token>` (`autoVerify`), `carnetadresses://a/<token>` | `AndroidManifest.xml:44-73` | [OBSERVÉ] |
| Permissions Android | INTERNET, ACCESS_FINE/COARSE_LOCATION, CAMERA, READ_MEDIA_IMAGES, READ_EXTERNAL_STORAGE (≤ SDK 32) | `AndroidManifest.xml:3-14` | [OBSERVÉ] |
| Protection des captures | Canal natif → `FLAG_SECURE` | `MainActivity.kt:15-37` ; `core/screen_security.dart:93` | [OBSERVÉ] |
| Docker / .env | **Aucun** (pas de `docker-compose`, pas de `.env` versionné) | — | [OBSERVÉ] |
| Environnement de développement | Pas d'instance locale ni de `supabase/config.toml`. L'identité ou non des projets Supabase de développement et de production reste à préciser (Q11 : « [identique / différent] »). | — | [DÉDUIT] |

---

## 8. Proposition à valider

### 8.1 Méthode (section 5.1)

**Décision de l'étudiant (alignement sur le mémoire, point 1.1) : le Processus Unifié (UP)**, avec ses quatre phases (Initialisation, Élaboration, Construction, Transition). La proposition initiale, la « méthode simple et générique » du cours (diapositive 95), est abandonnée au profit du choix déjà rédigé en 5.1 du brouillon. UP est itératif, centré sur l'architecture, piloté par les risques et guidé par les cas d'utilisation. Le développement l'a été aussi : l'historique Git montre des livraisons fonctionnelles successives (`git log`). La correspondance entre les phases d'UP et les itérations figure dans `04_3_priorisation.md`.

### 8.2 Acteurs

| Acteur | Type | Côté du DCU | Justification (source) |
|---|---|---|---|
| **Visiteur** | Principal, humain | gauche | Personne non connectée, limitée à `/login`, `/confirm-email` et `/reset-code` (`router.dart:186-188`) |
| **Utilisateur** | Principal, humain | gauche | Titulaire d'un compte connecté ; accès à toutes les autres routes (`router.dart:190-211`) |
| **Propriétaire** | Principal, humain, **spécialisation d'Utilisateur** | gauche | Utilisateur qui agit sur **ses** adresses : `_isOwner` (`address_detail_screen.dart:60-61,448,584`), `owner_id = auth.uid()` (`20261104_000002…sql:44`) |
| **Destinataire** | Principal, humain, **spécialisation d'Utilisateur** | gauche | Utilisateur qui ouvre le lien d'un autre compte : `is_owner = false` (`20261104_000001…sql:145-178`) |
| **Google** | Secondaire « système » | droite | Fournisseur d'identité (`google_auth_service.dart`) |
| **Service de messagerie e-mail** | Secondaire « système » | droite | Envoi des codes OTP (Supabase Auth) |
| **OSRM** | Secondaire « système » | droite | Calcul d'itinéraire (`route_service.dart:160`) |
| **Google Maps** | Secondaire « système » | droite | Navigation externe (`navigation_launcher.dart:19`) |

Généralisations : `Propriétaire → Utilisateur` et `Destinataire → Utilisateur` (trait plein, triangle fermé vers Utilisateur). **Pas de généralisation entre Visiteur et Utilisateur**, car un utilisateur connecté est redirigé hors de `/login` (`router.dart:207-210`). Aucun administrateur n'existe dans le code.

### 8.3 Packages fonctionnels et cas d'utilisation

Les packages sont découpés par famille de fonctionnalités et suivent les dossiers `lib/features/`.

| Package | N° | Cas d'utilisation | Acteur principal | Acteur(s) secondaire(s) | Source principale |
|---|---|---|---|---|---|
| **Gestion du compte** | CU01 | Créer un compte | Visiteur | Service de messagerie e-mail | `auth_screen.dart:39-58` ; `confirm_email_screen.dart:33-49` |
| | CU02 | S'authentifier | Visiteur | Google | `auth_screen.dart:59-63` ; `google_sign_in_button.dart:28-39` |
| | CU03 | Réinitialiser son mot de passe | Visiteur | Service de messagerie e-mail | `auth_screen.dart:74-131` ; `reset_code_screen.dart:52-58` ; `reset_password_screen.dart:39-47` |
| **Gestion des adresses** | CU04 | Créer une adresse | Utilisateur | — | `address_form_screen.dart:235-268` |
| | CU05 | Modifier une adresse | Propriétaire | — | `address_form_screen.dart:208-234` |
| | CU06 | Supprimer une adresse | Propriétaire | — | `core/address_actions.dart:68-86` |
| | CU07 | Consulter une adresse | Utilisateur | — | `home_screen.dart:36-39` ; `address_detail_screen.dart:75-127` |
| **Description du chemin** | CU08 | Gérer les repères (ajouter, modifier, supprimer) | Propriétaire | — | `landmark_form_sheet.dart:320-390` ; `address_detail_screen.dart:229-272` |
| | CU09 | Gérer les étapes du trajet (ajouter, modifier, supprimer) | Propriétaire | — | `route_step_form_sheet.dart:66-93` ; `step_wizard_screen.dart:111-152` ; `address_detail_screen.dart:285-323` |
| **Recherche et favoris** | CU10 | Rechercher une adresse | Utilisateur | — | `search_screen.dart:91-157` |
| | CU11 | Gérer ses favoris | Utilisateur | — | `core/favorites.dart:19-67` ; `favorites_screen.dart:41-80` |
| **Itinéraire et guidage** | CU12 | Calculer un itinéraire | Utilisateur | OSRM | `trajet_widgets.dart:119-200` ; `route_service.dart:366-410` |
| | CU13 | Suivre le guidage | Utilisateur | OSRM | `trajet_widgets.dart:244-258` ; `navigation_screen.dart:120-150` |
| | CU14 | Ouvrir la navigation dans Google Maps | Utilisateur | Google Maps | `trajet_widgets.dart:261-275` ; `navigation_launcher.dart:10-34` |
| **Partage** | CU15 | Créer un lien de partage | Propriétaire | — | `share_link_sheet.dart:87-124` ; RPC `create_share_link` |
| | CU16 | Gérer ses liens de partage (historique, renvoi, révocation) | Propriétaire | — | `share_link_sheet.dart:65,145-298` ; RPC `revoke_share_link` |
| | CU17 | Ouvrir un lien partagé | Destinataire | — | `shared_link_screen.dart:87-128` ; `redeem_share_screen.dart:43-60` ; RPC `redeem_share_link` |
| | CU18 | Consulter les adresses partagées avec soi | Destinataire | — | `shared_with_me_screen.dart:50-96` ; RPC `get_my_shared_addresses` |
| **Aide et support** | CU19 | Consulter l'aide | Utilisateur | — | `router.dart:349-373` ; `help/screens/*` |
| | CU20 | Contacter le support | Utilisateur | — | `help/support.dart:38-60` |

**Pistes de relations, à justifier en phase 2** [DÉDUIT] :

- « S'authentifier » sera une **précondition** des CU04 à CU20, et non une inclusion répétée.
- CU04 « Créer une adresse » : enchaîne sur l'assistant repères/étapes (`address_form_screen.dart:263-266`). Piste : CU08 et CU09 « étendent » CU04, car l'assistant peut être terminé sans rien ajouter (`step_wizard_screen.dart:154-157`).
- CU02 : la connexion déclenche la notification des ouvertures de liens (`share_notifications.dart:24-31`). Il s'agit d'un traitement interne du système et non d'un CU (Q8).

**Fonctionnalités observées mais non retenues comme CU** (justification entre parenthèses) :

- Se déconnecter (sans valeur métier ; mentionnée dans les fiches) ;
- Changer le thème clair/sombre (préférence d'interface ; besoin d'ergonomie en 5.5) ;
- Visite guidée (relève de l'aide) ;
- Protection des captures d'écran (besoin non fonctionnel de sécurité en 5.5) ;
- Tableau de bord d'accueil `/bienvenue` (vue agrégée de CU07, CU11 et CU16) ;
- Recherche « Partagées avec moi » (code mort, Q4).

---

## 9. Questions pour l'étudiant

1. **Schéma de la base (bloquant pour 5.2 et 8.1).** Les tables `addresses`, `landmarks`, `route_steps`, `favorites`, `profiles` et `share_links` ne sont créées par aucun fichier du dépôt. Pouvez-vous exporter le schéma réel depuis Supabase (*Database → Schema* ou `supabase db dump --schema public`) et le placer dans `docs/references/schema.sql` ? Sans ce fichier, les tailles du dictionnaire des données resteront vides et les types, contraintes et règles RLS seront marqués [DÉDUIT].
2. **Nom officiel du projet, parcours et nom de l'auteur.** Les champs `[NOM DU PROJET]`, `[Licence]`, `[IG]` et `[MON NOM]` du prompt n'ont pas été remplis. Faut-il retenir « Carnet d'adresses par repères » (`README.md:1`) ou « Carnet d'adresses » (`main.dart:199`) ?
3. **`share_link_uses` et `share_link_redemptions`.** Elles sont alimentées ensemble. Faut-il les modéliser comme deux classes (« Ouverture » pour l'historique et les notifications, « Utilisation » pour le décompte des places) ou en une seule ? Recommandation : une seule classe-association « Utilisation de lien » dans le modèle du domaine, et les deux tables dans le dictionnaire.
4. **Table `address_permissions`.** Elle n'est jamais écrite et seul un filtre caché la lit. Faut-il l'exclure des diagrammes ? Recommandation : oui.
5. **Acteurs Propriétaire / Destinataire.** Faut-il les garder comme spécialisations d'Utilisateur (proposition de la section 8.2) ou n'utiliser qu'un seul acteur « Utilisateur » ? Dans ce second cas, la propriété serait exprimée par des préconditions : le DCU est plus simple, mais la généralisation demandée par le cours disparaît.
6. **GPS de l'appareil et messagerie.** Faut-il faire apparaître le GPS et le client de messagerie comme acteurs secondaires « système » ? Recommandation : non pour le GPS (composant du poste client) ; oui pour la messagerie dans CU20 uniquement.
7. **Site GitHub Pages.** Le domaine `mampionona-rakotovao.github.io` héberge-t-il bien `/.well-known/assetlinks.json` et une page `/a/<token>` ? Ces fichiers ne sont pas dans le dépôt. La réponse détermine s'il devient un nœud du diagramme de déploiement.
8. **Notification au propriétaire.** Confirmez-vous qu'elle reste un traitement interne, sans cas d'utilisation, décrit dans les post-conditions de CU02 et les règles de gestion ?
9. **Couche « contrôle » pour les sections 6.2 et 6.3.** Le code n'a pas de classes contrôleur : les écrans appellent Supabase directement. Deux options :
   - (a) modéliser fidèlement : `XxxScreen` (dialogue) → `_XxxScreenState` (contrôle) → `Address`/`supabase` (entité) ;
   - (b) présenter un contrôleur logique par CU (`AdresseControleur`…) qui regroupe ces méthodes, en signalant qu'il s'agit d'un regroupement logique et non d'une classe réelle.
   
   Recommandation : (a), plus honnête pour la soutenance.
10. **Granularité des CU de gestion.** CU08, CU09, CU11 et CU16 regroupent ajouter, modifier et supprimer. Faut-il les éclater (par exemple CU08 en « Ajouter un repère », « Modifier un repère », « Supprimer un repère ») ? Les 20 CU actuels donnent déjà environ 100 diagrammes : fiche, DSS, classes participantes, DSC et DCC par CU. Faut-il au contraire réduire le périmètre détaillé aux CU de haute priorité, comme le permet la priorisation de la section 5.4.3 ?
11. **Déploiement réel.** L'APK est-il distribué directement aux utilisateurs d'Orion Sarl, ou publié sur le Play Store ? La version web est-elle déployée ? Le projet Supabase de développement est-il le même que celui de production ?
12. **Lien avec Orion Sarl.** Qui sont les utilisateurs visés : clients, livreurs ou techniciens de l'entreprise, ou grand public ? Le code ne permet pas de le savoir, mais l'information est utile pour les descriptions des acteurs et les chapitres 3 et 4.

---

## 10. Décisions validées (retour de l'étudiant)

| Question | Décision | Effet sur la suite |
|---|---|---|
| Q1 | Schéma réel fourni : `docs/references/schema.sql` et `docs/references/schema_details.md`. | 5.2, 5.3 et les fiches sont mis à jour ; les écarts sont listés en section 3.2. |
| Q2 | Projet « Carnet d'adresses par repères ». Auteur : RAZAFINDRAIMINDRA Mampionona Rakotovao. Licence professionnelle, parcours IG. Date des fiches : non encore fixée. | Les fiches portent l'auteur ; le champ `[JJ/MM/2026]` reste à remplacer. |
| Q3 | Une seule classe-association « Utilisation de lien » dans le modèle du domaine ; `share_link_uses` et `share_link_redemptions` toutes deux dans le dictionnaire. | 5.2, 5.6 |
| Q4 | `address_permissions` et le filtre « Partagées avec moi » de la recherche sont exclus de tous les diagrammes. | 5.2, 5.4, 6.x |
| Q5 | Propriétaire et Destinataire sont des spécialisations d'Utilisateur. | 5.4.1 |
| Q6 | Pas d'acteur GPS. « Client de messagerie » est acteur secondaire « système » de CU20 uniquement. | 5.4.1 |
| Q7 | Réponse encore non remplie (`[oui/non + précision]`). | À trancher avant 6.6 : GitHub Pages ne deviendra un nœud du déploiement que si la réponse est « oui ». |
| Q8 | La notification au propriétaire est un traitement interne : décrite dans les post-conditions de CU02 et dans une règle de gestion. | 5.3, 5.4.2 |
| Q9 | Option (a), fidèle au code, avec les stéréotypes « dialogue », « contrôle » et « entité ». | Classes participantes, 6.2, 6.3 |
| Q10 | Les 20 CU sont conservés. Chaîne complète (DSS, classes participantes, DSC, DCC) pour 6 à 8 CU de haute priorité ; DSS seul pour les autres (annexe). | 5.4.3, 5.4.4, 6.x |
| Q11 | APK distribué directement ; version web non déployée ; projets Supabase de développement et de production : réponse encore non remplie. | 6.6 : un seul nœud client Android ; le dernier point reste à préciser. |
| Q12 | Livreurs, techniciens et clients d'Orion Sarl qui doivent retrouver un lieu (livraison, visite chez un client, accès à un chantier) dans des zones de Toliara sans adressage normalisé. | Intégré au Tableau 3 (description de l'acteur Utilisateur). |
| C8 | Durcissement de sécurité autorisé : suppression des quatre fonctions anciennes du partage. | Migration `20261211_000001_drop_legacy_share_functions.sql` créée (section 3.4), à exécuter par l'étudiant. |
| D9 | Suppression de « CU17 extend CU18 » ; « Voir » devient un scénario alternatif de CU18. | 5.4.1, 5.4.2 |
| D10 | CU13 remplace CU09 dans les 8 cas à chaîne complète. | 5.4.3 |
| D11 | Commentaires du code alignés sur la nouvelle numérotation des règles (RG25, RG26, RG37 à RG39, RG41). | 4 lignes de commentaires modifiées, aucune ligne exécutable. |
| 0 | Auteur : RAZAFINDRAIMINDRA Mampionona Rakotovao, Licence professionnelle, mention Informatique, parcours IG, 2025-2026. Q7 et l'identité des projets Supabase (Q11) restent à préciser ; la date des fiches aussi. | Report dans les fiches ; 6.6 attend Q7. |
| 1.1 | Alignement sur le brouillon : méthode UP, barème de priorisation (valeur, risque, dépendance), chapitres 1 à 4 conservés. | Section 8.1 ; `04_3_priorisation.md` |
| 2.x | Corrections de l'application sur la branche `corrections-memoire` (non committées) : numéro d'ordre des étapes, suppression d'`ensureProfile()`, signature de diffusion préparée ; migration `20261211_000002` créée. | 5.5 (Tableau 31), fiches CU09 et CU01 |
| 3.x | Modèle du domaine en vocabulaire métier (types neutres, énumérations en français) ; Tableau 30 de correspondance ; modules de fonctions renommés par rôle ; fonctions SQL regroupées dans ServeurPartage. | 5.6, classes participantes |
