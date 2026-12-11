# 5.2 Dictionnaire des données

> **Notes de travail (à ne pas copier dans le mémoire)**
> - **Sources** : `docs/references/schema.sql` (export du visualiseur Supabase : colonnes, types, NOT NULL, défauts, clés) et `docs/references/schema_details.md` (contraintes, enums, RLS, déclencheurs, fonctions, droits). Ces deux fichiers reflètent la base en ligne, qui fait foi face aux migrations du dépôt. Toutes les lignes du Tableau 1 sont donc **[OBSERVÉ]**, sauf les deux colonnes de `auth.users`, gérée par Supabase Auth et non exportée.
> - Dans la colonne « Source », `S:n` désigne la ligne n de `schema.sql` et `D:n` la ligne n de `schema_details.md`. Cette colonne est **à retirer** dans le mémoire.
> - **Unité de la colonne « Taille »** :
>   - `car.` : nombre de caractères. Il est utilisé pour les identifiants `uuid` (forme textuelle canonique de 36 caractères), le jeton (32 caractères hexadécimaux) et les types énumérés (longueur de la plus longue valeur).
>   - `oct.` : taille de stockage PostgreSQL en octets. Elle est utilisée pour les nombres et les dates.
>   - « Variable » : type `text` sans limite de longueur, ce que confirme le schéma réel (aucune colonne `varchar(n)`).
> - **Table d'utilisateurs** : le modèle s'appuie sur `profiles`, que référencent toutes les clés étrangères vers un utilisateur, sauf `share_link_redemptions.user_id`. De `auth.users`, seules l'adresse électronique de connexion et le mot de passe haché sont retenues. `auth.users.id` n'apparaît pas comme donnée distincte : c'est la même valeur que `profiles.id` (clé étrangère `profiles_id_fkey`, D:669).
> - **Écarts entre la base en ligne et les migrations du dépôt** :
>   1. `share_link_uses.used_by` référence `profiles(id)` avec `ON DELETE SET NULL` (S:97, D:804). La migration `20261021…sql:10` déclarait `auth.users(id) ON DELETE CASCADE`. La table existait déjà avant cette migration (`CREATE TABLE IF NOT EXISTS`), qui ne l'a donc pas recréée.
>   2. `share_link_uses.id` a pour défaut `uuid_generate_v4()` (S:91) et non `gen_random_uuid()` (migration `20261021…sql:8`), pour la même raison.
>   3. L'unicité (`share_link_id`, `used_by`) de `share_link_uses` n'apparaît pas dans `pg_constraint`, car la migration l'a créée comme **index** unique (`idx_share_link_uses_unique`, `20261021…sql:50-51`). Son existence est **[DÉDUIT]**, mais fortement : `redeem_share_link` utilise `ON CONFLICT (share_link_id, used_by)` (D:493), qui échouerait sans un tel index. À confirmer avec `pg_indexes`.
>   4. `share_link_redemptions.user_id` référence bien `auth.users(id)` (D:824), comme dans la migration. C'est la seule clé étrangère vers `auth.users` en dehors de `profiles.id`.
> - **Colonnes non exploitées** : `addresses.updated_at`, `profiles.avatar_url` et `profiles.updated_at` ne sont lues ni écrites nulle part dans `lib/` (recherche de `avatar_url`, `updated_at`, `avatarUrl` et `updatedAt` sans résultat). Aucun déclencheur ne met `updated_at` à jour : seul `on_auth_user_created` existe (D:1004-1006). Ces colonnes restent dans le dictionnaire, mais elles n'apparaîtront dans aucun diagramme de classes.
> - **Statut EXPIRED** : seule l'ancienne fonction `get_address_by_token` écrit `status = 'EXPIRED'` (D:96-101), et elle est supprimée par la migration `20261211_000001`. Les fonctions actuelles déduisent l'expiration de `expires_at`, comparée à l'heure courante (D:459, D:164).
> - **Exclusion** : la table `address_permissions` (S:65-75) est exclue (décision Q4). Elle existe pourtant en base, avec une colonne `permission` de type `permission_enum` (valeur unique : VIEW, D:838-839), une contrainte UNIQUE (`address_id`, `user_id`) et des suppressions en cascade. Elle n'est utilisée que par la RLS (voir la note de RG16 dans `03_regles_gestion.md`).

## Texte pour le mémoire

Le Tableau 1 recense l'ensemble des données élémentaires manipulées par l'application, classées par ordre alphabétique de leur code. La taille est exprimée en caractères (car.) pour les données alphanumériques et en octets (oct.) pour les nombres et les dates. La mention « Variable » désigne un texte sans longueur maximale.

Tableau 1 : Dictionnaire des données

| N° | Code | Désignation | Type | Taille | Observation | Source (à retirer) |
|---|---|---|---|---|---|---|
| 1 | addresses.created_at | Date et heure d'enregistrement de l'adresse | timestamptz | 8 oct. | Obligatoire ; défaut : date courante | S:24 |
| 2 | addresses.description | Description libre de l'adresse | text | Variable | Facultatif | S:18 |
| 3 | addresses.gps_type | Type de repérage de la position | gps_type_enum | 12 car. | Obligatoire ; valeurs : EXACT (lieu exact), ACCESS_POINT (point d'accès) ; défaut : EXACT | S:23 ; D:830-831 |
| 4 | addresses.id | Identifiant de l'adresse | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base | S:15,27 |
| 5 | addresses.latitude | Latitude de l'adresse | double precision | 8 oct. | Obligatoire ; comprise entre -90 et 90 (contrôle en base) | S:21 ; D:679 |
| 6 | addresses.locality | Localité (quartier, ville) de l'adresse | text | Variable | Facultatif | S:19 |
| 7 | addresses.longitude | Longitude de l'adresse | double precision | 8 oct. | Obligatoire ; comprise entre -180 et 180 (contrôle en base) | S:22 ; D:684 |
| 8 | addresses.name | Nom de l'adresse | text | Variable | Obligatoire | S:17 |
| 9 | addresses.owner_id | Identifiant du propriétaire de l'adresse | uuid | 36 car. | Obligatoire ; clé étrangère vers profiles.id (suppression en cascade) | S:16,28 ; D:689 |
| 10 | addresses.photo_url | Adresse web de la photo de l'adresse | text | Variable | Facultatif | S:26 |
| 11 | addresses.updated_at | Date et heure de dernière modification de l'adresse | timestamptz | 8 oct. | Obligatoire ; défaut : date courante ; non exploité par l'application | S:25 |
| 12 | addresses.visibility | Niveau de visibilité de l'adresse | visibility_enum | 7 car. | Obligatoire ; valeurs : PUBLIC, PRIVATE ; défaut : PRIVATE | S:20 ; D:842-843 |
| 13 | auth.users.email | Adresse électronique de connexion | text | Variable | Obligatoire ; unique ; gérée par Supabase Auth | `auth_screen.dart:41-43` (table non exportée) |
| 14 | auth.users.encrypted_password | Mot de passe haché | text | Variable | Gérée par Supabase Auth ; au moins 6 caractères saisis | `auth_screen.dart:263-268` (table non exportée) |
| 15 | favorites.address_id | Identifiant de l'adresse mise en favori | uuid | 36 car. | Obligatoire ; clé étrangère vers addresses.id (suppression en cascade) ; unique avec user_id | S:59,63 ; D:729,739 |
| 16 | favorites.created_at | Date et heure de mise en favori | timestamptz | 8 oct. | Obligatoire ; défaut : date courante | S:60 |
| 17 | favorites.id | Identifiant du favori | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base | S:57,61 |
| 18 | favorites.user_id | Identifiant de l'utilisateur qui a mis l'adresse en favori | uuid | 36 car. | Obligatoire ; clé étrangère vers profiles.id (suppression en cascade) ; unique avec address_id | S:58,62 ; D:739,744 |
| 19 | landmarks.address_id | Identifiant de l'adresse du repère | uuid | 36 car. | Obligatoire ; clé étrangère vers addresses.id (suppression en cascade) | S:32,41 ; D:699 |
| 20 | landmarks.created_at | Date et heure d'enregistrement du repère | timestamptz | 8 oct. | Obligatoire ; défaut : date courante | S:39 |
| 21 | landmarks.description | Description du repère | text | Variable | Facultatif | S:34 |
| 22 | landmarks.id | Identifiant du repère | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base | S:31,40 |
| 23 | landmarks.latitude | Latitude du repère | double precision | 8 oct. | Facultatif ; entre -90 et 90, contrôlé par l'application seulement | S:36 ; `landmark_form_sheet.dart:267-279` |
| 24 | landmarks.longitude | Longitude du repère | double precision | 8 oct. | Facultatif ; entre -180 et 180, contrôlé par l'application seulement | S:37 ; `landmark_form_sheet.dart:280-284` |
| 25 | landmarks.name | Nom du repère | text | Variable | Obligatoire | S:33 |
| 26 | landmarks.photo_url | Adresse web de la photo du repère | text | Variable | Facultatif | S:35 |
| 27 | landmarks.position_order | Rang du repère sur le chemin | integer | 4 oct. | Obligatoire ; défaut : 0 | S:38 |
| 28 | profiles.avatar_url | Adresse web de la photo de profil | text | Variable | Facultatif ; non exploité par l'application | S:8 |
| 29 | profiles.created_at | Date et heure de création du profil | timestamptz | 8 oct. | Obligatoire ; défaut : date courante | S:9 |
| 30 | profiles.email | Adresse électronique de l'utilisateur | text | Variable | Obligatoire ; copiée de l'adresse de connexion à la création du compte | S:7 ; D:303-304 |
| 31 | profiles.id | Identifiant de l'utilisateur | uuid | 36 car. | Identifiant (clé primaire) ; clé étrangère vers le compte de Supabase Auth (suppression en cascade) | S:5,11-12 ; D:669 |
| 32 | profiles.name | Nom de l'utilisateur | text | Variable | Obligatoire ; nom saisi à l'inscription ou, à défaut, partie de l'adresse électronique avant « @ » | S:6 ; D:303-304 |
| 33 | profiles.updated_at | Date et heure de dernière modification du profil | timestamptz | 8 oct. | Obligatoire ; défaut : date courante ; non exploité par l'application | S:10 |
| 34 | route_steps.address_id | Identifiant de l'adresse de l'étape | uuid | 36 car. | Obligatoire ; clé étrangère vers addresses.id (suppression en cascade) ; unique avec step_order | S:45,53 ; D:709,714 |
| 35 | route_steps.created_at | Date et heure d'enregistrement de l'étape | timestamptz | 8 oct. | Obligatoire ; défaut : date courante | S:51 |
| 36 | route_steps.direction | Direction à prendre (gauche, droite…) | text | Variable | Facultatif | S:49 |
| 37 | route_steps.distance | Distance à parcourir pour l'étape | double precision | 8 oct. | Facultatif ; en mètres | S:48 |
| 38 | route_steps.id | Identifiant de l'étape | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base | S:44,52 |
| 39 | route_steps.instruction | Consigne de l'étape | text | Variable | Obligatoire | S:47 |
| 40 | route_steps.landmark_id | Identifiant du repère associé à l'étape | uuid | 36 car. | Facultatif ; clé étrangère vers landmarks.id (mise à vide si le repère est supprimé) | S:50,54 ; D:719 |
| 41 | route_steps.step_order | Numéro d'ordre de l'étape | integer | 4 oct. | Obligatoire ; unique pour une même adresse | S:46 ; D:714 |
| 42 | share_link_redemptions.id | Identifiant de l'utilisation d'un lien | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base | S:100,104 |
| 43 | share_link_redemptions.redeemed_at | Date et heure de la première ouverture du lien par l'utilisateur | timestamptz | 8 oct. | Obligatoire ; défaut : date courante | S:103 |
| 44 | share_link_redemptions.share_link_id | Identifiant du lien utilisé | uuid | 36 car. | Obligatoire ; clé étrangère vers share_links.id (suppression en cascade) ; unique avec user_id | S:101,105 ; D:814,819 |
| 45 | share_link_redemptions.user_id | Identifiant de l'utilisateur qui a consommé une place | uuid | 36 car. | Obligatoire ; clé étrangère vers le compte de Supabase Auth (suppression en cascade) ; unique avec share_link_id | S:102,106 ; D:819,824 |
| 46 | share_link_uses.id | Identifiant de l'ouverture d'un lien | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base | S:91,95 |
| 47 | share_link_uses.share_link_id | Identifiant du lien ouvert | uuid | 36 car. | Obligatoire ; clé étrangère vers share_links.id (suppression en cascade) | S:92,96 ; D:799 |
| 48 | share_link_uses.used_at | Date et heure de l'ouverture | timestamptz | 8 oct. | Obligatoire ; défaut : date courante | S:94 |
| 49 | share_link_uses.used_by | Identifiant de l'utilisateur qui a ouvert le lien | uuid | 36 car. | Facultatif ; clé étrangère vers profiles.id (mise à vide si le profil est supprimé) | S:93,97 ; D:804 |
| 50 | share_links.address_id | Identifiant de l'adresse partagée | uuid | 36 car. | Obligatoire ; clé étrangère vers addresses.id (suppression en cascade) | S:78,88 ; D:769 |
| 51 | share_links.created_at | Date et heure de création du lien | timestamptz | 8 oct. | Obligatoire ; défaut : date courante | S:83 |
| 52 | share_links.created_by | Identifiant du créateur du lien | uuid | 36 car. | Obligatoire ; clé étrangère vers profiles.id (suppression en cascade) ; forcé à l'utilisateur connecté | S:79,87 ; D:774 |
| 53 | share_links.expires_at | Date et heure d'expiration du lien | timestamptz | 8 oct. | Facultatif : vide = jamais. Calculée par le serveur. Un lien est expiré dès que cette date est passée, quel que soit son statut | S:82 ; D:73, D:459 |
| 54 | share_links.id | Identifiant du lien de partage | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base | S:77,86 |
| 55 | share_links.max_uses | Nombre maximal de personnes autorisées | integer | 4 oct. | Facultatif : vide = illimité ; sinon strictement positif (contrôle en base) | S:85 ; D:779 |
| 56 | share_links.revoked_at | Date et heure de révocation du lien | timestamptz | 8 oct. | Facultatif | S:84 |
| 57 | share_links.status | État enregistré du lien | link_status_enum | 7 car. | Obligatoire ; valeurs : ACTIVE, EXPIRED, REVOKED ; défaut : ACTIVE. EXPIRED n'est plus écrit : l'expiration se déduit de expires_at | S:81 ; D:834-835 |
| 58 | share_links.token | Jeton public du lien | text | 32 car. | Obligatoire ; unique ; 16 octets aléatoires écrits en hexadécimal, générés par la base | S:80 ; D:789 |
