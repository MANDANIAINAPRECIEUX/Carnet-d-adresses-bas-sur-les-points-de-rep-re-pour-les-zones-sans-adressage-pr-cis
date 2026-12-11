# 5.4.3 Priorisation des cas d'utilisation

> **Notes de travail (à ne pas copier dans le mémoire)**
> - **Barème du brouillon** (point 1.1) : chaque cas reçoit une note de 1 à 3 pour trois critères. Total de 7 ou plus : priorité haute ; de 5 à 6 : moyenne ; 4 ou moins : basse. Le barème est ici appliqué aux 20 cas, avec une définition explicite de chaque note pour qu'elle soit vérifiable :
>   - **Valeur** : 3 = indispensable à l'objectif (décrire un lieu par des repères, y conduire, le partager) ; 2 = utile ; 1 = confort.
>   - **Risque** : 3 = service externe, concurrence d'accès ou sécurité côté serveur ; 2 = capteur de l'appareil, configuration externe ou suppression en cascade ; 1 = formulaire ou lecture simple.
>   - **Dépendance**, comptée d'après les préconditions, inclusions, extensions et données des fiches (`04_2_fiches_cu.md`) : 3 = au moins 5 cas en dépendent directement ; 2 = de 1 à 4 cas ; 1 = aucun.
> - **Méthode** : Processus Unifié. Les itérations sont rattachées aux phases d'UP du Tableau 17 du brouillon (Initialisation : semaines 1 et 2 ; Élaboration : semaines 1 à 5 ; Construction : semaines 3 à 10 ; Transition : semaines 11 et 12) et datées d'après `git log` (premier commit le 23/09/2026, semaine 1 = 23 au 29/09).
> - **Contradiction signalée** : CU01 « Créer un compte » obtient 7, donc une priorité haute, alors qu'il ne figure pas parmi les 8 cas à chaîne complète (décision Q10/D10). Deux solutions :
>   - (a) garder la note et ajouter CU01 en neuvième cas à chaîne complète ;
>   - (b) ramener sa valeur à 2, ce qui donne 6 (moyenne), au motif que la connexion Google crée aussi un compte (`google_sign_in_button.dart:28-39`, déclencheur `on_auth_user_created`).
>   
>   Le Tableau 25 garde la note du brouillon (valeur 3) ; **la décision revient à l'étudiant**. Aucun autre score ne contredit le choix des 8 cas.

## Texte pour le mémoire

La priorisation détermine l'ordre de réalisation des cas d'utilisation. Chaque cas est noté de 1 à 3 selon trois critères : sa valeur pour l'utilisateur, son risque technique et le nombre de cas qui en dépendent. Un total de 7 ou plus donne une priorité haute, un total de 5 à 6 une priorité moyenne, et un total de 4 ou moins une priorité basse. Le Tableau 25 présente le résultat.

Tableau 25 : Priorisation des cas d'utilisation

| CU | Cas d'utilisation | Valeur | Risque | Dépendance | Total | Priorité | Cas qui en dépendent |
|---|---|---|---|---|---|---|---|
| CU02 | S'authentifier | 3 | 2 | 3 | 8 | Haute | CU04 à CU20 (précondition) |
| CU04 | Créer une adresse | 3 | 2 | 3 | 8 | Haute | CU05, CU06, CU07, CU08, CU09, CU11, CU12, CU15 |
| CU12 | Calculer un itinéraire | 3 | 3 | 2 | 8 | Haute | CU13 (inclusion) |
| CU15 | Créer un lien de partage | 3 | 3 | 2 | 8 | Haute | CU16, CU17, CU18 |
| CU17 | Ouvrir un lien partagé | 3 | 3 | 2 | 8 | Haute | CU18, notification RG42 |
| CU01 | Créer un compte | 3 | 2 | 2 | 7 | Haute (voir la note) | CU02 (connexion par e-mail) |
| CU07 | Consulter une adresse | 3 | 1 | 3 | 7 | Haute | CU05, CU06, CU08, CU09, CU12, CU13, CU14, CU15 |
| CU08 | Gérer les repères | 3 | 2 | 2 | 7 | Haute | CU09, CU12, CU13 (repères de passage) |
| CU13 | Suivre le guidage | 3 | 3 | 1 | 7 | Haute | — |
| CU03 | Réinitialiser son mot de passe | 2 | 2 | 1 | 5 | Moyenne | — |
| CU06 | Supprimer une adresse | 2 | 2 | 1 | 5 | Moyenne | — |
| CU16 | Gérer ses liens de partage | 2 | 2 | 1 | 5 | Moyenne | — |
| CU05 | Modifier une adresse | 2 | 1 | 1 | 4 | Basse | — |
| CU09 | Gérer les étapes du trajet | 2 | 1 | 1 | 4 | Basse | — |
| CU10 | Rechercher une adresse | 2 | 1 | 1 | 4 | Basse | — |
| CU18 | Consulter les adresses partagées avec soi | 2 | 1 | 1 | 4 | Basse | — |
| CU19 | Consulter l'aide | 1 | 1 | 2 | 4 | Basse | CU20 (extension) |
| CU11 | Gérer ses favoris | 1 | 1 | 1 | 3 | Basse | — |
| CU14 | Ouvrir la navigation dans Google Maps | 1 | 1 | 1 | 3 | Basse | — |
| CU20 | Contacter le support | 1 | 1 | 1 | 3 | Basse | — |

> Justification des notes de risque (note de travail) :
> - risque 3 : CU12 et CU13 (OSRM, GPS en temps réel, recalcul) ; CU15 et CU17 (fonctions serveur sous verrou, liens profonds) ;
> - risque 2 : CU01 et CU03 (service d'e-mail), CU02 (connexion Google, redirections), CU04 et CU08 (GPS, appareil photo, stockage), CU06 (cascade), CU16 (comptage sur une seconde table) ;
> - risque 1 : les autres cas.
>
> Sources : `04_2_fiches_cu.md`, `route_service.dart:377,403`, D:410-575.

Le Processus Unifié organise le développement en phases, elles-mêmes découpées en itérations. Le Tableau 26 présente la répartition des cas d'utilisation dans ces itérations. Les cas de priorité haute, qui portent l'architecture et les risques majeurs, sont traités dès la phase d'Élaboration ou au début de la Construction.

Tableau 26 : Répartition des cas d'utilisation dans les itérations du Processus Unifié

| Phase d'UP | Itération | Période | Cas d'utilisation réalisés | Objectif de l'itération |
|---|---|---|---|---|
| Initialisation | — | Semaines 1 et 2 | — | Vision, périmètre, identification des acteurs et des cas d'utilisation |
| Élaboration | E1 | Semaine 1 (23 au 29/09) | CU02, CU04, CU07, CU05, CU06 | Architecture de référence (Flutter et Supabase) validée sur le cycle de vie d'une adresse |
| Élaboration | E2 | Semaine 2 (30/09 au 06/10) | CU08, CU09, CU10, CU11, première version de CU15 | Cœur métier : repères et étapes ; recherche et favoris |
| Construction | C1 | Semaines 3 et 4 (07 au 20/10) | CU01, CU03, CU02 (connexion Google), CU15 (lien de partage) | Comptes complets et partage par lien |
| Construction | C2 | Semaines 4 et 5 (14 au 27/10) | CU17, CU18, CU16, notification RG42 | Réception d'un lien et suivi par le propriétaire |
| Construction | C3 | Semaines 6 et 7 (28/10 au 10/11) | CU12, CU13, CU14, limites de partage (RG36, RG39) | Itinéraire, guidage et navigation externe |
| Construction | C4 | Semaine 7 (05/11) | CU19, CU20 | Aide et support |
| Transition | T1 | Semaines 11 et 12 | Tous (tests et corrections) | Tests sur smartphone, protection des captures, corrections issues de la vérification |

> Notes de travail :
> - Les dates viennent des messages de commit (`git log --reverse`) : « auth done et home_screen » et « Create address » (24/09) ; « repere et etape presque » (02/10) ; « favori et recehrceh » et « partage done » (04/10) ; « verification mail » (13/10) ; « mot de passe oublié » (14/10) ; « auth google done » et « partage lien done » (16/10) ; « adresse partagés avec moi done » (22/10) ; « notif done » (23/10) ; « itineraire indication » (01/11) ; « solo done » (04/11) ; « ajout d'aide » (05/11).
> - Écart avec un ordre piloté uniquement par les risques : CU12 et CU13 (risque 3) ont été réalisés en C3, et non en Élaboration. Ils dépendaient de la carte (01/10) et des repères positionnés (CU08), qui devaient exister d'abord. Cet écart peut être mentionné comme limite de l'application de la méthode.
> - Les semaines 8 à 10 (11/11 au 01/12) correspondent aux améliorations d'interface (page Bienvenue, barre d'onglets) et à la protection des captures, rattachées à la fin de la Construction.

## Conséquences pour la suite (décision Q10, ajustée par D10)

| CU | DSS (5.4.4) | Classes participantes | DSC (6.2) | DCC (6.3) |
|---|---|---|---|---|
| CU02, CU04, CU07, CU08, CU12, CU13, CU15, CU17 | Corps du mémoire | Oui | Oui | Oui |
| CU01 | Annexe (ou corps si l'option (a) de la note est retenue) | Non | Non | Non |
| CU03, CU05, CU06, CU09, CU10, CU11, CU14, CU16, CU18, CU19, CU20 | Annexe | Non | Non | Non |
