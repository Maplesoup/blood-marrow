#!/bin/sh
# Fetches what this library is built with into this folder: run it once, and again after `git pull`. Nothing of it is part of this repository.
set -eu; cd "$(dirname "$0")"
get() { # ADDRESS COMMIT FOLDER...: these folders as they were at that commit
  url=$1; at=$2; shift 2; t=$(mktemp -d); git -C "$t" init -q
  git -C "$t" config core.sparseCheckout true; for d in "$@"; do echo "/$d/"; done > "$t/.git/info/sparse-checkout"
  git -C "$t" fetch -q --depth 1 --filter=blob:none "$url" "$at"; git -C "$t" -c advice.detachedHead=false checkout -q FETCH_HEAD
  for d in "$@"; do rm -rf "./$d"; mkdir -p "$(dirname "$d")"; cp -r "$t/$d" "$d"; done; rm -rf "$t"; echo "  $* from $url"; }
get https://github.com/Maplesoup/blood-graft 240cd8fd8987cb3e855f087a3af257390802ecb3 apps/graft pkg/cells_graft pkg/graft pkg/graft_signed
get https://github.com/Maplesoup/blood-cells d35d16e24b8716650c64acda40595fffa138d9c3 apps/poke pkg/cells
get https://github.com/Maplesoup/blood b2f39d0c0f61a58eb9f0591de68aaffaee66a0c9 std pkg/verify
echo "ready"
