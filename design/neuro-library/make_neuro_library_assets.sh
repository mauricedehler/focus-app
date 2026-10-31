#!/bin/bash
# Neuro Library 2.0: builds the app versions of the approved artworks (docs/NEURO_LIBRARY_ASSETS.md).
# The originals in source/ stay unchanged (SHA-1 checked). Output: JPEG in the FocusUI asset catalog – the hero at its
# full width (it is shown cropped across the whole screen), every other motif at 1320 px (iPhone Pro Max @3x width).
# No filters, no retouching: scaling and JPEG compression only (sips).
set -euo pipefail
cd "$(dirname "$0")"
SRC=source
OUT=../../Sources/FocusUI/Resources/NeuroLibrary.xcassets

declare -a NAMES=(01_neuro_library_hero 02_sakkaden 03_visuelle_kontrolle 04_vestibulaere_kontrolle 05_kognitive_kontrolle_pfc 06_sensomotorische_kontrolle)
declare -a SHA1=(fafcf0d5c7264982bcb1561e72b44af5ebe4f416 fdadfa9df24e4f4aa99810a92007c2f2482b58c7 ea50e897bf715d47f439612172709289e9e473cc
                 c0a41262103e77b82a3f0230876960176de0c713 e7fc07986d3d1a4027241c4d9f7044389f3dffc0 99334b132b0845ee56670d4cfb916c85611cec98)
declare -a ASSET=(neuro-library-hero neuro-saccades neuro-area-visual neuro-area-vestibular neuro-area-cognitive neuro-area-sensorimotor)
declare -a WIDTH=(1672 1320 1320 1320 1320 1320)

mkdir -p "$OUT"
cat > "$OUT/Contents.json" <<'JSON'
{
  "info" : { "author" : "xcode", "version" : 1 }
}
JSON
for i in "${!NAMES[@]}"; do
  f="$SRC/${NAMES[$i]}.png"
  sum=$(shasum "$f" | cut -d' ' -f1)
  [ "$sum" = "${SHA1[$i]}" ] || { echo "SHA-1 mismatch: $f ($sum)"; exit 1; }
  set_dir="$OUT/${ASSET[$i]}.imageset"
  mkdir -p "$set_dir"
  sips -s format jpeg -s formatOptions 88 --resampleWidth "${WIDTH[$i]}" "$f" --out "$set_dir/${ASSET[$i]}.jpg" >/dev/null
  cat > "$set_dir/Contents.json" <<JSON
{
  "images" : [ { "filename" : "${ASSET[$i]}.jpg", "idiom" : "universal" } ],
  "info" : { "author" : "xcode", "version" : 1 },
  "properties" : { "preserves-vector-representation" : false }
}
JSON
  echo "${ASSET[$i]}: $(sips -g pixelWidth -g pixelHeight "$set_dir/${ASSET[$i]}.jpg" | awk 'NR>1{printf "%s ", $2}')$(du -k "$set_dir/${ASSET[$i]}.jpg" | cut -f1) KB"
done
