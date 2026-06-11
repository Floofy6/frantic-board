#!/usr/bin/env bash
# Usage: ./verify/patch-contains-test.sh <patch-file>
# Verifies that a submitted patch adds test/spec coverage with assertions.
set -euo pipefail

PATCH="${1:?usage: $0 <patch-file>}"

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

[ -f "$PATCH" ] || fail "patch file not found: $PATCH"

test_path=$(
  grep -E '^(\+\+\+ b/|diff --git a/)' "$PATCH" \
    | grep -Ei '(^|/)(__tests__|tests?|specs?)(/|[-_.[:alnum:]])|(_test|\.test|\.spec)\.' \
    | head -1 || true
)
[ -n "$test_path" ] || fail "patch does not modify a recognizable test/spec file"

added_assertion=$(
  grep -E '^\+[^+]' "$PATCH" \
    | grep -Ev '^\+\s*(#|//|/\*|\*|\*/)?\s*$' \
    | grep -Ei '\b(expect|assert|should)\b|@test|assert_eq!|pytest\.raises|\.to(Be|Equal|Contain|Throw)' \
    | head -1 || true
)
[ -n "$added_assertion" ] || fail "patch does not add a recognizable assertion"

echo "PASS: patch modifies a test/spec file and adds an assertion"
