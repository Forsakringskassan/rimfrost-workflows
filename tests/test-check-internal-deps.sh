#!/usr/bin/env bash
# Tests for the awk parsing and grep version extraction logic in
# .github/workflows/check-internal-deps.yaml.
# No Maven, credentials, or service repo needed — all input is mocked.
set -uo pipefail

FAILURES=0

check() {
  local desc="$1" expected="$2" actual="$3"
  if [[ "$actual" == "$expected" ]]; then
    echo "PASS: $desc"
  else
    echo "FAIL: $desc"
    echo "  expected: |${expected}|"
    echo "  actual:   |${actual}|"
    FAILURES=$((FAILURES + 1))
  fi
}

# Awk program copied verbatim from the workflow.
AWK_PROG='
  /se\.fk\.rimfrost\./ && (/->/ || /\.\.\.$/) {
    gsub(/^\[INFO\][[:space:]]+/, ""); dep=$0
    if (dep ~ /\.\.\.$/) {
      gsub(/[[:space:]]+\.\.\.$/, "", dep)
      getline nextline
      gsub(/^\[INFO\][[:space:]]+/, "", nextline)
      print dep " " nextline
    } else {
      print dep
    }
  }
'

# ---------------------------------------------------------------------------
# awk parsing
# ---------------------------------------------------------------------------

# 1. Non-wrapped outdated dep produces a finding.
result=$(printf '%s\n' \
  '[INFO]   se.fk.rimfrost.team:rimfrost-service-foo ......... 1.0.0 -> 2.0.0' \
  | awk "$AWK_PROG")
check "non-wrapped outdated dep produces a finding" \
  "se.fk.rimfrost.team:rimfrost-service-foo ......... 1.0.0 -> 2.0.0" \
  "$result"

# 2. Wrapped dep (artifact name on one line, version on the next) is joined.
result=$(printf '%s\n' \
  '[INFO]   se.fk.rimfrost.team:rimfrost-service-foo-with-a-very-long-name ...' \
  '[INFO]     1.0.0 -> 2.0.0' \
  | awk "$AWK_PROG")
check "wrapped dep produces a joined finding" \
  "se.fk.rimfrost.team:rimfrost-service-foo-with-a-very-long-name 1.0.0 -> 2.0.0" \
  "$result"

# 3. [WARNING] line mentioning se.fk.rimfrost must not produce a finding.
result=$(printf '%s\n' \
  '[WARNING] Rule not found for se.fk.rimfrost.team:rimfrost-service-foo' \
  | awk "$AWK_PROG")
check "[WARNING] line is ignored" "" "$result"

# 4. INFO line without -> or ... (e.g. dependency coordinate) must not produce a finding.
result=$(printf '%s\n' \
  '[INFO]   se.fk.rimfrost.team:rimfrost-service-foo:jar:1.0.0:compile' \
  | awk "$AWK_PROG")
check "INFO line without -> or ... is ignored" "" "$result"

# 5. Clean Maven output with no outdated deps produces no findings.
result=$(printf '%s\n' \
  '[INFO] The following dependencies in Dependencies are using the newest version available.' \
  | awk "$AWK_PROG")
check "clean output produces no findings" "" "$result"

# ---------------------------------------------------------------------------
# grep version extraction
# ---------------------------------------------------------------------------

# 6. Dot-padded line (non-wrapped finding after awk) extracts correct version range.
result=$(echo "se.fk.rimfrost.team:rimfrost-service-foo ......... 1.0.0 -> 2.0.0" \
  | grep -oE '[0-9][^ ]+ -> [0-9][^ ]+')
check "version extraction from dot-padded line" "1.0.0 -> 2.0.0" "$result"

# 7. Joined wrapped finding (no dot padding) extracts correct version range.
result=$(echo "se.fk.rimfrost.team:rimfrost-service-foo-with-a-very-long-name 1.0.0 -> 2.0.0" \
  | grep -oE '[0-9][^ ]+ -> [0-9][^ ]+')
check "version extraction from wrapped-joined line" "1.0.0 -> 2.0.0" "$result"

# ---------------------------------------------------------------------------
# versions-rules.xml flag construction
# ---------------------------------------------------------------------------

# 8. rules_flag is empty when .mvn/versions-rules.xml is absent.
result=$(
  tmpdir=$(mktemp -d)
  cd "$tmpdir"
  rules_flag=""
  if [[ -f ".mvn/versions-rules.xml" ]]; then
    rules_flag="-Dmaven.version.rules=file://${GITHUB_WORKSPACE:-$tmpdir}/.mvn/versions-rules.xml"
  fi
  echo "$rules_flag"
  rm -rf "$tmpdir"
)
check "rules_flag is empty when versions-rules.xml absent" "" "$result"

# 9. rules_flag points at the file when .mvn/versions-rules.xml is present.
# Output "flag|tmpdir" so we can derive the expected value from the actual path.
raw=$(
  tmpdir=$(mktemp -d)
  cd "$tmpdir"
  mkdir -p .mvn && touch .mvn/versions-rules.xml
  GITHUB_WORKSPACE="$tmpdir"
  rules_flag=""
  if [[ -f ".mvn/versions-rules.xml" ]]; then
    rules_flag="-Dmaven.version.rules=file://${GITHUB_WORKSPACE}/.mvn/versions-rules.xml"
  fi
  echo "${rules_flag}|${tmpdir}"
  rm -rf "$tmpdir"
)
flag="${raw%|*}"
tmpdir="${raw##*|}"
check "rules_flag is set when versions-rules.xml present" \
  "-Dmaven.version.rules=file://${tmpdir}/.mvn/versions-rules.xml" \
  "$flag"

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo ""
if [[ $FAILURES -eq 0 ]]; then
  echo "All tests passed."
else
  echo "${FAILURES} test(s) failed."
  exit 1
fi
