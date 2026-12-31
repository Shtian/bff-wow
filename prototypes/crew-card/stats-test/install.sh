#!/usr/bin/env bash
# Builds the BFFStatsTest addon from Dev/StatsWatch.lua into an AddOns folder, with its own saved data.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
to="${1:?usage: install.sh <AddOns folder>}/BFFStatsTest"
mkdir -p "$to"
cp "$here/BFFStatsTest.toc" "$here/Test.lua" "$to/"
sed -e 's/BFF_DB/BFFStatsTest_DB/g' -e 's#/bffdev stats#/bffstats#g' "$here/../../../Dev/StatsWatch.lua" > "$to/StatsWatch.lua"
echo "$to"
