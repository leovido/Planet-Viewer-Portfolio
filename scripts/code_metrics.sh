#!/usr/bin/env bash
# Regenerates every number in docs/code-health/README.md.
#
# Requirements: python3 (pip install lizard), node/npx (for jscpd), git, ripgrep.
# Runs on Linux/macOS; no Xcode required.

set -euo pipefail
cd "$(dirname "$0")/.."

SOURCES="StarWarsFeature/Sources SWPlanetViewer"

echo "==================================================================="
echo "1. CYCLOMATIC COMPLEXITY & FUNCTION SIZE (lizard)"
echo "==================================================================="
# shellcheck disable=SC2086
python3 -m lizard $SOURCES -l swift --CCN 10 -L 60

echo
echo "==================================================================="
echo "2. DUPLICATION (jscpd, clones >= 40 tokens)"
echo "==================================================================="
# shellcheck disable=SC2086
npx --yes jscpd $SOURCES --format swift --min-tokens 40 --reporters consoleFull

echo
echo "==================================================================="
echo "3. COUPLING (Ce / Ca / instability)"
echo "==================================================================="
python3 scripts/analyze_coupling.py

echo
echo "==================================================================="
echo "4. CHURN HOTSPOTS (commits per file, top 15)"
echo "==================================================================="
git log --numstat --format="" -- "*.swift" \
  | awk '{n[$3]++} END {for (f in n) printf "%4d  %s\n", n[f], f}' \
  | sort -rn | head -15

echo
echo "==================================================================="
echo "5. TEST HEALTH (counts)"
echo "==================================================================="
echo "Test functions per file:"
rg -c "func test|@Test" StarWarsFeature/Tests -g '*.swift' || true
echo
rg -c "XCTAssert" StarWarsFeature/Tests -g '*.swift' \
  | awk -F: '{s+=$2} END {print "Total assertions:", s}'
