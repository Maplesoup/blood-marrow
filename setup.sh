#!/bin/sh
# Fetches what this library is built with into this folder: run it once, and again after `git pull`. Nothing of it is part of this repository.
set -eu; cd "$(dirname "$0")"
get() { # ADDRESS COMMIT FOLDER...: these folders as they were at that commit
  url=$1; at=$2; shift 2; t=$(mktemp -d); git -C "$t" init -q
  git -C "$t" config core.sparseCheckout true; for d in "$@"; do echo "/$d/"; done > "$t/.git/info/sparse-checkout"
  git -C "$t" fetch -q --depth 1 --filter=blob:none "$url" "$at"; git -C "$t" -c advice.detachedHead=false checkout -q FETCH_HEAD
  for d in "$@"; do rm -rf "./$d"; mkdir -p "$(dirname "$d")"; cp -r "$t/$d" "$d"; done; rm -rf "$t"; echo "  $* from $url"; }
get https://github.com/Maplesoup/blood-graft 8ef2fcbd331bbd7c8e546c7c9413c609c99b75ca apps/graft pkg/cells_graft pkg/graft pkg/graft_signed
get https://github.com/Maplesoup/blood-cells d15dcecae2a375d91aabd7e0b2504ee622b8f047 apps/poke pkg/cells
get https://github.com/Maplesoup/blood 3af456ef2e0e336aa9165c3e4ce5dd2c1d9be612 std pkg/verify
echo "ready"
