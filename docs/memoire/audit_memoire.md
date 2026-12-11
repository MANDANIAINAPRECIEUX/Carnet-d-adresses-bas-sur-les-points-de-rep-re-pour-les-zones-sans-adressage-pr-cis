# Audit du brouillon de mémoire (`docs/references/RAPPORT DE STAGE.docx`)

> **Document de travail pour l'étudiant.** Le fichier `.docx` n'a pas été modifié. Les corrections sont à reporter à la main dans Word.
> **Méthode de lecture** : le texte a été extrait paragraphe par paragraphe (1 149 paragraphes, numérotés ici « § n »), et les 26 images ont été extraites. Les images 11 à 26 contiennent leur source PlantUML dans leurs métadonnées ; cette source a été lue avec `plantuml -metadata`, ce qui donne les noms exacts des classes et des messages. Les images 8 à 10 n'ont pas de métadonnées : la figure 8 a été lue à l'œil, et les figures 9 et 10 sont **illisibles** (texte noyé dans un bruit graphique).
> **Références comparées** : le canevas (`CANEVAS-L3-M2-ENI-2025-2026.pdf`), le cours (`l3UMLSlide2026.pptx`), le code (`lib/`) et le schéma réel (`docs/references/schema.sql` = S, `schema_details.md` = D).

---

## Résumé

| Thème | Constat |
|---|---|
| Chapitres 1 à 4 | **Conservés** (décision 1.1), avec des corrections de forme : numérotation des tableaux et figures, pronoms, fautes, texte oublié (section c). |
| 5.1 Méthode (UP) | **Conservée**. Une incohérence est à corriger : les phases sont dites « successives » mais leurs périodes se chevauchent. |
| 5.2 à 5.4.4 | **À remplacer** par les fichiers `docs/uml/` : erreurs de fond (section a). Le barème de priorisation est conservé et appliqué aux 20 cas. |
| 5.5, 5.6 | **Absentes** du brouillon → `docs/uml/05_…`, `06_…`, `06b_…`. |
| Chapitre 6 | Présent seulement sous forme d'images sans texte (DCC par cas, DCC global, déploiement), avec des classes et méthodes inexistantes dans le code → **à remplacer** (6.1 à 6.6 restent à produire, après le point d'arrêt 1). |
| Partie III, conclusion, pièces liminaires et finales | **Absentes** (section d). |
| Outil de modélisation | Le Tableau « Moyens logiciels » (§ 289-291) et le Tableau « Outils choisis » (§ 487-489) annoncent **Visual Paradigm CE 18.1**. Or les métadonnées des images 11 à 26 indiquent **PlantUML 1.2026.9beta4**. Il faut aligner le texte sur l'outil réellement utilisé, ou tracer les diagrammes définitifs dans Visual Paradigm. |

---

## a) Erreurs de fond du chapitre 5

| N° | Section | Ce que dit le brouillon | Ce que montrent le code et la base | Source | Statut |
|---|---|---|---|---|---|
| 1 | 5.4.4 | Le texte annonce des DSS où « le système est représenté comme une entité unique » (§ 1123), mais les diagrammes (images 11 à 18) montrent des lignes de vie internes : `boundary DialogueGestionAdresses`, `control ControleGestionAdresses`, `entity Adresse`, `PartageRepository`, `AdresseRepository`, `database Supabase Database`. Ce sont des **diagrammes de séquence de conception**, pas des DSS. | Dans un DSS, le système est une seule ligne de vie en boîte noire (cours ; règle permanente). | métadonnées des images 11 à 18 | [OBSERVÉ] |
| 2 | 5.4.4, 6.3, 6.4 | Classes inventées : `ControleGestionAdresses`, `ControleOuverturePartage`, `ControleGestionReperes`, `ControleGestionEtapes`, `ControleGestionPartages`, `ControleRechercheAdresses`, `DialogueXxx`, `PartageRepository`, `AdresseRepository`, `RepereRepository`, `EtapeTrajetRepository`, `PermissionAdresseRepository`. Les noms `ContrôleurCreationCompte` et `UtilisateurRepository` sont signalés pour les figures 9 et 10, mais celles-ci sont illisibles : ils ne peuvent pas être vérifiés à l'image. | Aucune classe « Repository » ni « Contrôleur » n'existe dans `lib/` (recherche de `repository`, `controleur`, `contrôleur` sans résultat métier). Les écrans appellent Supabase directement depuis leur classe d'état (`_AddressFormScreenState._save`, `address_form_screen.dart:197-274`). | `grep -rniE "repository\|contr[oô]leur" lib` | [OBSERVÉ] |
| 3 | 6.3, 6.4 | Méthodes inexistantes : `Utilisateur.sInscrireParEmail()`, `sInscrireAvecGoogle()`, `sAuthentifier()`, `demanderReinitialisation()`, `consulterAdressesPartagees()` ; `Adresse.creer()`, `modifier()`, `supprimer()`, `rechercher()`, `obtenirItineraire() : List<EtapeTrajet>` ; `Repere.ajouter()` ; `Favori.verifierExistence()` ; `LienPartage.modifierParametres()`, `ouvrir()` ; `PermissionAdresse.accorder()` ; `RedemptionLien.enregistrerRedemption()`. | Les classes du modèle (`Address`, `Landmark`, `RouteStep`, `ShareLink`) ne contiennent que `fromJson`, `toInsertJson` et des accesseurs (`lib/models/*.dart`). Un lien **ne peut pas être modifié** : seules la création et la révocation existent (D:28-84, D:581-608). L'itinéraire ne vient pas des étapes : il est calculé par OSRM (`RouteService.getRoute`, `route_service.dart:372`). | `lib/models/` ; D | [OBSERVÉ] |
| 4 | 5.4.2 (Tableau 29), 5.4.4 (images 16 et 17), 6.3 (image 24) | « Ouvrir une adresse partagée » accorde une permission de consultation dans `address_permissions` (`PermissionRepo -> DB : Accorder la permission de consultation`). | `redeem_share_link` n'écrit que dans `share_link_redemptions` et `share_link_uses` (D:486-493). **Aucun code** (application ni fonction SQL) n'écrit dans `address_permissions`. Le destinataire n'obtient aucun droit permanent : il lit l'adresse par la fonction, en lecture seule. | D:410-575 ; `grep address_permissions lib` | [OBSERVÉ] |
| 5 | 5.3 (RG32), 5.4.2 (Tableau 30), 5.4.4 (image 14) | Trois versions différentes des périmètres de recherche : « Mes adresses, Partagées avec moi ou les deux » (RG32) ; « mes adresses, adresses partagées ou les deux » (Tableau 30) ; « Toutes, Privées ou Publiques » (image 14). | Les seuls périmètres proposés sont **Tout, Mes adresses et Publiques**. Le filtre « Partagées avec moi » existe dans le code mais n'est pas affiché (code mort, exclu par la décision Q4). | `search_screen.dart:13,99-118,212-220` | [OBSERVÉ] |
| 6 | 5.3 RG10 | « Un utilisateur consulte le détail d'une adresse seulement s'il en est propriétaire ou s'il y accède par un partage autorisé. » | Une adresse **publique** est consultable par tout utilisateur connecté (périmètre « Publiques » ; `has_address_access` : `visibility = 'PUBLIC'`). Le destinataire d'un lien ne lit l'adresse que par `redeem_share_link`. | `search_screen.dart:116-117` ; D:313-328, D:881-886 | [OBSERVÉ] |
| 7 | 5.3 RG30 | « L'adresse est ajoutée à sa rubrique « Partagées avec moi » ; une ouverture anonyme ne crée aucun historique nominatif. » | **L'ouverture anonyme est impossible** : la fonction refuse sans session (`auth_required`, D:427-429) et le routeur impose la connexion (`router.dart:181-184`). La rubrique ne liste que les liens **encore valides** créés par d'autres (D:156-164). | D ; `router.dart` | [OBSERVÉ] |
| 8 | 5.3 RG32 | Périmètres de recherche faux (n° 5). | Voir le n° 5. | — | [OBSERVÉ] |
| 9 | 5.4.1 (DCU, image 8), 5.4.2 (Tableau 24), 5.4.3 | « Définir la position GPS » est un cas à part, relié par « extend » à « Gérer ses adresses ». | La position est **obligatoire** : l'enregistrement est refusé sans elle (`address_form_screen.dart:199-203`) et `latitude`/`longitude` sont NOT NULL (S:21-22). Un comportement obligatoire ne peut pas être une extension (le cours : l'extension est optionnelle). Elle fait partie du scénario nominal de « Créer une adresse » (CU04). | code ; S | [OBSERVÉ] |
| 10 | 5.4.1, 5.4.2 | Supabase et MapTiler sont des acteurs secondaires (§ 752 ; Tableaux 20 à 31). | Supabase est le serveur **du système lui-même** (base, authentification, stockage) : il fait partie du système et apparaît comme nœud du déploiement. MapTiler ne fournit que des tuiles de carte, sans échange métier : il relève du déploiement. | `supabase_client.dart:38` ; `carte_widget.dart:96` | [OBSERVÉ] |
| 11 | 5.4.1 | Tous les cas sont reliés par « include » à « S'authentifier ». | Le cours demande de traiter l'authentification répétée par une **précondition**. Un « Visiteur » ne peut d'ailleurs plus se connecter une fois authentifié (`router.dart:207-210`). | cours ; code | [OBSERVÉ] |
| 12 | 5.4.1, 5.4.2 | 12 cas d'utilisation. Il en manque : Réinitialiser son mot de passe (il a pourtant un DCC, image 21), Gérer ses favoris (DCC, image 23), Suivre le guidage, Consulter les adresses partagées avec soi, Gérer ses liens (historique, révocation, détaillés à part), Consulter l'aide, Contacter le support. « Créer, modifier, supprimer, consulter une adresse » sont regroupés dans un seul cas. | Le code réalise 20 cas distincts (`docs/uml/00_inventaire.md`, section 8.3). | routes `router.dart:257-408` | [OBSERVÉ] |
| 13 | 5.4.2 | Les fiches comportent Titre, Acteurs, But, Précondition, Post condition, Scénario nominal, Scénario d'exception, Priorisation. | Il manque les **4 volets du cours** : Auteur, Date, Démarrage, scénarios alternatifs rattachés aux étapes, Fin, Compléments. La rubrique « Priorisation » fait doublon avec 5.4.3. | cours | [OBSERVÉ] |
| 14 | 5.2 | Codes sans préfixe de table (`id`, `name`, `created_at`… communs à plusieurs tables) ; longueurs inventées (255, 100, 50, 15, 12, 10, 5) ; types A/AN/N/D. `user_id` est décrit « profiles.id ou auth.users.id ». | La base n'utilise **aucune longueur** : toutes les chaînes sont `text` (S:6-26). Les énumérations sont des types `visibility_enum`, `gps_type_enum`, `link_status_enum` (D:828-845). `favorites.user_id` référence `profiles` et `share_link_redemptions.user_id` référence `auth.users` : ce sont deux données différentes. `permission`, `avatar_url` et `updated_at` sont listés sans préciser qu'ils ne sont pas exploités. | S ; D | [OBSERVÉ] |
| 15 | 6.4 (image 25) | DCC global : méthodes inexistantes (n° 3), classes `PermissionAdresse`, `UtilisationLien` et `RedemptionLien` avec des opérations métier. | Voir les n° 3 et 4. | — | [OBSERVÉ] |
| 16 | 5.1 | « La gestion d'un projet avec UP s'organise en quatre phases **successives** » (§ 500), mais le Tableau 17 donne des périodes qui se chevauchent (Initialisation : semaines 1 et 2 ; Élaboration : semaines 1 à 5 ; Construction : semaines 3 à 10). | Rendre les périodes successives, ou préciser que les itérations d'une phase peuvent commencer avant la fin officielle de la précédente. Le Tableau 26 (`04_3_priorisation.md`) reprend pour l'instant les périodes du brouillon. | § 500, § 513-524 | [OBSERVÉ] |
| 17 | 5.3 RG31, RG35 | RG31 : « le propriétaire est informé lorsqu'une personne ouvre l'un de ses liens » ; RG35 : le guidage « propose un nouveau calcul ». | La notification n'a lieu **qu'à la connexion suivante** du propriétaire (`share_notifications.dart:24-31`). Le recalcul est **automatique** au-delà de 60 m d'écart (`navigation_screen.dart:260-262`). | code | [OBSERVÉ] |
| 18 | 5.3 RG12 | La suppression d'une adresse entraîne celle de ses repères, de ses étapes et de sa photo. | Elle supprime aussi les favoris, les liens de partage et leur historique (cascades D:729, D:769, D:799, D:814). | D | [OBSERVÉ] |
| 19 | 6.6 (image 26) | Deux nœuds seulement (téléphone, « Serveur Supabase » « execution environment »). | Il manque OSRM, MapTiler et Google (identité et Maps), le bucket de photos et le détail des protocoles. Supabase est un service en nuage, à représenter par un nœud « device » contenant des environnements d'exécution. | `route_service.dart:160` ; `carte_widget.dart:96` ; `google_auth_service.dart` | [OBSERVÉ] |
| 20 | 3.2, 3.4 (hors chapitre 5) | « Être notifié lorsqu'une adresse **privée** est ouverte par une autre personne. » | La notification concerne l'ouverture de **tout** lien de l'utilisateur, que l'adresse soit publique ou privée (RG42). | `share_notifications.dart:69-118` | [OBSERVÉ] |
| 21 | Introduction | « accompagné de différents tests (unitaires, d'intégration et de validation) » (§ 71). | Le dépôt contient des tests unitaires et de widgets (`test/`, 15 fichiers), mais aucun test d'intégration. | `test/` | [OBSERVÉ] |
| 22 | 5.4.4, 6.3 | Les figures 9 et 10 sont illisibles. Plusieurs figures n'ont pas de légende numérotée (§ 1131-1149 : « GERER ADRESSE », « RECEHRCHE », « DCC GLOBALE »…). | À remplacer par les rendus de `docs/uml/rendu/` ou par les diagrammes tracés dans Visual Paradigm. | § 1126-1149 | [OBSERVÉ] |

---

## b) Décision par section (5.1 à 6.6)

| Section | Décision | Détail |
|---|---|---|
| 5.1 Présentation de la méthode (UP) | **Garder et corriger** | Garder 5.1.1 à 5.1.3. Corriger les périodes du Tableau 17 (écart n° 16), renuméroter les Tableaux 17 et 18 en 14 et 15 (section c), et ajouter à la fin le renvoi au Tableau 26 (itérations). |
| 5.2 Dictionnaire des données | **Remplacer** par `docs/uml/02_dictionnaire_donnees.md` | Garder la phrase de définition, corrigée (« décrit », « ainsi que leurs caractéristiques »). |
| 5.3 Règles de gestion | **Remplacer** par `docs/uml/03_regles_gestion.md` | Garder la phrase d'introduction du § 702. |
| 5.4 (introduction) | **Garder et corriger** | « nous utilisons » → forme impersonnelle (section c). |
| 5.4.1 Diagramme des cas d'utilisation | **Remplacer** par `docs/uml/04_1_dcu.md` | Garder la liste des six caractéristiques (§ 744 à 749), après correction de « On distingue », et supprimer le texte d'instruction (§ 742-743). |
| 5.4.2 Description textuelle | **Remplacer** par `docs/uml/04_2_fiches_cu.md` | Garder la phrase du § 754. |
| 5.4.3 Priorisation | **Garder et corriger** : barème et texte du § 1016-1020 conservés ; **remplacer** le Tableau 33 | Tableau 25 de `docs/uml/04_3_priorisation.md` (20 cas, même barème), puis Tableau 26 (itérations UP). |
| 5.4.4 DSS | **Remplacer** par `docs/uml/04_4_dss.md` et `04_4_dss/` | Garder les deux premiers paragraphes (§ 1122-1123) ; supprimer le § 1124 et toutes les figures actuelles, qui sont des DSC. |
| 5.5 Besoins techniques | **Ajouter** depuis `docs/uml/05_besoins_techniques.md` | Section absente du brouillon. |
| 5.6 Modèle du domaine | **Ajouter** depuis `docs/uml/06_modele_domaine.md` | Section absente du brouillon. Les classes participantes (`docs/uml/06b_classes_participantes.md`) se placent à la fin de 5.6, comme passage vers la conception (proposition à confirmer en phase 3). |
| 6.1 Architecture | **Ajouter** (à produire au point 4) | Section absente du brouillon. |
| 6.2 DSC | **Remplacer** (à produire aux points 4 et 5) | Les images 11 à 18, qui sont des DSC, utilisent des classes inexistantes : elles ne sont pas réutilisables. |
| 6.3 DCC par cas | **Remplacer** (à produire) | Images 19 à 24 : méthodes inexistantes, cas non prioritaires (« S'inscrire », « Réinitialisation »). |
| 6.4 DCC global | **Remplacer** (à produire) | Image 25. |
| 6.5 Paquetage | **Ajouter** (à produire) | Section absente du brouillon. |
| 6.6 Déploiement | **Remplacer** (à produire) | Image 26 incomplète (écart n° 19). |

---

## c) Corrections de forme (avant → après)

### c.1 Page de garde et CV

| N° | Avant | Après |
|---|---|---|
| 1 | Présenté le : Date mbo tsy hay | Présenté le : [JJ/MM/2026] *(date de soutenance)* |
| 2 | Rapporteur : | Rapporteurs : … (Encadreur pédagogique) / … (Encadreur professionnel) *(le canevas prévoit deux rapporteurs, ainsi que le tampon et la signature du responsable)* |
| 3 | Mars 2026 : Configuration d'une architecture réseau Dual WAN (routage, basculement automatique, firewall et NAT) et développement d'une application Mobile Money (JSP, SQL) au sein de l'ENI Toliara. | *(supprimer : doublon des deux lignes voisines, « Mars 2026 : Configuration d'une architecture réseau Dual WAN… » et « Mars 2026 : Développement d'une application web de gestion de Mobile Money… »)* |
| 4 | Langage de modélisation : UML Merise . | Langages de modélisation : UML, Merise. |
| 5 | (React,Express, API REST, PostgreSQL, JWT) | (React, Express, API REST, PostgreSQL, JWT) |
| 6 | *(CV complet avec GitHub, portfolio, atouts et centres d'intérêt)* | Le canevas demande un « format CV simple et clair (et non pas le style de CV pour postuler) » : garder l'état civil, les formations, les compétences et les expériences ; retirer « Atouts », « Centres d'intérêt » et le portfolio. *(recommandation)* |

### c.2 Pronoms et mots interdits (hors remerciements)

| § | Avant | Après |
|---|---|---|
| 76 | L'adresse pour la prise de contact avec l'Ecole est la suivante : Ecole Nationale d'Informatique (ENI) Tanambao, Fianarantsoa. | L'École peut être contactée à l'adresse : École Nationale d'Informatique (ENI), Tanambao, Fianarantsoa. |
| 76 | Son adresse électronique est la suivante : eni@eni.mg. | Son adresse électronique est eni@eni.mg. |
| 109 | Les activités de formation et de recherche organisées à l'ENI portent sur les domaines suivants : | Les activités de formation et de recherche organisées à l'ENI portent sur neuf domaines : |
| 174 | Parmi les sociétés, les entreprises et les organismes partenaires de l'Ecole, on peut citer : | Les sociétés, entreprises et organismes partenaires de l'École comprennent notamment : |
| 196 | Les ressources humaines sont citées ci-dessous selon leurs responsabilités : | Les responsables de l'École sont, par fonction : |
| 253 | Pour bien réaliser ce projet, on a besoin ces moyens humains : | La réalisation du projet mobilise les moyens humains présentés dans le Tableau 5. |
| 261 | Les principaux moyens matériels utilisés sont les suivants : | *(supprimer la phrase : le Tableau 6 est introduit par la phrase du § 262 corrigée)* |
| 305 | Durant ce travail, on a planifié le déroulement du projet comme suit : | Le déroulement du projet a été planifié en sept étapes : |
| 320 | Elles peuvent être présentées à travers les pratiques suivantes : | Elles reposent sur trois pratiques : |
| 435 | Dans notre application, PostgreSQL est utilisé à travers Supabase, | Dans l'application, PostgreSQL est utilisé à travers Supabase, |
| 740 | Pour cela, nous utilisons le langage UML afin de représenter les différents cas d'utilisation, | Le langage UML sert à représenter les différents cas d'utilisation, |
| 745 | On distingue l'acteur principal, qui sollicite le système pour obtenir un service, et l'acteur secondaire, qui intervient pour fournir un service au système. | L'acteur principal sollicite le système pour obtenir un service ; l'acteur secondaire intervient pour fournir un service au système. |
| 1124 | On va alors presenter le diagramme pour chaque cas d'utilisation : | *(supprimer)* |

### c.3 Texte d'instruction oublié (5.4.1)

| § | Avant | Après |
|---|---|---|
| 742 | Garde ton premier paragraphe. Remplace « Il possède les caractéristiques suivantes » et la liste par : | *(supprimer)* |
| 743 | Ses caractéristiques sont les suivantes → à remplacer par : Le diagramme des cas d'utilisation présente les caractéristiques ci-après. | Le diagramme des cas d'utilisation présente six caractéristiques : |

### c.4 Numérotation des tableaux et des figures (chapitres 1 à 5.1)

Les tableaux et figures sont à numéroter de façon continue. Les chapitres 1 à 4 contiennent les **Tableaux 1 à 13** et les **Figures 1 à 3** ; la section 5.1 contient les **Tableaux 14 et 15**. Le chapitre 5 issu de `docs/uml/` commencera donc au **Tableau 16** et à la **Figure 4** : le décalage sera appliqué aux fichiers `docs/uml/` en phase 3.

| § | Avant | Après (phrase introductive / légende) |
|---|---|---|
| 254-255 | Le tableau montre les moyens humains / Tableau Moyen humains | Le Tableau 5 présente les moyens humains du projet. / Tableau 5 : Moyens humains |
| 262-263 | Le tableau montre les caracteristiques des matériels : / Tableau caracteristiques des materiels | Le Tableau 6 présente les caractéristiques des matériels utilisés. / Tableau 6 : Caractéristiques des matériels |
| 277-279 | La réalisation du projet s'appuie sur plusieurs logiciels / Le tableau montre les moyens logiciels / tableau Moyens logiciels | La réalisation du projet s'appuie sur les logiciels présentés dans le Tableau 7. / Tableau 7 : Moyens logiciels |
| 313-314 | Figure illustre la planification réalisé par le ganttproject / Figure Planificationdu projet | La Figure 3 présente la planification du projet, réalisée avec GanttProject. / *(sous l'image)* Figure 3 : Planification du projet |
| 358-359 | Le Tableau 12 compare ces deux méthodes. / Tableau 12 : Comparaison des méthodes Merise et UML | Le Tableau 8 compare ces deux méthodes. / Tableau 8 : Comparaison des méthodes Merise et UML |
| 376-377 | Le tableau montre la comparaison des framework front-end / Tableau x Comparaison framework front-end | Le Tableau 9 compare les deux frameworks front-end envisagés. / Tableau 9 : Comparaison des frameworks front-end |
| 392-393 | Le tableau montre la comparaison des solutions back-end / Le tableau y Comparaison solution back-end | Le Tableau 10 compare les deux solutions back-end envisagées. / Tableau 10 : Comparaison des solutions back-end |
| 415 (avant le tableau) | *(aucune phrase ni légende)* | Le Tableau 11 compare les deux SGBD envisagés. / Tableau 11 : Comparaison des SGBD |
| 437-438 | Le tableau montre la comparaison de Visual studio code et Android studio / Tableau Comparaison editeur de code | Le Tableau 12 compare Visual Studio Code et Android Studio. / Tableau 12 : Comparaison des éditeurs de code |
| 464-465 | Le tableau présente les différents outils… / Tableau Outils choisis | Le Tableau 13 présente les outils et technologies retenus, ainsi que leur rôle dans le projet. / Tableau 13 : Outils choisis |
| 508-509 | Le Tableau 17 présente cette correspondance. / Tableau 17 : Correspondance… | Le Tableau 14 présente cette correspondance. / Tableau 14 : Correspondance entre les phases d'UP et le déroulement du projet |
| 525-526 | Le Tableau 18 présente… / Tableau 18 : Diagrammes UML utilisés | Le Tableau 15 présente les diagrammes UML utilisés dans ce mémoire. / Tableau 15 : Diagrammes UML utilisés |
| 1125-1149 | La figure illustre… / « GERER ADRESSE », « RECEHRCHE », « DCC GLOBALE »… | *(remplacés par les figures numérotées de `docs/uml/`)* |

### c.5 Fautes de frappe, d'accord et d'accent

| § | Avant | Après |
|---|---|---|
| 67 | INTRODUCTION GENERALE | INTRODUCTION GÉNÉRALE |
| 72 | PARTIE I. PRESENTATIONS | PARTIE I. PRÉSENTATIONS |
| 74 | L' École Nationale d'Informatique | L'École Nationale d'Informatique |
| 75 | 1.1 Information d'ordre générale | 1.1. Informations d'ordre général |
| 77 | 1.2 Missions et historiques | 1.2. Missions et historique |
| 81 | L'ENI a pour conséquent pour mission | L'ENI a par conséquent pour mission |
| **86** (phrase répétée) | Une formation de troisième cycle a été ouverte à l'Ecole a été ouverte à l'Ecole depuis l'année 2003 – 2004 | Une formation de troisième cycle a été ouverte à l'École depuis l'année 2003-2004 |
| 92 | un système de « Formation Hybride » a été mise en place | un système de « Formation Hybride » a été mis en place |
| 92 | a été ainsi créé à Fianarantsoa ainsi qu'Université de Toliara | a ainsi été créé à Fianarantsoa ainsi qu'à l'Université de Toliara |
| 93 | la mention Intelligence Artificielle (IA) a été ouvert au sein de l'Ecole pour répondre les besoins des entreprises | la mention Intelligence Artificielle (IA) a été ouverte au sein de l'École pour répondre aux besoins des entreprises |
| 97 | offre aux l'étudiants | offre aux étudiants |
| 97 | les étudiants octroient la double spécialité premièrement en internet des objets et deuxièmement en cybersécurité | les étudiants obtiennent une double spécialité : l'internet des objets et la cybersécurité |
| 103 | 1. 3. Organigramme institutionnel | 1.3. Organigramme institutionnel |
| 143 | Objets Connectés et Cyber sécurités (OCC) | Objets Connectés et Cybersécurité (OCC) |
| 170 | instituts universitaires étrangères | instituts universitaires étrangers |
| 174 | Banque Centrale, , BIANCO … E-Tech Consulting, , FID … MFB, , MININTER … MANAO … MANAO | Banque Centrale, BIANCO … E-Tech Consulting, FID … MFB, MININTER … *(MANAO une seule fois)* |
| 178 | 40 années d'expériences pédagogiques | plus de 40 années d'expérience pédagogique *(école créée en 1983)* |
| 193 | Chef de Projet Digital, Stratège en Médias Sociaux, … Chef de Projet Digital, Stratège en Médias Sociaux ; Expert en Commerce Électronique, Expert en Commerce Électronique ; Analyste de Performance Digitale (deux fois) | *(supprimer les doublons)* |
| 194 | Formateur ou Éducateur en Sécurité des Chercheur en Sécurité IT | Formateur ou éducateur en sécurité des systèmes d'information, chercheur en sécurité IT |
| **236** (mot manquant) | dans de nombreuses zones de , où les lieux sont souvent identifiés | dans de nombreuses zones de Toliara, où les lieux sont souvent identifiés |
| 206, 237, 389… | Orion SARL / Orion Sarl | *(uniformiser : « Orion Sarl » partout)* |
| 263, 271 | caracteristiques des materiels ; Linux mint 22 | caractéristiques des matériels ; Linux Mint 22 |
| 284, 290, 293 | Ganttproject ; Planification des taches ; Modeliser UML ; developpement | GanttProject ; Planification des tâches ; Modélisation UML ; développement |
| 313 | la planification réalisé | la planification réalisée |
| 318 | L'analyse de l'existant est une étape très essentielle dans dans un projet à faire. … les elements existants | L'analyse de l'existant est une étape essentielle d'un projet. … les éléments existants |
| 319, 324, 347, 353, 390, 701, 739, 753 | 4.1.1Organisation ; 4.1.2Inventaire ; 4.3.1Presentation ; 4.3.2Méthodes ; 4.3.2.3Technologies ; 5.3Règle ; 5.4Représentation ; 5.4.2Description | 4.1.1. Organisation ; 4.1.2. Inventaire ; 4.3.1. Proposition *(titre du canevas)* ; 4.3.2. Méthodes ; 4.3.2.3. Technologies ; 5.3. Règles ; 5.4. Représentation ; 5.4.2. Description |
| 324 | Inventaire des moyens matériels et logiciel | Inventaire des moyens matériels et logiciels |
| **325-330** (« deux catégories ») | Ils peuvent être regroupés en deux catégories : *(suivi de cinq éléments)* | Ils se répartissent en deux catégories : les moyens matériels (smartphones et ordinateurs, carnets papier et répertoires téléphoniques) et les moyens logiciels (applications de cartographie, applications de communication et services de géolocalisation). |
| 352 | Après tant d'analyse, le développement d'une application mobile dédiée, est retenue. | Au terme de cette analyse, la solution 3, le développement d'une application mobile dédiée, est retenue. |
| 355 | deux méthodes ont été envisagéesn. | deux méthodes ont été envisagées. |
| 396 | Inconvenients | Inconvénients |
| 415 | le choix du SGBD est important | Le choix du SGBD est important |
| 439 | Ourils | Outils |
| 552 | une documentation détaillée qui écrit les données … ainsi leurs caratéristiques | une documentation détaillée qui décrit les données … ainsi que leurs caractéristiques |
| 701 | 5.3Règle de gestion | 5.3. Règles de gestion |
| 1125-1131 | diagramme de sequence ; represente | diagramme de séquence ; représente *(si ces phrases sont conservées)* |

### c.6 Mise en page (règlements du canevas)

| Règle du canevas | Constat | Correction |
|---|---|---|
| Titres en gras, non soulignés, avec des styles cohérents | De nombreux titres utilisent le style « Corps de texte » (§ 75, 77, 208, 235, 316, 491…). | Appliquer les styles Titre 1 à 4 de Word, ce qui permet de générer automatiquement le sommaire, la table des matières et les listes. |
| Puces uniformes | Plusieurs styles de puces coexistent (« • », tirets, listes Word). | Choisir un seul style. |
| Times New Roman 12, texte justifié | À vérifier dans Word (non lisible par extraction). | — |
| Dictionnaire, glossaire, nomenclature et mots-clés triés par ordre alphabétique | Le dictionnaire de remplacement est trié. | Trier aussi le glossaire, la nomenclature et les mots-clés. |

---

## d) Éléments du canevas absents du brouillon

| Élément | Emplacement dans le canevas | Remarque |
|---|---|---|
| Sommaire | Après le CV | Titres jusqu'au premier degré seulement (exemple : 1.1). |
| Remerciements | Après le sommaire | Citations par tirets ; ordre imposé : Président de l'Université, Directeur de l'École, Directeur de la société, chef de mention, chef de parcours, rapporteurs, autres membres du jury. Seule section où « je » et « nous » sont autorisés. |
| Liste des figures | — | Générée par Word à partir des légendes. |
| Liste des tableaux | — | Idem. |
| Liste des abréviations (nomenclature) | — | Triée par ordre alphabétique : API, BaaS, BTP, CU, DCC, DSC, DSS, ENI, GPS, HTTPS, JWT, OSRM, RLS, SGBD, TPE, UML, UP, URL, WSS… |
| 5.5 Spécification des besoins techniques | Chapitre 5 | `docs/uml/05_besoins_techniques.md` |
| 5.6 Modélisation du domaine | Chapitre 5 | `docs/uml/06_modele_domaine.md` |
| 6.1 Architecture système | Chapitre 6 | À produire (point 4). |
| 6.2 et 6.3 (versions conformes) | Chapitre 6 | À produire (points 4 et 5). |
| 6.5 Diagramme de paquetage | Chapitre 6 | À produire (point 5). |
| Partie III : chapitre 7 (installation et configuration des outils, architecture de l'application) et chapitre 8 (création de la base, codage, présentation de l'application) | Partie III | 8.1 à 8.3 à produire (point 5). Le chapitre 7 reste à rédiger par l'étudiant. |
| Conclusion | Après la partie III | Bilan, apports du stage, perspectives (voir les risques résiduels de 5.5). |
| Bibliographie | Fin | Format : [1] Auteur, titre, année, éditeur (lieu), nombre de pages. |
| Webographie | Fin | Format : [n] URL, titre de la page, consulté le JJ/MM/AAAA ; la numérotation continue celle de la bibliographie. |
| Glossaire | Fin | Trié par ordre alphabétique. |
| Annexes | Fin | DSS des 12 cas de priorité moyenne ou basse (Figures A.1 à A.12). |
| Table des matières | Fin | Tous les niveaux de titres. |
| Résumé et mots-clés | Fin | 5 à 8 mots-clés, triés par ordre alphabétique. |
| Abstract et keywords | Fin | Traduction du résumé ; 5 à 8 keywords. |

---

## e) Texte de liaison proposé entre 4.3.2 (choix d'UML) et la nouvelle analyse

> À placer à la fin de 4.3.2.1, après « Choix et justification » (§ 373), ou en ouverture du chapitre 5, avant 5.1.

UML étant un langage de modélisation et non une méthode, il ne prescrit pas l'ordre dans lequel les diagrammes doivent être produits. La démarche retenue pour l'employer est le Processus Unifié, présenté en 5.1. Conformément à cette démarche, l'analyse part des besoins des utilisateurs : les données manipulées et les règles de gestion sont d'abord recensées, puis les cas d'utilisation sont identifiés, décrits, priorisés et détaillés par des diagrammes de séquence système. Le modèle du domaine et les diagrammes de classes participantes font ensuite le lien avec la conception détaillée, présentée au chapitre 6, où chaque cas d'utilisation prioritaire est traduit en objets et en classes réellement implémentés dans l'application.
