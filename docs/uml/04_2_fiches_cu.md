# 5.4.2 Description textuelle des cas d'utilisation

> **Notes de travail (à ne pas copier dans le mémoire)**
> - Chaque fiche suit les 4 volets du cours : identification, description des scénarios, fin et post-conditions, compléments.
> - `[JJ/MM/2026]` (date des fiches) reste à remplacer.
> - Mise à jour d'après le schéma réel : réponses aux questions de CU01, CU06 et CU08 ; anomalie de numérotation des étapes dans CU09 (corrigée sur la branche `corrections-memoire`) ; condition d'accès aux favoris dans CU11 ; « Voir » devient un scénario alternatif de CU18 (décision D9).
> - Numérotation des scénarios :
>   - alternatifs : « Na » (rattaché à l'étape N du scénario nominal) ;
>   - d'exception : « Ne1, Ne2… ».
> - Le bloc « Sources » placé sous chaque fiche est **à retirer** dans le mémoire.
> - Tableaux 5 à 24 (voir la note de numérotation de `04_1_dcu.md`).

## Texte pour le mémoire

Chaque cas d'utilisation du Tableau 3 et de la Figure 3 est décrit par une fiche textuelle structurée en quatre volets : l'identification, la description des scénarios, la fin et les post-conditions, puis les compléments. Les Tableaux 5 à 24 présentent ces fiches.

---

## CU01 : Créer un compte

Le Tableau 5 décrit le cas d'utilisation « Créer un compte ».

Tableau 5 : Description textuelle du cas d'utilisation « Créer un compte »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Créer un compte |
| | Acteur(s) | Visiteur (principal) ; Service de messagerie e-mail (secondaire) |
| | Description | Le visiteur crée un compte personnel avec son nom, son adresse électronique et un mot de passe. Le compte est validé par un code reçu par e-mail. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | Le visiteur n'a pas de session ouverte. L'appareil est connecté à Internet. |
| | Démarrage | Le visiteur choisit « Créer un compte » sur l'écran de connexion. |
| **2. Scénarios** | Scénario nominal | 1. Le visiteur choisit de créer un compte.<br>2. Le système affiche le formulaire d'inscription (nom, e-mail, mot de passe).<br>3. Le visiteur saisit son nom, son adresse électronique et son mot de passe, puis valide.<br>4. Le système vérifie les saisies (RG1, RG2, RG3).<br>5. Le système crée le compte et son profil (RG5), puis fait envoyer un code de confirmation par le Service de messagerie e-mail.<br>6. Le système affiche l'écran de saisie du code.<br>7. Le visiteur saisit le code reçu et valide.<br>8. Le système vérifie le code, ouvre une session et affiche la page d'accueil. |
| | Scénarios alternatifs | 5a. La confirmation par e-mail est désactivée sur le serveur : le système ouvre directement une session et affiche la page d'accueil. Fin du cas.<br>7a. Le visiteur n'a pas reçu le code : il demande un nouveau code ; le système en fait envoyer un autre et affiche « Nouveau code envoyé. ». Retour à l'étape 7. |
| | Scénarios d'exception | 4e1. Un champ obligatoire est vide, l'adresse électronique est mal formée ou le mot de passe compte moins de 6 caractères : le système affiche le message d'erreur sous le champ concerné. Retour à l'étape 3.<br>5e1. L'adresse électronique est déjà utilisée ou le serveur est injoignable : le système affiche un message d'erreur. Retour à l'étape 3.<br>8e1. Le code est invalide ou expiré : le système affiche l'erreur. Retour à l'étape 7. |
| **3. Fin et post-conditions** | Fin | Scénario nominal : après l'étape 8. Abandon possible à toute étape. |
| | Post-conditions | Un compte confirmé existe dans `auth.users`. Une ligne `profiles` de même identifiant a été insérée dès la création du compte, avec le nom saisi et l'adresse électronique (RG5). Une session est ouverte. |
| **4. Compléments** | Ergonomie | Le mot de passe est masqué, avec un bouton pour l'afficher. Le code est accepté même si des espaces ont été collés avec lui. |
| | Performance | Délai d'envoi de l'e-mail dépendant du service de messagerie. |
| | Contraintes | La confirmation et le modèle d'e-mail sont réglés dans la configuration du serveur d'authentification. |
| | Questions non résolues | Aucune. Le profil est créé par le déclencheur `on_auth_user_created` dès l'insertion du compte, que la confirmation par code soit active ou non. |

Sources : `auth_screen.dart:34-58,216-268` ; `confirm_email_screen.dart:20-60` ; `schema_details.md:297-307,1004-1006` (déclencheur et `handle_new_user`). Note de travail : `ensureProfile()` (`supabase_client.dart:13-30`) tente aussi un `upsert`, très probablement refusé faute de politique d'insertion sur `profiles` ; l'échec est ignoré (voir `03_regles_gestion.md`).

---

## CU02 : S'authentifier

Le Tableau 6 décrit le cas d'utilisation « S'authentifier ».

Tableau 6 : Description textuelle du cas d'utilisation « S'authentifier »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | S'authentifier |
| | Acteur(s) | Visiteur (principal) ; Google (secondaire) |
| | Description | Le visiteur ouvre une session avec son adresse électronique et son mot de passe, ou avec son compte Google, pour accéder aux fonctionnalités de l'application. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | Le visiteur possède un compte (CU01) ou un compte Google. Aucune session valide n'est ouverte. |
| | Démarrage | Le visiteur lance l'application sans session valide, ou ouvre un lien partagé sans être connecté. |
| **2. Scénarios** | Scénario nominal | 1. Le système affiche l'écran de connexion.<br>2. Le visiteur saisit son adresse électronique et son mot de passe, puis valide.<br>3. Le système vérifie le format des saisies (RG1).<br>4. Le système vérifie les identifiants et ouvre une session.<br>5. Le système affiche la page d'accueil.<br>6. Le système recherche les ouvertures des liens de partage de l'utilisateur par d'autres personnes depuis sa dernière vérification, puis les signale par un message accompagné d'un son (RG42). |
| | Scénarios alternatifs | 2a. Le visiteur choisit « Continuer avec Google » : le système transmet la demande à Google ; le visiteur choisit son compte ; Google renvoie un jeton d'identité ; le système ouvre la session (et, à la première connexion, crée le compte et son profil). Reprise à l'étape 5.<br>5a. Un lien partagé avait été ouvert avant la connexion : le système affiche ce lien au lieu de la page d'accueil (CU17).<br>6a. Aucune nouvelle ouverture n'est trouvée : le système n'affiche aucun message. |
| | Scénarios d'exception | 3e1. Un champ est vide ou l'adresse électronique est mal formée : le système affiche le message sous le champ. Retour à l'étape 2.<br>4e1. Les identifiants sont incorrects ou le compte n'est pas confirmé : le système affiche un message d'erreur. Retour à l'étape 2.<br>2ae1. La connexion Google est annulée ou Google ne renvoie aucun jeton : le système affiche un message d'erreur. Retour à l'étape 1. |
| **3. Fin et post-conditions** | Fin | Scénario nominal : après l'étape 6. Abandon possible aux étapes 1 et 2. |
| | Post-conditions | Une session est ouverte : le jeton d'accès est conservé sur l'appareil et renouvelé automatiquement. Si des ouvertures de liens ont été signalées, la date de la plus récente est mémorisée sur l'appareil pour ce compte, afin de ne pas répéter la même notification. À la première connexion Google, le compte et son profil sont créés (RG5). |
| **4. Compléments** | Ergonomie | Au démarrage suivant, la session est restaurée sans nouvelle saisie ; une session expirée et non renouvelable entraîne une déconnexion propre. La déconnexion se fait depuis le menu ⋮, après confirmation. |
| | Performance | La notification est affichée environ 0,6 seconde après l'affichage de la page, pour ne pas gêner la navigation. |
| | Contraintes | La connexion Google dépend de la configuration du projet Google (identifiant client). |
| | Questions non résolues | Aucune. |

Sources : `auth_screen.dart:59-63` ; `google_sign_in_button.dart:28-39` ; `google_auth_service.dart:9-29` ; `router.dart:181-210` ; `main.dart:116-124` ; `share_notifications.dart:20-124` ; `app_menu_button.dart:61-109`.

---

## CU03 : Réinitialiser son mot de passe

Le Tableau 7 décrit le cas d'utilisation « Réinitialiser son mot de passe ».

Tableau 7 : Description textuelle du cas d'utilisation « Réinitialiser son mot de passe »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Réinitialiser son mot de passe |
| | Acteur(s) | Visiteur (principal) ; Service de messagerie e-mail (secondaire) |
| | Description | Le visiteur qui a oublié son mot de passe en définit un nouveau, après avoir prouvé qu'il possède l'adresse électronique du compte. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | Un compte existe pour l'adresse électronique saisie. Aucune session n'est ouverte. |
| | Démarrage | Le visiteur choisit « Mot de passe oublié » sur l'écran de connexion. |
| **2. Scénarios** | Scénario nominal | 1. Le visiteur choisit « Mot de passe oublié ».<br>2. Le système demande l'adresse électronique.<br>3. Le visiteur saisit son adresse et choisit « Envoyer ».<br>4. Le système fait envoyer un code de réinitialisation par le Service de messagerie e-mail, indique qu'un code a été envoyé si le compte existe, puis affiche l'écran de saisie du code.<br>5. Le visiteur saisit le code reçu et valide.<br>6. Le système vérifie le code, ouvre une session temporaire et affiche l'écran du nouveau mot de passe.<br>7. Le visiteur saisit puis confirme le nouveau mot de passe et valide.<br>8. Le système vérifie les saisies (RG3), enregistre le nouveau mot de passe, affiche « Mot de passe mis à jour. » et ouvre la page d'accueil. |
| | Scénarios alternatifs | 5a. Le visiteur demande un nouveau code : le système en fait envoyer un nouveau et impose un délai d'attente avant la demande suivante. Retour à l'étape 5.<br>5b. Le visiteur ouvre le lien reçu par e-mail au lieu de saisir le code : l'application s'ouvre directement sur l'écran du nouveau mot de passe. Reprise à l'étape 7. |
| | Scénarios d'exception | 3e1. Le visiteur ne saisit aucune adresse : le système n'envoie rien et revient à l'écran de connexion.<br>4e1. L'envoi échoue : le système affiche un message d'erreur. Fin du cas.<br>5e1. Trop de demandes de code ont été faites : le système demande de patienter. Retour à l'étape 5.<br>6e1. Le code est invalide ou expiré : le système affiche « Code invalide ou expiré. Utilise le dernier code reçu. ». Retour à l'étape 5.<br>8e1. Le mot de passe compte moins de 6 caractères ou la confirmation diffère : le système affiche le message sous le champ. Retour à l'étape 7. |
| **3. Fin et post-conditions** | Fin | Scénario nominal : après l'étape 8. Abandon possible jusqu'à l'étape 5 ; à partir de l'étape 6, l'écran du nouveau mot de passe reste imposé (RG6). |
| | Post-conditions | Le mot de passe haché du compte est remplacé dans `auth.users`. Une session est ouverte et la récupération est terminée. |
| **4. Compléments** | Ergonomie | Le message de l'étape 4 ne révèle pas si le compte existe. |
| | Performance | — |
| | Contraintes | Le modèle d'e-mail du serveur doit contenir le code ; l'adresse `carnetadresses://reset-password` doit être autorisée comme adresse de retour. |
| | Questions non résolues | Aucune. |

Sources : `auth_screen.dart:74-148` ; `reset_code_screen.dart:40-95` ; `reset_password_screen.dart:34-52,105-125` ; `router.dart:175-177` ; `main.dart:129-147`.

---

## CU04 : Créer une adresse

Le Tableau 8 décrit le cas d'utilisation « Créer une adresse ».

Tableau 8 : Description textuelle du cas d'utilisation « Créer une adresse »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Créer une adresse |
| | Acteur(s) | Utilisateur (principal) |
| | Description | L'utilisateur enregistre un nouveau lieu : nom, position, type de repérage, visibilité et, s'il le souhaite, description, localité et photo. Il peut ensuite décrire le chemin par des repères et des étapes. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié (CU02). |
| | Démarrage | L'utilisateur choisit « Nouvelle adresse » (menu ⋮, page d'accueil ou liste vide). |
| **2. Scénarios** | Scénario nominal | 1. L'utilisateur demande la création d'une adresse.<br>2. Le système affiche le formulaire, avec la visibilité « privée » et le type « lieu exact » présélectionnés (RG11, RG12).<br>3. L'utilisateur saisit le nom et, s'il le souhaite, la description et la localité.<br>4. L'utilisateur demande la capture de sa position.<br>5. Le système vérifie que la localisation est activée et autorisée, récupère la position et l'affiche sur la carte.<br>6. L'utilisateur choisit le type de repérage et la visibilité, puis valide.<br>7. Le système vérifie les saisies (RG9, RG10) et enregistre l'adresse au nom de l'utilisateur, qui en devient le propriétaire (RG8).<br>8. Le système ouvre l'assistant de finalisation de l'adresse (point d'extension « finalisation de l'adresse »).<br>9. L'utilisateur choisit « Terminer ».<br>10. Le système affiche la fiche de l'adresse créée. |
| | Scénarios alternatifs | 3a. L'utilisateur ajoute une photo : il choisit « Prendre une photo » ou « Choisir dans la galerie » ; pour l'appareil photo, le système explique l'autorisation avant de la demander ; le système affiche l'aperçu. Reprise à l'étape 3. À l'étape 7, le système envoie la photo au stockage et enregistre son adresse web.<br>4a. L'utilisateur place la position directement sur la carte. Reprise à l'étape 6.<br>8a. L'utilisateur ajoute des repères : extension « Gérer les repères » (CU08). Retour à l'étape 8.<br>8b. L'utilisateur ajoute des étapes : extension « Gérer les étapes du trajet » (CU09). Retour à l'étape 8. |
| | Scénarios d'exception | 5e1. Le GPS est désactivé : le système affiche « Le GPS est désactivé sur cet appareil. Activez-le et réessayez. ». Retour à l'étape 4.<br>5e2. L'autorisation de localisation est refusée : le système l'indique ; si le refus est définitif, il propose d'ouvrir les paramètres. Retour à l'étape 4.<br>7e1. Le nom est vide : le système affiche « Le nom est obligatoire ». Retour à l'étape 3.<br>7e2. La position n'est pas renseignée : le système affiche « Veuillez capturer la position GPS avant d'enregistrer. ». Retour à l'étape 4.<br>7e3. L'enregistrement échoue (réseau, serveur) : le système affiche un message d'erreur. Retour à l'étape 6. |
| **3. Fin et post-conditions** | Fin | Scénario nominal : après l'étape 10. Abandon possible avant l'étape 7. |
| | Post-conditions | Une ligne est insérée dans `addresses`, avec `owner_id` égal à l'identifiant de l'utilisateur. Le cas échéant, un fichier est créé dans `photos/<id>/` et `photo_url` est renseignée. La liste « Mes adresses » est mise à jour en temps réel. |
| **4. Compléments** | Ergonomie | Une photo prise alors que le système a fermé l'application est récupérée au retour. Une aide contextuelle est disponible sur le formulaire. L'assistant de finalisation ne propose pas de retour arrière : il se quitte par « Terminer ». |
| | Performance | Délai de capture GPS dépendant de l'appareil. |
| | Contraintes | Autorisations Android de localisation et d'appareil photo. |
| | Questions non résolues | L'adresse est insérée avant l'envoi de la photo. Si cet envoi échoue, l'adresse reste enregistrée sans photo et le formulaire reste ouvert : une nouvelle validation crée un doublon. Faut-il le mentionner comme limite ? |

Sources : `address_form_screen.dart:54-274,386-388,440-504` ; `photo_picker_service.dart` ; `step_wizard_screen.dart:154-170,227-229` ; `home_screen.dart:36-39`.

---

## CU05 : Modifier une adresse

Le Tableau 9 décrit le cas d'utilisation « Modifier une adresse ».

Tableau 9 : Description textuelle du cas d'utilisation « Modifier une adresse »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Modifier une adresse |
| | Acteur(s) | Propriétaire (principal) |
| | Description | Le propriétaire met à jour les informations, la position, la visibilité ou la photo d'une de ses adresses. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié et propriétaire de l'adresse (RG14). La fiche de l'adresse est affichée (CU07). |
| | Démarrage | Le propriétaire choisit « Modifier » sur la fiche ou dans le menu ⋮ de l'adresse. |
| **2. Scénarios** | Scénario nominal | 1. Le propriétaire choisit « Modifier ».<br>2. Le système affiche le formulaire pré-rempli avec les valeurs actuelles.<br>3. Le propriétaire modifie les informations souhaitées et valide.<br>4. Le système vérifie les saisies (RG9, RG10).<br>5. Le système enregistre les modifications de l'adresse.<br>6. Le système affiche la fiche mise à jour. |
| | Scénarios alternatifs | 3a. Le propriétaire remplace ou retire la photo : à l'étape 5, le système envoie la nouvelle photo, puis supprime l'ancienne du stockage (RG13).<br>3b. Le propriétaire capture une nouvelle position ou la déplace sur la carte. Reprise à l'étape 3.<br>3c. Le propriétaire abandonne : le système revient à la fiche sans modification. |
| | Scénarios d'exception | 4e1. Le nom est vide : le système affiche « Le nom est obligatoire ». Retour à l'étape 3.<br>5e1. L'enregistrement échoue (réseau, serveur) : le système affiche un message d'erreur. Retour à l'étape 3. |
| **3. Fin et post-conditions** | Fin | Scénario nominal : après l'étape 6, ou abandon (3c). |
| | Post-conditions | La ligne de `addresses` est mise à jour. L'ancien fichier de photo est supprimé s'il a été remplacé ou retiré. |
| **4. Compléments** | Ergonomie | Même formulaire que pour la création (CU04), avec un titre « Modifier l'adresse ». |
| | Performance | — |
| | Contraintes | — |
| | Questions non résolues | La mise à jour ne vérifie pas le nombre de lignes modifiées : un refus silencieux par la sécurité de la base (RLS) ne serait pas signalé. |

Sources : `address_form_screen.dart:21-30,197-234,284-285` ; `address_detail_screen.dart:456-466` ; `ui/address_actions_menu.dart:82-90` ; `core/photo_storage.dart:10-28`.

---

## CU06 : Supprimer une adresse

Le Tableau 10 décrit le cas d'utilisation « Supprimer une adresse ».

Tableau 10 : Description textuelle du cas d'utilisation « Supprimer une adresse »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Supprimer une adresse |
| | Acteur(s) | Propriétaire (principal) |
| | Description | Le propriétaire supprime définitivement une de ses adresses, avec toutes les données qui lui sont rattachées. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié et propriétaire de l'adresse (RG14). |
| | Démarrage | Le propriétaire choisit « Supprimer » sur la fiche ou dans le menu ⋮ de l'adresse. |
| **2. Scénarios** | Scénario nominal | 1. Le propriétaire choisit « Supprimer ».<br>2. Le système demande une confirmation, en précisant que les repères, étapes, favoris et liens de partage seront aussi supprimés.<br>3. Le propriétaire confirme.<br>4. Le système supprime l'adresse et vérifie que la suppression a eu lieu.<br>5. Le système supprime les photos de l'adresse et de ses repères.<br>6. Le système revient à l'écran précédent, d'où l'adresse a disparu. |
| | Scénarios alternatifs | 3a. Le propriétaire annule : le système ferme la confirmation sans rien supprimer. Fin du cas. |
| | Scénarios d'exception | 4e1. Aucune ligne n'a été supprimée (droits insuffisants ou adresse déjà supprimée) : le système affiche « Suppression impossible : l'adresse n'a pas été supprimée. Vérifiez vos droits puis réessayez. ». Fin du cas.<br>4e2. Le serveur est injoignable : le système affiche « Suppression impossible. Vérifiez votre connexion et réessayez. ». Fin du cas.<br>5e1. La suppression des photos échoue : l'erreur est ignorée, l'adresse reste supprimée. |
| **3. Fin et post-conditions** | Fin | Après l'étape 6, ou annulation (3a). |
| | Post-conditions | La ligne de `addresses` est supprimée. La base supprime en cascade les lignes liées de `landmarks`, `route_steps`, `favorites` et `share_links`, puis, par la cascade des liens, celles de `share_link_redemptions` et `share_link_uses` (RG15). Les fichiers de `photos/<id>/` sont supprimés par l'application. |
| **4. Compléments** | Ergonomie | Le bouton de confirmation est de couleur « erreur » (rouge). |
| | Performance | — |
| | Contraintes | Suppression réservée au propriétaire par la base (politique `addresses_delete_own`) : un autre utilisateur obtient l'exception 4e1. |
| | Questions non résolues | Aucune. Les `ON DELETE CASCADE` sont confirmés dans la base. |

Sources : `core/address_actions.dart:10-86` ; `address_detail_screen.dart:180-215` ; `core/photo_storage.dart:32-48` ; `schema_details.md:699,709,729,769,799,814,865-871`.

---

## CU07 : Consulter une adresse

Le Tableau 11 décrit le cas d'utilisation « Consulter une adresse ».

Tableau 11 : Description textuelle du cas d'utilisation « Consulter une adresse »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Consulter une adresse |
| | Acteur(s) | Utilisateur (principal) |
| | Description | L'utilisateur affiche la liste de ses adresses, puis la fiche complète d'une adresse : informations, carte, repères et étapes. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié (CU02). L'adresse consultée lui appartient ou est publique (RG16). |
| | Démarrage | L'utilisateur ouvre l'onglet « Adresses ». |
| **2. Scénarios** | Scénario nominal | 1. L'utilisateur ouvre l'onglet « Adresses ».<br>2. Le système affiche la liste de ses adresses, de la plus récente à la plus ancienne, tenue à jour en temps réel.<br>3. L'utilisateur choisit une adresse.<br>4. Le système récupère l'adresse, ses repères (par rang), ses étapes (par ordre) et indique si elle est en favori.<br>5. Le système affiche la fiche : photo, nom, visibilité, type de repérage, localité, description, coordonnées GPS, carte du trajet, repères et étapes.<br>6. L'utilisateur choisit un repère ou une étape.<br>7. Le système en affiche le détail. |
| | Scénarios alternatifs | 1a. L'utilisateur arrive depuis la page d'accueil, la recherche (CU10) ou ses favoris (CU11). Reprise à l'étape 3.<br>2a. L'utilisateur n'a aucune adresse : le système affiche « Aucune adresse enregistrée » et propose d'en créer une (CU04).<br>5a. L'utilisateur n'est pas le propriétaire : les actions Partager, Modifier, Supprimer et Ajouter un repère ne sont pas proposées (RG14). Si l'adresse est privée, la capture d'écran est bloquée sur Android (RG17).<br>5b. L'utilisateur passe la carte en vue plan ou satellite. |
| | Scénarios d'exception | 4e1. L'adresse est introuvable ou non autorisée : le système affiche un message « adresse introuvable » et un bouton de retour. Fin du cas.<br>4e2. Le serveur est injoignable : le système affiche un message d'erreur avec un bouton « Réessayer ». Retour à l'étape 4. |
| **3. Fin et post-conditions** | Fin | L'utilisateur quitte la fiche. |
| | Post-conditions | Aucune donnée n'est modifiée. |
| **4. Compléments** | Ergonomie | Aides contextuelles sur le trajet et sur les repères. |
| | Performance | Liste synchronisée en temps réel ; trois lectures successives (adresse, repères, étapes) pour la fiche. |
| | Contraintes | Carte fournie par MapTiler : sans clé, un message indique que la carte est indisponible. |
| | Questions non résolues | Aucune. |

Sources : `home_screen.dart:36-39,130-155` ; `address_detail_screen.dart:60-127,405-600` ; `widgets/carte_widget.dart:10,60-96` ; `core/screen_security.dart:93`.

---

## CU08 : Gérer les repères

Le Tableau 12 décrit le cas d'utilisation « Gérer les repères ».

Tableau 12 : Description textuelle du cas d'utilisation « Gérer les repères »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Gérer les repères |
| | Acteur(s) | Propriétaire (principal) |
| | Description | Le propriétaire ajoute, modifie ou supprime les repères visibles (boutique, portail, arbre…) qui jalonnent le chemin jusqu'à son adresse. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié et propriétaire de l'adresse (RG14). La fiche de l'adresse (CU07) ou l'assistant de finalisation (CU04) est affiché. |
| | Démarrage | Le propriétaire choisit « Ajouter un repère », ou « Modifier » ou « Supprimer » sur un repère existant. |
| **2. Scénarios** | Scénario nominal (ajout) | 1. Le propriétaire choisit « Ajouter un repère ».<br>2. Le système affiche le formulaire du repère : nom, description, photo et position facultative.<br>3. Le propriétaire saisit le nom et, s'il le souhaite, la description.<br>4. Le propriétaire capture la position du repère par GPS ou la place sur la carte.<br>5. Le propriétaire valide.<br>6. Le système vérifie le nom et la position (RG19, RG20).<br>7. Le système vérifie que le repère est à moins de 5 000 mètres de l'adresse (RG21).<br>8. Le système enregistre le repère au rang suivant (RG22), ferme le formulaire et met à jour la liste des repères. |
| | Scénarios alternatifs | 3a. Le propriétaire ajoute une photo (appareil photo ou galerie) : à l'étape 8, le système l'envoie au stockage.<br>4a. Le propriétaire n'indique pas de position, ou l'efface. Reprise à l'étape 5.<br>7a. Le repère est à plus de 5 000 mètres : le système demande confirmation (« Repère très éloigné ») ; s'il confirme, reprise à l'étape 8 ; sinon, retour à l'étape 4.<br>1a. **Modification** : le propriétaire choisit « Modifier » sur un repère ; le système affiche le formulaire pré-rempli ; étapes 3 à 7 ; le système met à jour le repère en conservant son rang et supprime l'ancienne photo si elle a été remplacée.<br>1b. **Suppression** : le propriétaire choisit « Supprimer » sur un repère ; le système demande confirmation ; s'il confirme, le système supprime le repère et sa photo, puis affiche « Repère supprimé. ». Les étapes qui s'appuyaient sur ce repère sont conservées, sans repère associé (RG25). |
| | Scénarios d'exception | 6e1. Le nom est vide : le système affiche « Nom obligatoire ». Retour à l'étape 3.<br>6e2. Une seule des deux coordonnées est renseignée, ou une valeur est hors bornes : le système affiche l'erreur sous la position. Retour à l'étape 4.<br>8e1. L'enregistrement échoue : le système affiche « Impossible d'enregistrer le repère. Réessayez. ». Retour à l'étape 5.<br>1be1. Aucune ligne n'a été supprimée : le système affiche « Suppression impossible : le repère n'a pas été supprimé. ». |
| **3. Fin et post-conditions** | Fin | Après l'étape 8 (ou la fin de 1a ou 1b). Abandon possible avant la validation. |
| | Post-conditions | Une ligne est insérée, modifiée ou supprimée dans `landmarks`, et un fichier est ajouté ou supprimé dans `photos/<address_id>/`. Après une suppression, `route_steps.landmark_id` est remis à vide pour les étapes concernées. |
| **4. Compléments** | Ergonomie | Le détail d'un repère affiche aussi les étapes qui s'y rattachent. Une aide contextuelle est proposée sur les repères. |
| | Performance | — |
| | Contraintes | Autorisations de localisation et d'appareil photo. |
| | Questions non résolues | Aucune. La contrainte `route_steps_landmark_id_fkey` est `ON DELETE SET NULL`. Les bornes de latitude et de longitude d'un repère ne sont contrôlées que par l'application (RG20). |

Sources : `landmark_form_sheet.dart:26,68,158-390,465-466` ; `address_detail_screen.dart:217-272,329-352,584-597` ; `step_wizard_screen.dart:99-109` ; `schema_details.md:719,928-935`.

---

## CU09 : Gérer les étapes du trajet

Le Tableau 13 décrit le cas d'utilisation « Gérer les étapes du trajet ».

Tableau 13 : Description textuelle du cas d'utilisation « Gérer les étapes du trajet »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Gérer les étapes du trajet |
| | Acteur(s) | Propriétaire (principal) |
| | Description | Le propriétaire décrit, étape par étape, le chemin jusqu'à son adresse (consigne, distance, direction), en s'appuyant éventuellement sur un repère. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié et propriétaire de l'adresse (RG14). La fiche de l'adresse (CU07) ou l'assistant de finalisation (CU04) est affiché. |
| | Démarrage | Le propriétaire choisit « Ajouter une étape », ou « Modifier » ou « Supprimer » sur une étape existante. |
| **2. Scénarios** | Scénario nominal (ajout) | 1. Le propriétaire choisit « Ajouter une étape ».<br>2. Le système affiche le formulaire de l'étape : consigne, distance, direction et repère associé.<br>3. Le propriétaire saisit la consigne et, s'il le souhaite, la distance et la direction, puis choisit un repère de l'adresse.<br>4. Le propriétaire valide.<br>5. Le système vérifie la consigne (RG24).<br>6. Le système enregistre l'étape avec le numéro qui suit le plus grand numéro de l'adresse (RG24) et l'ajoute à la liste des étapes. |
| | Scénarios alternatifs | 3a. Le propriétaire n'associe aucun repère (RG25). Reprise à l'étape 4.<br>6a. Dans l'assistant de finalisation, le formulaire reste ouvert et vidé pour saisir l'étape suivante. Retour à l'étape 3.<br>1a. **Modification** : le propriétaire choisit « Modifier » sur une étape ; le système affiche le formulaire pré-rempli ; étapes 3 à 5 ; le système met à jour l'étape en conservant son numéro d'ordre.<br>1b. **Suppression** : le propriétaire choisit « Supprimer » sur une étape ; le système demande confirmation ; s'il confirme, le système supprime l'étape et affiche « Étape supprimée. ». |
| | Scénarios d'exception | 5e1. La consigne est vide : le système affiche « Instruction obligatoire ». Retour à l'étape 3.<br>6e1. L'enregistrement échoue (réseau, serveur) : le système affiche l'erreur. Retour à l'étape 4.<br>1be1. Aucune ligne n'a été supprimée : le système affiche « Suppression impossible : l'étape n'a pas été supprimée. ». |
| **3. Fin et post-conditions** | Fin | Après l'étape 6 (ou la fin de 1a ou 1b). Abandon possible avant la validation. |
| | Post-conditions | Une ligne est insérée, modifiée ou supprimée dans `route_steps`. |
| **4. Compléments** | Ergonomie | Les étapes sont affichées dans leur ordre, avec le repère associé. |
| | Performance | — |
| | Contraintes | — |
| | Questions non résolues | **Anomalie corrigée** (branche `corrections-memoire`) : le numéro d'une nouvelle étape valait « nombre d'étapes + 1 ». Après la suppression d'une étape intermédiaire, ce numéro pouvait déjà exister et la contrainte UNIQUE (`address_id`, `step_order`) bloquait l'ajout. Il vaut désormais « plus grand numéro de l'adresse + 1 » (fonction `prochainNumeroEtape`, `lib/models/route_step.dart`, testée par `test/route_step_order_test.dart`). Limites restantes : une distance non numérique est ignorée sans message ; les étapes ne peuvent pas être réordonnées. |

Sources : `route_step_form_sheet.dart:8,60-100,133-134` ; `step_wizard_screen.dart:111-152,340-418` ; `address_detail_screen.dart:274-323,662` ; `schema_details.md:714`.

---

## CU10 : Rechercher une adresse

Le Tableau 14 décrit le cas d'utilisation « Rechercher une adresse ».

Tableau 14 : Description textuelle du cas d'utilisation « Rechercher une adresse »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Rechercher une adresse |
| | Acteur(s) | Utilisateur (principal) |
| | Description | L'utilisateur retrouve une adresse à partir d'un mot de son nom, de sa localité ou de l'un de ses repères, dans un périmètre choisi. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié (CU02). |
| | Démarrage | L'utilisateur ouvre l'onglet « Recherche ». |
| **2. Scénarios** | Scénario nominal | 1. L'utilisateur ouvre l'onglet « Recherche ».<br>2. Le système affiche le champ de recherche, le choix du périmètre (Tout, Mes adresses, Publiques) et les adresses du périmètre.<br>3. L'utilisateur saisit un texte et lance la recherche.<br>4. Le système recherche les adresses dont le nom ou la localité contient le texte, et les repères dont le nom ou la description le contient (RG28).<br>5. Le système affiche les adresses trouvées, en précisant « Repère : … » pour celles trouvées grâce à un repère, avec leur état de favori.<br>6. L'utilisateur choisit une adresse.<br>7. Le système affiche sa fiche (CU07). |
| | Scénarios alternatifs | 3a. L'utilisateur change de périmètre : le système relance la recherche. Reprise à l'étape 5.<br>5a. Aucune adresse ne correspond : le système affiche un écran vide explicatif.<br>5b. L'utilisateur ajoute ou retire un favori depuis un résultat (CU11). |
| | Scénarios d'exception | 4e1. La session a expiré : le système affiche « Session expirée. Reconnectez-vous. ».<br>4e2. Le serveur est injoignable : le système affiche le message d'erreur. |
| **3. Fin et post-conditions** | Fin | L'utilisateur quitte l'onglet ou ouvre une adresse. |
| | Post-conditions | Aucune donnée n'est modifiée. |
| **4. Compléments** | Ergonomie | La recherche ne tient pas compte des majuscules. |
| | Performance | Pour chaque adresse trouvée par un repère et absente des premiers résultats, le système fait une lecture supplémentaire : le nombre de requêtes croît avec le nombre de repères trouvés. |
| | Contraintes | Le périmètre « Tout » dépend des règles d'accès de la base (RG16). |
| | Questions non résolues | Aucune (le filtre « Partagées avec moi » est exclu, décision Q4). |

Sources : `search_screen.dart:13,31,43-76,91-157,199-225`.

---

## CU11 : Gérer ses favoris

Le Tableau 15 décrit le cas d'utilisation « Gérer ses favoris ».

Tableau 15 : Description textuelle du cas d'utilisation « Gérer ses favoris »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Gérer ses favoris |
| | Acteur(s) | Utilisateur (principal) |
| | Description | L'utilisateur marque les adresses qu'il utilise souvent, les retire de ses favoris et consulte la liste de ses favoris. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié (CU02). L'adresse lui appartient ou est publique (RG26). |
| | Démarrage | L'utilisateur touche l'étoile d'une adresse (fiche, carte d'une liste, menu ⋮) ou ouvre l'onglet « Favoris ». |
| **2. Scénarios** | Scénario nominal | 1. L'utilisateur touche l'étoile d'une adresse qui n'est pas en favori.<br>2. Le système affiche immédiatement l'étoile pleine et enregistre le favori.<br>3. L'utilisateur ouvre l'onglet « Favoris ».<br>4. Le système affiche les adresses favorites, de la plus récemment ajoutée à la plus ancienne.<br>5. L'utilisateur choisit une adresse.<br>6. Le système affiche sa fiche (CU07). |
| | Scénarios alternatifs | 1a. L'adresse est déjà en favori : le système affiche l'étoile vide et supprime le favori.<br>4a. L'utilisateur retire une adresse de la liste : le système la retire et propose « Annuler » pendant quelques secondes ; s'il annule, le favori est rétabli.<br>4b. L'utilisateur n'a aucun favori : le système affiche un écran vide explicatif. |
| | Scénarios d'exception | 2e1. L'enregistrement échoue, y compris quand la base refuse le favori d'une adresse que l'utilisateur ne peut pas consulter directement (RG26) : le système rétablit l'étoile dans son état précédent et affiche un message d'erreur.<br>4e1. Le chargement échoue : le système affiche une erreur avec un bouton « Réessayer ». |
| **3. Fin et post-conditions** | Fin | Après l'étape 2 (ou 1a), ou à la sortie de l'onglet « Favoris ». |
| | Post-conditions | Une ligne est insérée dans `favorites` ou en est supprimée. Le couple (`user_id`, `address_id`) est unique (RG27). |
| **4. Compléments** | Ergonomie | Changement d'état immédiat (affichage optimiste) ; annulation possible du retrait. |
| | Performance | Liste chargée en deux lectures (identifiants des favoris, puis adresses). |
| | Contraintes | Une adresse devenue inaccessible disparaît des favoris sans suppression du favori (RG26). |
| | Questions non résolues | Aucune. |

Sources : `core/favorites.dart:19-67` ; `favorites_screen.dart:41-130` ; `address_detail_screen.dart:383-400,440-447` ; `ui/address_actions_menu.dart:53-64` ; `schema_details.md:739,897-919`.

---

## CU12 : Calculer un itinéraire

Le Tableau 16 décrit le cas d'utilisation « Calculer un itinéraire ».

Tableau 16 : Description textuelle du cas d'utilisation « Calculer un itinéraire »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Calculer un itinéraire |
| | Acteur(s) | Utilisateur (principal) ; OSRM (secondaire) |
| | Description | L'utilisateur obtient sur la carte l'itinéraire routier entre sa position et l'adresse, direct ou en passant par les repères, avec sa distance et sa durée. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié. La fiche de l'adresse (CU07) ou d'une adresse partagée (CU17) est affichée. L'appareil est connecté à Internet. |
| | Démarrage | L'utilisateur choisit « Itinéraire » dans la section Trajet. |
| **2. Scénarios** | Scénario nominal | 1. L'utilisateur choisit « Itinéraire ».<br>2. Le système vérifie que la localisation est activée et autorisée, puis récupère la position actuelle.<br>3. Le système demande à OSRM l'itinéraire en voiture entre la position actuelle et l'adresse (RG29).<br>4. OSRM renvoie l'itinéraire : tracé, distance, durée et manœuvres.<br>5. Le système affiche le tracé sur la carte, avec sa distance et sa durée. |
| | Scénarios alternatifs | 3a. L'option « Passer par les repères » est active et l'adresse a des repères positionnés : le système sélectionne les repères utilisables (RG30), puis demande à OSRM à la fois l'itinéraire direct et l'itinéraire par les repères. À l'étape 5, il affiche les deux pour les comparer, met en avant celui par les repères et signale s'il est beaucoup plus long ou si des repères sont loin de la route.<br>4a. Aucun itinéraire par les repères n'est trouvé : le système affiche l'itinéraire direct et l'indique (RG31).<br>5a. L'utilisateur active ou désactive l'option : le système recalcule depuis la même position. Retour à l'étape 3.<br>5b. L'utilisateur choisit de nouveau « Itinéraire » : le système masque l'itinéraire. Fin du cas. |
| | Scénarios d'exception | 2e1. Le GPS est désactivé : le système affiche « Activez le GPS pour calculer un itinéraire. ». Fin du cas.<br>2e2. L'autorisation de localisation est refusée : le système affiche « Autorisez la localisation pour calculer un itinéraire. ». Fin du cas.<br>4e1. OSRM ne trouve aucun itinéraire, ne répond pas en 15 secondes ou renvoie une erreur : le système affiche « Aucun itinéraire trouvé. Utilisez le bouton Naviguer. ». Fin du cas. |
| **3. Fin et post-conditions** | Fin | Après l'étape 5, ou masquage (5b). |
| | Post-conditions | Aucune donnée n'est enregistrée sur le serveur. Le choix de l'option « Passer par les repères » est mémorisé pour l'adresse jusqu'à la fermeture de l'application. |
| **4. Compléments** | Ergonomie | Comparaison visuelle des deux trajets ; aides contextuelles sur le trajet. |
| | Performance | Les deux calculs sont lancés en parallèle ; délai maximal de 15 secondes par appel à OSRM ; au plus 10 points par requête. |
| | Contraintes | Mode voiture uniquement ; service OSRM public, sans garantie de disponibilité. |
| | Questions non résolues | Aucune. |

Sources : `trajet_widgets.dart:79-118,119-240,365-410` ; `core/route_service.dart:155-170,262-410`.

---

## CU13 : Suivre le guidage

Le Tableau 17 décrit le cas d'utilisation « Suivre le guidage ».

Tableau 17 : Description textuelle du cas d'utilisation « Suivre le guidage »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Suivre le guidage |
| | Acteur(s) | Utilisateur (principal) |
| | Description | L'utilisateur est guidé en temps réel jusqu'à l'adresse : manœuvre suivante, repères atteints, distance restante et arrivée. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié. La fiche de l'adresse (CU07) ou d'une adresse partagée (CU17) est affichée. L'appareil est connecté à Internet et dispose d'un GPS. |
| | Démarrage | L'utilisateur choisit « Guidage » dans la section Trajet. |
| **2. Scénarios** | Scénario nominal | 1. L'utilisateur choisit « Guidage ».<br>2. Le système ouvre l'écran de guidage, vérifie que la localisation est activée et autorisée, puis récupère la position actuelle.<br>3. Le système calcule l'itinéraire (inclusion de « Calculer un itinéraire », CU12), par les repères encore utiles si l'option est active.<br>4. Le système affiche la carte centrée sur l'utilisateur, la prochaine manœuvre et la distance restante.<br>5. L'utilisateur se déplace.<br>6. Le système suit la position, passe à la manœuvre suivante et signale chaque repère atteint (RG32).<br>7. L'utilisateur arrive à moins de 30 mètres de l'adresse.<br>8. Le système annonce l'arrivée. |
| | Scénarios alternatifs | 3a. Aucun itinéraire par les repères n'est trouvé : le système utilise l'itinéraire direct et l'indique (RG31).<br>6a. L'utilisateur s'écarte de plus de 60 mètres de l'itinéraire : le système recalcule l'itinéraire (au plus une fois toutes les 15 secondes), en ne gardant que les repères non encore atteints. Retour à l'étape 4.<br>5a. L'utilisateur quitte le guidage : le système revient à la fiche. Fin du cas. |
| | Scénarios d'exception | 2e1. Le GPS est désactivé : le système affiche « Activez le GPS pour démarrer le guidage. ». Fin du cas.<br>2e2. L'autorisation est refusée : le système affiche « Autorisez la localisation pour démarrer le guidage. ». Fin du cas.<br>2e3. La position n'est pas obtenue en 20 secondes : le système affiche « Impossible de récupérer votre position actuelle. ». Fin du cas.<br>3e1. Aucun itinéraire n'est trouvé : le système affiche « Aucun itinéraire trouvé. Essayez le bouton Naviguer. ». Fin du cas. |
| **3. Fin et post-conditions** | Fin | Après l'étape 8, ou sortie (5a). |
| | Post-conditions | Aucune donnée n'est enregistrée. |
| **4. Compléments** | Ergonomie | Vibration légère et message à chaque repère atteint ; la carte suit l'utilisateur. Si l'adresse est privée et que l'utilisateur n'en est pas le propriétaire, la capture d'écran est bloquée (RG17). |
| | Performance | Position mise à jour tous les 5 mètres parcourus. |
| | Contraintes | Mode voiture uniquement ; consommation de batterie liée au GPS. |
| | Questions non résolues | Aucune. |

Sources : `trajet_widgets.dart:244-258` ; `navigation_screen.dart:116-275`.

---

## CU14 : Ouvrir la navigation dans Google Maps

Le Tableau 18 décrit le cas d'utilisation « Ouvrir la navigation dans Google Maps ».

Tableau 18 : Description textuelle du cas d'utilisation « Ouvrir la navigation dans Google Maps »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Ouvrir la navigation dans Google Maps |
| | Acteur(s) | Utilisateur (principal) ; Google Maps (secondaire) |
| | Description | L'utilisateur transmet l'itinéraire vers l'adresse, et éventuellement ses repères, à l'application Google Maps pour y être guidé. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié. La fiche de l'adresse (CU07) ou d'une adresse partagée (CU17) est affichée. |
| | Démarrage | L'utilisateur choisit « Naviguer » dans la section Trajet. |
| **2. Scénarios** | Scénario nominal | 1. L'utilisateur choisit « Naviguer ».<br>2. Le système prépare la demande d'itinéraire en voiture vers l'adresse, avec la position de départ si elle est connue.<br>3. Le système transmet la demande à Google Maps.<br>4. Google Maps s'ouvre et affiche l'itinéraire. |
| | Scénarios alternatifs | 2a. L'option « Passer par les repères » est active et l'adresse a des repères positionnés : le système ajoute jusqu'à 9 repères comme points de passage (RG33).<br>2b. La position de départ n'est pas connue : Google Maps utilise la position actuelle de l'appareil. |
| | Scénarios d'exception | 3e1. Google Maps (ou un navigateur) ne peut pas être ouvert : le système affiche « Impossible d'ouvrir Google Maps. ». Fin du cas. |
| **3. Fin et post-conditions** | Fin | Après l'étape 4. |
| | Post-conditions | Aucune donnée n'est enregistrée par le système. |
| **4. Compléments** | Ergonomie | Solution de secours lorsque le calcul interne (CU12) échoue. |
| | Performance | — |
| | Contraintes | Au-delà de 9 repères, les suivants ne sont pas transmis. |
| | Questions non résolues | Aucune. |

Sources : `trajet_widgets.dart:261-280` ; `core/navigation_launcher.dart:10-34`.

---

## CU15 : Créer un lien de partage

Le Tableau 19 décrit le cas d'utilisation « Créer un lien de partage ».

Tableau 19 : Description textuelle du cas d'utilisation « Créer un lien de partage »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Créer un lien de partage |
| | Acteur(s) | Propriétaire (principal) |
| | Description | Le propriétaire génère un lien temporaire vers une de ses adresses, en fixant sa durée de validité et le nombre de personnes autorisées, puis l'envoie par l'application de son choix. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié et propriétaire de l'adresse (RG34). |
| | Démarrage | Le propriétaire choisit « Partager » sur la fiche ou dans le menu ⋮ de l'adresse. |
| **2. Scénarios** | Scénario nominal | 1. Le propriétaire choisit « Partager ».<br>2. Le système affiche le panneau de partage, avec la durée de validité (7 jours par défaut), le nombre de personnes (1 par défaut) et la liste des liens existants.<br>3. Le propriétaire choisit la durée et le nombre de personnes, puis « Créer le lien ».<br>4. Le système vérifie que l'utilisateur est le propriétaire de l'adresse et que la durée et le nombre sont valides (RG34, RG35, RG36).<br>5. Le système calcule la date d'expiration et enregistre un lien actif, doté d'un jeton unique.<br>6. Le système actualise la liste des liens et ouvre le menu de partage du téléphone, avec un message contenant le lien (RG43).<br>7. Le propriétaire choisit une application (messagerie, SMS…) et envoie le message. |
| | Scénarios alternatifs | 7a. Le propriétaire ferme le menu de partage sans envoyer : le lien reste créé et peut être renvoyé plus tard (CU16). |
| | Scénarios d'exception | 4e1. La durée est invalide : le système affiche « Durée de validité invalide. ». Retour à l'étape 3.<br>4e2. Le nombre de personnes est invalide : le système affiche « Nombre de personnes invalide. ». Retour à l'étape 3.<br>4e3. L'adresse n'existe plus ou n'appartient pas à l'utilisateur : le système affiche « Impossible de partager cette adresse : elle n'existe plus. ». Fin du cas.<br>4e4. La session a expiré : le système affiche « Connecte-toi pour créer un lien. ». Fin du cas.<br>5e1. Le serveur est injoignable : le système affiche « Création du lien impossible. Réessayez. ». Retour à l'étape 3. |
| **3. Fin et post-conditions** | Fin | Après l'étape 7, ou 7a. |
| | Post-conditions | Une ligne est insérée dans `share_links`, avec le statut ACTIVE, `created_by` égal à l'utilisateur, `expires_at` calculée (ou vide pour « Jamais »), `max_uses` et `token`. |
| **4. Compléments** | Ergonomie | Le message envoyé est rédigé à l'avance. |
| | Performance | — |
| | Contraintes | Sécurité : la création passe obligatoirement par la fonction serveur `create_share_link` ; l'insertion directe dans la table est interdite aux clients. |
| | Questions non résolues | Aucune. |

Sources : `share_link_sheet.dart:28-152` ; `20261104_000002…sql:13-82` ; `lib/models/share_link.dart:1-16`.

---

## CU16 : Gérer ses liens de partage

Le Tableau 20 décrit le cas d'utilisation « Gérer ses liens de partage ».

Tableau 20 : Description textuelle du cas d'utilisation « Gérer ses liens de partage »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Gérer ses liens de partage |
| | Acteur(s) | Propriétaire (principal) |
| | Description | Le propriétaire suit les liens créés pour une adresse (état, expiration, utilisation), consulte qui les a ouverts, les renvoie ou les révoque. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié et propriétaire de l'adresse. |
| | Démarrage | Le propriétaire ouvre le panneau de partage d'une adresse. |
| **2. Scénarios** | Scénario nominal | 1. Le propriétaire ouvre le panneau de partage.<br>2. Le système affiche les liens de l'adresse, du plus récent au plus ancien, avec leur état (Actif, Expiré, Complet, Révoqué), leur expiration et leur utilisation (« x sur y personnes ») (RG37).<br>3. Le propriétaire choisit de révoquer un lien.<br>4. Le système demande confirmation.<br>5. Le propriétaire confirme.<br>6. Le système révoque le lien (RG40), actualise la liste et affiche « Lien révoqué. ». |
| | Scénarios alternatifs | 3a. Le propriétaire choisit de renvoyer un lien : le système ouvre le menu de partage du téléphone avec ce lien. Fin du cas.<br>3b. Le propriétaire consulte l'historique d'un lien : le système affiche les personnes (nom et adresse électronique) qui l'ont ouvert, avec la date, ou « Ce lien n'a encore été consulté par personne. ». Retour à l'étape 2.<br>5a. Le propriétaire annule : le lien reste actif. Retour à l'étape 2. |
| | Scénarios d'exception | 2e1. Le chargement échoue : le système affiche « Impossible de charger les liens. ».<br>6e1. Le lien est introuvable, n'a pas été créé par l'utilisateur, ou le serveur est injoignable : le système affiche « Révocation impossible. Réessayez. ». Retour à l'étape 2. |
| **3. Fin et post-conditions** | Fin | Fermeture du panneau. |
| | Post-conditions | Après une révocation, la ligne de `share_links` a le statut REVOKED et `revoked_at` est renseignée. Le lien ne fonctionne plus pour personne. |
| **4. Compléments** | Ergonomie | La page d'accueil affiche le nombre de liens actifs, calculé avec la même règle (RG37). |
| | Performance | Utilisation des liens comptée par lots de 100 identifiants. |
| | Contraintes | La révocation passe par la fonction serveur `revoke_share_link`, qui ne révoque que les liens créés par l'utilisateur. |
| | Questions non résolues | Aucune. |

Sources : `share_link_sheet.dart:65-85,145-298,303-314,446` ; `core/share_links.dart:14-49` ; `lib/models/share_link.dart:157-178` ; `20261104_000001…sql:260-287` ; `welcome_screen.dart:225-256`.

---

## CU17 : Ouvrir un lien partagé

Le Tableau 21 décrit le cas d'utilisation « Ouvrir un lien partagé ».

Tableau 21 : Description textuelle du cas d'utilisation « Ouvrir un lien partagé »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Ouvrir un lien partagé |
| | Acteur(s) | Destinataire (principal) |
| | Description | Le destinataire ouvre le lien reçu et consulte, en lecture seule, l'adresse partagée avec ses repères et ses étapes. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | Le destinataire a reçu un lien de partage. L'application est installée. Une session est ouverte : sinon, le lien est mémorisé et l'authentification (CU02) est demandée d'abord. |
| | Démarrage | Le destinataire touche le lien reçu. |
| **2. Scénarios** | Scénario nominal | 1. Le destinataire touche le lien reçu.<br>2. Le système ouvre l'application sur ce lien et transmet son jeton au serveur.<br>3. Le système vérifie que le lien existe, qu'il n'est ni révoqué ni expiré et qu'il reste une place (RG38).<br>4. Le système enregistre l'utilisation du lien par le destinataire (RG39).<br>5. Le système affiche l'adresse en lecture seule : informations, carte, repères, étapes et délai avant expiration. |
| | Scénarios alternatifs | 2a. Aucune session n'est ouverte : le système mémorise le lien et affiche l'écran de connexion (CU02), puis reprend à l'étape 3.<br>4a. Le destinataire a déjà utilisé ce lien : le système n'enregistre pas de nouvelle utilisation. Reprise à l'étape 5.<br>4b. Le destinataire est le propriétaire de l'adresse : le système affiche l'adresse sans enregistrer d'utilisation. Reprise à l'étape 5.<br>5a. Le lien expire pendant la consultation : le système remplace l'adresse par « Ce lien a expiré ».<br>5b. Le destinataire calcule un itinéraire (CU12) ou lance le guidage (CU13). |
| | Scénarios d'exception | 3e1. Le lien est inconnu : le système affiche « Lien invalide. Vérifie le lien ou demande-en un nouveau. ». Fin du cas.<br>3e2. Le lien est expiré : le système affiche « Ce lien a expiré. Demande un nouveau lien au propriétaire. ». Fin du cas.<br>3e3. Le lien est révoqué : le système affiche « Ce lien a été désactivé par son auteur. ». Fin du cas.<br>3e4. Le lien est complet : le système affiche « Ce lien a déjà été utilisé par le nombre de personnes autorisé. ». Fin du cas.<br>3e5. Le serveur est injoignable : le système affiche une erreur avec un bouton « Réessayer ». Retour à l'étape 2. |
| **3. Fin et post-conditions** | Fin | Le destinataire quitte l'écran de l'adresse partagée. |
| | Post-conditions | Lors d'une première ouverture par un destinataire autre que le propriétaire, une ligne est insérée dans `share_link_redemptions` et une dans `share_link_uses`. L'adresse apparaît dans « Partagées avec moi » (CU18). Le propriétaire en sera averti à sa prochaine connexion (RG42). |
| **4. Compléments** | Ergonomie | Compte à rebours actualisé chaque minute. Si l'adresse est privée, la capture d'écran est bloquée sur Android (RG17). |
| | Performance | La vérification et l'enregistrement sont faits en une seule fonction serveur, sous verrou. |
| | Contraintes | Le lien `https://mampionona-rakotovao.github.io/a/<jeton>` n'ouvre directement l'application que si le domaine est vérifié (fichier `assetlinks.json`, question Q7). |
| | Questions non résolues | L'écran « Ouvrir un lien » (`/share/open`), où l'on colle un lien ou un jeton, existe dans le code, mais aucun bouton de l'interface n'y mène. Faut-il le décrire comme scénario alternatif ? |

Sources : `shared_link_screen.dart:25-135` ; `core/shared_with_me.dart:80-111` ; `router.dart:84-124,181-195,332-340` ; `20261104_000001…sql:92-257` ; `redeem_share_screen.dart:37-75` ; `core/app_scaffold.dart:50`.

---

## CU18 : Consulter les adresses partagées avec soi

Le Tableau 22 décrit le cas d'utilisation « Consulter les adresses partagées avec soi ».

Tableau 22 : Description textuelle du cas d'utilisation « Consulter les adresses partagées avec soi »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Consulter les adresses partagées avec soi |
| | Acteur(s) | Destinataire (principal) |
| | Description | Le destinataire retrouve, dans une liste, les adresses que d'autres utilisateurs lui ont partagées et dont le lien est encore valide. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié (CU02). |
| | Démarrage | Le destinataire choisit « Partagées avec moi » (menu ⋮ ou liste d'adresses vide). |
| **2. Scénarios** | Scénario nominal | 1. Le destinataire choisit « Partagées avec moi ».<br>2. Le système récupère les adresses des liens encore valides que le destinataire a déjà ouverts (RG41).<br>3. Le système affiche la liste : nom, localité, photo, personne qui a partagé et délai avant expiration.<br>4. Le destinataire déplie une adresse.<br>5. Le système affiche ses repères et ses étapes. |
| | Scénarios alternatifs | 3a. La liste est vide : le système affiche un écran vide explicatif.<br>4a. Le destinataire choisit « Voir » sur une adresse : le système affiche l'adresse complète en lecture seule (informations, carte, repères, étapes), sans consommer de place, puisque le lien a déjà été utilisé par le destinataire (RG39). |
| | Scénarios d'exception | 2e1. Le chargement échoue : le système affiche un message d'erreur.<br>5e1. Le lien est devenu invalide entre-temps : le système affiche le message correspondant (voir CU17, 3e1 à 3e4). |
| **3. Fin et post-conditions** | Fin | Le destinataire quitte la liste. |
| | Post-conditions | Aucune donnée n'est modifiée : le lien a déjà été utilisé, aucune place n'est consommée (RG39). |
| **4. Compléments** | Ergonomie | Les vignettes des adresses privées sont protégées contre la capture d'écran (RG17). |
| | Performance | La liste est recalculée par le serveur à chaque ouverture : aucune copie n'est conservée sur l'appareil. |
| | Contraintes | — |
| | Questions non résolues | Aucune. |

Sources : `shared_with_me_screen.dart:50-130,160-240` ; `core/shared_with_me.dart:7-17` ; `lib/models/shared_address.dart` ; `20261104_000001…sql:290-341` ; `app_menu_button.dart:53` ; `home_screen.dart:161`.

---

## CU19 : Consulter l'aide

Le Tableau 23 décrit le cas d'utilisation « Consulter l'aide ».

Tableau 23 : Description textuelle du cas d'utilisation « Consulter l'aide »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Consulter l'aide |
| | Acteur(s) | Utilisateur (principal) |
| | Description | L'utilisateur trouve une explication sur l'usage de l'application, par recherche, par catégorie ou depuis l'écran où il se trouve. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié (CU02). |
| | Démarrage | L'utilisateur choisit « Aide » (menu ⋮ ou page d'accueil). |
| **2. Scénarios** | Scénario nominal | 1. L'utilisateur ouvre le centre d'aide.<br>2. Le système affiche le champ de recherche et les dix catégories d'articles.<br>3. L'utilisateur saisit des mots-clés.<br>4. Le système affiche les articles correspondants, en surlignant les mots trouvés.<br>5. L'utilisateur choisit un article.<br>6. Le système affiche l'article : résumé, étapes, astuces et articles liés. |
| | Scénarios alternatifs | 1a. L'utilisateur touche le bouton d'aide contextuelle d'un écran : le système affiche directement les articles liés à cet écran. Reprise à l'étape 5.<br>3a. L'utilisateur choisit une catégorie : le système affiche ses articles. Reprise à l'étape 5.<br>6a. L'utilisateur indique si l'article lui a été utile : le système mémorise sa réponse sur l'appareil.<br>6b. Le problème n'est pas résolu (point d'extension « problème non résolu ») : extension « Contacter le support » (CU20). |
| | Scénarios d'exception | 4e1. Aucun article ne correspond : le système l'indique et propose des suggestions.<br>5e1. L'article ou la catégorie demandés n'existent pas : le système affiche une page « introuvable ». |
| **3. Fin et post-conditions** | Fin | L'utilisateur quitte le centre d'aide. |
| | Post-conditions | Aucune donnée n'est enregistrée sur le serveur ; l'avis éventuel est conservé sur l'appareil. |
| **4. Compléments** | Ergonomie | Une visite guidée est proposée à la première utilisation. |
| | Performance | Contenu (62 articles) et recherche locaux : aucun appel réseau. |
| | Contraintes | Contenu mis à jour uniquement avec une nouvelle version de l'application. |
| | Questions non résolues | Aucune. |

Sources : `router.dart:349-373` ; `features/help/models/help_article.dart:5-16` ; `features/help/data/help_search.dart:16` ; `help_article_screen.dart:28-55` ; `features/help/widgets/contextual_help_button.dart` ; `help_content.dart` (62 occurrences de `HelpArticle(`).

---

## CU20 : Contacter le support

Le Tableau 24 décrit le cas d'utilisation « Contacter le support ».

Tableau 24 : Description textuelle du cas d'utilisation « Contacter le support »

| Volet | Rubrique | Contenu |
|---|---|---|
| **1. Identification** | Nom | Contacter le support |
| | Acteur(s) | Utilisateur (principal) ; Client de messagerie (secondaire) |
| | Description | L'utilisateur écrit au support de l'application au moyen d'un courriel pré-rempli contenant les informations techniques utiles. |
| | Auteur | RAZAFINDRAIMINDRA Mampionona Rakotovao |
| | Date | [JJ/MM/2026] |
| | Pré-conditions | L'utilisateur est authentifié et se trouve dans le centre d'aide (CU19). |
| | Démarrage | L'utilisateur choisit « Contacter le support » dans le centre d'aide ou dans un article. |
| **2. Scénarios** | Scénario nominal | 1. L'utilisateur choisit « Contacter le support ».<br>2. Le système prépare un courriel adressé au support, avec un objet, la version de l'application et la description du système de l'appareil.<br>3. Le système ouvre le Client de messagerie avec ce courriel pré-rempli.<br>4. L'utilisateur décrit son problème et envoie le courriel depuis le Client de messagerie. |
| | Scénarios alternatifs | 2a. La demande vient d'un article : l'objet contient le titre de l'article. |
| | Scénarios d'exception | 3e1. Aucun client de messagerie n'est disponible : le système copie l'adresse du support dans le presse-papiers et affiche « Aucune messagerie trouvée. Adresse copiée : … ». Fin du cas. |
| **3. Fin et post-conditions** | Fin | Après l'étape 4, ou 3e1. |
| | Post-conditions | Aucune donnée n'est enregistrée par le système. |
| **4. Compléments** | Ergonomie | L'utilisateur n'a pas à retrouver l'adresse du support ni la version de l'application. |
| | Performance | — |
| | Contraintes | L'adresse du support est fixée dans le code (`supportEmail`). |
| | Questions non résolues | Aucune. |

Sources : `features/help/support.dart:9-70` ; `help_center_screen.dart:233,380` ; `help_article_screen.dart:92`.
