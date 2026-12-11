# Étape intermédiaire : diagrammes de classes participantes

> **Notes de travail (à ne pas copier dans le mémoire)**
> - Un fichier par cas de priorité haute dans `docs/uml/06b_classes_participantes/` ; PlantUML dans `plantuml/06b_classes_participantes/` ; rendus vérifiés dans `rendu/06b_classes_participantes/`.
> - Stéréotypes : « dialogue » (D), « contrôle » (C), « entité » (E). Les entités reprennent les classes et attributs du modèle du domaine (Figure 20).
> - Les règles du cours sont **vérifiées automatiquement** par le script de génération, qui échoue en cas de violation :
>   - les entités n'ont que des attributs, les contrôles que des opérations ;
>   - aucun dialogue n'est associé à une entité ;
>   - chaque acteur est relié à un seul dialogue.
> - **Acteur et entité homonymes** : l'acteur « Utilisateur » et l'entité « Utilisateur » (fondée sur `profiles`) coexistent dans CU04, CU07, CU12 et CU13. C'est admis en UML, car l'entité conserve les informations de la personne qui joue le rôle de l'acteur. Dans Visual Paradigm, ce sont deux éléments distincts (un acteur, une classe) : ne pas les fusionner.
> - **Nommage (décision 3.3)** : les classes participantes utilisent les noms du domaine pour les entités, et des noms de rôle en PascalCase pour les modules de fonctions (GardeNavigation, ServeurPartage…). La conception (6.2 à 6.6) utilise les vrais noms du code ; le Tableau 30 (`06_modele_domaine.md`) présente ce passage.
> - Le code contient **deux classes nommées `RouteStep`** : `lib/models/route_step.dart` (étape saisie, entité Étape) et `lib/core/route_service.dart:6` (manœuvre calculée par OSRM). Les DSC et DCC les désignent par `models::RouteStep` et `route_service::RouteStep`.

## Texte pour le mémoire

Les diagrammes de classes participantes font le lien entre l'analyse et la conception. Pour chaque cas d'utilisation, ils répartissent les classes en dialogues, contrôles et entités, selon les règles suivantes :
- un dialogue n'est jamais associé directement à une entité ;
- chaque acteur n'est relié qu'à un dialogue ;
- les entités ne portent que des attributs et les contrôles que des opérations.

Les Figures 21 à 28 présentent ces diagrammes pour les cas d'utilisation de priorité haute.

| Figure | Cas d'utilisation | Fichier |
|---|---|---|
| 21 | CU02 S'authentifier | [06b_classes_participantes/CU02.md](06b_classes_participantes/CU02.md) |
| 22 | CU04 Créer une adresse | [06b_classes_participantes/CU04.md](06b_classes_participantes/CU04.md) |
| 23 | CU07 Consulter une adresse | [06b_classes_participantes/CU07.md](06b_classes_participantes/CU07.md) |
| 24 | CU08 Gérer les repères | [06b_classes_participantes/CU08.md](06b_classes_participantes/CU08.md) |
| 25 | CU12 Calculer un itinéraire | [06b_classes_participantes/CU12.md](06b_classes_participantes/CU12.md) |
| 26 | CU13 Suivre le guidage | [06b_classes_participantes/CU13.md](06b_classes_participantes/CU13.md) |
| 27 | CU15 Créer un lien de partage | [06b_classes_participantes/CU15.md](06b_classes_participantes/CU15.md) |
| 28 | CU17 Ouvrir un lien partagé | [06b_classes_participantes/CU17.md](06b_classes_participantes/CU17.md) |
