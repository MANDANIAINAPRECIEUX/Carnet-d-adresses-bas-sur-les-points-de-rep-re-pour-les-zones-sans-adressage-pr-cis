# Tests manuels et signature de l'APK (branche `corrections-memoire`)

> Document de travail pour l'étudiant.

## 1. Ordre conseillé

1. Exécuter `supabase/migrations/20261211_000002_durcissement_rls.sql` dans l'éditeur SQL de Supabase.
2. Construire et installer l'APK de la branche : `flutter build apk --release --dart-define-from-file=dart_defines.json`.
3. Dérouler les tests du tableau 2, avec **deux comptes** (A = propriétaire, B = destinataire) et deux téléphones, ou un téléphone en se déconnectant entre les étapes.

## 2. Tests manuels

| N° | Test | Étapes | Résultat attendu | Ce qui est vérifié |
|---|---|---|---|---|
| T1 | Connexion par e-mail | Se déconnecter, puis se connecter avec le compte A. | Page d'accueil affichée, aucun message d'erreur. | Suppression d'`ensureProfile()` sans effet de bord. |
| T2 | Connexion Google (première fois) | Se connecter avec un compte Google jamais utilisé. | Connexion réussie ; dans Supabase (Table Editor → `profiles`), une ligne existe avec le nom Google. | Création du profil par le seul déclencheur. |
| T3 | Inscription par e-mail | Créer un compte C, saisir le code reçu. | Session ouverte ; ligne `profiles` avec le nom saisi. | RG5 sans `ensureProfile()`. |
| T4 | Adresse publique d'un autre utilisateur | Avec A, créer une adresse **publique** avec un repère et une étape. Avec B : Recherche → périmètre « Publiques ». | B voit l'adresse, l'ouvre et voit le repère et l'étape. | Politiques `*_select` limitées à `authenticated` : la lecture connectée fonctionne toujours. |
| T5 | Adresse publique sans connexion (contrôle API) | Dans un terminal : `curl "https://fruewgugbnugatjaxvyb.supabase.co/rest/v1/addresses?select=name" -H "apikey: <clé anon>"` | Réponse `[]` (aucune ligne). Avant la migration, les adresses publiques apparaissaient. | Fermeture de la lecture anonyme. |
| T6 | Création d'un lien | Avec A : fiche de l'adresse → Partager → 1 personne, 7 jours → Créer. | Le lien apparaît « Actif, 0 sur 1 personne » ; le menu de partage s'ouvre. | CU15 inchangé. |
| T7 | Ouverture du lien | Avec B, ouvrir le lien reçu. | Adresse affichée en lecture seule ; « Partagées avec moi » contient l'adresse. | CU17 et `redeem_share_link` inchangés. |
| T8 | Lien complet | Avec C, ouvrir le même lien. | Message « Ce lien a déjà été utilisé par le nombre de personnes autorisé. » | RG38. |
| T9 | Historique d'un lien | Avec A : Partager → historique du lien. | **Nom et e-mail de B** affichés avec la date. | Nouvelle politique `profiles_select_own_or_link_openers` (point le plus sensible). |
| T10 | Notification | Fermer l'application avec A ; faire ouvrir un **nouveau** lien de A par B ; rouvrir l'application avec A. | Message « B a ouvert « … » » avec le son. | Lecture du profil de B par `share_notifications.dart:212`. |
| T11 | Profil d'un inconnu (contrôle) | Avec B, depuis le terminal ou l'API, lire `profiles` sans filtre (jeton de B). | Seuls le profil de B et ceux des personnes ayant ouvert les liens de B sont renvoyés. | Fin de la lecture de tous les e-mails. |
| T12 | Révocation | Avec A, révoquer le lien ; avec B, rouvrir le lien. | B : « Ce lien a été désactivé par son auteur. » ; l'adresse disparaît de « Partagées avec moi ». | RG40, RG41. |
| T13 | Étape après suppression intermédiaire | Avec A, sur une adresse : ajouter 3 étapes ; supprimer l'étape 2 ; ajouter une étape. | La nouvelle étape porte le **numéro 4** et s'enregistre sans erreur. Avant la correction : refus de la base. | Correction 2.1 (RG24). |
| T14 | Assistant de création | Créer une adresse, ajouter 2 étapes dans l'assistant. | Libellés « Étape 1 », « Étape 2 », puis « Ajouter cette étape (#3) ». | Libellés alignés sur `prochainNumeroEtape`. |
| T15 | Suppression d'adresse | Avec A, supprimer une adresse partagée. | Adresse supprimée ; le lien devient « invalide » pour B. | Cascades (RG15) inchangées. |

Si T9 ou T10 échoue après la migration, revenir provisoirement à l'ancienne politique :

```sql
DROP POLICY IF EXISTS profiles_select_own_or_link_openers ON public.profiles;
CREATE POLICY profiles_select_authenticated ON public.profiles
  FOR SELECT USING (auth.role() = 'authenticated');
```

## 3. Créer la clé de signature (à faire soi-même, hors du dépôt)

1. Créer la clé **hors du dossier du projet** (par exemple dans `~/cles/`) :

   ```bash
   mkdir -p ~/cles
   keytool -genkey -v -keystore ~/cles/upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

   `keytool` demande deux mots de passe (magasin et clé) et un nom. Les noter dans un gestionnaire de mots de passe : **une clé perdue empêche toute mise à jour de l'application déjà installée**. Sauvegarder aussi le fichier `.jks` ailleurs que sur l'ordinateur.

2. Copier le modèle et le compléter :

   ```bash
   cp android/key.properties.example android/key.properties
   ```

   Renseigner `storePassword`, `keyPassword`, `keyAlias=upload` et `storeFile=/home/mampy/cles/upload-keystore.jks`. Vérifier qu'il est ignoré : `git check-ignore -v android/key.properties`.

3. Construire : `flutter build apk --release --dart-define-from-file=dart_defines.json`. Sans `key.properties`, Gradle affiche un avertissement et signe encore avec la clé de débogage.

4. **Conséquences de la nouvelle clé** :
   - **Connexion Google** : ajouter l'empreinte SHA-1 de la nouvelle clé dans la console Google Cloud (client OAuth Android), sinon la connexion Google échouera sur l'APK signé. Empreinte : `keytool -list -v -keystore ~/cles/upload-keystore.jks -alias upload`.
   - **Liens d'application** (si Q7 = oui) : mettre l'empreinte SHA-256 de la nouvelle clé dans `/.well-known/assetlinks.json` du site GitHub Pages.
   - Un APK signé avec la nouvelle clé ne peut pas **remplacer** une version installée signée avec la clé de débogage : désinstaller l'ancienne version sur les téléphones avant d'installer la nouvelle.
