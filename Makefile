.PHONY: data reproduce test
data:
	bash batch/download.sh 2024
reproduce: data
	@echo "À compléter : nettoyage, découpage, modèles (jalon 2)"
test:
	python -m pytest -q tests
