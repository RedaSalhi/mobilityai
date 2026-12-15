# Cahier des charges — MobilityAI

*Intelligent Urban Mobility Analytics — prédire la durée d'une course en taxi à New York*

> Statut : version 1.1 (15 décembre 2026). Les deux retours de l'enseignant sur le jalon 1 sont intégrés : le commanditaire devient la TLC, propriétaire des données Yellow Taxi, et les deux coûts d'erreur sont chiffrés en dollars (ligne 1). Détail en fin de document. Version 1.0 : rendu du jalon 1 (6 décembre 2026).

## La question

> **La présidence de la TLC (Taxi & Limousine Commission de New York) doit-elle afficher aux passagers des taxis jaunes une durée de course estimée par un modèle d'apprentissage automatique, à la place de la médiane historique du trajet, si ce modèle réduit d'au moins 20 % l'erreur absolue moyenne (en minutes) sur les courses de taxis jaunes de New York (zones TLC, données 2024) ?**

| Marqueur    | Dans la question                                                                         |
| ----------- | ---------------------------------------------------------------------------------------- |
| Décision   | afficher (ou non) la durée estimée par le modèle à la place de la médiane historique   |
| Mesure      | erreur absolue moyenne (MAE, en minutes), gain d'au moins 20 % sur la référence naïve |
| Périmètre | courses de taxis jaunes de New York, zone de départ → zone d'arrivée TLC, année 2024 |
| Responsable | la présidence de la TLC (Commissioner), qui signe la mise en service                     |

Question officielle du projet : *How can machine learning predict urban taxi trip duration based on pickup time, origin, destination and contextual information to improve passenger ETA accuracy and operational planning?*

## Lignes 1 à 5 du modèle de cahier des charges

### 1. La décision

La TLC décide si elle fournit le modèle comme estimation officielle de durée (ETA), affichée au passager sur l'écran arrière des taxis jaunes et dans les applications de réservation de taxis agréées, et si elle l'utilise pour informer la régulation (files d'attente des aéroports, heures de pointe). Ce sont ses propres données : la TLC collecte les courses Yellow Taxi utilisées ici.

- **Go** : MAE sur le test au moins 20 % sous la référence naïve, *et* aucun arrondissement (borough) dont la MAE se dégrade par rapport à la référence.
- **No-go** : sinon. On garde l'estimation actuelle et le rapport explique pourquoi.

**Coût d'une erreur, en dollars.** Les deux erreurs n'ont pas le même coût ; chacune est chiffrée avec une hypothèse explicite :

| Erreur | Qui la paie | Hypothèse | Coût |
|---|---|---|---|
| **Sous-estimation** (la course dure plus que l'annonce) | le passager, qui perd du temps qu'il n'avait pas prévu | valeur du temps d'un passager : 20 $ par heure, majorée de 50 % parce qu'un retard non annoncé pèse plus qu'une minute de trajet prévue | **0,50 $ par minute sous-estimée** |
| **Surestimation** (la course dure moins que l'annonce) | la profession des taxis jaunes, qui perd des courses | 1 % des passagers renoncent au taxi (VTC, métro) par minute de surestimation ; chaque renoncement coûte une course au tarif moyen, 19,18 $ (`fare_amount` moyen des courses d'entraînement 2024) | **0,19 $ par minute surestimée** |

Pour un modèle : coût par course = minutes sous-estimées par course × 0,50 $ + minutes surestimées par course × 0,19 $ ; coût annuel = coût par course × 40,3 M courses (taxis jaunes 2024 après filtres). Une minute sous-estimée coûte donc environ 2,6 fois une minute surestimée. Ces montants sont des ordres de grandeur, calculés dans le notebook 03 (`reports/jalon2_couts_dollars.csv`) ; ils ne remplacent pas le critère de décision sur la MAE, ils disent ce que vaut un gain.

### 2. La cible

`duree_min` = (`tpep_dropoff_datetime` − `tpep_pickup_datetime`) en minutes, pour une course réellement effectuée.

- Régression, variable continue, distribution asymétrique (médiane 13 min, 99e centile 71 min en 2024).
- Courses conservées : durée entre 1 et 180 minutes, prise en charge en 2024, zones de départ et d'arrivée connues (hors 264 et 265 « Unknown / N/A »).
- La transformation `log(duree_min)` sera testée pour l'OLS ; les erreurs sont toujours rapportées en minutes.

### 3. La métrique

- **Métrique principale : MAE en minutes.** Elle se lit directement (« en moyenne, l'ETA se trompe de X minutes »), et elle est robuste aux quelques courses extrêmes.
- Métriques secondaires :
  - RMSE, qui pénalise les grosses erreurs ;
  - part des courses prédites à ± 5 minutes près (indicateur parlant pour la TLC et les passagers) ;
  - erreur moyenne signée (biais), car un modèle qui sous-estime systématiquement coûte plus cher qu'un modèle qui surestime (0,50 $ contre 0,19 $ par minute, ligne 1) ;
  - coût des erreurs en dollars par course et par an (ligne 1).
- Chaque métrique est aussi calculée **par borough et par tranche horaire**.

### 4. Les garde-fous

- **Fuite de données.** On n'utilise que ce qui est connu *au moment de la réservation*. Sont exclues : l'heure de dépose, `trip_distance` (distance mesurée par le taximètre, donc connue seulement à l'arrivée), les montants (`fare_amount`, `tip_amount`, `tolls_amount`, `total_amount`…), et `payment_type`. La distance utilisée par le modèle est la distance entre les centroïdes des zones de départ et d'arrivée.
- **Découpage temporel figé.** Entraînement janvier–août 2024, validation septembre–octobre 2024, test novembre–décembre 2024. Le test reste fermé jusqu'à l'évaluation finale. Les sous-échantillonnages utilisent une graine fixe (`SEED = 42`).
- **Équité géographique.** Les erreurs sont rapportées par borough : le modèle ne doit pas être bon à Manhattan et mauvais dans le Bronx ou à Queens. Les données TLC ne contiennent aucune information sur la personne transportée.
- **Données personnelles.** Les données TLC sont publiques et anonymisées (zones et non coordonnées GPS depuis 2016). Aucune donnée personnelle n'est ajoutée.
- **Dérive.** Les règles changent (péage de congestion de Manhattan en janvier 2025, par exemple) : le rapport documente le domaine de validité et le plan de surveillance.

### 5. Les données

| Source                                              | Contenu                                                                                      | Volume                                         |
| --------------------------------------------------- | -------------------------------------------------------------------------------------------- | ---------------------------------------------- |
| NYC TLC, Yellow Taxi Trip Records 2024 (Parquet)    | heures de prise en charge et de dépose, zones de départ et d'arrivée, nombre de passagers | 41,2 M courses, 40,3 M après filtres (97,8 %) |
| NYC TLC, Taxi Zone Lookup et Taxi Zones (shapefile) | 263 zones, leur borough, leur géométrie (centroïdes, distances)                           | 263 zones                                      |
| Open-Meteo, archive historique (Central Park)       | précipitations, neige, température horaires                                                | 8 784 heures                                   |
| Calendrier fédéral américain                     | jours fériés                                                                               | —                                             |

Option si le temps le permet : les données 2022 et 2023 pour allonger l'entraînement. Les courses des VTC (données High Volume FHV) sont hors périmètre : la décision porte sur les taxis jaunes.

Toutes les données sont téléchargées par `make data` (script `batch/download.sh`) ; aucun fichier de données n'est versionné.

## Ligne 6 — le plan (obligatoire, non noté)

### Trois modèles

| Rôle                     | Modèle                                                                                                                   | Variables                                                                                                                        |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| Naïf                     | médiane de la durée par couple (zone de départ, zone d'arrivée) sur l'entraînement ; repli sur le couple de boroughs | zones seulement                                                                                                                  |
| Meilleur simple (jalon 2) | régression linéaire OLS sur `log(duree)`                                                                              | distance entre centroïdes, heure × jour de la semaine, couple de boroughs, aéroports (JFK, LGA, EWR), météo, jours fériés |
| Lourd (final)             | XGBoost (gradient boosting)                                                                                               | les mêmes, plus des encodages de zones et des vitesses historiques par zone et par heure                                        |

### Jalons

| Date                                           | Livrable                                                                                                                                                |
| ---------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 15 déc. 2026 (bonus) / 16 déc. 23 h 59       | Jalon 1 : ce cahier des charges, e-mail à l'enseignant                                                                                                 |
| 29 janv. 2027                                  | Jalon 2 : découpage figé, modèle naïf, OLS, métrique justifiée, limites, `make reproduce`                                                       |
| veille de la soutenance (11 ou 12 févr. 2027) | Projet final : XGBoost, API FastAPI (`/health`, `/predict`, `/version`), interface web, rapport, mémo client, model card, analyse AI Act, slides |

### Qui fait quoi

| Membre                   | Responsabilité principale                                                     |
| ------------------------ | ------------------------------------------------------------------------------ |
| Fatima Zohra El Ayadi    | données, nettoyage, géométrie des zones (centroïdes, distances), variables |
| Fatima Ezzahra El Mouden | modèles (naïf, OLS, XGBoost), évaluation, analyse des erreurs par borough   |
| Reda Salhi               | API FastAPI, interface web, CI, `make reproduce`, coordination du dépôt    |

Le rapport, le mémo et les slides sont rédigés à plusieurs.

## Qui sommes-nous (obligatoire, non noté)

### Le persona

- **Nous** : MobilityAI, équipe de data science spécialisée en mobilité urbaine.
- **Le client** : la TLC (NYC Taxi & Limousine Commission), l'agence de la ville de New York qui régule les taxis jaunes et les VTC, et qui publie les données des courses.
- **Qui signe** : la présidence de la TLC (Commissioner), responsable de la qualité du service rendu aux passagers.
- **Le problème** : la durée annoncée aux passagers des taxis jaunes est imprécise. Les passagers arrivent plus tard que prévu, et des taxis perdent des courses face aux VTC, dont les applications affichent une durée.

### Les membres

#### Fatima Ezzahra El Mouden

- **Parcours** : deux années de classes préparatoires scientifiques au lycée Henri Poincaré, puis formation d'ingénieure à Centrale Méditerranée, spécialisation en mathématiques appliquées à la finance. Expériences en audit financier chez EY, en finance de marché chez Upline Securities et en gestion d'actifs chez Upline Capital Management.
- **Métier visé** : finance de marché : trading, structuration, gestion de portefeuille, analyse quantitative ou gestion des risques financiers.
- **Pourquoi cette voie** : un intérêt pour les mathématiques et leurs applications concrètes aux marchés financiers, et l'envie de combiner finance, modélisation mathématique et informatique pour traiter des problèmes financiers complexes.
- **Centres d'intérêt** : sport, lecture, voyages, découverte de nouvelles cultures.

#### Fatima Zohra El Ayadi

- **Parcours** : classes préparatoires PCSI puis PSI\*, puis Centrale Marseille. En 1re année, alternance en informatique théorique (théorie des graphes) ; en 2e année, filière mathématiques et informatique. Année de césure : stage en actuariat quantitatif chez Exiom Partners, puis stage à la SNCF en calcul de géométrie ferroviaire.
- **Métier visé** : analyste quantitative en risques.
- **Pourquoi cette voie** : le goût des mathématiques.
- **Centres d'intérêt** : lecture, cuisine.

#### Reda Salhi

- **Parcours** : classes préparatoires MPSI puis MP\*, puis Centrale Marseille, avec une mobilité à Queen's University Belfast (Royaume-Uni). Année de césure d'un an à la Société Générale en structuration (ingénierie financière).
- **Métier visé** : Pricing de produits (payoff structuring).
- **Pourquoi cette voie** : le goût des mathématiques et de leurs applications.
- **Centres d'intérêt** : voyages, découverte de nouvelles cultures, cyclisme.

## Retours de l'enseignant sur le jalon 1, et ce qui a changé

| Retour | Changement (version 1.1) |
|---|---|
| Le persona est Uber, mais les données principales sont celles des Yellow Taxi : prendre les données High Volume FHV, ou changer de commanditaire. | Le commanditaire devient la **TLC**, qui produit elle-même les données Yellow Taxi. La question, la ligne 1 et le persona sont réécrits ; les données, la métrique et le seuil ne changent pas. |
| Chiffrer les deux coûts d'erreur (sous-estimation, surestimation) en dollars, avec une hypothèse explicite. | Ligne 1 : 0,50 $ par minute sous-estimée, 0,19 $ par minute surestimée, avec leurs hypothèses ; les coûts de chaque modèle sont calculés dans le notebook 03. |
