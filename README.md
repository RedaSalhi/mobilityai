# MobilityAI — prédire la durée d'une course en taxi à New York

Projet de Machine Learning (Centrale Méditerranée), par Fatima Ezzahra El Mouden, Fatima Zohra El Ayadi et Reda Salhi. Client fictif : opérations d'Uber à New York ; décideur : le COO.

**Question** : voir [docs/cahier-des-charges.md](docs/cahier-des-charges.md).

## Démarrage

```bash
pip install -r requirements.txt
make data        # télécharge les données TLC 2024 (~670 Mo)
make reproduce   # reconstruit tout (en cours)
```

## Structure

`docs/` cahier des charges et rapport · `data/` données (non versionnées) · `src/` code · `batch/` scripts · `notebooks/` analyses · `app/` API et interface · `tests/` · `slides/`
