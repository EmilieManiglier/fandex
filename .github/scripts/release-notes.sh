#!/usr/bin/env bash
# Builds Markdown release notes from the commits in <from>..<to>, grouped by Conventional Commits type.
# Usage: release-notes.sh <from-ref> <to-ref> [compare-url]
# Kept compatible with bash 3.2 so it can be run locally on macOS.
set -euo pipefail

from="$1"
to="$2"
compare_url="${3:-}"

# Optional ticket prefix ("[FX-47] "), then "type(scope)!: description"
pattern='^(\[[A-Za-z]+-[0-9]+\] )?([a-z]+)(\([^)]*\))?!?: (.+)$'

feat='' fix='' perf='' refactor='' build='' other=''

while IFS= read -r subject; do
  [[ -z "$subject" ]] && continue

  if [[ "$subject" =~ $pattern ]]; then
    type="${BASH_REMATCH[2]}"
    line="- ${BASH_REMATCH[1]}${BASH_REMATCH[4]}"
  else
    type='other'
    line="- ${subject}"
  fi

  case "$type" in
    feat) feat+="${line}"$'\n' ;;
    fix) fix+="${line}"$'\n' ;;
    perf) perf+="${line}"$'\n' ;;
    refactor) refactor+="${line}"$'\n' ;;
    build) build+="${line}"$'\n' ;;
    *) other+="${line}"$'\n' ;;
  esac
done < <(git log --no-merges --reverse --format='%s' "${from}..${to}")

print_section() {
  [[ -n "$2" ]] && printf '## %s\n\n%s\n' "$1" "$2"
  return 0
}

print_section '✨ Fonctionnalités' "$feat"
print_section '🐛 Corrections' "$fix"
print_section '⚡ Performances' "$perf"
print_section '♻️ Refactorisation' "$refactor"
print_section '📦 Dépendances et build' "$build"
print_section '🔧 Autres' "$other"

if [[ -n "$compare_url" ]]; then
  printf '**Comparer les changements** : %s\n' "$compare_url"
fi
