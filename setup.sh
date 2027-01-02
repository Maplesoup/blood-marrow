#!/bin/sh
# Fetches what this library is built with into this folder, and the compiler into `bin`: run it once, and again after `git pull`. Nothing of it is part of this repository.
set -eu; cd "$(dirname "$0")"
get() { # ADDRESS COMMIT FOLDER...: these folders as they were at that commit
  url=$1; at=$2; shift 2; t=$(mktemp -d); git -C "$t" init -q
  git -C "$t" config core.sparseCheckout true; for d in "$@"; do echo "/$d/"; done > "$t/.git/info/sparse-checkout"
  git -C "$t" fetch -q --depth 1 --filter=blob:none "$url" "$at"; git -C "$t" -c advice.detachedHead=false checkout -q FETCH_HEAD
  for d in "$@"; do rm -rf "./$d"; mkdir -p "$(dirname "$d")"; cp -r "$t/$d" "$d"; done; rm -rf "$t"; echo "  $* from $url"; }
compiler() { # ADDRESS SHA-256
  [ "$(cat bin/.is 2>/dev/null)" != "$2" ] || return 0
  [ "$(uname -sm)" = "Linux x86_64" ] || { echo "there is a compiler to fetch for Linux on x86-64 only: this is $(uname -sm)" >&2; exit 1; }
  mkdir -p bin; curl -fsSL --retry 3 -o bin/.tar "$1"; echo "$2  bin/.tar" | sha256sum -c --quiet; tar -xzf bin/.tar -C bin blood; rm -f bin/.tar; echo "$2" > bin/.is; echo "  bin/blood from $1"; }
get https://github.com/Maplesoup/blood-graft 1f1267cc55f555c2945aa815b6e187c1bbbfba88 apps/graft pkg/cells_graft pkg/graft pkg/graft_signed
get https://github.com/Maplesoup/blood-cells 3522982ba881bfc5458a9828cf65e34736cda1b2 apps/poke pkg/cells
get https://github.com/Maplesoup/blood 524aa2dbb2785a782eda581f26b5f67cb93359c5 std pkg/verify
compiler https://github.com/Maplesoup/blood/releases/download/compiler-9a256544b5/blood-linux-x86_64.tar.gz a92df261d135424bb41311aae8cb45b0d992886d3b6b13ab57cd9c7efd1a9ca4
echo "ready"
