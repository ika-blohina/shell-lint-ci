# shellcheck shell=bash
# Finding collection and summary output for bin/lint-shell.

REPORT_COUNT=0

report_init() {
  REPORT_COUNT=0
}

report_add() {
  local file=$1
  local message=$2
  REPORT_COUNT=$((REPORT_COUNT + 1))
  printf '%s: %s\n' "$file" "$message" >&2
}

report_total() {
  printf '%s\n' "$REPORT_COUNT"
}

report_summary() {
  local quiet=${1:-0}
  local total
  total=$(report_total)
  if [ "$total" -eq 0 ]; then
    if [ "$quiet" -eq 0 ]; then
      printf 'lint-shell: clean\n'
    fi
    return 0
  fi
  printf 'lint-shell: %s finding(s)\n' "$total" >&2
  return 1
}
