#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

checks=0
failures=0

check() {
  local label=$1 condition=$2
  checks=$((checks + 1))
  if eval "$condition"; then
    printf 'ok %s\n' "$label"
  else
    printf 'not ok %s\n' "$label" >&2
    failures=$((failures + 1))
  fi
}

src="$TMP_DIR/src"
dst="$TMP_DIR/dst"
cfg="$TMP_DIR/dotsync.toml"
mkdir -p "$src/.config/dotsync/cache" "$src/.config/other"
printf 'export EDITOR=vi\n' > "$src/.bashrc"
printf 'umask 022\n' > "$src/.profile"
printf '[user]\n    name = Test\n' > "$src/.gitconfig"
printf 'theme = light\n' > "$src/.config/dotsync/settings.toml"
printf 'cache\n' > "$src/.config/dotsync/cache/state"
printf 'ignore\n' > "$src/.config/other/ignored"
cat > "$cfg" <<'CONFIG'
[include]
paths = [".bashrc", ".profile", ".gitconfig", ".config/dotsync/settings.toml", ".config/dotsync/cache"]
[exclude]
paths = [".config/dotsync/cache"]
CONFIG
"$ROOT_DIR/bin/dotsync" --root "$src" --dest "$dst" --config "$cfg" > "$TMP_DIR/sync.out"
check "copies bashrc" "[ -f '$dst/.bashrc' ]"
check "copies profile" "[ -f '$dst/.profile' ]"
check "copies gitconfig" "[ -f '$dst/.gitconfig' ]"
check "copies nested settings" "[ -f '$dst/.config/dotsync/settings.toml' ]"
check "skips excluded cache" "[ ! -e '$dst/.config/dotsync/cache' ]"
check "reports skip" "grep -q '^skipped .config/dotsync/cache$' '$TMP_DIR/sync.out'"

dry_dst="$TMP_DIR/dry"
"$ROOT_DIR/bin/dotsync" --root "$src" --dest "$dry_dst" --config "$cfg" --dry-run > "$TMP_DIR/dry.out"
check "dry run creates nothing" "[ ! -e '$dry_dst' ]"
check "dry run reports copy" "grep -q '^would copy .bashrc$' '$TMP_DIR/dry.out'"

"$ROOT_DIR/bin/dotsync" --config "$cfg" --list > "$TMP_DIR/list.out"
check "list includes gitconfig" "grep -qx '.gitconfig' '$TMP_DIR/list.out'"

missing_cfg="$TMP_DIR/missing.toml"
cat > "$missing_cfg" <<'CONFIG'
[include]
paths = [".bashrc", ".absent"]
[exclude]
paths = []
CONFIG
set +e
"$ROOT_DIR/bin/dotsync" --root "$src" --dest "$TMP_DIR/missing-dst" --config "$missing_cfg" > "$TMP_DIR/missing.out" 2> "$TMP_DIR/missing.err"
status=$?
set -e
check "missing path exits 1" "[ '$status' -eq 1 ]"
check "missing path is reported" "grep -q '^missing .absent$' '$TMP_DIR/missing.err'"

if [ "$failures" -ne 0 ]; then
  printf '%s of %s checks failed\n' "$failures" "$checks" >&2
  exit 1
fi
printf 'all %s checks passed\n' "$checks"
