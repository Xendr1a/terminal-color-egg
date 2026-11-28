#!/usr/bin/env bash
# tests/run.sh — end-to-end checks for terminal-color-egg.
#
# Uses a throwaway HOME and a real pty (`script`) so the tty gate is exercised
# the same way a user's terminal would.
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

PASS=0
FAIL=0
pass() { PASS=$((PASS + 1)); printf 'ok   %s\n' "$1"; }
fail() {
  FAIL=$((FAIL + 1))
  printf 'FAIL %s\n' "$1"
  shift
  if (( $# > 0 )); then printf '     %s\n' "$*"; fi
}

need() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf 'tests: missing required tool: %s\n' "$1" >&2
    exit 1
  fi
}
need zsh
need script
need cmp
need perl

export HOME="$WORK/home"
export ZDOTDIR="$HOME"
mkdir -p "$HOME"
unset LS_COLORS COLOR_EGG_RATE COLOR_EGG

FIX="$WORK/files"
mkdir -p "$FIX/subdir"
mkdir -p "$WORK/out"   # outputs here keep FIX's parent entry count stable for ls -la
printf 'hello\n' > "$FIX/README.md"
printf '#!/bin/sh\necho hi\n' > "$FIX/script.sh"
printf 'plain\n' > "$FIX/plain"
printf '{}\n' > "$FIX/data.json"

ORIG="$WORK/original.zshrc"
printf '# my zshrc\nexport EDITOR=nano\nsetopt no_beep' > "$ORIG"   # deliberately no trailing newline
cp "$ORIG" "$HOME/.zshrc"

tty_run() {
  local out=$1 code=$2
  script -qec "zsh -i -c '$code'" /dev/null > "$out" 2>&1
}
plain_run() {
  local out=$1 code=$2
  zsh -i -c "$code" > "$out" 2>&1
}
has_esc() { grep -q $'\x1b' "$1"; }
show() { sed -n '1,10l' "$1"; }

# ---------------------------------------------------------------- install ----
if "$ROOT/install.sh" --rate 5 > "$WORK/install.log" 2>&1; then
  pass "install.sh exits 0"
else
  fail "install.sh exits 0" "$(cat "$WORK/install.log")"
  exit 1
fi

if grep -qF '# >>> terminal-color-egg >>>' "$HOME/.zshrc"; then
  pass "install.sh writes the managed block"
else
  fail "install.sh writes the managed block"
fi

if cmp -s "$HOME/.zshrc.color-egg.bak" "$ORIG"; then
  pass "backup .zshrc.color-egg.bak matches pre-install bytes"
else
  fail "backup .zshrc.color-egg.bak matches pre-install bytes"
fi

palette_count=$(zsh -f -c 'source "$1"; print -r -- ${#COLOR_EGG_PALETTES}' _ "$ROOT/palette.zsh")
palette_unique=$(zsh -f -c 'source "$1"; print -l -- "${COLOR_EGG_PALETTES[@]}"' _ "$ROOT/palette.zsh" | sort -u | wc -l)
if (( palette_count >= 4 && palette_unique == palette_count )); then
  pass "palette.zsh defines $palette_count distinct palettes (>= 4)"
else
  fail "palette.zsh defines >= 4 distinct palettes" "count=$palette_count unique=$palette_unique"
fi
if zsh -f -c 'source "$1"; for p in "${COLOR_EGG_PALETTES[@]}"; do [[ $p == *di=* && $p == *"fi=0"* ]] || exit 1; done' _ "$ROOT/palette.zsh"; then
  pass "every palette sets di= and fi=0"
else
  fail "every palette sets di= and fi=0"
fi

# ------------------------------------------------- untriggered passthrough ----
tty_run "$WORK/u-a" "export COLOR_EGG_RATE=0; ls $FIX"
tty_run "$WORK/u-b" "export COLOR_EGG_RATE=0; command ls $FIX"
if cmp -s "$WORK/u-a" "$WORK/u-b"; then
  pass "untriggered tty: ls output byte-identical to command ls"
else
  fail "untriggered tty: ls output byte-identical to command ls" "$(diff -u <(show "$WORK/u-a") <(show "$WORK/u-b") | head -20)"
fi
if ! has_esc "$WORK/u-a"; then
  pass "untriggered tty: no ANSI escapes"
else
  fail "untriggered tty: no ANSI escapes"
fi

tty_run "$WORK/off" "export COLOR_EGG=off COLOR_EGG_RATE=100; ls $FIX"
tty_run "$WORK/off-ref" "export COLOR_EGG_RATE=100; command ls $FIX"
if ! has_esc "$WORK/off" && cmp -s "$WORK/off" "$WORK/off-ref"; then
  pass "COLOR_EGG=off: plain ls even at rate 100"
else
  fail "COLOR_EGG=off: plain ls even at rate 100"
fi

# -------------------------------------------------------- triggered paths ----
tty_run "$WORK/on-env" "export COLOR_EGG_RATE=100; ls $FIX"
if has_esc "$WORK/on-env"; then
  pass "triggered (COLOR_EGG_RATE=100, tty): output has ANSI escapes"
else
  fail "triggered (COLOR_EGG_RATE=100, tty): output has ANSI escapes" "$(show "$WORK/on-env")"
fi

tty_run "$WORK/on-flag-eq" "ls --rate=100 $FIX"
if has_esc "$WORK/on-flag-eq"; then
  pass "triggered (ls --rate=100): output has ANSI escapes"
else
  fail "triggered (ls --rate=100): output has ANSI escapes" "$(show "$WORK/on-flag-eq")"
fi

tty_run "$WORK/on-flag-space" "ls --rate 100 $FIX"
if has_esc "$WORK/on-flag-space"; then
  pass "triggered (ls --rate 100): output has ANSI escapes"
else
  fail "triggered (ls --rate 100): output has ANSI escapes" "$(show "$WORK/on-flag-space")"
fi
if grep -qi 'invalid --rate' "$WORK/on-flag-space"; then
  fail "ls --rate 100 consumes the flag (no invalid-option noise)"
else
  pass "ls --rate 100 consumes the flag (no invalid-option noise)"
fi

# ---------------------------------------------------------------- pipes -------
tty_run "$WORK/pipe-tty" "export COLOR_EGG_RATE=100; ls $FIX | cat"
plain_run "$WORK/pipe-plain" "export COLOR_EGG_RATE=100; ls $FIX | cat"
if ! has_esc "$WORK/pipe-tty" && ! has_esc "$WORK/pipe-plain"; then
  pass "piped (tty and non-tty): no ANSI escapes at rate 100"
else
  fail "piped (tty and non-tty): no ANSI escapes at rate 100"
fi

# ------------------------------------------------------- args passthrough ----
tty_run "$WORK/out/la-a" "export COLOR_EGG_RATE=0; ls -la $FIX"
tty_run "$WORK/out/la-b" "export COLOR_EGG_RATE=0; command ls -la $FIX"
if cmp -s "$WORK/out/la-a" "$WORK/out/la-b"; then
  pass "ls -la <dir>: byte-identical to command ls -la"
else
  fail "ls -la <dir>: byte-identical to command ls -la" "$(diff -u <(show "$WORK/out/la-a") <(show "$WORK/out/la-b") | head -20)"
fi

tty_run "$WORK/never-a" "export COLOR_EGG_RATE=100; ls --color=never $FIX"
tty_run "$WORK/never-b" "export COLOR_EGG_RATE=100; command ls --color=never $FIX"
if ! has_esc "$WORK/never-a" && cmp -s "$WORK/never-a" "$WORK/never-b"; then
  pass "ls --color=never: never rainbow, byte-identical to command ls"
else
  fail "ls --color=never: never rainbow, byte-identical to command ls"
fi

# --------------------------------------------------------- bypass routes ------
tty_run "$WORK/cmd" "export COLOR_EGG_RATE=100; command ls $FIX"
tty_run "$WORK/backslash" "export COLOR_EGG_RATE=100; \\ls $FIX"
if ! has_esc "$WORK/cmd"; then
  pass "command ls at rate 100: untouched"
else
  fail "command ls at rate 100: untouched"
fi
if ! has_esc "$WORK/backslash"; then
  pass "\\\\ls at rate 100: untouched"
else
  fail "\\\\ls at rate 100: untouched"
fi

# ------------------------------------------------------- LS_COLORS respect ----
tty_run "$WORK/lsc" "export COLOR_EGG_RATE=100; export LS_COLORS=\"di=01;37\"; ls --color=auto $FIX"
if grep -q '01;37' "$WORK/lsc"; then
  pass "user-set LS_COLORS is respected (no egg override)"
else
  fail "user-set LS_COLORS is respected (no egg override)" "$(show "$WORK/lsc")"
fi

tty_run "$WORK/leak" "export COLOR_EGG_RATE=100; ls $FIX; print -r -- \"LS_COLORS=\${LS_COLORS-unset}\""
if grep -q '^LS_COLORS=unset' "$WORK/leak"; then
  pass "triggered run does not leak LS_COLORS into the shell"
else
  fail "triggered run does not leak LS_COLORS into the shell" "$(grep '^LS_COLORS=' "$WORK/leak")"
fi

# ---------------------------------------------------------- palette variety ----
for i in 1 2 3 4 5 6 7 8; do
  tty_run "$WORK/rand-$i" "export COLOR_EGG_RATE=100; ls $FIX"
done
distinct=$(sha256sum "$WORK"/rand-* | awk '{print $1}' | sort -u | wc -l)
if (( distinct >= 2 )); then
  pass "triggered runs use more than one palette ($distinct/8 distinct)"
else
  fail "triggered runs use more than one palette" "all 8 runs identical"
fi

# ----------------------------------------------------------- idempotency ------
if "$ROOT/install.sh" --rate 42 > "$WORK/reinstall.log" 2>&1; then
  pass "reinstall (--rate 42) exits 0"
else
  fail "reinstall (--rate 42) exits 0" "$(cat "$WORK/reinstall.log")"
fi
begin_count=$(grep -cF '# >>> terminal-color-egg >>>' "$HOME/.zshrc")
end_count=$(grep -cF '# <<< terminal-color-egg <<<' "$HOME/.zshrc")
if (( begin_count == 1 && end_count == 1 )); then
  pass "reinstall is idempotent (one managed block)"
else
  fail "reinstall is idempotent (one managed block)" "begin=$begin_count end=$end_count"
fi
if grep -q 'COLOR_EGG_RATE:-42' "$HOME/.zshrc"; then
  pass "reinstall updates the managed rate to 42"
else
  fail "reinstall updates the managed rate to 42"
fi
if cmp -s "$HOME/.zshrc.color-egg.bak" "$ORIG"; then
  pass "reinstall keeps the original backup bytes"
else
  fail "reinstall keeps the original backup bytes"
fi

# --------------------------------------------------------------- uninstall ---
if "$ROOT/install.sh" --uninstall > "$WORK/uninstall.log" 2>&1; then
  pass "install.sh --uninstall exits 0"
else
  fail "install.sh --uninstall exits 0" "$(cat "$WORK/uninstall.log")"
fi
if cmp -s "$HOME/.zshrc" "$ORIG"; then
  pass "uninstall restores .zshrc byte-for-byte (no trailing newline added)"
else
  fail "uninstall restores .zshrc byte-for-byte" "$(diff -u <(od -c "$ORIG") <(od -c "$HOME/.zshrc") | head -20)"
fi
if [[ ! -e "$HOME/.zshrc.color-egg.bak" ]]; then
  pass "uninstall removes the backup"
else
  fail "uninstall removes the backup"
fi
if [[ ! -d "$HOME/.local/share/terminal-color-egg" ]]; then
  pass "uninstall removes the installed payload"
else
  fail "uninstall removes the installed payload"
fi

# ------------------------------------------- install without existing zshrc ---
HOME2="$WORK/home2"
mkdir -p "$HOME2"
if HOME="$HOME2" ZDOTDIR="$HOME2" "$ROOT/install.sh" --rate 5 > "$WORK/install2.log" 2>&1 \
   && HOME="$HOME2" ZDOTDIR="$HOME2" "$ROOT/install.sh" --uninstall > "$WORK/uninstall2.log" 2>&1 \
   && [[ ! -e "$HOME2/.zshrc" ]]; then
  pass "install without .zshrc: uninstall removes the file again"
else
  fail "install without .zshrc: uninstall removes the file again" "$(cat "$WORK/install2.log" "$WORK/uninstall2.log")"
fi

# ----------------------------------------------------------------- summary ----
printf '\n%s passed, %s failed\n' "$PASS" "$FAIL"
(( FAIL == 0 ))
