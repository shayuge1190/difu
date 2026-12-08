#!/usr/bin/env bash
# 无界面运行自动流程测试。用法：GODOT=/path/to/godot4.7.2 tools/run_tests.sh
set -euo pipefail
GODOT="${GODOT:-godot}"
SAVE="${SAVE_PATH:-$(mktemp -u)/difu_test_save.json}"
mkdir -p "$(dirname "$SAVE")"
cd "$(dirname "$0")/.."
"$GODOT" --headless --import --path . >/dev/null 2>&1 || true
"$GODOT" --headless --path . -- --run-tests --time-scale=200 --save-path="$SAVE"
