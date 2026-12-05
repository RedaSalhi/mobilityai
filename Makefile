.PHONY: data notebooks reproduce test

data:
	bash batch/download.sh 2024

# Exécute chaque notebook dans l'ordre, sorties enregistrées dans le fichier
notebooks:
	cd notebooks && for nb in [0-9]*.ipynb; do \
		python -m jupyter nbconvert --to notebook --execute --inplace --ExecutePreprocessor.timeout=1800 $$nb || exit 1; \
	done

reproduce: data notebooks

test:
	python -m pytest -q tests
