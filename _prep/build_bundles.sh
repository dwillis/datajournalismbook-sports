#!/bin/bash
# Rebuild the student download bundle (<folder>/<folder>.zip) for pre_labs and labs.
# The zip holds the folder's contents at its root (the .Rmd plus data/, images/
# or loose data files), without macOS junk, old bundles (lab_*.zip, pre_lab_*.zip)
# or instructor-only files. Zipped data files such as data/*.csv.zip are kept.
#
# Usage (from the book root):
#   _prep/build_bundles.sh                       # every pre_lab and lab
#   _prep/build_bundles.sh labs/lab_06 pre_labs/pre_lab_06
set -e
cd "$(dirname "$0")/.."

if [ $# -eq 0 ]; then
  set -- pre_labs/pre_lab_* labs/lab_*
fi

for dir in "$@"; do
  dir="${dir%/}"
  [ -d "$dir" ] || { echo "skip: $dir is not a folder"; continue; }
  name="$(basename "$dir")"
  zipfile="$name.zip"
  (
    cd "$dir"
    rm -f "$zipfile"
    zip -rq "$zipfile" . \
      -x "lab_*.zip" -x "*/lab_*.zip" -x "pre_lab_*.zip" -x "*/pre_lab_*.zip" \
      -x "*.DS_Store" -x "__MACOSX/*" -x "*/__MACOSX/*" \
      -x "student.*" -x "*answer*" -x "*_key.*" -x ".Rhistory" -x ".Rproj.user/*"
  )
  echo "$dir/$zipfile: $(unzip -l "$dir/$zipfile" | tail -1 | awk '{print $2}') files"
done
