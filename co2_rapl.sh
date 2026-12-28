#!/bin/bash

export LC_ALL=C

CO2_FACTOR=0.041   # kg CO2e/kWh, France 2025 (Ember, via Our World in Data)
SAMPLE_INTERVAL=1  # secondes ; rester sous 60 s, le compteur peut déborder plusieurs fois au-delà
RAPL_ROOT="${RAPL_ROOT:-/sys/class/powercap}"  # remplacé par les tests

# Une zone « package » par processeur. Les sous-zones (core, uncore, dram) et psys
# sont écartées : elles recouvrent le package ou sortent du périmètre.
ZONES=()
for zone in "$RAPL_ROOT"/intel-rapl:*; do
    if [[ -r "$zone/name" && "$(< "$zone/name")" == package-* ]]; then
        ZONES+=("$zone")
    fi
done

if (( ${#ZONES[@]} == 0 )); then
    echo "Erreur : aucun compteur RAPL dans $RAPL_ROOT. Voir « Dépannage » dans le README." >&2
    exit 1
fi

for zone in "${ZONES[@]}"; do
    if [[ ! -r "$zone/energy_uj" ]]; then
        echo "Erreur : lecture de l'énergie réservée à root. Lancez : sudo $0" >&2
        exit 1
    fi
done

PREV=()
RANGE=()
for i in "${!ZONES[@]}"; do
    RANGE[i]=$(< "${ZONES[i]}/max_energy_range_uj") || exit 1
    PREV[i]=$(< "${ZONES[i]}/energy_uj") || exit 1
done
PREV_NS=$(date +%s%N)

while true; do
    sleep "$SAMPLE_INTERVAL"

    TOTAL_UJ=0
    for i in "${!ZONES[@]}"; do
        NOW=$(< "${ZONES[i]}/energy_uj") || exit 1
        DELTA=$(( NOW - PREV[i] ))
        # Le compteur repart de zéro une fois sa valeur maximale atteinte.
        (( DELTA < 0 )) && DELTA=$(( DELTA + RANGE[i] ))
        TOTAL_UJ=$(( TOTAL_UJ + DELTA ))
        PREV[i]=$NOW
    done
    NOW_NS=$(date +%s%N)

    # µJ / ns × 1000 = W ; W × kg/kWh ÷ 3600 × 10^6 = µg/s
    awk -v uj="$TOTAL_UJ" -v ns="$(( NOW_NS - PREV_NS ))" -v factor="$CO2_FACTOR" 'BEGIN {
        watts = uj * 1000 / ns
        printf "⚡ Consommation CPU : %.4f W | 🌍 CO2e estimé : %.4f µg/s\n", watts, watts * factor * 1000000 / 3600
    }'
    PREV_NS=$NOW_NS
done
