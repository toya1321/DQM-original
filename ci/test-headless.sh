#!/usr/bin/env bash
# Run synthetic tests with disposable settings/saves, never the player's data.
set -euo pipefail
project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
test_root=$(mktemp -d "${TMPDIR:-/tmp}/dqm-synthetic.XXXXXX")
trap 'rm -rf -- "$test_root"' EXIT
export DQM_SYNTHETIC_TEST_ROOT="$test_root"
export XDG_CONFIG_HOME="$test_root/config"
export XDG_DATA_HOME="$test_root/data"
export XDG_CACHE_HOME="$test_root/cache"
godot_bin=${GODOT_BIN:-godot}
for suite in test_party_formation test_battle_speed test_master_envelope; do
    log="$test_root/$suite.log"
    if ! "$godot_bin" --headless --audio-driver Dummy --path "$project_dir" \
        --script "tests/synthetic/$suite.gd" > "$log" 2>&1; then
        cat "$log"
        exit 1
    fi
    cat "$log"
    # Godot can report script failures even when its process exits successfully.
    if rg -q '^(SCRIPT ERROR:|ERROR:)' "$log"; then
        exit 1
    fi
done
