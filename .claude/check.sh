#!/usr/bin/env bash
# The repo's check: every tracked config file parses, the tests pass, and
# Hyprland accepts its config. Hyprland reads ~/.config/hypr, which is a symlink
# into this tree.
set -u
cd "$(git rev-parse --show-toplevel)" || exit 1
fail=0

git ls-files -z '*.lua' | xargs -0 luac -p || fail=1

# Zed's files are JSON with comments and trailing commas, which jq rejects.
while IFS= read -r -d '' f; do
    jq empty "$f" >/dev/null 2>&1 || { echo "invalid JSON: $f"; fail=1; }
done < <(git ls-files -z '*.json' ':!:.config/zed/*')

git ls-files -z '*.toml' | python3 -c '
import sys, tomllib
bad = 0
for p in sys.stdin.read().split("\0"):
    if not p:
        continue
    try:
        tomllib.load(open(p, "rb"))
    except Exception as e:
        print(f"invalid TOML: {p}: {e}")
        bad = 1
sys.exit(bad)' || fail=1

# shellcheck isn't installed, so scripts only get bash's own syntax check.
# A script deleted in the tree is still in the index until the commit.
while IFS= read -r -d '' f; do
    [ -e "$f" ] || continue
    bash -n "$f" || fail=1
done < <(git ls-files -z '*.sh')

bash tests/run.sh || fail=1

Hyprland --verify-config 2>&1 | grep -qx 'config ok' || {
    Hyprland --verify-config
    fail=1
}

exit $fail
