#!/usr/bin/env bash
# Structural check: every skills/*/SKILL.md must have YAML frontmatter and the required sections.
set -euo pipefail
cd "$(dirname "$0")/.."
required_keys=(name description category platforms provenance safety)
required_sections=("## Purpose" "## Prerequisites" "## Placeholders" "## Step-by-Step Workflow" "## Safety Guardrails" "## Output Template" "## Troubleshooting")
fail=0
for f in skills/*/SKILL.md; do
  slug=$(basename "$(dirname "$f")")
  head -1 "$f" | grep -q '^---$' || { echo "FAIL $f: missing frontmatter"; fail=1; continue; }
  fm=$(awk 'NR>1 && /^---$/ {exit} NR>1 {print}' "$f")
  for k in "${required_keys[@]}"; do
    echo "$fm" | grep -q "^$k:" || { echo "FAIL $f: missing key $k"; fail=1; }
  done
  echo "$fm" | grep -q "^name: $slug$" || { echo "FAIL $f: name does not match folder"; fail=1; }
  for s in "${required_sections[@]}"; do
    grep -q "^$s" "$f" || { echo "FAIL $f: missing section '$s'"; fail=1; }
  done
done
[ "$fail" -eq 0 ] && echo "OK: all skills valid" || exit 1
