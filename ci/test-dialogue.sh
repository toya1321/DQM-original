#!/usr/bin/env bash
set -euo pipefail
project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
test_root=$(mktemp -d "${TMPDIR:-/tmp}/dqm-dialogue.XXXXXX")
trap 'rm -rf -- "$test_root"' EXIT
export XDG_CONFIG_HOME="$test_root/config"
export XDG_DATA_HOME="$test_root/data"
export XDG_CACHE_HOME="$test_root/cache"
for suite in test_resident_dialogue test_dialogue_integration; do
    log="$test_root/$suite.log"
    if ! "${GODOT_BIN:-godot}" --headless --audio-driver Dummy --path "$project_dir" \
        --script "tests/synthetic/$suite.gd" > "$log" 2>&1; then
        cat "$log"
        exit 1
    fi
    cat "$log"
    if rg -q '^(SCRIPT ERROR:|ERROR:)' "$log"; then exit 1; fi
done
