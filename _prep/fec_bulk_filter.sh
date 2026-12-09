#!/bin/bash
# Download FEC bulk files for each cycle and keep only individual contributions
# whose line contains a pro-sports pattern (_prep/fec_patterns.txt).
# The multi-GB indiv zips are deleted after filtering.
#
# Usage (from the book root): _prep/fec_bulk_filter.sh 2016 2018 ...
set -e
cd "$(dirname "$0")/.."
out=_prep/raw/fec
mkdir -p "$out"
base=https://www.fec.gov/files/bulk-downloads

for y in "$@"; do
  yy=${y:2:2}
  # committee and candidate masters (small)
  for f in cm cn; do
    [ -f "$out/${f}${yy}.txt" ] || { curl -sL --max-time 300 -o "$out/${f}${yy}.zip" "$base/$y/${f}${yy}.zip" && unzip -p "$out/${f}${yy}.zip" > "$out/${f}${yy}.txt" && rm "$out/${f}${yy}.zip"; }
  done
  cand="$out/indiv${yy}_candidates.txt"
  if [ -s "$cand" ]; then echo "$y: candidates exist, skipping"; continue; fi
  zip="$out/indiv${yy}.zip"
  echo "$y: downloading $(date +%T)"
  curl -sL --retry 3 --max-time 7200 -o "$zip" "$base/$y/indiv${yy}.zip"
  inner=$(unzip -Z1 "$zip" | grep -i 'itcont.txt$' | grep -v '/' | head -1)
  [ -n "$inner" ] || inner=$(unzip -Z1 "$zip" | grep -i 'itcont' | head -1)
  echo "$y: filtering $inner $(date +%T)"
  unzip -p "$zip" "$inner" | rg -i -w -F --no-unicode -f _prep/fec_patterns.txt > "$cand.tmp" || [ $? -eq 1 ]
  mv "$cand.tmp" "$cand"
  rm -f "$zip"
  echo "$y: $(wc -l < "$cand") candidate rows $(date +%T)"
done
