#!/bin/sh
# Fail if a Quartus timing report has a negative setup, hold, recovery or
# removal slack on any clock, and print those clocks.
# usage: scripts/check-timing.sh output_files/p8.sta.rpt
[ $# -eq 1 ] || { echo "usage: $0 p8.sta.rpt" >&2; exit 2; }
[ -s "$1" ] || { echo "$1: no timing report" >&2; exit 1; }
bad=$(awk -F';' '
  /^; .*(Setup|Hold|Recovery|Removal) Summary/ { s = 1; next }
  /^; .*Summary/ { s = 0 }
  s && NF >= 4 && $3 ~ /^ *-/ { print }' "$1")
[ -z "$bad" ] || { printf '%s: timing fails:\n%s\n' "$1" "$bad" >&2; exit 1; }
