#!/usr/bin/env bash
# Runs yk-qshell by hand: takes the application's Plugins where they are not built, installs the application
# as the instance `yk-qshell`, grants each Plugin what its Manifest declares, and starts the shell beside it,
# attached to the channel `shell`, as the compositor will start it. An interrupt, or the shell ending, stops
# the instance; it is kept, with its secrets, its accounts and what calendar kept of every source.
#
# An installed instance and not a run: calendar and online-accounts need secrets, and a run starts with an
# empty store, which the gate refuses.
#
# Usage: run.sh <QML import path>
#   the directory holding Yoke/Interface, where yoke-sdk-cpp was installed with its QML binding
#
# What is the person's stays outside the repository, under ~/.config/yk-qshell:
#   calendars          one source a line, as calendar's --source takes it: <id>=<kind>:<location>
#   credentials.json   the sources' credentials, by source; {} where absent
#   clients.json       online-accounts' clients, by provider; {} where absent
# and the directory ~/.local/share/yk-qshell/calendars is always a source, `local`, of .ics files.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
app="$root/app"
imports="${1:?usage: run.sh <QML import path>}"
instance=yk-qshell
config="${XDG_CONFIG_HOME:-$HOME/.config}/yk-qshell"
local_calendars="${XDG_DATA_HOME:-$HOME/.local/share}/yk-qshell/calendars"
mkdir -p "$local_calendars"

# A Plugin taken from a repository is built from its tag; what was built is not committed.
while read -r id tag; do
  unit="$(awk -v id="$id" '$1 == "-" && $3 == id {on=1} on && $1 == "unit:" {print $2; exit}' "$app/plugins.yaml")"
  [[ -x "$app/components/plugins/$unit" ]] || yoke-compose update plugin "$id" --to "$tag" --yes --dir "$app" > /dev/null
done < <(awk '$1 == "-" && $2 == "id:" {id=$3} $1 == "tag:" {print id, $2}' "$app/plugins.yaml")

# The package is made from a copy, so the sources, which are the person's, never enter app/.
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
project="$work/project"
mkdir -p "$project" "$work/out"
cp -r "$app/yoke.yaml" "$app/plugins.yaml" "$app/components" "$app/manifests" "$project/"
extra=", \"--source\", \"local=dir:$local_calendars\""
if [[ -f "$config/calendars" ]]; then
  while read -r s; do
    [[ -z "$s" || "$s" == \#* ]] || extra+=", \"--source\", \"$s\""
  done < "$config/calendars"
fi
sed -i "s#\"--accounts\", \"\${bind.accounts}\"\]#\"--accounts\", \"\${bind.accounts}\"$extra]#" "$project/yoke.yaml"

# An installed version is never replaced: a package that changed is installed under a version of its own,
# named by what it carries, and the instance is moved to it.
written="$(sed -n 's/^version: //p' "$project/yoke.yaml")"
id="$(sed -n 's/^id: //p' "$project/yoke.yaml")"
version="$written-run-$(cat "$project/yoke.yaml" "$project/manifests/"* | sha256sum | cut -c1-12)"
yoke-compose set version "$version" --dir "$project" > /dev/null
yoke-compose build --dir "$project" --out "$work/out" > /dev/null
yoke instance stop "$instance" > /dev/null 2>&1 || true
yoke app show "$id" --version "$version" > /dev/null 2>&1 || yoke app install "$work/out/"*.yoke > /dev/null
if shown="$(yoke instance show "$instance" 2>/dev/null)"; then
  was="$(sed -n 's/^version: //p' <<<"$shown")"
  if [[ "$was" != "$version" ]]; then
    yoke instance set-version "$instance" "$version" > /dev/null
    yoke app remove "$id" --version "$was" > /dev/null 2>&1 || true
  fi
else
  yoke instance create "$id" --name "$instance" --version "$version" > /dev/null
  for secret in tokens clients credentials; do
    echo '{}' | yoke instance set-secret "$instance" "$secret" > /dev/null
  done
fi
[[ ! -f "$config/clients.json" ]] || yoke instance set-secret "$instance" clients < "$config/clients.json" > /dev/null
[[ ! -f "$config/credentials.json" ]] || yoke instance set-secret "$instance" credentials < "$config/credentials.json" > /dev/null

yoke instance start "$instance" > /dev/null
trap 'yoke instance stop "$instance" > /dev/null 2>&1; rm -rf "$work"' EXIT
export YOKE_INSTANCE="$instance"
until yoke unit list --instance "$instance" > /dev/null 2>&1; do sleep 0.3; done

# A grant reaches the unit at its next admission; granted once, it stays with the instance.
for manifest in "$app"/manifests/*.yaml; do
  plugin="$(sed -n 's/^id: //p' "$manifest")"
  for capability in $(sed -n 's/^  - name: //p' "$manifest"); do
    yoke plugin grant "$plugin" "$capability" --instance "$instance" > /dev/null
  done
done
for unit in $(awk '$1 == "unit:" {print $2}' "$app/plugins.yaml"); do
  yoke unit restart "$unit" --instance "$instance" > /dev/null
done

echo "run.sh: $instance runs; the shell attaches to its channel shell" >&2
# The shell asks the Core from threads that live for one call, and jemalloc, which Quickshell is built on,
# spreads them over four arenas a CPU, each with huge pages of its own that nothing gives back once its
# thread is gone: hundreds of MB held for a tenth as many used, more as the day goes. Four arenas hold them
# all, and jemalloc's own thread returns what is free without waiting for the next allocation.
export MALLOC_CONF="${MALLOC_CONF:-narenas:4,background_thread:true,dirty_decay_ms:2000,thp:never}"
QML_IMPORT_PATH="$imports${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}" qs -p "$root/shell"
