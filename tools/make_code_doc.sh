#!/usr/bin/env bash
# Rebuilds MediLog_Complete_Code.md (all source in one file) from the live project.
# Run from the project root:  bash tools/make_code_doc.sh
set -euo pipefail
OUT="MediLog_Complete_Code.md"

files=()
for f in pubspec.yaml analysis_options.yaml android/build.gradle.kts android/settings.gradle.kts \
         android/gradle.properties android/app/build.gradle.kts android/app/src/main/AndroidManifest.xml; do
  [ -f "$f" ] && files+=("$f")
done
while IFS= read -r f; do files+=("$f"); done < <(find android/app/src/main/res/drawable android/app/src/main/res/raw -type f -name '*.xml' 2>/dev/null | sort)
while IFS= read -r f; do files+=("$f"); done < <(find lib test docs tools -type f \( -name '*.dart' -o -name '*.md' -o -name '*.sh' \) 2>/dev/null | sort)
[ -f README.md ] && files+=("README.md")

lang() { case "$1" in *.dart) echo dart;; *.kts) echo kotlin;; *.xml) echo xml;; *.yaml) echo yaml;;
  *.properties) echo properties;; *.md) echo markdown;; *.sh) echo bash;; *) echo "";; esac; }

{
  echo "# MediLog: Complete Source Code (single file)"
  echo
  echo "Generated on $(date '+%Y-%m-%d %H:%M') from $(pwd)"
  echo "Author: Muhammad Aqib Tayyab. Read MediLog_00_Master_Context.md for the rules and environment."
  echo "When asked to change code, return the COMPLETE new content of each changed file with its exact path."
  echo
  echo "## File index (${#files[@]} files)"
  for f in "${files[@]}"; do echo "- \`$f\`"; done
  for f in "${files[@]}"; do
    echo; echo "---"; echo
    echo "## FILE: \`$f\`"; echo
    echo '```'"$(lang "$f")"
    sed 's/\r$//' "$f"
    echo '```'
  done
} > "$OUT"
echo "Wrote $OUT (${#files[@]} files, $(du -k "$OUT" | cut -f1) KB)"
