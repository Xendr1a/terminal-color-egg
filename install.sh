#!/usr/bin/env bash
# install.sh — install/uninstall terminal-color-egg.
#
# Usage:
#   ./install.sh [--rate N]      install or update the managed ~/.zshrc block
#   ./install.sh --uninstall     remove everything, restoring ~/.zshrc bytes
#
# Never edit ~/.zshrc by hand. The block is fenced by markers and replaced
# idempotently; the pre-install file is kept in ~/.zshrc.color-egg.bak.
set -euo pipefail

REPO_SLUG="Xendr1a/terminal-color-egg"
RAW_BASE="${COLOR_EGG_RAW_BASE:-https://raw.githubusercontent.com/${REPO_SLUG}/main}"
RATE=5
ACTION=install
MARK_BEGIN='# >>> terminal-color-egg >>>'
MARK_END='# <<< terminal-color-egg <<<'

usage() {
  cat <<'EOF'
terminal-color-egg installer

Usage:
  ./install.sh [--rate N]
  ./install.sh --uninstall

Options:
  --rate N       chance per `ls` in percent, 0-100 (default: 5)
  --uninstall    remove the ~/.zshrc block and installed files
  -h, --help     show this help
EOF
}

while (( $# > 0 )); do
  case "$1" in
    --rate)
      if (( $# < 2 )); then
        echo "install.sh: --rate needs a value (0-100)" >&2
        exit 2
      fi
      RATE=$2
      shift 2
      ;;
    --rate=*)
      RATE=${1#--rate=}
      shift
      ;;
    --uninstall)
      ACTION=uninstall
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "install.sh: unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if ! [[ $RATE =~ ^[0-9]+$ ]] || (( 10#$RATE > 100 )); then
  echo "install.sh: --rate must be an integer from 0 to 100" >&2
  exit 2
fi

TARGET_HOME=${HOME:?HOME is not set}
TARGET_ZDOTDIR=${ZDOTDIR:-$TARGET_HOME}
ZSHRC="$TARGET_ZDOTDIR/.zshrc"
DATA_DIR="${XDG_DATA_HOME:-$TARGET_HOME/.local/share}/terminal-color-egg"
BACKUP="$ZSHRC.color-egg.bak"
ABSENT_MARK="$ZSHRC.color-egg.was-absent"

last_byte() {
  [[ -s $1 ]] || return 0
  tail -c 1 -- "$1" | od -An -tu1 | tr -d ' \n'
}

strip_block() {
  # stdin -> stdout, removing the fenced block (if present).
  perl -0777 -pe 's/^# >>> terminal-color-egg >>>\n.*?^# <<< terminal-color-egg <<<\n?//ms'
}

# If the original file did not end in a newline, install appended one before
# the block. Undo exactly that newline, and only if the rest matches the backup.
trim_added_newline() {
  local file=$1 backup_last file_last
  [[ -f $BACKUP ]] || return 0
  cmp -s "$file" "$BACKUP" && return 0
  backup_last=$(last_byte "$BACKUP")
  file_last=$(last_byte "$file")
  if [[ -n $backup_last && $backup_last != 10 && $file_last == 10 ]]; then
    perl -0777 -pi -e 's/\n\z//' "$file"
    if ! cmp -s "$file" "$BACKUP"; then
      printf '\n' >> "$file"
    fi
  fi
}

script_dir() {
  local src=${BASH_SOURCE[0]-}
  if [[ -n $src && -f $src ]]; then
    (cd "$(dirname "$src")" && pwd)
  fi
  return 0
}

install_payload() {
  local src file url
  src=$(script_dir)
  mkdir -p "$DATA_DIR"
  for file in color-egg.zsh palette.zsh; do
    if [[ -n $src && -f $src/$file ]]; then
      install -m 0644 "$src/$file" "$DATA_DIR/$file"
    else
      if ! command -v curl >/dev/null 2>&1; then
        echo "install.sh: curl is required for a remote install" >&2
        exit 1
      fi
      url="$RAW_BASE/$file"
      if ! curl -fsSL "$url" -o "$DATA_DIR/$file"; then
        echo "install.sh: failed to download $url" >&2
        exit 1
      fi
      chmod 0644 "$DATA_DIR/$file"
    fi
  done
}

block_text() {
  printf '%s\n' "$MARK_BEGIN"
  printf '%s\n' '# Managed by terminal-color-egg; remove with: install.sh --uninstall'
  printf 'export COLOR_EGG_RATE="${COLOR_EGG_RATE:-%s}"\n' "$RATE"
  printf '[[ -r "%s" ]] && source "%s"\n' "$DATA_DIR/color-egg.zsh" "$DATA_DIR/color-egg.zsh"
  printf '%s\n' "$MARK_END"
}

do_install() {
  install_payload
  mkdir -p "$TARGET_ZDOTDIR"

  local existed=0
  if [[ -e $ZSHRC ]]; then
    existed=1
  fi

  local tmp
  tmp=$(mktemp "${TMPDIR:-/tmp}/color-egg-zshrc.XXXXXX")
  if (( existed )); then
    strip_block < "$ZSHRC" > "$tmp"
  fi
  trim_added_newline "$tmp"

  if [[ ! -e $ABSENT_MARK && ! -e $BACKUP ]]; then
    if (( existed )); then
      cp -p "$tmp" "$BACKUP"
    else
      : > "$ABSENT_MARK"
    fi
  fi

  if [[ -s $tmp && $(last_byte "$tmp") != 10 ]]; then
    printf '\n' >> "$tmp"
  fi
  block_text >> "$tmp"
  cat "$tmp" > "$ZSHRC"
  rm -f "$tmp"

  printf 'terminal-color-egg: installed (rate %s%%)\n' "$RATE"
  printf '  zsh hook: %s\n' "$ZSHRC"
  printf '  payload : %s\n' "$DATA_DIR"
}

do_uninstall() {
  if [[ -f $ZSHRC ]]; then
    local tmp
    tmp=$(mktemp "${TMPDIR:-/tmp}/color-egg-zshrc.XXXXXX")
    strip_block < "$ZSHRC" > "$tmp"
    trim_added_newline "$tmp"

    if [[ -e $ABSENT_MARK && ! -s $tmp ]]; then
      rm -f "$ZSHRC"
    else
      cat "$tmp" > "$ZSHRC"
    fi
    rm -f "$tmp"
  fi

  rm -f "$BACKUP" "$ABSENT_MARK"
  rm -rf "$DATA_DIR"

  printf 'terminal-color-egg: uninstalled\n'
  printf '  %s restored (or left without the managed block)\n' "$ZSHRC"
}

if [[ $ACTION == uninstall ]]; then
  do_uninstall
else
  do_install
fi
