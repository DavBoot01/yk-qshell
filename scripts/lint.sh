#!/usr/bin/env bash
# Lints the shell's QML with qmllint, as Quickshell loads it: the shell is the module `qs`, so a temporary
# directory holds it under that name, and the import path is the one run.sh takes.
#
# What qmllint cannot know is left out of the report:
#   - Quickshell's own types as qmllint reads them: PanelWindow not creatable, its `margins`, the Edges of a
#     menu anchor, a tray item's menu;
#   - a singleton of the shell read through a relative path, said not to be declared one;
#   - a member of an item known only when it runs: what a Loader or a Repeater holds, typed QObject or
#     QQuickItem.
# Everything else is reported, and the script fails when anything is.
#
# Usage: lint.sh [file.qml…]
#   files as paths under shell/; with none, every QML file of the shell is linted. The import path that holds
#   Yoke/Interface is QML_IMPORT_PATH, else ~/.local/lib/qt6/qml, where the README installs it.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
imports="${QML_IMPORT_PATH:-$HOME/.local/lib/qt6/qml}"
qmllint="$(command -v /usr/lib/qt6/bin/qmllint || command -v qmllint6 || command -v qmllint)"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
ln -s "$root/shell" "$work/qs"
cd "$work/qs"

files=("$@")
if [[ ${#files[@]} -eq 0 ]]; then
    # What git tracks and what it does not yet, less what is deleted and not yet committed.
    mapfile -t files < <(git ls-files --cached --others --exclude-standard '*.qml' |
        while read -r f; do [[ -f "$f" ]] && echo "$f"; done)
fi

args=(-I "$work")
IFS=: read -ra paths <<< "$imports"
for p in "${paths[@]}"; do [[ -z "$p" ]] || args+=(-I "$p"); done

report="$("$qmllint" "${args[@]}" "${files[@]}" 2>&1 || true)"
found="$(grep -E '^(Warning|Info): ' <<< "$report" \
  | grep -vE 'Note: ' \
  | grep -vE 'not declared as singleton in qmldir but using pragma Singleton' \
  | grep -vE 'Type PanelWindow is not creatable|grouped property scope margins|Type margins is used but it is not resolved' \
  | grep -vE 'Edges::Enum to Edges::Flags|DBusMenuHandle to qs::menu::QsMenuHandle' \
  | grep -vE 'not found on type "(QObject|QQuickItem)"|returning QQuickItem|binding of type QObject to QQuickItem' \
  || true)"

status=0
if [[ -n "$found" ]]; then
  echo "$found"
  echo "lint.sh: $(wc -l <<< "$found") finding(s)" >&2
  status=1
else
  echo "lint.sh: clean" >&2
fi

# The whole shell: its layers too (scripts/layers.py).
if [[ $# -eq 0 ]]; then
  "$root/scripts/layers.py" || status=1
fi
exit $status
