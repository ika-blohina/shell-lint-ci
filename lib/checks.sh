# shellcheck shell=bash
# Discovery and check helpers used by bin/lint-shell.

# Print the string values of a flat JSON array stored under the given key.
json_array() {
  local file=$1
  local key=$2
  if [ ! -f "$file" ]; then
    return 0
  fi
  awk -v key="\"$key\"" '
    index($0, key) {
      line = $0
      sub(/^[^[]*\[/, "", line)
      sub(/\].*$/, "", line)
      n = split(line, parts, ",")
      for (i = 1; i <= n; i++) {
        gsub(/[[:space:]\"]/, "", parts[i])
        if (length(parts[i]) > 0) {
          print parts[i]
        }
      }
      exit
    }
  ' "$file"
}

# Print the first string value found for a top level key.
json_string() {
  local file=$1
  local key=$2
  if [ ! -f "$file" ]; then
    return 0
  fi
  sed -n "s/.*\"$key\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$file" | head -n 1
}

# Decide whether a file is worth parsing as shell.
looks_like_shell() {
  local file=$1
  local first
  case "$file" in
    *.sh|*.bash) return 0 ;;
  esac
  first=$(head -n 1 "$file" 2>/dev/null) || return 1
  case "$first" in
    '#!/usr/bin/env bash'*|'#!/bin/bash'*) return 0 ;;
    '#!/usr/bin/env sh'*|'#!/bin/sh'*) return 0 ;;
  esac
  return 1
}

# Resolve configured paths and print the shell files found under them.
collect_scripts() {
  local root=$1
  shift
  local entry base candidate
  for entry in "$@"; do
    case "$entry" in
      /*) base=$entry ;;
      *) base="$root/$entry" ;;
    esac
    if [ -d "$base" ]; then
      while IFS= read -r candidate; do
        if looks_like_shell "$candidate"; then
          printf '%s\n' "$candidate"
        fi
      done < <(find "$base" -type f \( -name '*.sh' -o -name '*.bash' -o -perm -u+x \) -print)
    elif [ -f "$base" ]; then
      printf '%s\n' "$base"
    fi
  done | sort -u
}

# Drop lines whose path contains any of the given exclude fragments.
filter_excludes() {
  local line fragment skip
  while IFS= read -r line; do
    skip=0
    for fragment in "$@"; do
      case "$line" in
        *"$fragment"*) skip=1 ;;
      esac
    done
    if [ "$skip" -eq 0 ]; then
      printf '%s\n' "$line"
    fi
  done
}

# Run the parser that matches the file shebang.
syntax_check() {
  local file=$1
  local first
  first=$(head -n 1 "$file" 2>/dev/null)
  case "$first" in
    *bash*) bash -n "$file" ;;
    *sh*) sh -n "$file" ;;
    *) return 0 ;;
  esac
}

shellcheck_available() {
  command -v shellcheck >/dev/null 2>&1
}

run_shellcheck() {
  local file=$1
  local severity=$2
  shellcheck -S "$severity" -f gcc "$file"
}
