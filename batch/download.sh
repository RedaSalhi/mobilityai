#!/usr/bin/env bash
# Télécharge les Yellow Taxi Trip Records (NYC TLC) et les référentiels de zones.
# Usage : bash batch/download.sh 2024 [2023 ...]
set -euo pipefail
BASE="https://d37ci6vzurychx.cloudfront.net"
OUT="data/raw"
mkdir -p "$OUT"
YEARS="${@:-2024}"
for y in $YEARS; do
  for m in 01 02 03 04 05 06 07 08 09 10 11 12; do
    f="yellow_tripdata_${y}-${m}.parquet"
    [ -s "$OUT/$f" ] && { echo "déjà là : $f"; continue; }
    echo "téléchargement : $f"
    curl -sSf --retry 3 -o "$OUT/$f.part" "$BASE/trip-data/$f" && mv "$OUT/$f.part" "$OUT/$f"
  done
done
[ -s "$OUT/taxi_zone_lookup.csv" ] || curl -sSf -o "$OUT/taxi_zone_lookup.csv" "$BASE/misc/taxi_zone_lookup.csv"
[ -s "$OUT/taxi_zones.zip" ] || curl -sSf -o "$OUT/taxi_zones.zip" "$BASE/misc/taxi_zones.zip"
echo "ok"
