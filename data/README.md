# Données

Rien n'est versionné ici : `make data` télécharge tout dans `data/raw/`.

| Fichier | Source | Licence |
|---|---|---|
| `yellow_tripdata_2024-MM.parquet` (12 fichiers, ~670 Mo) | [NYC TLC Trip Record Data](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page) | données publiques NYC Open Data |
| `taxi_zone_lookup.csv` | NYC TLC | idem |
| `taxi_zones.zip` (shapefile des 263 zones) | NYC TLC | idem |

Dictionnaire des variables : [Yellow Taxi data dictionary](https://www.nyc.gov/assets/tlc/downloads/pdf/data_dictionary_trip_records_yellow.pdf).

Contrôle du 5 décembre 2026 : 41 169 720 courses en 2024, 40 251 444 conservées (durée entre 1 et 180 min, année 2024, zones connues).
