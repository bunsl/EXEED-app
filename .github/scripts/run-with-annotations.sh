#!/usr/bin/env bash
# Run a command, print its output, and surface failure lines as GitHub Actions
# annotations. Public repositories expose annotations without authentication,
# which makes compiler/test failures diagnosable without downloading job logs.
set -uo pipefail

log_file="$1"
shift

set +e
"$@" >"$log_file" 2>&1
status=$?
set -e

cat "$log_file"

if [ "$status" -eq 0 ]; then
  exit 0
fi

matched="$(grep -E 'error:|fatal error:|BUILD FAILED|Testing failed|The following build commands failed|Test Case .* failed' "$log_file" | head -80 || true)"
if [ -z "$matched" ]; then
  matched="$(tail -n 80 "$log_file" || true)"
fi

{
  echo "### Command failed with exit code $status"
  echo '````text'
  echo "$matched"
  echo '````'
} >> "${GITHUB_STEP_SUMMARY:-/dev/null}"

while IFS= read -r line; do
  line="${line:0:900}"
  line="${line//%/%25}"
  line="${line//$'\r'/}"
  echo "::error::${line}"
done <<< "$matched"

exit "$status"
