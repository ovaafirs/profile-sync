# shellcheck shell=bash

trim() {
  local value=$1
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

config_array() {
  local config=$1 section=$2 key=$3
  local line value item in_section=0
  local -a items=()
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"
    line="$(trim "$line")"
    [ -z "$line" ] && continue
    if [[ $line =~ ^\[([A-Za-z0-9_-]+)\]$ ]]; then
      if [ "${BASH_REMATCH[1]}" = "$section" ]; then
        in_section=1
      else
        in_section=0
      fi
      continue
    fi
    if [ "$in_section" -eq 1 ] && [[ $line =~ ^${key}[[:space:]]*=[[:space:]]*\[(.*)\]$ ]]; then
      value="${BASH_REMATCH[1]}"
      IFS=',' read -r -a items <<< "$value"
      for item in "${items[@]}"; do
        item="$(trim "$item")"
        item="${item%\"}"
        item="${item#\"}"
        item="${item%\'}"
        item="${item#\'}"
        if [ -n "$item" ]; then
          printf '%s\n' "$item"
        fi
      done
      return 0
    fi
  done < "$config"
  return 1
}

is_excluded() {
  local rel=$1
  shift
  local pattern
  for pattern in "$@"; do
    # shellcheck disable=SC2254
    case "$rel" in
      $pattern) return 0 ;;
    esac
  done
  return 1
}

copy_entry() {
  local root=$1 dest=$2 rel=$3 dry=$4
  local src="$root/$rel"
  local out="$dest/$rel"
  if [ ! -e "$src" ]; then
    printf 'missing %s\n' "$rel" >&2
    return 1
  fi
  if [ "$dry" -eq 1 ]; then
    printf 'would copy %s\n' "$rel"
    return 0
  fi
  if [ -d "$src" ]; then
    mkdir -p "$out"
    (cd "$src" && tar cf - .) | (cd "$out" && tar xf -)
  else
    mkdir -p "$(dirname "$out")"
    cp -p "$src" "$out"
  fi
  printf 'copied %s\n' "$rel"
}

sync_profile() {
  local root=$1 dest=$2 config=$3 dry=$4
  local -a includes=()
  local -a excludes=()
  local rel status=0
  mapfile -t includes < <(config_array "$config" include paths)
  mapfile -t excludes < <(config_array "$config" exclude paths)
  if [ "${#includes[@]}" -eq 0 ]; then
    printf 'no include paths in %s\n' "$config" >&2
    return 2
  fi
  for rel in "${includes[@]}"; do
    if [ "${#excludes[@]}" -gt 0 ] && is_excluded "$rel" "${excludes[@]}"; then
      printf 'skipped %s\n' "$rel"
      continue
    fi
    copy_entry "$root" "$dest" "$rel" "$dry" || status=1
  done
  return "$status"
}

list_profile() {
  local config=$1
  local -a includes=()
  mapfile -t includes < <(config_array "$config" include paths)
  printf '%s\n' "${includes[@]}"
}
