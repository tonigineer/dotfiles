#!/usr/bin/env bash
# Runs every test of the repo. The tests reach neither the home directory nor
# the running desktop: each works in a temporary HOME, with stand-ins on PATH
# for the programs the config starts.
set -u
cd "$(git rev-parse --show-toplevel)" || exit 1
fail=0

tmp="$(mktemp -d)"
lua tests/keybinds.lua "$PWD" "$tmp" || fail=1
rm -rf "$tmp"

exit $fail
