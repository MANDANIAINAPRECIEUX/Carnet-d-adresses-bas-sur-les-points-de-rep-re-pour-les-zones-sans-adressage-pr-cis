# 5.5 Spécification des besoins techniques

> **Notes de travail (à ne pas copier dans le mémoire)**
> - Seuls figurent ici des besoins **constatés** dans le code, le schéma réel (`schema.sql` = S, `schema_details.md` = D) ou la configuration. Chaque ligne donne sa source, dans une colonne à retirer pour le mémoire.
> - Le hachage des mots de passe est assuré par Supabase Auth, qui utilise bcrypt d'après sa documentation publique. Le schéma `auth` n'ayant pas été exporté, ce point est **[DÉDUIT]**.
> - La section « Durcissement réalisé pendant la vérification » reprend la section 3.4 de `00_inventaire.md`.

## Texte pour le mémoire

Au-delà des fonctionnalités, l'application doit satisfaire des exigences de sécurité, de performance, d'ergonomie, de compatibilité et de disponibilité. Le Tableau 27 les présente.

Tableau 27 : Besoins non fonctionnels

| Domaine | Besoin | Réalisation dans l'application | Source (à retirer) |
|---|---|---|---|
| **Sécurité** | Authentifier chaque utilisateur | Comptes gérés par Supabase Auth : e-mail et mot de passe confirmés par code, ou compte Google. Mots de passe stockés hachés, jamais par l'application. | `auth_screen.dart:41-63` ; `google_auth_service.dart` |
| | Gérer des sessions sûres | Jeton d'accès JWT, renouvelé automatiquement ; une session expirée et non renouvelable est fermée. Les échanges ne reposent pas sur des cookies, ce qui écarte le risque CSRF. | `main.dart:116-124` |
| | Protéger les échanges | Toutes les communications passent en HTTPS (API, authentification, stockage) ou en WSS (temps réel). | `supabase_client.dart:38` ; `route_service.dart:160` |
| | Contrôler les droits au niveau des données | Sécurité par ligne (RLS) sur toutes les tables : lecture limitée aux adresses propres ou publiques, écriture réservée au propriétaire. Toute nouvelle table reçoit automatiquement la RLS. | D:847-1000 ; D:614-642 |
| | Centraliser les règles sensibles du partage | Création, ouverture et révocation des liens faites uniquement par des fonctions serveur sécurisées, sous verrou pour l'ouverture ; insertion directe dans les tables de liens interdite au client. | D:28-84, D:410-608 ; `20261104_000002…sql:82` |
| | Protéger les adresses privées | Sur Android, capture d'écran et aperçu des applications récentes bloqués quand une adresse privée est consultée par une autre personne que son propriétaire. | `core/screen_security.dart:93` ; `MainActivity.kt:35-37` |
| | Protéger les secrets | La clé MapTiler est fournie à la compilation et exclue du dépôt Git ; les clés de signature de l'application sont lues dans un fichier local exclu du dépôt. | `.gitignore` ; `android/.gitignore` ; `README.md:96-122` |
| **Performance** | Réponse rapide des listes | Liste des adresses synchronisée en temps réel ; utilisation des liens comptée par lots de 100 identifiants. | `home_screen.dart:36-39` ; `core/share_links.dart:5,32-44` |
| | Délais bornés pour les services externes | 15 s au plus pour un calcul d'itinéraire, 20 s pour obtenir la position GPS. | `route_service.dart:377,403` ; `navigation_screen.dart:133` |
| | Guidage fluide et économe | Position mise à jour tous les 5 m ; recalcul de l'itinéraire au plus une fois toutes les 15 s ; les deux itinéraires (direct et par les repères) sont calculés en parallèle. | `navigation_screen.dart:153,260-261` ; `trajet_widgets.dart:163-169` |
| **Ergonomie** | Interface claire, en français | Thème clair, sombre ou automatique, mémorisé ; barre d'onglets ; écrans d'état (chargement, vide, erreur avec « Réessayer »). | `theme_mode_controller.dart` ; `app_scaffold.dart` ; `ui/app_states.dart` |
| | Accompagnement de l'utilisateur | Centre d'aide hors ligne (62 articles), aide contextuelle sur les écrans, visite guidée au premier lancement, contact du support pré-rempli. | `help_content.dart` ; `home_screen.dart:90-94` ; `support.dart` |
| | Prévention des erreurs | Confirmation avant chaque suppression, révocation ou sortie de l'application ; annulation possible du retrait d'un favori ; explication avant la demande d'autorisation de l'appareil photo. | `address_actions.dart:10-62` ; `ui/confirmation_sortie.dart` ; `favorites_screen.dart:70-80` |
| | Accessibilité | Descriptions pour les lecteurs d'écran sur les images et les commandes principales (21 zones sémantiques). | `grep Semantics( lib` |
| **Compatibilité** | Plateforme cible | Smartphone Android (APK distribué directement), avec la version minimale d'Android fixée par Flutter. Le code est compatible iOS et web, mais ces versions ne sont pas déployées. | `android/app/build.gradle.kts:22-23` ; réponse Q11 |
| | Matériel | Connexion Internet obligatoire ; GPS et appareil photo utilisés s'ils sont présents (non obligatoires). | `AndroidManifest.xml:3-18` |
| **Disponibilité et sauvegarde** | Données hébergées et sauvegardées | Base de données et photos hébergées sur Supabase Cloud ; aucune donnée métier n'est conservée sur le téléphone. | `supabase_client.dart:38` |
| | Fonctionnement dégradé | Sans itinéraire calculé, la navigation peut être confiée à Google Maps ; sans clé de carte, l'application reste utilisable avec un message. | `trajet_widgets.dart:261-275` ; `carte_widget.dart:60-75` |

Le Tableau 28 recense les contraintes techniques imposées par les choix de réalisation.

Tableau 28 : Contraintes techniques

| Contrainte | Conséquence | Source (à retirer) |
|---|---|---|
| Application mobile développée avec Flutter 3.47 (langage Dart 3) | Un seul code source pour Android, iOS et le web ; dépendance à l'écosystème de paquets Flutter. | `pubspec.yaml` ; `.metadata` |
| Serveur Supabase (PostgreSQL, API REST, authentification, stockage, temps réel) | Pas de serveur applicatif propre : la logique serveur est écrite en SQL (fonctions PL/pgSQL, RLS). | `supabase_client.dart` ; `supabase/migrations/` |
| Service OSRM public pour les itinéraires | Calcul limité à la voiture et à 10 points par requête (8 repères au plus), sans garantie de disponibilité. | `route_service.dart:160,369` |
| Tuiles MapTiler | Clé d'accès obligatoire et quota d'utilisation. | `carte_widget.dart:10,96` |
| Google Maps pour la navigation externe | 9 points de passage au plus. | `navigation_launcher.dart:15` |
| Connexion Google | Identifiant client et empreinte de l'application à déclarer dans la console Google. | `google_auth_service.dart:4` |
| Liens de partage sur le domaine `mampionona-rakotovao.github.io` | L'ouverture directe de l'application suppose que ce domaine publie le fichier de vérification Android. | `AndroidManifest.xml:56-64` |

### Durcissement réalisé pendant la vérification

La vérification croisée du code et de la base de données a conduit à plusieurs corrections de sécurité et de fiabilité, décrites dans le Tableau 31.

Tableau 31 : Corrections apportées pendant la vérification

| N° | Problème constaté | Correction | Support de la correction |
|---|---|---|---|
| 1 | Une ancienne fonction de la base, `get_address_by_token`, restait exécutable sans connexion. À partir d'un simple jeton, elle renvoyait une adresse partagée sans contrôler ni la connexion, ni le nombre de personnes autorisées, ni l'historique d'utilisation. Trois autres fonctions anciennes du partage restaient également présentes. | Suppression des quatre fonctions anciennes. L'accès à une adresse partagée passe uniquement par `redeem_share_link`, qui applique toutes les règles du partage. | Migration `20261211_000001_drop_legacy_share_functions.sql` |
| 2 | Les politiques de lecture des adresses, des repères et des étapes s'appliquaient aussi aux visiteurs non connectés : une adresse publique était lisible par l'API sans compte. | Lecture réservée aux utilisateurs connectés. | Migration `20261211_000002_durcissement_rls.sql` |
| 3 | Tout utilisateur connecté pouvait lire le nom et l'adresse électronique de tous les profils. | Lecture limitée à son propre profil et au profil des personnes qui ont ouvert ses liens. | Migration `20261211_000002_durcissement_rls.sql` |
| 4 | Après la suppression d'une étape intermédiaire, l'ajout d'une nouvelle étape était refusé par la contrainte d'unicité du numéro d'ordre. | Numéro calculé à partir du plus grand numéro existant ; test unitaire ajouté. | `lib/models/route_step.dart` ; `test/route_step_order_test.dart` |
| 5 | L'application tentait de créer le profil alors que la base le crée déjà, et que l'insertion lui est interdite. | Appel supprimé ; la création du profil relève du seul déclencheur de la base. | `lib/core/supabase_client.dart` |
| 6 | La version de diffusion de l'application était signée avec la clé de débogage. | Signature de diffusion préparée, avec un fichier de clés local exclu du dépôt. | `android/app/build.gradle.kts` ; `android/key.properties.example` |

> Note de travail :
> - état d'application : migration 000001 **exécutée** (réponse de l'étudiant) ; migration 000002 **à exécuter** par l'étudiant ;
> - corrections 4 à 6 : présentes sur la branche `corrections-memoire`, en attente de commit ;
> - correction 6 : effective seulement après la création de la clé de signature (procédure dans le compte rendu du point d'arrêt 1).
>
> Sources : D:87-111, D:652, D:880-943 ; `git diff` de la branche.

### Risques résiduels (perspectives)

> Note de travail : ces points sont constatés mais **non corrigés**. Ils peuvent alimenter la conclusion (perspectives).

| N° | Constat | Source | Piste de correction |
|---|---|---|---|
| 1 | Les photos sont servies par URL publique (`getPublicUrl`), y compris celles des adresses privées : quiconque connaît l'URL peut afficher la photo. | `address_form_screen.dart:194` ; `landmark_form_sheet.dart:172` | Bucket privé et URL signées à durée limitée. |
| 2 | La sauvegarde de la base dépend de l'offre Supabase souscrite (non précisée). | — | Vérifier l'offre et, au besoin, programmer un export régulier (`supabase db dump`). |
| 3 | La clé publique Supabase (`anon`) est écrite dans le code. C'est normal pour Supabase, car la sécurité repose sur la RLS, mais cela impose de maintenir les politiques à jour. | `supabase_client.dart` | Garder la RLS comme seule barrière et la revoir à chaque nouvelle table. |
