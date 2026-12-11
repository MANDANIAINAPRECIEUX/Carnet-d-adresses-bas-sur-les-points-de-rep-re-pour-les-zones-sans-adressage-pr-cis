# Description complète du projet « Carnet d'adresses par repères »

> **Document de référence** pour la rédaction du mémoire (canevas UML de l'ENI, `CANEVAS-L3-M2-ENI-2025-2026.pdf`) et pour le tracé des diagrammes dans Visual Paradigm.
>
> **Conventions**
> - Sources : `chemin/fichier:ligne` (relatif à la racine du dépôt) ; `S:n` = ligne n de `docs/references/schema.sql` ; `D:n` = ligne n de `docs/references/schema_details.md`.
> - Statut : **[OBSERVÉ]** = lu dans le code, la configuration ou la base ; **[DÉDUIT]** = conclu à partir de ces sources, sans écriture explicite.
> - Les blocs **TEXTE MÉMOIRE** sont rédigés au style impersonnel du canevas et peuvent être recopiés. Le reste est un document de travail.
> - **État du code décrit** : la branche `corrections-memoire` (non committée au 11/12/2026), qui ajoute au dernier commit de `main` (`50ffd58`, 09/12/2026) quatre corrections : numéro d'ordre des étapes, suppression d'`ensureProfile()`, signature de l'APK, commentaires RG. Toute différence avec `main` est signalée.
> - Cohérence : acteurs, CU01 à CU20 et RG1 à RG43 identiques à `docs/uml/`. Les écarts sont listés à la fin (section 14).

---

## 1. Le projet en bref

Le projet est une application mobile qui permet de décrire un lieu comme on l'expliquerait de vive voix : « après la boutique bleue, tourner au grand manguier, c'est le portail vert ». L'application enregistre ce lieu avec sa position GPS, des photos et des points de repère visibles, puis permet de le retrouver, de s'y faire guider et de le partager par un lien.

| Élément | Valeur | Source | Statut |
|---|---|---|---|
| Nom | Carnet d'adresses par repères (nom affiché dans l'application : « Carnet d'adresses ») | `README.md:1` ; `lib/main.dart:199` | [OBSERVÉ] |
| Identifiant technique | `carnet_adresses_repere`, version 0.1.0 | `pubspec.yaml:1,4` | [OBSERVÉ] |
| Présentation en une phrase | Application Flutter qui permet d'enregistrer un lieu à partir de repères visibles (portail, boutique, arbre…), puis de le retrouver, de le partager et d'expliquer comment y aller. | `README.md:3-5` | [OBSERVÉ] |
| Problème résolu | Retrouver un lieu dans une zone sans adressage normalisé (pas de nom de rue ni de numéro). | `README.md:3-5` ; brouillon § 236 | [OBSERVÉ] (README) / réponse de l'étudiant (Toliara) |
| Pour qui | Livreurs, techniciens et clients d'Orion Sarl qui doivent retrouver un lieu (livraison, visite chez un client, accès à un chantier) à Toliara. | Réponse de l'étudiant (Q12) | — |
| Plateforme | Android (APK distribué directement) ; le code est compatible iOS et web, mais ces versions ne sont pas déployées. | réponse Q11 ; dossiers `android/`, `ios/`, `web/` | [OBSERVÉ] |
| Serveur | Supabase (PostgreSQL, authentification, stockage de fichiers, temps réel) | `lib/core/supabase_client.dart:36-49` | [OBSERVÉ] |

**Pitch pour la soutenance (5 lignes)**

> À Toliara, beaucoup de lieux n'ont ni nom de rue ni numéro : on les décrit par des repères. Carnet d'adresses par repères transforme ces indications orales en une fiche numérique : position GPS, photos, repères visibles et étapes du chemin. L'application calcule l'itinéraire en passant par ces repères, guide l'utilisateur jusqu'à destination et signale chaque repère atteint. Une adresse se partage par un lien temporaire, dont le propriétaire fixe la durée et le nombre de personnes autorisées. Les livreurs, techniciens et clients d'Orion Sarl retrouvent ainsi un lieu du premier coup, même sans le connaître.

### TEXTE MÉMOIRE : introduction générale

Les applications mobiles de géolocalisation ont profondément modifié la manière de rechercher et de partager un lieu. Leur efficacité repose toutefois sur l'existence d'un système d'adressage : un nom de rue et un numéro suffisent alors à désigner une destination. Dans de nombreux quartiers de Toliara, cet adressage normalisé fait défaut. Un lieu y est décrit par des repères visibles, comme une boutique, un arbre ou la couleur d'un portail, et ces indications orales restent difficiles à transmettre à une personne qui ne connaît pas la zone.

Pour la société Orion Sarl, dont les activités de BTP, de services numériques et de commerce exigent de se rendre chez des clients ou sur des chantiers, cette situation entraîne des pertes de temps et des erreurs de livraison. La problématique est donc la suivante : comment enregistrer, retrouver et partager de manière fiable un lieu qui ne possède pas d'adresse normalisée ?

L'objectif du projet est de concevoir et de réaliser une application mobile qui décrit un lieu par sa position GPS, ses photos, ses points de repère et les étapes de son chemin d'accès. Cette application calcule un itinéraire qui passe par ces repères, guide l'utilisateur jusqu'à la destination et permet de partager l'adresse au moyen d'un lien sécurisé et temporaire.

Ce mémoire est organisé en trois parties. La première présente l'École Nationale d'Informatique, la société d'accueil et le projet. La deuxième expose l'analyse préalable, l'analyse conceptuelle et la conception détaillée de l'application, menées avec le langage UML et le Processus Unifié. La troisième décrit la réalisation : la mise en place de l'environnement de développement, la création de la base de données, le codage et la présentation de l'application.

---

## 2. Description du projet (chapitre 3 du canevas)

Cette section décrit le besoin, les objectifs, les moyens mis en œuvre et les résultats du projet. Elle sépare ce que le code permet d'établir de ce que seul l'étudiant peut préciser : l'organisation réelle d'Orion Sarl, l'encadrement et les dates du stage.

### 2.1 Formulation (3.1)

| Élément | Contenu | Source | Statut |
|---|---|---|---|
| Problème technique | Décrire précisément un lieu à partir de repères visibles, retrouver le chemin et le partager. | `README.md:3-5` | [OBSERVÉ] |
| Zone | Toliara, zones sans adressage normalisé | brouillon § 236 ; réponse Q12 | à confirmer par l'étudiant (le code ne mentionne pas Toliara) |
| Besoin d'Orion Sarl | Livraisons, visites chez les clients, accès aux chantiers | brouillon § 236 ; réponse Q12 | à confirmer par l'étudiant |
| Commanditaire | Orion Sarl, TPE fondée en 2020 à Toliara (BTP, services numériques, achat-vente) | brouillon chapitre 2 | à confirmer par l'étudiant |
| Solution retenue | Application mobile dédiée (solution 3 du brouillon) | brouillon § 351-352 | — |

**TEXTE MÉMOIRE (3.1)**

Dans de nombreuses zones de Toliara, les lieux ne disposent pas d'une adresse normalisée : ils sont identifiés à partir de repères locaux plutôt que par un nom de rue et un numéro. Leur localisation précise demeure difficile, ce qui complique les livraisons, les visites chez les clients et l'accès aux chantiers. Pour répondre à cette difficulté, la société Orion Sarl a confié la conception et la réalisation d'une application mobile de gestion d'adresses fondée sur les points de repère. Cette application associe à chaque lieu ses coordonnées GPS, des photographies, des repères visibles et les étapes du chemin d'accès. Elle permet également de rechercher une adresse, de calculer un itinéraire, de se faire guider et de partager un lieu au moyen d'un lien.

### 2.2 Objectifs et besoins des utilisateurs (3.2)

**Objectif principal** : permettre de décrire un lieu par des repères, de le retrouver facilement et de le partager avec d'autres personnes, même en l'absence d'adresse normalisée. [OBSERVÉ] (`README.md:3-5`)

**Objectifs spécifiques** [OBSERVÉ], vérifiés dans le code :

1. Enregistrer un lieu avec sa position GPS, une photo, une visibilité et un type de repérage (CU04).
2. Décrire le chemin par des repères positionnés et des étapes ordonnées (CU08, CU09).
3. Calculer un itinéraire qui passe par les repères et guider l'utilisateur jusqu'au lieu (CU12, CU13).
4. Partager une adresse par un lien temporaire et contrôlé (durée, nombre de personnes, révocation) (CU15 à CU17).
5. Protéger les données : authentification, droits par ligne en base, blocage des captures d'écran des adresses privées (RG7, RG14, RG17).

**Besoins par type d'utilisateur**

| Acteur | Besoins | Cas d'utilisation |
|---|---|---|
| Visiteur (non connecté) | Créer un compte ; se connecter par e-mail ou avec Google ; réinitialiser un mot de passe oublié. | CU01, CU02, CU03 |
| Utilisateur (connecté) | Créer et consulter des adresses ; rechercher ; gérer ses favoris ; calculer un itinéraire, être guidé, ouvrir Google Maps ; consulter l'aide ; contacter le support. | CU04, CU07, CU10 à CU14, CU19, CU20 |
| Propriétaire (Utilisateur qui a créé l'adresse) | Modifier ou supprimer ses adresses ; gérer leurs repères et leurs étapes ; créer, suivre et révoquer des liens de partage ; être averti des ouvertures de ses liens. | CU05, CU06, CU08, CU09, CU15, CU16, RG42 |
| Destinataire (Utilisateur qui reçoit un lien) | Ouvrir un lien reçu ; retrouver les adresses partagées avec lui ; s'y rendre. | CU17, CU18 (et CU12 à CU14) |

Sources : `docs/uml/04_1_dcu.md` (Tableau des acteurs) ; `lib/core/router.dart:186-210` ; `address_detail_screen.dart:60-61,448-480`.

**TEXTE MÉMOIRE (3.2)**

L'objectif principal du projet est de permettre à un utilisateur de décrire un lieu à partir de repères géographiques, de le retrouver facilement et de le partager, même en l'absence d'adresse normalisée. Pour y parvenir, l'application doit permettre de créer un compte et de s'authentifier de façon sécurisée ; d'enregistrer un lieu avec sa position GPS, sa photo et sa visibilité ; de décrire le chemin d'accès par des repères et des étapes ; de rechercher une adresse et de la placer parmi ses favoris ; de calculer un itinéraire qui passe par les repères et d'être guidé jusqu'à la destination ; enfin, de partager une adresse au moyen d'un lien dont la durée de validité et le nombre de bénéficiaires sont limités.

### 2.3 Moyens nécessaires (3.3)

Cette sous-section recense ce qu'il faut pour développer et pour utiliser l'application : un ordinateur de développement, un téléphone Android de test, des logiciels et des services en ligne.

**Matériel**

| Matériel | Exigence | Source | Statut |
|---|---|---|---|
| Ordinateur de développement | Ordinateur portable, 8 Go de RAM, Intel Core i5-4400U, SSD de 180 Go, Linux Mint 22 Cinnamon 64 bits | brouillon § 264-271 | à confirmer par l'étudiant |
| Configuration minimale conseillée | 8 Go de RAM recommandés pour compiler un projet Flutter avec Gradle et lancer les outils | [DÉDUIT] : JVM de Visual Paradigm lancée avec `-Xmx1024m` ; Gradle et Dart en parallèle | [DÉDUIT] |
| Téléphone Android | Android 7.0 (API 24) au minimum ; cible et compilation : API 36 | `android/app/build.gradle.kts:22-23` (`flutter.minSdkVersion`) ; valeurs de Flutter 3.47 : `FlutterExtension.kt:23,26,34` (24 et 36) | [OBSERVÉ] |
| Téléphone de test | 4 Go de RAM, 64 Go de stockage, Android | brouillon § 272-275 | à confirmer par l'étudiant |
| Capteurs utilisés | GPS (non obligatoire) ; appareil photo (non obligatoire, la galerie reste disponible) | `AndroidManifest.xml:6-7,10,17-18` | [OBSERVÉ] |
| Connexion Internet | Obligatoire : authentification, données, carte, itinéraire | `AndroidManifest.xml:3` | [OBSERVÉ] |

Remarque : `pubspec.yaml:62` indique `min_sdk_android: 21`, mais ce réglage ne concerne que la génération des icônes (`flutter_launcher_icons`). La version minimale de l'application est celle de Gradle (API 24). [OBSERVÉ]

**Logiciel**

| Logiciel | Rôle | Version | Source |
|---|---|---|---|
| Flutter (canal stable) | Framework de l'application | 3.47.2 | `.metadata:7-8` ; `flutter --version` |
| Dart | Langage | SDK `>=3.3.0 <4.0.0` (le lock exige `>=3.12.0`) | `pubspec.yaml:7` ; `pubspec.lock` |
| Android SDK | Compilation Android | compileSdk et targetSdk 36 ; minSdk 24 | `FlutterExtension.kt` |
| Gradle (Kotlin DSL) | Construction de l'APK | Java 17 | `android/app/build.gradle.kts:12-15` |
| Supabase Cloud | Serveur (BaaS) | service en ligne | `supabase_client.dart:38` |
| Visual Studio Code | Éditeur principal | 1.136.1 | brouillon § 292-294 (à confirmer) |
| Android Studio | SDK, émulateur | non précisée | brouillon § 463 |
| Git | Gestion de versions | 2.43.0 | brouillon § 286-288 |
| Visual Paradigm CE | Modélisation UML | 18.1 | dossier `~/Visual_Paradigm_CE_18.1` [OBSERVÉ] |
| PlantUML | Prévisualisation des diagrammes | 1.2026.10 (outils) ; 1.2026.9beta4 (figures du brouillon) | `~/outils/plantuml/` ; métadonnées des images du brouillon |
| GanttProject | Diagramme de Gantt | 3.3.3330 | brouillon § 283-285 (à confirmer) |

**Humain** : à compléter par l'étudiant. Le brouillon (§ 256-259) mentionne un développeur stagiaire, un chef de projet et un encadreur professionnel. Le nom et la fonction de l'encadreur professionnel (Orion Sarl) et de l'encadreur pédagogique (ENI) ne figurent ni dans le code ni dans le dépôt. L'historique Git ne comporte qu'un seul auteur : `Mampionona-Rakotovao`. [OBSERVÉ]

### 2.4 Résultats attendus (3.4)

Ce que l'application **permet effectivement** de faire, vérifié dans le code [OBSERVÉ] :

1. Créer un compte (e-mail et code de confirmation, ou Google), se connecter, réinitialiser son mot de passe, se déconnecter.
2. Enregistrer une adresse avec un nom, une description, une localité, une position (GPS ou carte), une photo (appareil photo ou galerie), une visibilité (publique ou privée) et un type de repérage (lieu exact ou point d'accès).
3. Décrire le chemin par des repères (nom, photo, position facultative) et des étapes (consigne, distance, direction, repère associé).
4. Consulter la liste de ses adresses, mise à jour en temps réel, ainsi que la fiche complète d'une adresse avec sa carte (vue plan ou satellite).
5. Rechercher une adresse par son nom, sa localité ou un repère, dans trois périmètres ; gérer ses favoris.
6. Calculer un itinéraire en voiture, direct ou par les repères ; être guidé repère par repère ; ouvrir la navigation dans Google Maps.
7. Créer un lien de partage (durée, nombre de personnes), le renvoyer, consulter qui l'a ouvert et le révoquer ; ouvrir un lien reçu ; retrouver les adresses partagées avec soi.
8. Être averti, à la connexion, des ouvertures de ses liens.
9. Consulter un centre d'aide hors ligne (62 articles) et contacter le support par e-mail.
10. Sur Android, voir bloquées les captures d'écran d'une adresse privée consultée par une autre personne que son propriétaire.

**TEXTE MÉMOIRE (3.4)**

À l'issue du projet, une application mobile Android fonctionnelle est livrée. Elle permet à chaque utilisateur de disposer d'un compte sécurisé ; d'enregistrer un lieu avec sa position, sa photo, ses repères et les étapes de son chemin ; de retrouver ce lieu grâce à la recherche et aux favoris ; de calculer un itinéraire qui passe par les repères et d'être guidé jusqu'à la destination ; de partager une adresse au moyen d'un lien temporaire et révocable, et de suivre son utilisation.

### 2.5 Données pour le chronogramme (3.5)

Les périodes sont déduites des messages et des dates de commit de la branche `main` (70 commits, du 23/09/2026 au 09/12/2026, `git log --reverse`). Le rattachement d'un commit à un thème est **[DÉDUIT]** de son message. Les numéros de commit sont ceux de l'ordre chronologique.

| N° | Thème (tâche du Gantt) | Début | Fin | Commits | Cas liés |
|---|---|---|---|---|---|
| 1 | Mise en place du projet et connexion à Supabase | 23/09/2026 | 24/09/2026 | 1-2 | — |
| 2 | Authentification par e-mail et écran d'accueil | 24/09/2026 | 24/09/2026 | 3 | CU02, CU07 |
| 3 | Gestion des adresses (création, modification, photo, suppression) | 24/09/2026 | 01/10/2026 | 4-10 | CU04, CU05, CU06 |
| 4 | Carte | 01/10/2026 | 29/10/2026 | 11, 41 | CU07 |
| 5 | Repères et étapes | 01/10/2026 | 30/10/2026 | 9, 12, 42 | CU08, CU09 |
| 6 | Favoris et recherche | 04/10/2026 | 22/10/2026 | 13-16, 35 | CU10, CU11 |
| 7 | Partage par lien | 04/10/2026 | 04/11/2026 | 17, 30-34, 44-46, 50 | CU15 à CU18 |
| 8 | Interface, barre de navigation, thème, icône | 05/10/2026 | 06/10/2026 | 18-26 | — |
| 9 | Comptes : vérification par e-mail, mot de passe oublié, Google | 13/10/2026 | 16/10/2026 | 27-29 | CU01, CU02, CU03 |
| 10 | Notification au propriétaire | 23/10/2026 | 23/10/2026 | 39-40 | RG42 |
| 11 | Itinéraire, guidage et navigation externe | 01/11/2026 | 04/11/2026 | 43, 47-48 | CU12, CU13, CU14 |
| 12 | Centre d'aide | 05/11/2026 | 21/11/2026 | 51, 64 | CU19, CU20 |
| 13 | Finitions, construction de l'APK, design | 08/11/2026 | 12/11/2026 | 52-60 | — |
| 14 | Page Bienvenue et navigation à 4 onglets | 21/11/2026 | 23/11/2026 | 61-66 | — |
| 15 | Protection des captures et confirmation de sortie | 26/11/2026 | 27/11/2026 | 67-68 | RG17 |
| 16 | Appareil photo et position des repères | 09/12/2026 | 09/12/2026 | 69-70 | CU04, CU08 |
| 17 | Vérification, corrections et documentation du mémoire | 11/12/2026 | en cours | branche `corrections-memoire` | toutes |

> Note : l'historique ne contient aucun commit entre le 06/10 et le 13/10, ni entre le 12/11 et le 21/11. Le stage est annoncé de septembre à novembre 2026 (brouillon § 41), mais les commits se poursuivent jusqu'au 09/12. Les dates réelles du stage sont à préciser (section 13).

---

## 3. Technologies utilisées (4.3.2 et 7.1)

Cette section présente les outils et les bibliothèques réellement employés. Les versions exactes sont lues dans `pubspec.lock`, qui fige les versions installées. Le fichier `pubspec.yaml`, lui, ne donne que des contraintes (par exemple `^2.5.6`).

| Catégorie | Technologie | Version exacte | Rôle | Fichiers principaux | Justification |
|---|---|---|---|---|---|
| Langage et framework | Dart / Flutter | Dart ≥3.12 (lock) / Flutter 3.47.2 | Interface et logique de l'application | `lib/` (90 fichiers) | Un seul code pour Android, iOS et le web ; framework imposé par le sujet (brouillon § 389). |
| Backend | `supabase_flutter` (supabase 2.16.1, postgrest 2.9.1, gotrue 2.27.2, storage_client 2.8.0, realtime_client 2.13.0) | 2.17.2 | Accès à l'API REST, aux fonctions SQL (RPC), à l'authentification, au stockage et au temps réel | `lib/core/supabase_client.dart` et tous les écrans | Base relationnelle, RLS, authentification et stockage intégrés ; imposé par le sujet (brouillon § 413). |
| Base de données | PostgreSQL (hébergé par Supabase), PL/pgSQL, RLS | version non exportée | Tables, contraintes, sécurité par ligne, fonctions du partage, déclencheur | S ; D ; `supabase/migrations/` | Intégrité référentielle et règles serveur (verrou, contrôle des droits). |
| Cartographie | `flutter_map` / `latlong2` | 8.3.2 / 0.10.1 | Affichage de la carte, marqueurs, tracé de l'itinéraire, calcul de distances | `lib/widgets/carte_widget.dart`, `position_picker_map.dart` | Bibliothèque libre, indépendante du fournisseur de tuiles. |
| Tuiles de carte | MapTiler (service) | — | Vues plan et satellite | `carte_widget.dart:10,96` | Clé fournie à la compilation, exclue du dépôt. |
| Géolocalisation | `geolocator` / `permission_handler` | 14.0.2 / 11.4.0 | Position, suivi pendant le guidage, autorisations | `address_form_screen.dart:134-180` ; `navigation_screen.dart:116-155` ; `photo_picker_service.dart` | Gestion des autorisations Android et suivi continu. |
| Itinéraire | OSRM public (service) via `http` | http 1.6.0 | Calcul d'itinéraire en voiture, avec points de passage | `lib/core/route_service.dart:155-410` | Service gratuit, sans clé ; accepte des points de passage. |
| Navigation externe | `url_launcher` + Google Maps | 6.3.3 | Ouverture de Google Maps et du client de messagerie | `navigation_launcher.dart` ; `features/help/support.dart` | Solution de secours lorsque le calcul interne échoue. |
| Authentification | Supabase Auth (e-mail + OTP) ; `google_sign_in` | gotrue 2.27.2 ; 7.2.0 | Inscription, code de confirmation, réinitialisation, connexion Google | `features/auth/` ; `services/google_auth_service.dart` | Mots de passe hachés et sessions JWT gérés par le serveur. |
| Photos | `image_picker` | 1.2.3 | Appareil photo et galerie | `lib/core/photo_picker_service.dart` | Récupération de la photo si le système ferme l'application. |
| Partage et liens profonds | `share_plus` ; `app_links` | 10.1.4 ; 7.2.1 | Menu de partage du téléphone ; ouverture de l'application par un lien | `share_link_sheet.dart:145-149` ; `main.dart:129-149` | Liens `https://…/a/<jeton>` et `carnetadresses://`. |
| Navigation entre écrans | `go_router` | 14.8.1 | Routes, garde d'authentification, onglets | `lib/core/router.dart` | Redirections déclaratives (connexion, lien en attente). |
| Préférences locales | `shared_preferences` | 2.5.5 | Thème, visite guidée, dernière notification, avis sur l'aide | voir 5.7 | Stockage simple sur l'appareil. |
| Son | `audioplayers` | 6.8.1 | Son de la notification au propriétaire | `assets/sounds/notification.wav` | — |
| Divers | `intl` ; `package_info_plus` ; `cupertino_icons` | 0.19.0 ; 9.0.1 ; ^1.0.6 | Formats ; version de l'application (message au support) ; icônes | `support.dart` | — |
| Tests | `flutter_test` ; `flutter_lints` | SDK ; ^4.0.0 | Tests unitaires et de widgets ; règles d'analyse | `test/` ; `analysis_options.yaml` | — |
| Outils | VS Code, Android Studio, Git, Gradle, Visual Paradigm CE 18.1, PlantUML, GanttProject, `flutter_launcher_icons` (^0.14.3) | voir 2.3 | Développement, versions, construction, modélisation, planification, icônes | — | — |

Sources des versions : `pubspec.lock` (paquets) ; `.metadata:7-8` (Flutter). [OBSERVÉ]

**Dépendance déclarée mais non utilisée** : `flutter_riverpod` 2.6.1 (`pubspec.yaml:32`) ; aucun import dans `lib/` (`grep -rl riverpod lib` sans résultat). [OBSERVÉ] L'état des écrans est géré par `setState`.

**Services externes et points d'accès** (aucune clé n'est reproduite) :

| Service | Point d'accès | Protocole | Source |
|---|---|---|---|
| Supabase (API REST, RPC, Auth, Storage) | `https://fruewgugbnugatjaxvyb.supabase.co` | HTTPS | `supabase_client.dart:12` (branche ; ligne 38 sur `main`) |
| Supabase Realtime | même domaine, flux `.stream()` | WSS | `home_screen.dart:36-39` |
| OSRM | `https://router.project-osrm.org/route/v1/driving/…` | HTTPS, délai de 15 s | `route_service.dart:160,377,403` |
| MapTiler | `https://api.maptiler.com/maps/<style>/{z}/{x}/{y}.<ext>?key=…` | HTTPS | `carte_widget.dart:96` |
| Google Maps | `https://www.google.com/maps/dir/?api=1&…` | HTTPS (application externe) | `navigation_launcher.dart:19` |
| Google Sign-In | identifiant client OAuth (dans le code) | HTTPS | `google_auth_service.dart:4` |
| Liens de partage | `https://mampionona-rakotovao.github.io/a/<jeton>` | HTTPS (App Link Android) | `share_link_sheet.dart:39` ; `AndroidManifest.xml:56-64` |
| Support | `mailto:` vers l'adresse du support | — | `features/help/support.dart:9,44` |

### TEXTE MÉMOIRE : présentation des technologies principales

**Flutter.** Flutter est un framework libre développé par Google pour créer des interfaces graphiques à partir d'un seul code source, compilé pour Android, iOS, le web et les ordinateurs de bureau. L'interface y est construite par composition de widgets, ce qui facilite la réutilisation des éléments visuels. Il a été retenu pour sa productivité, ses performances natives et la demande de la société d'accueil.

**Dart.** Dart est le langage de programmation orienté objet utilisé par Flutter. Son typage statique et sa sûreté vis-à-vis des valeurs nulles limitent les erreurs à l'exécution, et son modèle asynchrone (`Future`, `async`, `await`) convient aux échanges avec un serveur distant.

**Supabase.** Supabase est une plateforme de type Backend-as-a-Service. Elle fournit, autour d'une base PostgreSQL, une API REST générée automatiquement, un service d'authentification, un stockage de fichiers et la diffusion des modifications en temps réel. La sécurité des données repose sur des politiques définies directement dans la base.

**PostgreSQL.** PostgreSQL est un système de gestion de bases de données relationnelles libre. Il garantit l'intégrité des données par des contraintes (clés, unicité, vérifications) et permet d'écrire des fonctions en PL/pgSQL. La sécurité par ligne (Row Level Security) restreint l'accès aux enregistrements selon l'utilisateur connecté.

**OSRM.** Open Source Routing Machine est un moteur libre de calcul d'itinéraires routiers fondé sur les données d'OpenStreetMap. Il renvoie, pour une suite de points, le tracé, la distance, la durée et les manœuvres à effectuer. L'application l'utilise pour calculer un trajet en voiture qui passe par les repères d'une adresse.

**MapTiler.** MapTiler est un service de cartographie qui fournit des tuiles de carte en vue plan et en vue satellite. L'application les affiche au moyen de la bibliothèque flutter_map, avec une clé d'accès transmise lors de la compilation et exclue du dépôt de code.

---

## 4. Fonctionnement de l'application

Cette section explique ce que fait l'application, du point de vue de l'utilisateur, puis du point de vue des traitements automatiques. Les fonctionnalités sont rattachées aux cas d'utilisation CU01 à CU20 décrits dans `docs/uml/04_2_fiches_cu.md`.

### 4.1 Fonctionnalités par package

| Package | Cas d'utilisation | Fonctionnalités | Acteur principal |
|---|---|---|---|
| Gestion du compte | CU01 Créer un compte | Formulaire (nom, e-mail, mot de passe), code de confirmation, renvoi du code | Visiteur |
| | CU02 S'authentifier | E-mail et mot de passe ; Google ; session restaurée ; déconnexion ; notification des ouvertures | Visiteur |
| | CU03 Réinitialiser son mot de passe | Code ou lien par e-mail, nouveau mot de passe | Visiteur |
| Gestion des adresses | CU04 Créer une adresse | Formulaire, GPS ou carte, photo, visibilité, type de repérage, assistant repères et étapes | Utilisateur |
| | CU05 Modifier une adresse | Formulaire pré-rempli, remplacement de la photo | Propriétaire |
| | CU06 Supprimer une adresse | Confirmation, suppression en cascade, nettoyage des photos | Propriétaire |
| | CU07 Consulter une adresse | Liste en temps réel, fiche, carte plan ou satellite, détail des repères et des étapes | Utilisateur |
| Description du chemin | CU08 Gérer les repères | Ajout, modification, suppression ; position facultative ; contrôle d'éloignement de 5 km | Propriétaire |
| | CU09 Gérer les étapes du trajet | Ajout, modification, suppression ; repère associé | Propriétaire |
| Recherche et favoris | CU10 Rechercher une adresse | Nom, localité, repère ; périmètres Tout, Mes adresses, Publiques | Utilisateur |
| | CU11 Gérer ses favoris | Étoile, liste, retrait annulable | Utilisateur |
| Itinéraire et guidage | CU12 Calculer un itinéraire | Direct ou par les repères, comparaison | Utilisateur |
| | CU13 Suivre le guidage | Suivi GPS, repères atteints, recalcul, arrivée | Utilisateur |
| | CU14 Ouvrir la navigation dans Google Maps | Jusqu'à 9 repères comme points de passage | Utilisateur |
| Partage | CU15 Créer un lien de partage | Durée, nombre de personnes, menu de partage | Propriétaire |
| | CU16 Gérer ses liens de partage | État, utilisation, historique, renvoi, révocation | Propriétaire |
| | CU17 Ouvrir un lien partagé | Contrôle du lien, place consommée, lecture seule | Destinataire |
| | CU18 Consulter les adresses partagées avec soi | Liste des liens valides, affichage sans nouvelle place | Destinataire |
| Aide et support | CU19 Consulter l'aide | 10 catégories, 62 articles, recherche, aide contextuelle, visite guidée | Utilisateur |
| | CU20 Contacter le support | Courriel pré-rempli | Utilisateur |

**Fonctionnalités sans cas d'utilisation** : thème clair, sombre ou automatique (`theme_mode_controller.dart`) ; page Bienvenue, qui est un tableau de bord (`welcome_screen.dart`) ; confirmation avant de quitter l'application (`ui/confirmation_sortie.dart`) ; protection des captures (`core/screen_security.dart`). [OBSERVÉ]

**Fonctionnalités présentes dans le code mais inaccessibles** : le filtre de recherche « Partagées avec moi », qui lit `address_permissions` (`search_screen.dart:99-109`) mais n'est jamais proposé (`:212-220`), et l'écran « Ouvrir un lien » (`/share/open`), vers lequel aucun bouton ne mène (`router.dart:322-328` ; `app_scaffold.dart:50`). Le widget `lib/ui/app_skeleton.dart` n'est jamais utilisé. [OBSERVÉ]

### 4.2 Parcours utilisateur principaux

**a) Inscription et connexion** (CU01, CU02)
1. Au premier lancement sans session, l'application affiche l'écran de connexion (`router.dart:186-188`).
2. Le visiteur choisit « Créer un compte » et saisit son nom, son e-mail et un mot de passe d'au moins 6 caractères (`auth_screen.dart:216-268`).
3. Supabase crée le compte ; le déclencheur `on_auth_user_created` crée aussitôt le profil (D:1004-1006).
4. Un code est envoyé par e-mail ; le visiteur le saisit (`confirm_email_screen.dart:33-37`).
5. La session est ouverte et la page Bienvenue s'affiche (`router.dart:207-210`).
6. Variante : « Continuer avec Google » ouvre le sélecteur de compte Google (`google_auth_service.dart`).
7. Aux connexions suivantes, la session est restaurée sans nouvelle saisie (`main.dart:116-124`).

**b) Création d'une adresse avec ses repères et ses étapes** (CU04, CU08, CU09)
1. Menu ⋮ ou page Bienvenue → « Nouvelle adresse » (`/address/create`).
2. L'utilisateur saisit le nom, et éventuellement la description et la localité.
3. Il capture sa position GPS ou la place sur la carte ; il ajoute s'il le souhaite une photo (appareil photo ou galerie).
4. Il choisit la visibilité (privée par défaut) et le type de repérage (lieu exact par défaut), puis enregistre (`address_form_screen.dart:197-274`).
5. L'assistant « Finaliser » s'ouvre : onglet Repères, puis onglet Étapes (`step_wizard_screen.dart`).
6. Pour chaque repère : nom, photo, position facultative ; un repère à plus de 5 km de l'adresse demande une confirmation (`landmark_form_sheet.dart:68,288-318`).
7. Pour chaque étape : consigne, distance, direction, repère associé ; le numéro suit le plus grand numéro existant.
8. « Terminer » ouvre la fiche de l'adresse.

**c) Partage d'une adresse par lien** (CU15, CU16)
1. Sur la fiche de l'une de ses adresses, le propriétaire touche « Partager ».
2. Il choisit la durée (7 jours par défaut, de 30 minutes à « Jamais ») et le nombre de personnes (1 par défaut, jusqu'à « Illimité ») (`share_link_sheet.dart:31-42`).
3. « Créer le lien » appelle `create_share_link`, qui vérifie la propriété de l'adresse, calcule l'expiration et génère un jeton de 32 caractères (D:28-84).
4. Le menu de partage du téléphone s'ouvre avec un message contenant le lien `https://mampionona-rakotovao.github.io/a/<jeton>`.
5. Plus tard, dans le même panneau : état du lien, « x sur y personnes », historique des ouvertures, renvoi et révocation (`revoke_share_link`, D:581-608).

**d) Ouverture d'un lien par un destinataire** (CU17, CU18)
1. Le destinataire touche le lien ; l'application s'ouvre sur `/a/<jeton>` (`main.dart:129-149` ; `router.dart:84-124`).
2. S'il n'est pas connecté, le lien est mémorisé et l'écran de connexion s'affiche ; le lien est rouvert après la connexion (`router.dart:181-195`).
3. `redeem_share_link` vérifie, sous verrou, que le lien existe et qu'il n'est ni révoqué, ni expiré, ni complet ; il consomme une place lors de la première ouverture (D:410-575).
4. L'adresse s'affiche en lecture seule, avec ses repères, ses étapes et le délai avant expiration (`shared_link_screen.dart`).
5. L'adresse apparaît ensuite dans « Partagées avec moi » (menu ⋮) tant que le lien reste valide (D:117-168).
6. À sa prochaine connexion, le propriétaire reçoit le message « <Nom> a ouvert « <adresse> » » (`share_notifications.dart`).

**e) Itinéraire et guidage** (CU12, CU13, CU14)
1. Sur une fiche, section Trajet : « Itinéraire » récupère la position et interroge OSRM (`trajet_widgets.dart:119-200`).
2. Avec l'option « Passer par les repères », les repères positionnés utiles (au plus 8) servent de points de passage, et les deux trajets sont comparés (`route_service.dart:262-369`).
3. « Guidage » ouvre l'écran de navigation : la carte suit l'utilisateur, la prochaine manœuvre s'affiche, chaque repère atteint est signalé, et l'itinéraire est recalculé en cas d'écart de plus de 60 m (`navigation_screen.dart:116-275`).
4. « Naviguer » ouvre Google Maps avec au plus 9 repères (`navigation_launcher.dart`).

**f) Recherche et favoris** (CU10, CU11)
1. Onglet Recherche : saisie d'un texte, choix du périmètre (Tout, Mes adresses, Publiques) (`search_screen.dart:91-157,212-220`).
2. Les résultats incluent les adresses trouvées par un repère (« Repère : … »).
3. L'étoile ajoute ou retire un favori ; l'onglet Favoris liste les favoris, du plus récent au plus ancien, avec un retrait annulable (`favorites_screen.dart`).

### 4.3 Liste des écrans (pour les captures de 8.3)

| Route | Écran | Rôle | Données affichées | Actions possibles | Source |
|---|---|---|---|---|---|
| `/login` | AuthScreen | Connexion et inscription | Champs nom (inscription), e-mail, mot de passe | Se connecter, créer un compte, mot de passe oublié, Google | `router.dart:257-263` |
| `/confirm-email` | ConfirmEmailScreen | Confirmation du compte | E-mail concerné | Saisir le code, renvoyer le code | `router.dart:280-288` |
| `/reset-code` | ResetCodeScreen | Code de réinitialisation | E-mail concerné | Vérifier, renvoyer (avec délai) | `router.dart:264-272` |
| `/reset-password` | ResetPasswordScreen | Nouveau mot de passe | Deux champs | Enregistrer | `router.dart:273-279` |
| `/bienvenue` (onglet Accueil) | WelcomeScreen | Tableau de bord | Adresses récentes, favoris, nombre de liens actifs, astuces d'aide | Ouvrir une adresse, créer, rechercher, aide | `router.dart:294-300` |
| `/` (onglet Adresses) | HomeScreen | Mes adresses | Liste en temps réel | Ouvrir, favori, menu de l'adresse, partagées avec moi | `router.dart:301-307` |
| `/search` (onglet Recherche) | SearchScreen | Recherche | Résultats, état favori | Saisir, choisir le périmètre, ouvrir | `router.dart:308-314` |
| `/favorites` (onglet Favoris) | FavoritesScreen | Favoris | Adresses favorites | Ouvrir, retirer, annuler | `router.dart:315-321` |
| `/address/create` | AddressFormScreen | Nouvelle adresse | Formulaire, carte, photo | GPS, carte, photo, enregistrer | `router.dart:374-380` |
| `/address/:id/steps` | StepWizardScreen | Finaliser l'adresse | Repères, étapes | Ajouter un repère, ajouter une étape, terminer | `router.dart:390-399` |
| `/address/:id` | AddressDetailScreen | Fiche de l'adresse | Photo, informations, coordonnées, carte, trajet, repères, étapes | Favori, partager, modifier, supprimer, itinéraire, guidage, naviguer, gérer les repères et les étapes | `router.dart:400-408` |
| `/address/:id/edit` | AddressFormScreen | Modifier l'adresse | Formulaire pré-rempli | Enregistrer | `router.dart:381-389` |
| feuille modale | LandmarkFormSheet / RouteStepFormSheet | Repère / étape | Formulaire | Enregistrer | `landmark_form_sheet.dart` ; `route_step_form_sheet.dart` |
| feuille modale | ShareLinkSheet | Partage | Liens, état, utilisation | Créer, renvoyer, historique, révoquer | `share_link_sheet.dart` |
| écran poussé | NavigationScreen | Guidage | Carte suivie, manœuvre, distance restante, repères | Quitter | `navigation_screen.dart` |
| `/a/:token` | SharedLinkScreen | Adresse reçue | Adresse en lecture seule, délai | Réessayer, itinéraire, guidage | `router.dart:332-340` |
| `/shared` | SharedWithMeScreen | Partagées avec moi | Adresses reçues valides | Déplier, voir | `router.dart:342-348` |
| `/aide`, `/aide/categorie/:c`, `/aide/:id` | HelpCenterScreen, HelpCategoryScreen, HelpArticleScreen | Aide | Catégories, articles | Rechercher, lire, donner un avis, contacter le support | `router.dart:349-373` |
| `/share/open` | RedeemShareScreen | Ouvrir un lien collé | — | Coller un lien | `router.dart:322-328` (inaccessible depuis l'interface) |

18 classes d'écran (`…Screen`) existent dans `lib/` [OBSERVÉ].

### 4.4 Traitements automatiques

| Traitement | Déclenchement | Effet | Source |
|---|---|---|---|
| Création du profil | Insertion d'un compte dans `auth.users` | Ligne `profiles` (nom des métadonnées, ou partie de l'e-mail avant « @ ») | D:297-307, D:1004-1006 |
| Notification au propriétaire | Connexion ou restauration de session | Lecture de `share_link_uses` depuis la dernière vérification (mémorisée sur l'appareil), puis message et son | `share_notifications.dart:20-124` |
| Temps réel | Ouverture de l'onglet Adresses | Flux `.stream()` sur `addresses` filtré par propriétaire | `home_screen.dart:36-39` |
| Expiration des liens | Chaque appel à une fonction du partage | Comparaison de `expires_at` à l'heure courante ; aucun changement d'état en base | D:459, D:164 |
| Limite des liens | `redeem_share_link` | Comptage des utilisations sous verrou ; refus « full » | D:435-496 |
| Compte à rebours | Écran d'un lien reçu | Rafraîchissement chaque minute, passage à « expiré » à échéance | `shared_link_screen.dart` (`_startExpiryTimers`) |
| Suppression en cascade | Suppression d'une adresse ou d'un compte | Repères, étapes, favoris, liens et historiques supprimés | D:689-824 |
| Activation automatique de la RLS | Création d'une table dans `public` | `rls_auto_enable` active la RLS | D:614-642 |
| Protection des captures | Affichage d'une adresse privée d'autrui | `FLAG_SECURE` posé, puis retiré au dernier écran | `screen_security.dart` ; `MainActivity.kt:35-37` |

### 4.5 Messages d'erreur et refus importants

| Situation | Message affiché | Source |
|---|---|---|
| Champ obligatoire vide | « Le nom est obligatoire », « Nom obligatoire », « Instruction obligatoire » | `address_form_screen.dart:386-388` ; `landmark_form_sheet.dart:466` ; `route_step_form_sheet.dart:134` |
| Mot de passe trop court | « Minimum 6 caractères » | `auth_screen.dart:266` |
| Position absente | « Veuillez capturer la position GPS avant d'enregistrer. » | `address_form_screen.dart:199-203` |
| GPS désactivé | « Le GPS est désactivé sur cet appareil. Activez-le et réessayez. » | `address_form_screen.dart:141-142` |
| Repère éloigné | « Ce repère est très loin de l'adresse. Continuer ? » | `landmark_form_sheet.dart:304` |
| Code invalide | « Code invalide ou expiré. Utilise le dernier code reçu. » | `reset_code_screen.dart:64` |
| Suppression refusée | « Suppression impossible : l'adresse n'a pas été supprimée. Vérifiez vos droits puis réessayez. » | `core/address_actions.dart:79-82` |
| Lien expiré, révoqué, complet, invalide | « Ce lien a expiré… », « Ce lien a été désactivé par son auteur. », « Ce lien a déjà été utilisé par le nombre de personnes autorisé. », « Lien invalide… » | `core/shared_with_me.dart:98-111` |
| Création de lien refusée | « Durée de validité invalide. », « Nombre de personnes invalide. », « Impossible de partager cette adresse : elle n'existe plus. » | `share_link_sheet.dart:130-143` |
| Itinéraire impossible | « Aucun itinéraire trouvé. Utilisez le bouton Naviguer. » | `trajet_widgets.dart:178` |
| Google Maps indisponible | « Impossible d'ouvrir Google Maps. » | `trajet_widgets.dart:275` |
| Pas de messagerie | « Aucune messagerie trouvée. Adresse copiée : … » | `support.dart` |
| Session expirée | « Session expirée. Reconnectez-vous. » | `core/favorites.dart:13` ; `search_screen.dart:94` |
| Refus silencieux de la base | La modification d'une adresse non autorisée n'est pas signalée (aucune vérification du nombre de lignes modifiées) | `address_form_screen.dart:226-229` [OBSERVÉ] |

---

## 5. Base de données et dictionnaire des données (5.2 et 8.1)

La base de données est hébergée par Supabase, sur PostgreSQL. Elle conserve les comptes, les adresses, leurs repères et leurs étapes, les favoris et tout ce qui concerne le partage par lien. Ses règles de sécurité sont écrites dans la base elle-même : un utilisateur ne peut lire ou modifier que ce que les politiques lui autorisent, quelle que soit l'application utilisée. **La base en ligne fait foi** (`schema.sql`, `schema_details.md`). Les migrations du dépôt n'en décrivent qu'une partie, et elles en diffèrent sur quelques points (voir `docs/uml/00_inventaire.md`, section 3.2).

### 5.1 Vue d'ensemble

| Table | Rôle | Exploitée par l'application |
|---|---|---|
| `profiles` | Utilisateur de l'application (nom, e-mail) | Oui |
| `addresses` | Adresse (lieu) | Oui |
| `landmarks` | Repère d'une adresse | Oui |
| `route_steps` | Étape du chemin d'une adresse | Oui |
| `favorites` | Favoris (lien utilisateur–adresse) | Oui |
| `share_links` | Lien de partage | Oui |
| `share_link_redemptions` | Places consommées sur un lien (source de vérité de la limite) | Oui (fonctions serveur, comptage) |
| `share_link_uses` | Historique des ouvertures (notification, historique) | Oui |
| `address_permissions` | Droit de consultation (VIEW) d'un utilisateur sur une adresse | **Non** : lue seulement par la RLS (`has_permission`) et par un filtre de recherche masqué ; exclue des diagrammes (décision Q4) |
| `auth.users` | Comptes de Supabase Auth (e-mail de connexion, mot de passe haché) | Gérée par Supabase Auth |

**Schéma relationnel** (clé primaire soulignée par `_…_`, clé étrangère précédée de `#`) [OBSERVÉ] S:4-106, D:665-826 :

```text
profiles(_id_ #→auth.users, name, email, avatar_url, created_at, updated_at)
addresses(_id_, #owner_id→profiles, name, description, locality, visibility, latitude, longitude,
          gps_type, created_at, updated_at, photo_url)
landmarks(_id_, #address_id→addresses, name, description, photo_url, latitude, longitude,
          position_order, created_at)
route_steps(_id_, #address_id→addresses, step_order, instruction, distance, direction,
            #landmark_id→landmarks, created_at)                       UNIQUE(address_id, step_order)
favorites(_id_, #user_id→profiles, #address_id→addresses, created_at) UNIQUE(user_id, address_id)
share_links(_id_, #address_id→addresses, #created_by→profiles, token, status, expires_at,
            created_at, revoked_at, max_uses)                         UNIQUE(token)
share_link_redemptions(_id_, #share_link_id→share_links, #user_id→auth.users, redeemed_at)
                                                                      UNIQUE(share_link_id, user_id)
share_link_uses(_id_, #share_link_id→share_links, #used_by→profiles, used_at)
                                                  index unique (share_link_id, used_by) [DÉDUIT]
address_permissions(_id_, #address_id→addresses, #user_id→profiles, permission, created_at,
                    revoked_at)                                       UNIQUE(address_id, user_id)
```

**Relations** :
- un profil possède 0..n adresses ;
- une adresse comporte 0..n repères et 0..n étapes ;
- une étape cite 0..1 repère ;
- un profil met 0..n adresses en favori ;
- une adresse a 0..n liens ; un profil crée 0..n liens ;
- un compte consomme au plus une place par lien.

Toutes les suppressions se font en cascade, sauf deux : `route_steps.landmark_id` et `share_link_uses.used_by` sont remis à vide (SET NULL). [OBSERVÉ] D:669-824

### 5.2 Fiches par table

Légende : O = obligatoire (NOT NULL). Les exemples de valeurs sont **fictifs mais réalistes** ; ils ne proviennent pas de la base réelle.

**`profiles`** (S:4-13)

| Colonne | Type | O | Défaut | Contraintes | Signification | Exemple |
|---|---|---|---|---|---|---|
| id | uuid | O | — | PK ; FK → auth.users(id) ON DELETE CASCADE | Identifiant de l'utilisateur, égal à celui du compte | 3f2a…-…-9c1e |
| name | text | O | — | — | Nom de l'utilisateur | Rakoto Jean |
| email | text | O | — | — | Adresse électronique | rakoto.jean@example.mg |
| avatar_url | text | | — | — | Photo de profil (non exploitée) | NULL |
| created_at | timestamptz | O | now() | — | Création du profil | 2026-10-13 09:41:02+03 |
| updated_at | timestamptz | O | now() | — | Dernière modification (non exploitée) | 2026-10-13 09:41:02+03 |

**`addresses`** (S:14-29)

| Colonne | Type | O | Défaut | Contraintes | Signification | Exemple |
|---|---|---|---|---|---|---|
| id | uuid | O | uuid_generate_v4() | PK | Identifiant de l'adresse | 8b1d…-…-42aa |
| owner_id | uuid | O | — | FK → profiles(id) ON DELETE CASCADE | Propriétaire | 3f2a…-…-9c1e |
| name | text | O | — | — | Nom du lieu | Chantier Mahavatse II |
| description | text | | — | — | Description libre | Portail vert après l'épicerie |
| locality | text | | — | — | Quartier ou ville | Sanfily, Toliara |
| visibility | visibility_enum | O | PRIVATE | — | Visibilité | PRIVATE |
| latitude | double precision | O | — | CHECK entre -90 et 90 | Latitude | -23.3542 |
| longitude | double precision | O | — | CHECK entre -180 et 180 | Longitude | 43.6697 |
| gps_type | gps_type_enum | O | EXACT | — | Type de repérage | ACCESS_POINT |
| created_at | timestamptz | O | now() | — | Enregistrement | 2026-10-20 14:05:11+03 |
| updated_at | timestamptz | O | now() | — | Dernière modification (non exploitée) | 2026-10-20 14:05:11+03 |
| photo_url | text | | — | — | URL de la photo | https://…/storage/v1/object/public/photos/8b1d…/cover_1729… .jpg |

**`landmarks`** (S:30-42)

| Colonne | Type | O | Défaut | Contraintes | Signification | Exemple |
|---|---|---|---|---|---|---|
| id | uuid | O | uuid_generate_v4() | PK | Identifiant du repère | c7e0…-…-1b03 |
| address_id | uuid | O | — | FK → addresses(id) ON DELETE CASCADE | Adresse du repère | 8b1d…-…-42aa |
| name | text | O | — | — | Nom du repère | Grand manguier |
| description | text | | — | — | Précision | Tourner à gauche juste après |
| photo_url | text | | — | — | Photo du repère | NULL |
| latitude | double precision | | — | (bornes contrôlées par l'application seulement) | Latitude | -23.3561 |
| longitude | double precision | | — | idem | Longitude | 43.6712 |
| position_order | integer | O | 0 | — | Rang sur le chemin | 2 |
| created_at | timestamptz | O | now() | — | Enregistrement | 2026-10-20 14:09:30+03 |

**`route_steps`** (S:43-55)

| Colonne | Type | O | Défaut | Contraintes | Signification | Exemple |
|---|---|---|---|---|---|---|
| id | uuid | O | uuid_generate_v4() | PK | Identifiant de l'étape | 5d93…-…-77f0 |
| address_id | uuid | O | — | FK → addresses(id) ON DELETE CASCADE ; UNIQUE avec step_order | Adresse de l'étape | 8b1d…-…-42aa |
| step_order | integer | O | — | UNIQUE (address_id, step_order) | Numéro d'ordre | 3 |
| instruction | text | O | — | — | Consigne | Prendre la piste sablonneuse |
| distance | double precision | | — | — | Distance (mètres) | 150 |
| direction | text | | — | — | Direction | gauche |
| landmark_id | uuid | | — | FK → landmarks(id) ON DELETE SET NULL | Repère associé | c7e0…-…-1b03 |
| created_at | timestamptz | O | now() | — | Enregistrement | 2026-10-20 14:12:45+03 |

**`favorites`** (S:56-64)

| Colonne | Type | O | Défaut | Contraintes | Signification | Exemple |
|---|---|---|---|---|---|---|
| id | uuid | O | uuid_generate_v4() | PK | Identifiant | 0a6c…-…-e211 |
| user_id | uuid | O | — | FK → profiles(id) ON DELETE CASCADE ; UNIQUE (user_id, address_id) | Utilisateur | 3f2a…-…-9c1e |
| address_id | uuid | O | — | FK → addresses(id) ON DELETE CASCADE | Adresse favorite | 8b1d…-…-42aa |
| created_at | timestamptz | O | now() | — | Mise en favori | 2026-10-21 08:00:13+03 |

**`share_links`** (S:76-89)

| Colonne | Type | O | Défaut | Contraintes | Signification | Exemple |
|---|---|---|---|---|---|---|
| id | uuid | O | uuid_generate_v4() | PK | Identifiant du lien | 91fe…-…-0d4c |
| address_id | uuid | O | — | FK → addresses(id) ON DELETE CASCADE | Adresse partagée | 8b1d…-…-42aa |
| created_by | uuid | O | — | FK → profiles(id) ON DELETE CASCADE | Créateur | 3f2a…-…-9c1e |
| token | text | O | encode(gen_random_bytes(16),'hex') | UNIQUE | Jeton public | 4f9c2a7e1b3d…(32 car.) |
| status | link_status_enum | O | ACTIVE | — | État enregistré | ACTIVE |
| expires_at | timestamptz | | — | — | Expiration (vide = jamais) | 2026-10-27 14:20:00+03 |
| created_at | timestamptz | O | now() | — | Création | 2026-10-20 14:20:00+03 |
| revoked_at | timestamptz | | — | — | Révocation | NULL |
| max_uses | integer | | — | CHECK NULL ou > 0 | Nombre maximal de personnes | 1 |

**`share_link_redemptions`** (S:99-106)

| Colonne | Type | O | Défaut | Contraintes | Signification | Exemple |
|---|---|---|---|---|---|---|
| id | uuid | O | gen_random_uuid() | PK | Identifiant | 2b4e…-…-a9d1 |
| share_link_id | uuid | O | — | FK → share_links(id) ON DELETE CASCADE ; UNIQUE (share_link_id, user_id) | Lien utilisé | 91fe…-…-0d4c |
| user_id | uuid | O | — | FK → auth.users(id) ON DELETE CASCADE | Compte qui a consommé la place | 6a0b…-…-3e8f |
| redeemed_at | timestamptz | O | now() | — | Première ouverture | 2026-10-20 16:02:41+03 |

**`share_link_uses`** (S:90-98)

| Colonne | Type | O | Défaut | Contraintes | Signification | Exemple |
|---|---|---|---|---|---|---|
| id | uuid | O | uuid_generate_v4() | PK | Identifiant | e13c…-…-58b7 |
| share_link_id | uuid | O | — | FK → share_links(id) ON DELETE CASCADE | Lien ouvert | 91fe…-…-0d4c |
| used_by | uuid | | — | FK → profiles(id) ON DELETE SET NULL ; unicité (share_link_id, used_by) par index [DÉDUIT] | Personne qui a ouvert | 6a0b…-…-3e8f |
| used_at | timestamptz | O | now() | — | Date d'ouverture | 2026-10-20 16:02:41+03 |

**`address_permissions`** (S:65-75) — non exploitée, exclue des diagrammes

| Colonne | Type | O | Défaut | Contraintes | Signification | Exemple |
|---|---|---|---|---|---|---|
| id | uuid | O | uuid_generate_v4() | PK | Identifiant | — |
| address_id | uuid | O | — | FK → addresses(id) ON DELETE CASCADE ; UNIQUE (address_id, user_id) | Adresse concernée | — |
| user_id | uuid | O | — | FK → profiles(id) ON DELETE CASCADE | Bénéficiaire | — |
| permission | permission_enum | O | VIEW | — | Droit accordé | — |
| created_at | timestamptz | O | now() | — | Création | — |
| revoked_at | timestamptz | | — | — | Révocation | — |

### 5.3 Dictionnaire des données (format du mémoire)

> Note : ce dictionnaire reprend celui de `docs/uml/02_dictionnaire_donnees.md` (sources ligne par ligne dans ce fichier) et **ajoute les six colonnes de `address_permissions`**, à la demande. `docs/uml/02_dictionnaire_donnees.md` les excluait (décision Q4). Pour le mémoire, les deux versions sont défendables ; la version avec `address_permissions` est plus complète, à condition de garder la mention d'exclusion des diagrammes. Le numéro du tableau sera fixé en phase 3 (le chapitre 5 commence au Tableau 16, d'après l'audit du brouillon).

**TEXTE MÉMOIRE**

Le Tableau 16 recense l'ensemble des données élémentaires de la base, classées par ordre alphabétique de leur code. La taille est exprimée en caractères (car.) pour les données alphanumériques et en octets (oct.) pour les nombres et les dates ; la mention « Variable » désigne un texte sans longueur maximale.

Tableau 16 : Dictionnaire des données

| N° | Code | Désignation | Type | Taille | Observation |
|---|---|---|---|---|---|
| 1 | address_permissions.address_id | Identifiant de l'adresse concernée par la permission | uuid | 36 car. | Obligatoire ; clé étrangère vers addresses.id (suppression en cascade) ; unique avec user_id ; Non exploitée ; exclue des diagrammes |
| 2 | address_permissions.created_at | Date et heure de création de la permission | timestamptz | 8 oct. | Obligatoire ; défaut : date courante ; Non exploitée ; exclue des diagrammes |
| 3 | address_permissions.id | Identifiant de la permission | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base ; Non exploitée ; exclue des diagrammes |
| 4 | address_permissions.permission | Droit accordé sur l'adresse | permission_enum | 4 car. | Obligatoire ; valeur : VIEW (consultation) ; défaut : VIEW ; Non exploitée ; exclue des diagrammes |
| 5 | address_permissions.revoked_at | Date et heure de révocation de la permission | timestamptz | 8 oct. | Facultatif ; Non exploitée ; exclue des diagrammes |
| 6 | address_permissions.user_id | Identifiant de l'utilisateur bénéficiaire | uuid | 36 car. | Obligatoire ; clé étrangère vers profiles.id (suppression en cascade) ; Non exploitée ; exclue des diagrammes |
| 7 | addresses.created_at | Date et heure d'enregistrement de l'adresse | timestamptz | 8 oct. | Obligatoire ; défaut : date courante |
| 8 | addresses.description | Description libre de l'adresse | text | Variable | Facultatif |
| 9 | addresses.gps_type | Type de repérage de la position | gps_type_enum | 12 car. | Obligatoire ; valeurs : EXACT (lieu exact), ACCESS_POINT (point d'accès) ; défaut : EXACT |
| 10 | addresses.id | Identifiant de l'adresse | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base |
| 11 | addresses.latitude | Latitude de l'adresse | double precision | 8 oct. | Obligatoire ; comprise entre -90 et 90 (contrôle en base) |
| 12 | addresses.locality | Localité (quartier, ville) de l'adresse | text | Variable | Facultatif |
| 13 | addresses.longitude | Longitude de l'adresse | double precision | 8 oct. | Obligatoire ; comprise entre -180 et 180 (contrôle en base) |
| 14 | addresses.name | Nom de l'adresse | text | Variable | Obligatoire |
| 15 | addresses.owner_id | Identifiant du propriétaire de l'adresse | uuid | 36 car. | Obligatoire ; clé étrangère vers profiles.id (suppression en cascade) |
| 16 | addresses.photo_url | Adresse web de la photo de l'adresse | text | Variable | Facultatif |
| 17 | addresses.updated_at | Date et heure de dernière modification de l'adresse | timestamptz | 8 oct. | Obligatoire ; défaut : date courante ; non exploité par l'application |
| 18 | addresses.visibility | Niveau de visibilité de l'adresse | visibility_enum | 7 car. | Obligatoire ; valeurs : PUBLIC, PRIVATE ; défaut : PRIVATE |
| 19 | auth.users.email | Adresse électronique de connexion | text | Variable | Obligatoire ; unique ; gérée par Supabase Auth |
| 20 | auth.users.encrypted_password | Mot de passe haché | text | Variable | Gérée par Supabase Auth ; au moins 6 caractères saisis |
| 21 | favorites.address_id | Identifiant de l'adresse mise en favori | uuid | 36 car. | Obligatoire ; clé étrangère vers addresses.id (suppression en cascade) ; unique avec user_id |
| 22 | favorites.created_at | Date et heure de mise en favori | timestamptz | 8 oct. | Obligatoire ; défaut : date courante |
| 23 | favorites.id | Identifiant du favori | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base |
| 24 | favorites.user_id | Identifiant de l'utilisateur qui a mis l'adresse en favori | uuid | 36 car. | Obligatoire ; clé étrangère vers profiles.id (suppression en cascade) ; unique avec address_id |
| 25 | landmarks.address_id | Identifiant de l'adresse du repère | uuid | 36 car. | Obligatoire ; clé étrangère vers addresses.id (suppression en cascade) |
| 26 | landmarks.created_at | Date et heure d'enregistrement du repère | timestamptz | 8 oct. | Obligatoire ; défaut : date courante |
| 27 | landmarks.description | Description du repère | text | Variable | Facultatif |
| 28 | landmarks.id | Identifiant du repère | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base |
| 29 | landmarks.latitude | Latitude du repère | double precision | 8 oct. | Facultatif ; entre -90 et 90, contrôlé par l'application seulement |
| 30 | landmarks.longitude | Longitude du repère | double precision | 8 oct. | Facultatif ; entre -180 et 180, contrôlé par l'application seulement |
| 31 | landmarks.name | Nom du repère | text | Variable | Obligatoire |
| 32 | landmarks.photo_url | Adresse web de la photo du repère | text | Variable | Facultatif |
| 33 | landmarks.position_order | Rang du repère sur le chemin | integer | 4 oct. | Obligatoire ; défaut : 0 |
| 34 | profiles.avatar_url | Adresse web de la photo de profil | text | Variable | Facultatif ; non exploité par l'application |
| 35 | profiles.created_at | Date et heure de création du profil | timestamptz | 8 oct. | Obligatoire ; défaut : date courante |
| 36 | profiles.email | Adresse électronique de l'utilisateur | text | Variable | Obligatoire ; copiée de l'adresse de connexion à la création du compte |
| 37 | profiles.id | Identifiant de l'utilisateur | uuid | 36 car. | Identifiant (clé primaire) ; clé étrangère vers le compte de Supabase Auth (suppression en cascade) |
| 38 | profiles.name | Nom de l'utilisateur | text | Variable | Obligatoire ; nom saisi à l'inscription ou, à défaut, partie de l'adresse électronique avant « @ » |
| 39 | profiles.updated_at | Date et heure de dernière modification du profil | timestamptz | 8 oct. | Obligatoire ; défaut : date courante ; non exploité par l'application |
| 40 | route_steps.address_id | Identifiant de l'adresse de l'étape | uuid | 36 car. | Obligatoire ; clé étrangère vers addresses.id (suppression en cascade) ; unique avec step_order |
| 41 | route_steps.created_at | Date et heure d'enregistrement de l'étape | timestamptz | 8 oct. | Obligatoire ; défaut : date courante |
| 42 | route_steps.direction | Direction à prendre (gauche, droite…) | text | Variable | Facultatif |
| 43 | route_steps.distance | Distance à parcourir pour l'étape | double precision | 8 oct. | Facultatif ; en mètres |
| 44 | route_steps.id | Identifiant de l'étape | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base |
| 45 | route_steps.instruction | Consigne de l'étape | text | Variable | Obligatoire |
| 46 | route_steps.landmark_id | Identifiant du repère associé à l'étape | uuid | 36 car. | Facultatif ; clé étrangère vers landmarks.id (mise à vide si le repère est supprimé) |
| 47 | route_steps.step_order | Numéro d'ordre de l'étape | integer | 4 oct. | Obligatoire ; unique pour une même adresse |
| 48 | share_link_redemptions.id | Identifiant de l'utilisation d'un lien | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base |
| 49 | share_link_redemptions.redeemed_at | Date et heure de la première ouverture du lien par l'utilisateur | timestamptz | 8 oct. | Obligatoire ; défaut : date courante |
| 50 | share_link_redemptions.share_link_id | Identifiant du lien utilisé | uuid | 36 car. | Obligatoire ; clé étrangère vers share_links.id (suppression en cascade) ; unique avec user_id |
| 51 | share_link_redemptions.user_id | Identifiant de l'utilisateur qui a consommé une place | uuid | 36 car. | Obligatoire ; clé étrangère vers le compte de Supabase Auth (suppression en cascade) ; unique avec share_link_id |
| 52 | share_link_uses.id | Identifiant de l'ouverture d'un lien | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base |
| 53 | share_link_uses.share_link_id | Identifiant du lien ouvert | uuid | 36 car. | Obligatoire ; clé étrangère vers share_links.id (suppression en cascade) |
| 54 | share_link_uses.used_at | Date et heure de l'ouverture | timestamptz | 8 oct. | Obligatoire ; défaut : date courante |
| 55 | share_link_uses.used_by | Identifiant de l'utilisateur qui a ouvert le lien | uuid | 36 car. | Facultatif ; clé étrangère vers profiles.id (mise à vide si le profil est supprimé) |
| 56 | share_links.address_id | Identifiant de l'adresse partagée | uuid | 36 car. | Obligatoire ; clé étrangère vers addresses.id (suppression en cascade) |
| 57 | share_links.created_at | Date et heure de création du lien | timestamptz | 8 oct. | Obligatoire ; défaut : date courante |
| 58 | share_links.created_by | Identifiant du créateur du lien | uuid | 36 car. | Obligatoire ; clé étrangère vers profiles.id (suppression en cascade) ; forcé à l'utilisateur connecté |
| 59 | share_links.expires_at | Date et heure d'expiration du lien | timestamptz | 8 oct. | Facultatif : vide = jamais. Calculée par le serveur. Un lien est expiré dès que cette date est passée, quel que soit son statut |
| 60 | share_links.id | Identifiant du lien de partage | uuid | 36 car. | Identifiant (clé primaire) ; généré par la base |
| 61 | share_links.max_uses | Nombre maximal de personnes autorisées | integer | 4 oct. | Facultatif : vide = illimité ; sinon strictement positif (contrôle en base) |
| 62 | share_links.revoked_at | Date et heure de révocation du lien | timestamptz | 8 oct. | Facultatif |
| 63 | share_links.status | État enregistré du lien | link_status_enum | 7 car. | Obligatoire ; valeurs : ACTIVE, EXPIRED, REVOKED ; défaut : ACTIVE. EXPIRED n'est plus écrit : l'expiration se déduit de expires_at |
| 64 | share_links.token | Jeton public du lien | text | 32 car. | Obligatoire ; unique ; 16 octets aléatoires écrits en hexadécimal, générés par la base |

**Unité de la colonne Taille** : « car. » = nombre de caractères. Pour un `uuid`, c'est sa forme textuelle canonique de 36 caractères ; pour le jeton, 32 caractères hexadécimaux ; pour une énumération, la longueur de sa plus longue valeur. « oct. » = taille de stockage PostgreSQL en octets (`integer` 4, `double precision` 8, `timestamptz` 8). « Variable » = type `text`, sans limite : le schéma ne contient aucun `varchar(n)` (S:4-106).

**Colonnes non exploitées par l'application** : `addresses.updated_at`, `profiles.avatar_url`, `profiles.updated_at` (aucune occurrence dans `lib/`, aucun déclencheur de mise à jour), ainsi que toute la table `address_permissions`. [OBSERVÉ]

### 5.4 Énumérations (D:828-845)

| Énumération | Valeur | Signification |
|---|---|---|
| visibility_enum | PUBLIC | Adresse consultable par tout utilisateur connecté |
| | PRIVATE | Adresse consultable directement par son seul propriétaire (valeur par défaut) |
| gps_type_enum | EXACT | La position est le lieu exact (valeur par défaut) |
| | ACCESS_POINT | La position est un point d'accès (entrée, portail) proche du lieu |
| link_status_enum | ACTIVE | Lien utilisable s'il n'est ni expiré ni complet (valeur par défaut) |
| | EXPIRED | Valeur héritée : plus écrite depuis la migration `20261211_000001` ; l'expiration se déduit de `expires_at` |
| | REVOKED | Lien désactivé par son créateur |
| permission_enum | VIEW | Droit de consultation (table non exploitée) |

Côté Dart : `AddressVisibility {public, private}`, `GpsType {exact, accessPoint}`, `ShareLinkStatus {active, expired, revoked}` (`lib/models/address.dart:1-15` ; `share_link.dart:76-100`). [OBSERVÉ]

### 5.5 Sécurité de la base

**Politiques RLS, en français** (D:847-1000 ; état **après** la migration `20261211_000002`, à exécuter par l'étudiant) :

| Table | Qui peut lire | Qui peut créer, modifier ou supprimer |
|---|---|---|
| addresses | Un utilisateur connecté : ses propres adresses et les adresses publiques (et celles pour lesquelles il a une permission dans `address_permissions`, cas jamais créé) | Le propriétaire seulement |
| landmarks, route_steps | Un utilisateur connecté, pour les adresses qu'il peut lire | Le propriétaire de l'adresse |
| favorites | L'utilisateur, ses propres favoris | Ajout : l'utilisateur, pour une adresse qu'il peut lire ; suppression : l'utilisateur |
| profiles | L'utilisateur, son propre profil, et celui des personnes qui ont ouvert ses liens | Modification : l'utilisateur, son propre profil ; insertion : personne (le déclencheur s'en charge) |
| share_links | Le créateur | Le créateur, s'il est propriétaire de l'adresse ; insertion directe interdite (fonction obligatoire) |
| share_link_redemptions, share_link_uses | La personne concernée et le créateur du lien | Personne : seules les fonctions serveur écrivent |
| address_permissions | La personne concernée et le propriétaire | Le propriétaire (jamais utilisé) |

Avant la migration `000002`, la lecture de `addresses`, `landmarks` et `route_steps` était aussi ouverte aux visiteurs non connectés (rôle `public`), et tout utilisateur connecté pouvait lire les profils (nom et e-mail) de tous les comptes.

**Fonctions `SECURITY DEFINER`** (elles s'exécutent avec les droits de leur propriétaire et contournent la RLS après leurs propres contrôles) :

| Fonction | Rôle | Contrôles |
|---|---|---|
| create_share_link(p_address_id, p_max_uses, p_duration_minutes) | Créer un lien | Connexion ; durée entre 1 minute et 1 an ; nombre > 0 ; propriété de l'adresse (D:28-84) |
| redeem_share_link(p_token) | Ouvrir un lien | Connexion ; existence ; révocation ; expiration ; places restantes ; verrou `FOR UPDATE` (D:410-575) |
| revoke_share_link(p_link_id) | Révoquer | Connexion ; créateur du lien (D:581-608) |
| get_my_shared_addresses() | Lister les adresses reçues | Liens d'autrui, actifs, non expirés, déjà ouverts (D:117-168) |
| is_owner, has_address_access, has_permission | Fonctions utilisées par la RLS | Renvoient un booléen (D:313-363) |
| handle_new_user | Fonction du déclencheur de création du profil | — (D:297-307) |
| rls_auto_enable | Activation automatique de la RLS (déclencheur d'événement) | — (D:614-642) |

**Droits d'exécution** (D:645-663) : toutes les fonctions restantes sont exécutables par `anon` et `authenticated`. C'est sans risque : les fonctions du partage vérifient `auth.uid()`, et les fonctions de la RLS ne renvoient qu'un booléen.

**Durcissement réalisé** :
- Migration `20261211_000001` (**exécutée**) : suppression de `get_address_by_token`, `get_shared_address_by_link`, `get_shared_address_full` et `record_share_open`. La première donnait une adresse à partir d'un jeton, sans connexion et sans contrôle de la limite.
- Migration `20261211_000002` (**à exécuter**) : lecture réservée aux utilisateurs connectés, profils protégés.

**Risques restants** : photos servies par URL publique ; sauvegarde dépendant de l'offre Supabase ; RLS à revoir à chaque nouvelle table (voir la section 10).

### 5.6 Stockage des photos (bucket `photos`)

| Élément | Valeur | Source | Statut |
|---|---|---|---|
| Organisation | Un dossier par adresse : `photos/<id_adresse>/cover_<horodatage>.<ext>` (photo de l'adresse) ; `photos/<id_adresse>/<horodatage>.<ext>` (photos des repères) | `address_form_screen.dart:188-190` ; `landmark_form_sheet.dart:160-169` | [OBSERVÉ] |
| Lecture | URL publique (`getPublicUrl`), enregistrée dans `photo_url` | `address_form_screen.dart:194` ; `landmark_form_sheet.dart:172` | [OBSERVÉ] |
| Nettoyage | Ancienne photo supprimée lors d'un remplacement ; dossier entier supprimé avec l'adresse | `core/photo_storage.dart:10-48` | [OBSERVÉ] |
| Règles d'accès du bucket | Non fournies dans `schema_details.md` (politiques `storage.objects`) | — | à fournir par l'étudiant |

### 5.7 Données stockées sur le téléphone (SharedPreferences)

| Clé | Contenu | Source |
|---|---|---|
| `theme_mode` | Thème choisi (clair, sombre, système) | `theme_mode_controller.dart:15` |
| `onboarding_vu` | Visite guidée déjà vue | `lib/core/onboarding.dart:4` |
| `share_open_last_seen_<id>` | Date de la dernière vérification des ouvertures, par compte | `share_notifications.dart:59` |
| `help_feedback_<article>` | Avis « utile / pas utile » sur un article d'aide | `help_article_screen.dart:31` |

Ces données ne font pas partie du modèle métier : ce sont des préférences d'interface ou des marqueurs techniques propres à un appareil. Elles ne sont ni partagées, ni sauvegardées sur le serveur, et leur perte n'affecte aucune adresse. [DÉDUIT]

### 5.8 Script SQL de création (8.1)

Aucun script complet n'existe dans le dépôt. Les 5 premières migrations ne concernent que le partage ; les tables de base ont été créées directement dans Supabase. [OBSERVÉ] Le script de la section 8.1 doit donc être **reconstitué** dans l'ordre suivant, à partir des sources indiquées :

1. extensions (`uuid-ossp` pour `uuid_generate_v4`, `pgcrypto` pour `gen_random_bytes`) ;
2. énumérations (D:828-845) ;
3. tables et contraintes (S:4-106, avec les `ON DELETE` et les `UNIQUE` de D:665-826) ;
4. index unique de `share_link_uses` (`20261021…sql:50-51`) ;
5. fonctions (D:21-643, **sans** les quatre fonctions supprimées) ;
6. déclencheur `on_auth_user_created` (D:1006) ;
7. RLS : `ENABLE ROW LEVEL SECURITY` et politiques (D:847-1000, modifiées par la migration `000002`) ;
8. droits (`REVOKE` / `GRANT`, migrations `20261104_*`).

Pour obtenir le script exact plutôt qu'une reconstitution : `supabase db dump --schema public > docs/references/schema_complet.sql` (Supabase CLI, avec le mot de passe de la base). Ce script sera produit au point 5 (8.1).

---

## 6. Règles de gestion

Les règles de gestion sont les contraintes que l'application doit respecter, par exemple : « une adresse a un seul propriétaire » ou « un lien expiré ne s'ouvre plus ». Chacune est contrôlée soit par la base de données (contrainte, politique RLS ou fonction), soit par l'application, soit par les deux. Un contrôle fait par la base s'applique quel que soit le client qui interroge le serveur ; un contrôle fait seulement par l'application peut être contourné par un appel direct à l'API. Le texte complet et les sources sont dans `docs/uml/03_regles_gestion.md`.

| Thème | Règle | Explication | Lieu de contrôle |
|---|---|---|---|
| Compte | RG1 | E-mail unique et bien formé | Application (format) + Supabase Auth (unicité) |
| | RG2 | Nom obligatoire à l'inscription | Application ; base (`profiles.name` NOT NULL) |
| | RG3 | Mot de passe de 6 caractères au moins, confirmation identique | Application |
| | RG4 | Session ouverte seulement après la saisie du code de confirmation | Supabase Auth |
| | RG5 | Un profil par compte, créé automatiquement | Base (déclencheur) |
| | RG6 | La réinitialisation exige un code ou un lien ; l'écran du nouveau mot de passe est imposé | Supabase Auth + application (routeur) |
| | RG7 | Connexion requise pour tout le reste | Application (routeur) + base (RLS `authenticated`, après `000002`) |
| Adresses | RG8 | Un seul propriétaire : le créateur | Base (FK, RLS d'insertion) |
| | RG9 | Nom obligatoire | Application + base (NOT NULL) |
| | RG10 | Position obligatoire, bornes de latitude et de longitude | Application + base (NOT NULL, CHECK) |
| | RG11 | Visibilité publique ou privée, privée par défaut | Base (enum, défaut) |
| | RG12 | Lieu exact ou point d'accès, exact par défaut | Base (enum, défaut) |
| | RG13 | Une photo au plus, ancienne photo supprimée | Application |
| | RG14 | Modification, suppression, partage et chemin réservés au propriétaire | Application (boutons masqués) + base (RLS) |
| | RG15 | Suppression définitive et en cascade | Base (ON DELETE CASCADE) + application (photos) |
| | RG16 | Adresse publique lisible par tous les connectés ; adresse privée par son propriétaire, ou par lien | Base (RLS, fonctions) |
| | RG17 | Capture d'écran bloquée pour l'adresse privée d'autrui | Application (Android) |
| Repères | RG18 | Un repère appartient à une adresse | Base (FK) |
| | RG19 | Nom obligatoire | Application + base |
| | RG20 | Position facultative, coordonnées ensemble et bornées | **Application seulement** |
| | RG21 | Confirmation au-delà de 5 km | Application |
| | RG22 | Rang suivant à la création, conservé à la modification | Application |
| Étapes | RG23 | Une étape appartient à une adresse | Base (FK) |
| | RG24 | Consigne obligatoire ; numéro = plus grand + 1 ; numéro unique par adresse | Application + base (UNIQUE) |
| | RG25 | Au plus un repère, de la même adresse ; conservée si le repère disparaît | Application (choix) + base (SET NULL) |
| Favoris et recherche | RG26 | Favori possible sur une adresse lisible ; aucun droit conféré | Base (RLS) |
| | RG27 | Un favori unique par couple utilisateur–adresse | Base (UNIQUE) |
| | RG28 | Recherche par nom, localité ou repère, dans trois périmètres | Application |
| Itinéraire | RG29 | Itinéraire en voiture, de la position actuelle à l'adresse | Application (OSRM) |
| | RG30 | Repères positionnés, dans l'ordre, filtrés (30 m), 8 au plus | Application |
| | RG31 | Trajet direct si le trajet par les repères échoue | Application |
| | RG32 | Seuils du guidage : 25 m, 30 m, recalcul au-delà de 60 m toutes les 15 s au plus | Application |
| | RG33 | 9 repères au plus vers Google Maps | Application |
| Partage | RG34 | Seul le propriétaire crée un lien ; créateur forcé | Base (fonction + RLS) |
| | RG35 | Durées proposées ; expiration calculée par le serveur ; de 1 minute à 1 an | Application (choix) + base (fonction) |
| | RG36 | 1, 3, 5 personnes ou illimité ; nombre > 0 | Application (choix) + base (CHECK) |
| | RG37 | Lien utilisable s'il n'est ni révoqué, ni expiré, ni complet ; expiration déduite de la date | Base (fonctions) + application (affichage) |
| | RG38 | Ouverture refusée sans connexion, ou si le lien est inconnu, révoqué, expiré ou complet | Base (fonction) + application (routeur) |
| | RG39 | Une place par personne ; réouverture gratuite ; propriétaire gratuit ; pas de dépassement simultané | Base (UNIQUE, verrou) |
| | RG40 | Révocation par le créateur, définitive | Base (fonction) |
| | RG41 | « Partagées avec moi » : liens valides d'autrui déjà ouverts | Base (fonction) |
| | RG42 | Notification des ouvertures au propriétaire, à la connexion | Application (lecture autorisée par la RLS) |
| | RG43 | Forme du lien `…/a/<jeton de 32 caractères>` | Application + base (défaut du jeton) |

---

## 7. Architecture (6.1 et 7.2)

L'application suit une architecture **client riche + Backend-as-a-Service**. Le téléphone porte toute l'interface et l'essentiel de la logique ; il dialogue directement avec Supabase, qui fournit la base de données, l'authentification, le stockage et le temps réel, sans serveur applicatif écrit spécialement pour le projet. Les règles sensibles (droits d'accès, partage) sont placées dans la base, là où le client ne peut pas les contourner.

### 7.1 Couches et correspondance BCE

| Couche | Rôle | Dossiers | Correspondance BCE | Statut |
|---|---|---|---|---|
| Présentation | Écrans, feuilles modales, composants visuels | `lib/features/*/…Screen`, `…Sheet`, `lib/ui/`, `lib/widgets/` | Dialogue | [OBSERVÉ] |
| Logique applicative | Classes d'état des écrans (`_…State`), qui appellent directement Supabase ; services communs | `lib/features/*/_…State`, `lib/core/`, `lib/services/` | Contrôle | [OBSERVÉ] |
| Modèles | Classes de données sérialisées depuis ou vers JSON | `lib/models/` | Entité (côté client) | [OBSERVÉ] |
| Serveur (BaaS) | API REST, RPC, authentification, stockage, temps réel | Supabase Cloud | — | [OBSERVÉ] |
| Données et règles serveur | Tables, contraintes, RLS, fonctions PL/pgSQL, déclencheur | PostgreSQL (S, D) ; `supabase/migrations/` | Entité (persistance) et contrôle serveur | [OBSERVÉ] |

Il n'existe **pas** de couche « repository » ni de contrôleur séparé : les écrans appellent `supabase.from(...)` et `supabase.rpc(...)` depuis leur classe d'état. Seuls quelques accès sont factorisés dans `lib/core/` (favoris, liens, partage, photos). [OBSERVÉ] (`grep -rniE "repository" lib` sans résultat)

### 7.2 Arborescence commentée de `lib/`

```text
lib/                               90 fichiers Dart, 20 666 lignes (branche corrections-memoire)
├── main.dart                      Démarrage : Supabase, liens entrants, thème, gestion des erreurs
├── core/                          Noyau (contrôles partagés)
│   ├── router.dart                Routes go_router et garde d'authentification
│   ├── supabase_client.dart       Initialisation de Supabase
│   ├── favorites.dart             Favoris
│   ├── share_links.dart           Liens et leur utilisation
│   ├── shared_with_me.dart        Appels à redeem_share_link et get_my_shared_addresses
│   ├── share_notifications.dart   Notification au propriétaire
│   ├── address_actions.dart       Suppression d'une adresse
│   ├── photo_storage.dart         Nettoyage du bucket photos
│   ├── photo_picker_service.dart  Appareil photo, galerie, autorisation
│   ├── route_service.dart         OSRM et sélection des repères de passage
│   ├── navigation_launcher.dart   Google Maps
│   ├── screen_security.dart       Blocage des captures (Android)
│   └── theme/                     Couleurs, espacements, thème persistant
├── features/                      Un dossier par famille fonctionnelle
│   ├── auth/  welcome/  home/  address_create/  address_detail/
│   ├── navigation/  search/  favorites/  share/  help/
├── models/                        address, landmark, route_step, share_link, shared_address
├── services/                      google_auth_service.dart
├── ui/                            Composants communs (cartes, boutons, états, menus)
└── widgets/                       Carte, marqueurs, sélecteur de position
```

### 7.3 Flux de données

| Flux | Chemin | Protocole | Exemple de code |
|---|---|---|---|
| Lecture et écriture des données | écran → `supabase.from(table)` → PostgREST → PostgreSQL (filtré par la RLS) | HTTPS (REST) | `address_form_screen.dart:250-254` |
| Règles du partage | écran → `supabase.rpc(fonction)` → fonction PL/pgSQL `SECURITY DEFINER` | HTTPS (RPC) | `share_link_sheet.dart:93-99` ; `core/shared_with_me.dart:86-89` |
| Liste en temps réel | `supabase.from('addresses').stream()` → Realtime | WSS | `home_screen.dart:36-39` |
| Photos | `supabase.storage.from('photos').uploadBinary` / `getPublicUrl` | HTTPS | `address_form_screen.dart:191-194` |
| Itinéraire | `RouteService.getRoute` / `getRouteVia` → OSRM | HTTPS, délai de 15 s | `route_service.dart:372-410` |
| Carte | flutter_map → tuiles MapTiler | HTTPS | `carte_widget.dart:96` |

### 7.4 Authentification et session

- Supabase Auth délivre un **jeton JWT** d'accès et un jeton de rafraîchissement, conservés par le SDK et joints à chaque requête ; la RLS lit l'identité dans ce jeton (`auth.uid()`). [OBSERVÉ] (`supabase_client.dart` ; D)
- Au démarrage, une session expirée est renouvelée, ou fermée si le renouvellement échoue (`main.dart:116-124`).
- Le routeur redirige selon l'état de la session (`router.dart:160-213`). Il distingue une vraie connexion (`signedIn`) d'une restauration de session (`initialSession`) pour ne pas déplacer l'utilisateur sans raison (`router.dart:227-232`).
- La réinitialisation du mot de passe utilise le flux « implicit » pour qu'un lien ouvert dans un autre navigateur fonctionne (`supabase_client.dart`, commentaire de `authFlowType`).

### 7.5 Liens profonds

| Lien | Usage | Source |
|---|---|---|
| `https://mampionona-rakotovao.github.io/a/<jeton>` | Lien de partage (App Link Android, `autoVerify`) | `AndroidManifest.xml:56-64` |
| `carnetadresses://a/<jeton>` | Lien de secours (pages web, Messenger) | `AndroidManifest.xml:68-73` |
| `carnetadresses://reset-password` | Retour du lien de réinitialisation | `AndroidManifest.xml:46-51` |

L'application lit le lien de lancement avant d'afficher le premier écran, puis écoute les liens reçus pendant son fonctionnement (`main.dart:129-149` ; `router.dart:84-124`). L'ouverture directe par le lien `https` suppose que le domaine publie `/.well-known/assetlinks.json` (question Q7, encore ouverte).

### 7.6 Schéma d'architecture

PlantUML : `docs/uml/plantuml/07_architecture.puml` ; rendu vérifié : `docs/uml/rendu/07_architecture.png`.

### TEXTE MÉMOIRE (6.1)

L'application repose sur une architecture client-serveur de type « client riche et Backend-as-a-Service ». Le client, développé avec Flutter et installé sur le smartphone, porte l'interface et la logique applicative. Le serveur est fourni par la plateforme Supabase, qui met à disposition une base PostgreSQL, une interface de programmation REST, un service d'authentification, un espace de stockage de fichiers et la diffusion des modifications en temps réel. Ce choix évite de développer et d'héberger un serveur applicatif. Les règles sensibles ne sont pas pour autant confiées au client : les droits d'accès sont exprimés par des politiques de sécurité par ligne, et les opérations de partage sont réalisées par des fonctions exécutées dans la base. L'application suit la logique dialogue, contrôle et entité : les écrans jouent le rôle de dialogues, leurs classes d'état et les services communs celui de contrôles, et les modèles de données ainsi que les tables celui d'entités. La Figure X présente cette architecture.

### TEXTE MÉMOIRE (7.2)

Le code de l'application est organisé par familles fonctionnelles. Le dossier `features` regroupe un sous-dossier par domaine (authentification, adresses, repères et étapes, recherche, favoris, partage, navigation, aide). Le dossier `core` rassemble les éléments partagés : le routeur et sa garde d'authentification, l'accès à Supabase, les services d'itinéraire, de photos et de sécurité d'affichage. Les dossiers `models`, `ui` et `widgets` contiennent respectivement les classes de données, les composants d'interface communs et les composants cartographiques. Les évolutions de la base de données sont conservées sous forme de migrations SQL dans le dossier `supabase/migrations`.

---

## 8. Installation et configuration (7.1)

Cette section donne les étapes pour reproduire l'environnement : installer les outils, préparer le serveur Supabase, configurer la carte, puis construire et signer l'application. Aucune clé n'y figure.

| N° | Étape | Commande ou écran | Source |
|---|---|---|---|
| 1 | Installer Flutter (canal stable) et l'ajouter au `PATH` | archive Flutter ; `flutter doctor` | `.metadata` |
| 2 | Installer Android Studio, le SDK Android (API 36) et accepter les licences | `flutter doctor --android-licenses` | `FlutterExtension.kt` |
| 3 | Récupérer le code et les dépendances | `git clone …` ; `flutter pub get` | `README.md:126-129` |
| 4 | Créer un projet Supabase | supabase.com → New project | — |
| 5 | Créer la structure de la base | Éditeur SQL : exécuter le script de 8.1 (énumérations, tables, fonctions, déclencheur, RLS), puis les migrations `20261211_000001` et `000002` | section 5.8 |
| 6 | Créer le bucket `photos` (public) et ses règles d'accès | Storage → New bucket | section 5.6 |
| 7 | Activer l'authentification par e-mail avec confirmation ; mettre le code `{{ .Token }}` dans les modèles d'e-mail ; autoriser l'URL de retour `carnetadresses://reset-password` | Authentication → Providers, Email Templates, URL Configuration | `auth_screen.dart:115-148` |
| 8 | Activer Google : créer les identifiants OAuth (client web et client Android avec l'empreinte SHA-1) dans Google Cloud, puis les saisir dans Supabase | Authentication → Providers → Google | `google_auth_service.dart:4` |
| 9 | Reporter l'URL et la clé publique du projet dans `initSupabase()` | `lib/core/supabase_client.dart` | — |
| 10 | Configurer MapTiler | `cp dart_defines.example.json dart_defines.json`, puis renseigner `MAPTILER_KEY` (fichier ignoré par Git) | `README.md:96-122` |
| 11 | Lancer en développement | `flutter run --dart-define-from-file=dart_defines.json` | `README.md:128` |
| 12 | Créer la clé de signature (hors du dépôt) et `android/key.properties` | `keytool -genkey …` ; voir `docs/memoire/tests_manuels_et_signature.md` | `android/key.properties.example` |
| 13 | Construire l'APK signé | `flutter build apk --release --dart-define-from-file=dart_defines.json` → `build/app/outputs/flutter-apk/` | `README.md:137-140` |
| 14 | Vérifier la qualité | `flutter analyze` ; `flutter test` | `README.md:192-195` |

---

## 9. Qualité et tests

Cette section présente les vérifications automatiques du projet : l'analyse statique, qui détecte les erreurs et les mauvaises pratiques sans exécuter le code, et les tests unitaires et de widgets, qui exécutent des parties de l'application et comparent le résultat à l'attendu.

### 9.1 Tests existants (15 fichiers, 110 tests déclarés)

| Fichier | Nombre | Ce qui est vérifié |
|---|---|---|
| `app_background_test.dart` | 10 | Fonds dessinés : images de référence (goldens), déterminisme, performances, accessibilité |
| `app_bottom_nav_test.dart` | 12 | Barre d'onglets : images de référence (3 à 5 onglets), badge, appui, ancrage |
| `app_scaffold_tabs_test.dart` | 2 | Onglet actif selon la route |
| `confirmation_sortie_test.dart` | 8 | Confirmation « Quitter l'application ? » |
| `help_navigation_test.dart` | 7 | Navigation depuis l'aide, article ou catégorie inconnus |
| `help_search_test.dart` | 8 | Recherche dans l'aide (accents, pluriels, fautes) |
| `landmark_via_widgets_test.dart` | 3 | Repère sans position, effacement de la position |
| `navigation_menu_test.dart` | 4 | Libellés des onglets, menu ⋮ |
| `photo_picker_service_test.dart` | 7 | Autorisation de l'appareil photo, repli sur la galerie |
| `router_redirect_test.dart` | 16 | Redirections du routeur (connexion, lien en attente, réinitialisation) |
| `route_service_test.dart` | 13 | URL OSRM, analyse des réponses, sélection des repères |
| `route_step_order_test.dart` | 4 | Numéro d'une nouvelle étape (RG24), ajouté sur la branche |
| `screen_security_test.dart` | 12 | Compteur de la protection des captures |
| `welcome_share_links_test.dart` | 3 | Règle du lien actif (RG37) |
| `widget_test.dart` | 1 | Test minimal |

Le nombre de tests déclarés (110) diffère du nombre exécuté (124), car certains tests sont générés en boucle (par exemple un test par style de fond).

### 9.2 Résultats (11/12/2026, branche `corrections-memoire`)

- `flutter analyze` : **22 remarques, aucune erreur** (1 avertissement : `_webRedirectFallback` inutilisé dans `google_sign_in_button.dart:12` ; 21 informations : `const`, API dépréciées, `BuildContext` après `await`). [OBSERVÉ]
- `flutter test` : **124 tests, 114 réussis, 10 en échec**. Les 10 échecs sont tous dans `app_bottom_nav_test.dart` (images de référence et mise en page de la barre d'onglets). Ils existent sans les modifications de la branche ; ils proviennent d'un écart de rendu ou de dimensions, pas d'une fonction métier. [OBSERVÉ]

### 9.3 Statistiques

| Indicateur | Valeur | Méthode |
|---|---|---|
| Fichiers Dart dans `lib/` | 90 | `find lib -name '*.dart'` |
| Lignes de code dans `lib/` (lignes vides et commentaires compris) | 20 666 | `wc -l` |
| Fichiers de test / lignes de test | 15 / 2 910 | `find test` |
| Écrans (`…Screen`) | 18 | `grep class …Screen` |
| Routes déclarées | 18 | `router.dart:257-408` |
| Tables de la base | 9 (dont 1 non exploitée) + `auth.users` | S |
| Fonctions SQL | 9 après la migration `000001` (13 avant) | D |
| Politiques RLS | 19 (avant la migration 000002 ; 19 après, une remplacée) | D:847-1000 |
| Commits | 70 (`main`) | `git log` |
| Articles d'aide | 62 | `help_content.dart` |

---

## 10. Limites et perspectives (conclusion)

Cette section dresse le bilan honnête de l'application : ce qui a été corrigé, ce qui reste perfectible et ce qui pourrait être ajouté.

| N° | Limite ou anomalie | État | Source |
|---|---|---|---|
| 1 | Numéro d'une nouvelle étape en conflit après une suppression intermédiaire | **Corrigé** (branche) | `lib/models/route_step.dart` |
| 2 | Création du profil redondante et refusée (`ensureProfile`) | **Corrigé** (branche) | `supabase_client.dart` |
| 3 | Fonction ancienne lisible sans connexion (`get_address_by_token`) | **Corrigé** (migration 000001 exécutée) | D:87-111 |
| 4 | Adresses publiques lisibles sans compte ; e-mails de tous les profils lisibles | **Corrigé par la migration 000002** (à exécuter) | D:880-943 |
| 5 | APK de diffusion signé avec la clé de débogage | **Préparé** (clé à créer) | `build.gradle.kts` |
| 6 | Photos des adresses privées accessibles par URL publique | **Non corrigé** (perspective) | `address_form_screen.dart:194` |
| 7 | Modification d'adresse refusée par la base sans message | Non corrigé | `address_form_screen.dart:226-229` |
| 8 | Si l'envoi de la photo échoue après l'enregistrement de l'adresse, une nouvelle validation crée un doublon | Non corrigé | `address_form_screen.dart:250-268` |
| 9 | Itinéraire en voiture seulement ; OSRM public sans garantie de disponibilité | Limite | `route_service.dart:160` |
| 10 | Pas de mode hors ligne | Limite | — |
| 11 | Suppression de compte non proposée | Limite | aucune fonction dans `lib/` |
| 12 | iOS : liens profonds non configurés | Limite | `ios/Runner/Info.plist` |
| 13 | Code mort : filtre « Partagées avec moi », écran `/share/open`, `AppSkeleton`, `_webRedirectFallback`, `flutter_riverpod` | À nettoyer | section 4.1 |
| 14 | 10 tests d'interface en échec | À mettre à jour (images de référence) | `app_bottom_nav_test.dart` |
| 15 | Identifiant Android `com.example.…` | À changer avant une publication | `build.gradle.kts:19` |

**Perspectives** (indices dans le code ; aucun `TODO` ou `FIXME` ne subsiste dans `lib/`) :
- photos privées servies par URL signées ;
- table `address_permissions` déjà présente, qui permettrait un partage permanent nominatif ;
- itinéraires à pied ;
- mode hors ligne (cache des adresses) ;
- suppression de compte ;
- réordonnancement des étapes ;
- publication sur le Play Store, avec la clé de signature dédiée.

### TEXTE MÉMOIRE : conclusion générale

Ce stage effectué au sein de la société Orion Sarl a permis de concevoir et de réaliser une application mobile qui répond à un besoin concret : retrouver un lieu dans une zone dépourvue d'adressage normalisé. L'application décrit chaque lieu par sa position, ses photos, ses repères visibles et les étapes de son chemin d'accès. Elle calcule un itinéraire qui passe par ces repères, guide l'utilisateur jusqu'à destination et permet de partager une adresse au moyen d'un lien dont la durée et le nombre de bénéficiaires sont maîtrisés.

La démarche fondée sur UML et le Processus Unifié a structuré le travail, de l'expression des besoins sous forme de cas d'utilisation jusqu'à la conception détaillée. Le choix de Flutter et de Supabase a permis de livrer une application Android complète, dont les règles de sécurité sont placées dans la base de données. La vérification croisée du code et de la base a en outre conduit à corriger plusieurs anomalies et à renforcer la protection des données.

Ce stage a été l'occasion de mettre en pratique les connaissances acquises à l'École Nationale d'Informatique et de découvrir les exigences d'un projet réel. Plusieurs évolutions sont envisageables : protéger les photos des adresses privées par des liens signés, proposer des itinéraires à pied, permettre une consultation hors ligne et publier l'application sur une boutique d'applications.

---

## 11. Diagrammes à tracer dans Visual Paradigm

Ce tableau liste tous les diagrammes du mémoire, dans l'ordre du canevas, avec le fichier qui donne leur spécification (éléments, relations, PlantUML et légende). Les rendus PNG de `docs/uml/rendu/` servent de modèle visuel.

| Section | Diagramme | Cas | Éléments principaux | Spécification | État |
|---|---|---|---|---|---|
| 3.5 | Diagramme de Gantt | — | 17 tâches (section 2.5) | `docs/description_projet.md` § 2.5 | À faire (GanttProject) |
| 5.4.1 | Diagramme de contexte | — | Système et 9 acteurs | `docs/uml/04_1_dcu.md` § 2 | Spécifié |
| 5.4.1 | Diagramme de packages des CU | — | 7 packages et acteurs | `04_1_dcu.md` § 3 | Spécifié |
| 5.4.1 | DCU global | CU01-CU20 | 4 acteurs principaux, 5 secondaires, include et extend | `04_1_dcu.md` § 4 et § 7 | Spécifié |
| 5.4.1 | DCU par package (7) | par package | — | `04_1_dcu.md` § 5 | Spécifié |
| 5.4.4 | DSS du corps du mémoire (8) | CU02, 04, 07, 08, 12, 13, 15, 17 | Système en boîte noire, fragments | `docs/uml/04_4_dss/CUxx.md` | Spécifié |
| 5.4.4 | Diagramme d'activités | CU08 | Ajouter, modifier, supprimer | `04_4_dss/CU08.md` | Spécifié |
| Annexe | DSS (12) | CU01, 03, 05, 06, 09, 10, 11, 14, 16, 18, 19, 20 | — | `04_4_dss/CUxx.md` | Spécifié |
| 5.6 | Modèle du domaine | — | 7 classes, 3 énumérations, 2 classes-associations | `docs/uml/06_modele_domaine.md` | Spécifié |
| 5.6 (passage vers 6) | Classes participantes (8) | cas prioritaires | Dialogue, contrôle, entité | `docs/uml/06b_classes_participantes/CUxx.md` | Spécifié |
| 6.1 | Schéma d'architecture | — | Couches, Supabase, services externes | `docs/uml/plantuml/07_architecture.puml` | Spécifié (rendu PlantUML) |
| 6.2 | DSC (8) | cas prioritaires | Objets réels, méthodes, activations | — | À faire (CU04 en pilote) |
| 6.3 | DCC par cas (8) | cas prioritaires | Classes Dart, visibilités, signatures | — | À faire |
| 6.4 | DCC global | — | Fusion (vue des entités et vue par couche si nécessaire) | — | À faire |
| 6.5 | Diagramme de paquetage | — | Dossiers de `lib/`, dépendances | — | À faire |
| 6.6 | Diagramme de déploiement | — | Téléphone, Supabase, OSRM, MapTiler, Google, GitHub Pages si Q7 = oui | — | À faire (attend Q7) |

**Nombre total** : 61 diagrammes environ.
- Déjà spécifiés : 41 (10 diagrammes de cas d'utilisation, 20 DSS, 1 diagramme d'activités, 1 modèle du domaine, 8 classes participantes, 1 schéma d'architecture).
- À produire : 20 (8 DSC, 8 DCC, 1 DCC global, éventuellement 2 vues, 1 paquetage, 1 déploiement, 1 Gantt).

**Ordre conseillé pour les tracer** :
1. DCU global, puis les DCU par package, le diagramme de contexte et le diagramme de packages ;
2. les 8 DSS du corps du mémoire et le diagramme d'activités ;
3. le modèle du domaine ;
4. les 8 diagrammes de classes participantes ;
5. pour chaque cas prioritaire, le DSC puis le DCC (en commençant par CU04) ;
6. le DCC global ;
7. le diagramme de paquetage ;
8. le diagramme de déploiement et le schéma d'architecture ;
9. les 12 DSS de l'annexe ;
10. le diagramme de Gantt.

Cet ordre suit la logique du cours : chaque diagramme réutilise les noms déjà validés dans les précédents.

---

## 12. Glossaire et mots-clés

| Terme | Définition |
|---|---|
| API REST | Interface de programmation qui expose des données par des requêtes HTTP standard. |
| APK | Fichier d'installation d'une application Android. |
| BaaS (Backend-as-a-Service) | Service en ligne qui fournit les fonctions d'un serveur (base de données, authentification, stockage) sans serveur à développer. |
| Bucket | Espace de stockage de fichiers dans Supabase Storage. |
| Déclencheur (trigger) | Fonction exécutée automatiquement par la base lors d'un événement, par exemple une insertion. |
| Destinataire | Utilisateur qui ouvre le lien de partage d'un autre utilisateur. |
| Étape | Instruction ordonnée du chemin d'accès à une adresse (consigne, distance, direction). |
| Guidage | Accompagnement en temps réel de l'utilisateur jusqu'à la destination, à partir de sa position GPS. |
| Jeton | Chaîne aléatoire de 32 caractères hexadécimaux qui identifie un lien de partage. |
| JWT (JSON Web Token) | Jeton signé qui prouve l'identité de l'utilisateur à chaque requête. |
| Lien de partage | URL temporaire qui donne accès à une adresse en lecture seule, avec une durée et un nombre de personnes limités. |
| Lien profond (deep link) | Lien qui ouvre directement un écran précis d'une application. |
| OSRM | Moteur libre de calcul d'itinéraires routiers. |
| OTP (One-Time Password) | Code à usage unique envoyé par e-mail. |
| PL/pgSQL | Langage procédural de PostgreSQL. |
| Point d'accès | Position qui désigne l'entrée d'un lieu plutôt que le lieu lui-même. |
| Propriétaire | Utilisateur qui a créé une adresse. |
| Repère | Élément visible (boutique, arbre, portail) qui aide à retrouver un lieu. |
| RLS (Row Level Security) | Mécanisme de PostgreSQL qui filtre les lignes accessibles selon l'utilisateur. |
| RPC (Remote Procedure Call) | Appel, depuis l'application, d'une fonction exécutée par la base. |
| SECURITY DEFINER | Fonction exécutée avec les droits de son propriétaire et non avec ceux de l'appelant. |
| Tuile | Petite image carrée qui compose une carte affichée à l'écran. |

**Mots-clés** (triés par ordre alphabétique) : application mobile ; Flutter ; géolocalisation ; itinéraire ; partage de lien ; point de repère ; Supabase.

**Keywords** : Flutter ; geolocation ; landmark ; link sharing ; mobile application ; route planning ; Supabase.

**Proposition de résumé (environ 150 mots)**

Dans de nombreux quartiers de Toliara, l'absence d'adressage normalisé rend difficile la localisation d'un lieu, qui est le plus souvent décrit par des repères visibles. Pour répondre à ce besoin de la société Orion Sarl, une application mobile a été conçue avec le langage UML et le Processus Unifié, puis réalisée avec Flutter et Supabase. L'application enregistre chaque lieu avec sa position GPS, ses photos, ses points de repère et les étapes de son chemin d'accès. Elle calcule un itinéraire qui passe par ces repères, guide l'utilisateur jusqu'à la destination et permet de partager une adresse au moyen d'un lien temporaire, dont la durée et le nombre de bénéficiaires sont contrôlés par la base de données. La sécurité repose sur l'authentification et sur des politiques d'accès définies dans PostgreSQL. L'application, livrée sur Android, facilite les livraisons, les visites chez les clients et l'accès aux chantiers.

**Proposition d'abstract**

In many districts of Toliara, the lack of a standard addressing system makes places hard to find; they are usually described by visible landmarks. To meet this need expressed by Orion Sarl, a mobile application was designed with UML and the Unified Process, then built with Flutter and Supabase. The application records each place with its GPS position, photos, landmarks and access steps. It computes a route through these landmarks, guides the user to the destination and allows an address to be shared through a temporary link whose duration and number of recipients are controlled by the database. Security relies on authentication and on access policies defined in PostgreSQL. Delivered on Android, the application makes deliveries, customer visits and access to construction sites easier.

---

## 13. Questions pour l'étudiant

| N° | Question | Section du canevas |
|---|---|---|
| 1 | Comment Orion Sarl décrit-elle et transmet-elle aujourd'hui l'emplacement d'un client ou d'un chantier (appels, croquis, WhatsApp…) ? Qui est concerné ? | 4.1.1 |
| 2 | Quels matériels et logiciels l'entreprise utilise-t-elle (téléphones des livreurs, ordinateurs, outils de cartographie) ? | 4.1.2 |
| 3 | Quelles sont les dates exactes du stage ? Les commits vont du 23/09 au 09/12/2026, alors que le brouillon annonce septembre à novembre. | 3.5, page de garde |
| 4 | Noms, titres et fonctions de l'encadreur professionnel et de l'encadreur pédagogique ; composition du jury ; date de soutenance. | Page de garde, remerciements |
| 5 | L'application a-t-elle été testée par de vrais livreurs ou techniciens ? Combien de comptes et d'adresses réels ? | 8.3, conclusion |
| 6 | Q7 : le site GitHub Pages publie-t-il `/.well-known/assetlinks.json` et une page `/a/<jeton>` ? | 6.6 |
| 7 | Q11 : le même projet Supabase sert-il au développement et à la production ? | 6.6 |
| 8 | Quelles sont les règles d'accès du bucket `photos` dans Supabase (Storage → Policies) ? | 5.5, 5.6 |
| 9 | La migration `20261211_000002` a-t-elle été exécutée, et les tests manuels réussis ? | 5.5, 9 |
| 10 | Décision sur CU01 : 9ᵉ cas à chaîne complète, ou priorité ramenée à moyenne ? | 5.4.3 |
| 11 | Faut-il garder `address_permissions` dans le dictionnaire du mémoire (version de ce document) ou l'exclure (version de `docs/uml/02_…`) ? | 5.2 |
| 12 | Les diagrammes définitifs seront-ils tracés dans Visual Paradigm (comme l'annonce le brouillon) ou restera-t-il des figures PlantUML ? | 3.3.3, 4.3.2.6 |
| 13 | Version exacte d'Android Studio et du téléphone de test (modèle, version d'Android). | 3.3 |

---

## 14. Incohérences relevées

| N° | Entre | Constat | Version juste |
|---|---|---|---|
| 1 | `docs/uml/` et le brouillon | Les fichiers `docs/uml/` numérotent à partir du Tableau 1 et de la Figure 1, alors que le chapitre 5 du mémoire doit commencer au **Tableau 16** et à la **Figure 4** (les chapitres 1 à 5.1 en contiennent déjà). | Le brouillon (numérotation continue) : à corriger en phase 3. |
| 2 | Dans `docs/uml/` | 5.5 utilise les Tableaux 27, 28 et 31, et 5.6 les Tableaux 29 et 30 : le Tableau 31 apparaît avant les Tableaux 29 et 30. | À renuméroter en phase 3. |
| 3 | Ce document et `docs/uml/02_dictionnaire_donnees.md` | 64 données ici (avec `address_permissions`) contre 58 dans `02_…`. | Ce document, conformément à la demande ; question n° 11. |
| 4 | `docs/uml/04_3_priorisation.md` | CU01 obtient 7 (priorité haute) sans faire partie des 8 cas à chaîne complète. | En attente de la décision de l'étudiant (question n° 10). |
| 5 | `docs/uml/04_2_fiches_cu.md` (sources de CU01) | La note dit qu'`ensureProfile()` « tente aussi un upsert ». Cette fonction est supprimée sur la branche `corrections-memoire`. | La branche : la note est à mettre à jour après le commit. |
| 6 | `docs/uml/00_inventaire.md` (sections 1 et 2) | Les références `supabase_client.dart:36-49` et `:38` correspondent à `main` ; sur la branche, l'URL est à la ligne 12. | Les deux sont justes selon la branche ; à harmoniser après le commit. |
| 7 | Brouillon (5.1, Tableau 17) | Phases d'UP dites « successives », mais périodes qui se chevauchent. | À corriger dans le brouillon (audit, écart n° 16). |
| 8 | Brouillon (3.3.3, 4.3.2.6) et ses figures | Visual Paradigm annoncé ; figures produites avec PlantUML 1.2026.9beta4. | À aligner (question n° 12). |
| 9 | Brouillon (CV, § 41) et Git | Stage de septembre à novembre 2026 ; commits jusqu'au 09/12/2026. | À préciser (question n° 3). |
| 10 | Brouillon (3.2, 3.4) | « Notifié lorsqu'une adresse **privée** est ouverte » ; la notification concerne tout lien, quelle que soit la visibilité de l'adresse. | Le code (RG42). |
| 11 | Brouillon (introduction, § 71) | « Tests unitaires, d'intégration et de validation » ; le dépôt ne contient que des tests unitaires et de widgets. | Le code. |
| 12 | Brouillon (5.3) et `docs/uml/03_regles_gestion.md` | RG1 à RG36 avec un contenu différent (par exemple RG10, RG30, RG32 fausses) ; les commentaires du code renvoient désormais à RG1-RG43. | `docs/uml/03_regles_gestion.md`. |
| 13 | Brouillon (5.4) et `docs/uml/` | 12 cas aux noms différents (« Gérer ses adresses », « Définir la position GPS », « Se connecter avec Google »…) contre CU01-CU20. | `docs/uml/` (détail dans `docs/memoire/audit_memoire.md`). |
| 14 | `FONCTIONNALITES.md` (racine) et le code | `applicationId com.pokanel.carnet`, numéros de ligne dépassés ; le code contient `com.example.carnet_adresses_repere`. | Le code ; ce fichier ne doit pas servir de source. |
| 15 | Brouillon (4.1.2) | « Deux catégories » suivies de cinq éléments. | Correction proposée dans l'audit. |
