#!/usr/bin/env bash
# Runs psltrie on names.csv and compares the result with expected.csv.

set -euo pipefail

cd "$(dirname "$0")/.."

output=$(mktemp)
trap 'rm -f "$output"' EXIT

make prod > /dev/null
bin/binary_prod test/psllist.csv csv 0 test/names.csv "$output" > /dev/null

if diff test/expected.csv "$output"; then
    echo "OK: $(($(wc -l < test/names.csv) - 1)) names"
else
    echo "FAILED"
    exit 1
fi
