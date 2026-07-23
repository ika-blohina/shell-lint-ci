#!/usr/bin/env bash
# Regression harness for bin/lint-shell.
set -u

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
LINT="$ROOT_DIR/bin/lint-shell"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

checks=0
failures=0

pass() {
  checks=$((checks + 1))
}

fail() {
  checks=$((checks + 1))
  failures=$((failures + 1))
  printf 'not ok: %s\n' "$1" >&2
}

assert_status() {
  local want=$1
  local got=$2
  local label=$3
  if [ "$want" -eq "$got" ]; then
    pass
  else
    fail "$label (want $want, got $got)"
  fi
}

write_config() {
  local file=$1
  local target=$2
  local exclude=$3
  {
    printf '{\n'
    printf '  "paths": ["%s"],\n' "$target"
    printf '  "exclude": [%s],\n' "$exclude"
    printf '  "shellcheck_severity": "error"\n'
    printf '}\n'
  } > "$file"
}

mkdir -p "$WORK/clean" "$WORK/broken"

printf '#!/usr/bin/env bash\nset -eu\necho ok\n' > "$WORK/clean/good.sh"
printf '#!/usr/bin/env bash\nif [ -z "$HOME"\n  echo missing\nfi\n' > "$WORK/broken/bad.sh"

write_config "$WORK/clean.json" "$WORK/clean" ""
write_config "$WORK/broken.json" "$WORK/broken" ""
write_config "$WORK/excluded.json" "$WORK/broken" '"bad.sh"'

"$LINT" -q -c "$WORK/clean.json" >/dev/null 2>&1
assert_status 0 "$?" "clean tree passes"

"$LINT" -q -c "$WORK/broken.json" >/dev/null 2>&1
assert_status 1 "$?" "syntax error is reported"

"$LINT" -q -c "$WORK/excluded.json" >/dev/null 2>&1
assert_status 0 "$?" "excluded file is skipped"

"$LINT" -c "$WORK/missing.json" >/dev/null 2>&1
assert_status 2 "$?" "missing config is a usage error"

"$LINT" --help >/dev/null 2>&1
assert_status 0 "$?" "help exits zero"

"$LINT" -q -c "$WORK/clean.json" >/dev/null 2>&1
assert_status 0 "$?" "second run stays clean"

printf '%s checks, %s failures\n' "$checks" "$failures"
if [ "$failures" -gt 0 ]; then
  exit 1
fi
exit 0
