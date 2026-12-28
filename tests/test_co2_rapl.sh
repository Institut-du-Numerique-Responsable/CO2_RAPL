#!/bin/bash
# Vérifie co2_rapl.sh avec de faux compteurs : ne demande ni RAPL, ni root.
export LC_ALL=C
SCRIPT="$(cd "$(dirname "$0")/.." && pwd)/co2_rapl.sh"
TMP=$(mktemp -d)
PID=
trap '[[ -n "$PID" ]] && kill "$PID" && wait "$PID" 2>/dev/null; rm -rf "$TMP"' EXIT
fail() { echo "ÉCHEC : $1" >&2; exit 1; }

zone() { # dossier, nom, énergie, plage
    mkdir -p "$TMP/$1"
    echo "$2" > "$TMP/$1/name"
    echo "$3" > "$TMP/$1/energy_uj"
    echo "$4" > "$TMP/$1/max_energy_range_uj"
}

RAPL_ROOT="$TMP" bash "$SCRIPT" 2>/dev/null && fail "aucun compteur : une erreur est attendue"

zone intel-rapl:0 package-0 1000000 100000000
zone intel-rapl:1 package-1 95000000 100000000
zone intel-rapl:2 psys 0 100000000
zone intel-rapl:0:0 core 0 100000000

RAPL_ROOT="$TMP" bash "$SCRIPT" > "$TMP/sortie" &
PID=$!
sleep 0.5
echo 11000000 > "$TMP/intel-rapl:0/energy_uj"   # +10 J
echo 15000000 > "$TMP/intel-rapl:1/energy_uj"   # +20 J, avec débordement
echo 90000000 > "$TMP/intel-rapl:2/energy_uj"   # psys : à ignorer
echo 90000000 > "$TMP/intel-rapl:0:0/energy_uj" # core : à ignorer
sleep 1.2

# 30 J sur un peu plus d'une seconde : un peu moins de 30 W.
awk 'NR == 1 { ok = ($5 > 24 && $5 <= 30 && $12 / $5 > 11.38 && $12 / $5 < 11.40) } END { exit !ok }' "$TMP/sortie" \
    || fail "résultat inattendu : $(cat "$TMP/sortie")"

if (( EUID != 0 )); then
    chmod 000 "$TMP/intel-rapl:0/energy_uj"
    message=$(RAPL_ROOT="$TMP" bash "$SCRIPT" 2>&1) && fail "compteur illisible : une erreur est attendue"
    [[ "$message" == *"sudo"* ]] || fail "le message doit indiquer sudo"
fi
echo "OK"
