#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/.github/config" "$tmp/scripts/ci" "$tmp/src/ui"
cp "$root/.github/config/path-filters.json" "$tmp/.github/config/"
cp "$root/scripts/ci/"{detect-changes,check-gate-results}.sh "$tmp/scripts/ci/"
printf 'export const existing = true;\n' > "$tmp/src/ui/existing.ts"
cd "$tmp"
git init -q
git config user.name 'CI regression test'
git config user.email 'ci@example.invalid'
git add .
git commit -qm base
base=$(git rev-parse HEAD)

reset_case() {
  git reset --hard -q "$base"
  git clean -fdq
}
assert_plan() {
  local label=$1 assertion=$2 plan
  plan=$(bash scripts/ci/detect-changes.sh "$base" HEAD)
  if ! jq -e "$assertion" <<< "$plan" >/dev/null; then
    printf 'Unexpected plan for %s: %s\n' "$label" "$plan" >&2
    exit 1
  fi
  printf 'PASS: %s\n' "$label"
}
check() {
  local file=$1 assertion=$2
  reset_case
  mkdir -p "$(dirname "$file")"
  printf '\n' >> "$file"
  git add -- "$file"
  git commit -qm case
  assert_plan "$file" "$assertion"
}
all='.lint.mode == "full" and (del(.unknown,.lint) | all(. == true))'
none='.lint.mode == "skip" and (del(.unknown,.lint) | all(. == false))'
source='.lint.mode == "changed" and (del(.unknown,.lint) | all(. == true))'
removed='.lint.mode == "skip" and (del(.unknown,.lint) | all(. == true))'
story='.lint.mode == "changed" and .interaction and .typecheck and .vrt and (.build|not) and (."unit-test"|not)'
visual='.lint.mode == "skip" and .vrt and .typecheck and (.build|not) and (.interaction|not) and (."unit-test"|not)'
check src/ui/button.tsx "$source"
assert_plan lint-file '.lint.files == ["src/ui/button.tsx"]'
check src/hooks/useMedia.ts "$source"
check src/app/page.tsx "$source"
check src/features/media/card.stories.tsx "$story"
check tests/vrt/button.spec.ts "$visual"
check .storybook/preview.ts '.lint.mode == "skip" and .interaction and .typecheck and .vrt and (.build|not) and (."unit-test"|not)'
check vitest.config.ts '.lint.mode == "skip" and ."unit-test" and .typecheck and (.build|not) and (.interaction|not) and (.vrt|not)'
check package-lock.json "$all"
check docker-compose.integration.yml "$all"
check README.md "$none"
check docs/vrt.md "$none"
check .github/workflows/quality-gate.yml "$all"
check .github/workflows/dependabot-policy.yml "$all"
check .github/dependabot.yml "$all"
check .github/config/path-filters.json "$all"
check scripts/ci/dependabot-policy.jq "$all"
check mystery.txt '(.unknown == ["mystery.txt"]) and .lint.mode == "full" and (del(.unknown,.lint) | all(. == true))'
reset_case
git rm -q src/ui/existing.ts
git commit -qm deletion
assert_plan deletion "$removed"
reset_case
mkdir -p docs
git mv src/ui/existing.ts docs/moved.md
git commit -qm rename
assert_plan rename "$removed"
reset_case
assert_plan empty-diff "$all"
if bash scripts/ci/detect-changes.sh invalid-ref HEAD; then exit 1; fi
printf '{invalid' > .github/config/path-filters.json
if bash scripts/ci/detect-changes.sh; then exit 1; fi
reset_case
jq 'del(."build")' .github/config/path-filters.json > bad.json
mv bad.json .github/config/path-filters.json
if bash scripts/ci/detect-changes.sh; then exit 1; fi
reset_case
jq '.all=["["]' .github/config/path-filters.json > bad.json
mv bad.json .github/config/path-filters.json
if bash scripts/ci/detect-changes.sh; then exit 1; fi
reset_case
bash scripts/ci/detect-changes.sh > plan.json
jq -e "$all" plan.json >/dev/null
jq '{detect:{result:"success"},lint:{result:"success"},"dependabot-policy-test":{result:"success"}} + (del(.unknown,.lint)|map_values({result:"success"}))' plan.json > needs.json
bash scripts/ci/check-gate-results.sh plan.json needs.json
for result in skipped failure cancelled; do
  jq --arg result "$result" '."build".result=$result' needs.json > bad.json
  if bash scripts/ci/check-gate-results.sh plan.json bad.json; then exit 1; fi
done
jq '.lint.result="skipped"' needs.json > bad.json
if bash scripts/ci/check-gate-results.sh plan.json bad.json; then exit 1; fi
jq '."dependabot-policy-test".result="failure"' needs.json > bad.json
if bash scripts/ci/check-gate-results.sh plan.json bad.json; then exit 1; fi
jq '.detect.result="failure"' needs.json > bad.json
if bash scripts/ci/check-gate-results.sh plan.json bad.json; then exit 1; fi
jq 'del(."build")' needs.json > bad.json
if bash scripts/ci/check-gate-results.sh plan.json bad.json; then exit 1; fi
jq '."build"=false' plan.json > skip.json
if bash scripts/ci/check-gate-results.sh skip.json needs.json; then exit 1; fi
jq '."build".result="skipped"' needs.json > skip-needs.json
bash scripts/ci/check-gate-results.sh skip.json skip-needs.json
jq '."build"="false"' plan.json > bad.json
if bash scripts/ci/check-gate-results.sh bad.json needs.json; then exit 1; fi
jq '.lint.mode="invalid"' plan.json > bad.json
if bash scripts/ci/check-gate-results.sh bad.json needs.json; then exit 1; fi
printf 'PASS: manual plan and gate aggregation\n'
