#!/bin/sh
# Fetches what this library is built with into this folder: run it once, and again after `git pull`. Nothing of it is part of this repository.
set -eu; cd "$(dirname "$0")"
get() { # ADDRESS COMMIT FOLDER...: these folders as they were at that commit
  url=$1; at=$2; shift 2; t=$(mktemp -d); git -C "$t" init -q
  git -C "$t" config core.sparseCheckout true; for d in "$@"; do echo "/$d/"; done > "$t/.git/info/sparse-checkout"
  git -C "$t" fetch -q --depth 1 --filter=blob:none "$url" "$at"; git -C "$t" -c advice.detachedHead=false checkout -q FETCH_HEAD
  for d in "$@"; do rm -rf "./$d"; mkdir -p "$(dirname "$d")"; cp -r "$t/$d" "$d"; done; rm -rf "$t"; echo "  $* from $url"; }
get https://github.com/Maplesoup/blood-graft e646994cf43fde813c6400a7bd18b761d2a776e8 apps/graft pkg/cells_graft pkg/graft pkg/graft_signed
get https://github.com/Maplesoup/blood-cells 864730e676d830e1cb83cd9663d6911f723be5b5 apps/poke pkg/cells
get https://github.com/Maplesoup/blood c28a8b6e4169957de63c942364a87f235faaaf6a std pkg/verify
echo "ready"
