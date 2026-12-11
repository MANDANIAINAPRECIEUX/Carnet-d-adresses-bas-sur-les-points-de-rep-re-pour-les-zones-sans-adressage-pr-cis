# 5.3 Règles de gestion

> **Notes de travail (à ne pas copier dans le mémoire)**
> - Sources : le code, les migrations, `schema.sql` (`S:n`) et `schema_details.md` (`D:n`). La base en ligne fait foi face aux migrations.
> - La numérotation RG1 à RG43 est **stable** : les commentaires du code y renvoient depuis la correction du point D11.
>   - `lib/models/route_step.dart:8` → RG25 ;
>   - `lib/core/favorites.dart:5` → RG26 ;
>   - `lib/core/shared_with_me.dart:9` → RG37 et RG41 ;
>   - `lib/features/share/redeem_share_screen.dart:14` → RG37, RG38 et RG39.
>   
>   Les nouvelles règles tirées du schéma ont été **intégrées aux règles existantes** (RG10, RG20, RG24) pour ne pas décaler les numéros.
> - **Note sur RG5 (profil)** : le profil est créé par le déclencheur `on_auth_user_created` (`AFTER INSERT ON auth.users`, D:1004-1006), qui exécute `handle_new_user` (D:297-307). La fonction applicative `ensureProfile()` tentait en plus un `upsert` dans `profiles`, très probablement refusé faute de politique RLS d'insertion. Elle a été **supprimée** sur la branche `corrections-memoire`.
> - **Note sur RG16 (consultation)** : la politique `addresses_select` autorise la lecture si `owner_id = auth.uid()` ou si `has_address_access(id)` est vraie (D:881-886). Cette fonction (D:313-328) accepte trois cas : l'adresse est PUBLIC, l'utilisateur en est le propriétaire, ou `has_permission(id)` est vraie. Ce dernier cas correspond à une ligne non révoquée dans `address_permissions` (D:334-346). La RLS peut donc encore s'appuyer sur `address_permissions`, mais **aucun code de l'application n'écrit dans cette table**, et aucune autre fonction ne le fait. En pratique, une adresse privée n'est lisible directement que par son propriétaire. Le destinataire d'un lien n'obtient **aucun droit sur la table** : il lit l'adresse par `redeem_share_link`, une fonction `SECURITY DEFINER` qui contourne la RLS après ses propres contrôles. La règle RG16 décrit ce fonctionnement effectif. `address_permissions` reste exclue des diagrammes (décision Q4). Les mêmes conditions s'appliquent aux repères et aux étapes (`landmarks_select` et `steps_select`, D:921-926, D:953-958).
> - **Sécurité liée à RG16** : avant la migration `20261211_000002`, les politiques de lecture de `addresses`, `landmarks` et `route_steps` visaient le rôle `{public}`, qui inclut `anon`. Une adresse PUBLIC était donc lisible par l'API sans connexion. La migration réserve ces lectures au rôle `authenticated`, ce qui est cohérent avec RG7. À exécuter par l'étudiant.
> - Les colonnes « Source » et « Statut » sont **à retirer** dans le mémoire.

## Texte pour le mémoire

Les règles de gestion encadrent le fonctionnement de l'application. Le Tableau 2 les présente, regroupées par domaine fonctionnel.

Tableau 2 : Règles de gestion

| N° | Règle de gestion | Source (à retirer) | Statut (à retirer) |
|---|---|---|---|
| **Compte et authentification** | | | |
| RG1 | Un compte utilisateur est identifié par une adresse électronique unique, dont le format doit être valide. | `auth_screen.dart:233-240` ; unicité assurée par Supabase Auth | [OBSERVÉ] format / [DÉDUIT] unicité (schéma `auth` non exporté) |
| RG2 | Le nom de l'utilisateur est obligatoire à la création du compte. | `auth_screen.dart:216-218` ; S:6 | [OBSERVÉ] |
| RG3 | Le mot de passe comporte au moins 6 caractères à la création du compte et lors de sa réinitialisation. La confirmation du nouveau mot de passe doit être identique à la saisie. | `auth_screen.dart:267-268` ; `reset_password_screen.dart:105-125` | [OBSERVÉ] |
| RG4 | Un compte créé par e-mail n'ouvre de session qu'après la saisie du code de confirmation reçu par e-mail. | `auth_screen.dart:52-53` ; `confirm_email_screen.dart:33-37` | [OBSERVÉ] |
| RG5 | Chaque compte possède un seul profil, de même identifiant, créé automatiquement à la création du compte. Le nom du profil est celui saisi à l'inscription ou, à défaut, la partie de l'adresse électronique qui précède « @ ». Le profil est supprimé avec le compte. | D:297-307, D:1004-1006 ; S:4-12 ; D:669 | [OBSERVÉ] |
| RG6 | La réinitialisation du mot de passe exige un code reçu par e-mail (ou le lien envoyé). Tant qu'elle n'est pas terminée, seul l'écran de saisie du nouveau mot de passe est accessible. | `reset_code_screen.dart:52-58` ; `router.dart:175-177` | [OBSERVÉ] |
| RG7 | Toute fonctionnalité autre que la création de compte, l'authentification et la réinitialisation du mot de passe exige une session ouverte. Un utilisateur connecté ne peut plus accéder aux écrans d'authentification. | `router.dart:186-188,207-210` | [OBSERVÉ] |
| **Adresses** | | | |
| RG8 | Une adresse appartient à un et un seul utilisateur, son propriétaire : l'utilisateur connecté au moment de sa création. Un utilisateur peut posséder zéro, une ou plusieurs adresses. | S:16,28 ; politique `addresses_insert_own` D:873-878 ; `address_form_screen.dart:206,236-237` | [OBSERVÉ] |
| RG9 | Le nom d'une adresse est obligatoire. La description et la localité sont facultatives. | S:17-19 ; `address_form_screen.dart:386-388` | [OBSERVÉ] |
| RG10 | Une adresse ne peut être enregistrée sans position, obtenue par le GPS de l'appareil ou par un choix sur la carte. La latitude est comprise entre -90 et 90 et la longitude entre -180 et 180 ; ces bornes sont contrôlées par la base de données. | `address_form_screen.dart:199-203,440-443` ; S:21-22 ; D:679,684 | [OBSERVÉ] |
| RG11 | La visibilité d'une adresse est soit publique (PUBLIC), soit privée (PRIVATE). Elle est privée par défaut. | S:20 ; D:842-843 ; `address_form_screen.dart:62` | [OBSERVÉ] |
| RG12 | Le type de repérage d'une adresse est soit le lieu exact (EXACT), soit un point d'accès (ACCESS_POINT). Il vaut EXACT par défaut. | S:23 ; D:830-831 ; `address_form_screen.dart:63` | [OBSERVÉ] |
| RG13 | Une adresse a au plus une photo. Une photo remplacée ou retirée est supprimée du stockage. | S:26 ; `address_form_screen.dart:186-195,231-233` | [OBSERVÉ] |
| RG14 | Seul le propriétaire d'une adresse peut la modifier, la supprimer, la partager et gérer ses repères et ses étapes. Ce contrôle est fait par l'application et par la base de données. | `address_detail_screen.dart:60-61,448-480,584` ; D:865-871, D:889-894, D:928-935, D:960-967, D:993-999 | [OBSERVÉ] |
| RG15 | La suppression d'une adresse est définitive. Elle entraîne automatiquement celle de ses repères, de ses étapes, des favoris et des liens de partage qui la concernent, ainsi que l'historique d'utilisation de ces liens. L'application supprime aussi les photos de l'adresse et de ses repères. | D:699, D:709, D:729, D:769, D:799, D:814 ; `core/address_actions.dart:68-86` | [OBSERVÉ] |
| RG16 | Une adresse publique est consultable par tout utilisateur connecté, avec ses repères et ses étapes. Une adresse privée n'est consultable directement que par son propriétaire. Le destinataire d'un lien de partage valide ne la consulte qu'en ouvrant ce lien, en lecture seule (RG38). | D:881-886, D:313-328 ; `20261104_000001…sql:92-257` | [OBSERVÉ] (voir la note de travail) |
| RG17 | Sur Android, une adresse privée consultée par une personne autre que son propriétaire ne peut pas faire l'objet d'une capture d'écran. | `core/screen_security.dart:93` ; `MainActivity.kt:35-37` | [OBSERVÉ] |
| **Repères** | | | |
| RG18 | Un repère appartient à une et une seule adresse. Une adresse comporte zéro, un ou plusieurs repères. | S:32,41 | [OBSERVÉ] |
| RG19 | Le nom d'un repère est obligatoire. Sa description et sa photo sont facultatives. | S:33-35 ; `landmark_form_sheet.dart:465-466` | [OBSERVÉ] |
| RG20 | La position d'un repère est facultative. Si elle est renseignée, la latitude et la longitude le sont ensemble, la latitude est comprise entre -90 et 90 et la longitude entre -180 et 180. Contrairement aux adresses, ce contrôle n'existe que dans l'application : la base ne le vérifie pas. | S:36-37 (aucun CHECK) ; `landmark_form_sheet.dart:267-284` | [OBSERVÉ] |
| RG21 | Un repère situé à plus de 5 000 mètres de son adresse n'est enregistré qu'après confirmation de l'utilisateur. | `landmark_form_sheet.dart:68,288-318` | [OBSERVÉ] |
| RG22 | Un nouveau repère prend le rang qui suit le dernier repère de l'adresse. Une modification conserve son rang. | `step_wizard_screen.dart:105` ; `landmark_form_sheet.dart:340-341` ; S:38 | [OBSERVÉ] |
| **Étapes du trajet** | | | |
| RG23 | Une étape appartient à une et une seule adresse. Une adresse comporte zéro, une ou plusieurs étapes. | S:45,53 | [OBSERVÉ] |
| RG24 | La consigne d'une étape est obligatoire. La distance et la direction sont facultatives. Une nouvelle étape prend le numéro qui suit le plus grand numéro d'ordre de l'adresse. Deux étapes d'une même adresse ne peuvent pas avoir le même numéro d'ordre (contrôle en base). | S:46-49 ; D:714 ; `route_step_form_sheet.dart:133-134` ; `lib/models/route_step.dart` (`prochainNumeroEtape`, branche `corrections-memoire`) | [OBSERVÉ] |
| RG25 | Une étape peut être associée à au plus un repère, choisi parmi les repères de la même adresse. Un repère peut servir à plusieurs étapes. Si le repère est supprimé, l'étape est conservée sans repère. | S:50,54 ; D:719 ; `address_detail_screen.dart:274-283` | [OBSERVÉ] |
| **Favoris et recherche** | | | |
| RG26 | Un utilisateur ne peut mettre en favori qu'une adresse qu'il peut consulter directement, c'est-à-dire la sienne ou une adresse publique (RG16). Un favori ne donne aucun droit d'accès : une adresse qui n'est plus consultable disparaît de ses favoris. | `favorites_insert_own` D:905-910 ; `core/favorites.dart:5-9` | [OBSERVÉ] |
| RG27 | Une adresse figure au plus une fois dans les favoris d'un même utilisateur ; l'unicité est garantie par la base. | D:739 | [OBSERVÉ] |
| RG28 | La recherche porte sur le nom et la localité de l'adresse, ainsi que sur le nom et la description de ses repères, sans tenir compte des majuscules. Elle est limitée à l'un des périmètres : toutes les adresses consultables, les adresses de l'utilisateur, ou les adresses publiques. | `search_screen.dart:111-136,212-220` | [OBSERVÉ] |
| **Itinéraire et guidage** | | | |
| RG29 | L'itinéraire est calculé en voiture, depuis la position actuelle de l'utilisateur jusqu'à la position de l'adresse. | `core/route_service.dart:160` ; `trajet_widgets.dart:137-140` | [OBSERVÉ] |
| RG30 | Un itinéraire par les repères ne passe que par les repères positionnés, dans leur ordre. Il ignore les repères déjà dépassés et ceux situés à moins de 30 mètres de l'utilisateur, de la destination ou du repère précédent. Il passe par au plus 8 repères. | `core/route_service.dart:262-330,369` | [OBSERVÉ] |
| RG31 | Si aucun itinéraire par les repères n'est trouvé, l'itinéraire direct est proposé. | `trajet_widgets.dart:193-198` ; `navigation_screen.dart:184-189` | [OBSERVÉ] |
| RG32 | Pendant le guidage : une manœuvre est franchie à moins de 25 mètres, un repère est atteint à moins de 30 mètres et l'arrivée est déclarée à moins de 30 mètres de l'adresse. L'itinéraire est recalculé si l'utilisateur s'en écarte de plus de 60 mètres, au plus une fois toutes les 15 secondes. | `navigation_screen.dart:219,226,242,260-261` | [OBSERVÉ] |
| RG33 | La navigation externe transmet au plus 9 repères comme points de passage. | `core/navigation_launcher.dart:15` | [OBSERVÉ] |
| **Partage** | | | |
| RG34 | Seul le propriétaire d'une adresse peut créer un lien de partage pour celle-ci. Le créateur enregistré est toujours l'utilisateur connecté. | D:28-84 ; politique `share_links_owner_all` D:993-999 | [OBSERVÉ] |
| RG35 | La durée de validité d'un lien est choisie parmi : 30 minutes, 1 heure, 2 heures, 5 heures, 12 heures, 24 heures, 7 jours, 30 jours ou « Jamais » (7 jours par défaut). La date d'expiration est calculée par le serveur ; une durée doit être comprise entre 1 minute et 1 an. | `lib/models/share_link.dart:1-16` ; `share_link_sheet.dart:41` ; D:42-45, D:71-74 | [OBSERVÉ] |
| RG36 | Le nombre de personnes autorisées par lien est 1, 3, 5 ou illimité (1 par défaut). Lorsqu'il est fixé, il est strictement positif. | `share_link_sheet.dart:31-36,42` ; D:779 | [OBSERVÉ] |
| RG37 | Un lien est actif ou révoqué. Il est expiré dès que sa date d'expiration est passée : l'expiration se déduit de cette date, pas d'un changement d'état. Un lien n'est utilisable que s'il n'est ni révoqué, ni expiré, ni complet (nombre de personnes atteint). | D:447-461, D:160-164 ; `lib/models/share_link.dart:157-170` | [OBSERVÉ] |
| RG38 | L'ouverture d'un lien exige une session. Elle est refusée si le lien est inconnu, révoqué, expiré, ou complet pour une nouvelle personne. | D:427-484 ; `router.dart:181-184` | [OBSERVÉ] |
| RG39 | Une personne ne consomme qu'une seule place par lien et peut le rouvrir sans en consommer une autre. Le propriétaire ouvre son propre lien sans consommer de place. Deux personnes ne peuvent pas obtenir simultanément la dernière place. | D:819 ; D:435-441, D:463-496 | [OBSERVÉ] |
| RG40 | Seul le créateur d'un lien peut le révoquer. La révocation est définitive : aucune fonction ne réactive un lien. | D:581-608 ; liste des fonctions D:23-643 | [OBSERVÉ] |
| RG41 | La liste « Partagées avec moi » ne contient que les adresses des liens créés par d'autres utilisateurs, déjà ouverts par l'utilisateur, encore actifs, non révoqués et non expirés. | D:156-164 | [OBSERVÉ] |
| RG42 | À chaque connexion, le propriétaire est averti, par un message et un son, des ouvertures de ses liens par d'autres personnes depuis sa dernière vérification. Le destinataire n'est jamais averti. | `core/share_notifications.dart:24-31,69-73,100-118` ; politique `share_link_uses_select_owner` D:984-990 | [OBSERVÉ] |
| RG43 | Un lien de partage prend la forme `https://mampionona-rakotovao.github.io/a/<jeton>`, où le jeton compte 32 caractères hexadécimaux. | `share_link_sheet.dart:39,145-149` ; S:80 | [OBSERVÉ] |

## Règles traduites en multiplicités (rappel pour 5.6)

| Règle | Association | Multiplicités |
|---|---|---|
| RG8 | Utilisateur — possède — Adresse | 1 — 0..* |
| RG18 | Adresse — comporte — Repère (composition : suppression en cascade) | 1 — 0..* |
| RG23 | Adresse — comporte — Étape (composition : suppression en cascade) | 1 — 0..* |
| RG25 | Étape — s'appuie sur — Repère | 0..* — 0..1 |
| RG26, RG27 | Utilisateur — met en favori — Adresse (classe-association Favori) | 0..* — 0..* |
| RG34 | Utilisateur — crée — Lien de partage ; Adresse — est partagée par — Lien de partage | 1 — 0..* ; 1 — 0..* |
| RG39 | Utilisateur — utilise — Lien de partage (classe-association Utilisation de lien) | 0..* — 0..* |
| RG5 | Le profil est l'utilisateur : une seule classe Utilisateur, fondée sur `profiles` | — |
