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
unset LS_COLORS NO_COLOR COLOR_EGG_RATE COLOR_EGG

FIX="$WORK/files"
mkdir -p "$FIX/subdir" "$WORK/out"   # out/ keeps FIX's parent entry count stable
printf 'hello\n' > "$FIX/README.md"
printf '#!/bin/sh\necho hi\n' > "$FIX/script.sh"
printf 'plain\n' > "$FIX/plain"
printf '{}\n' > "$FIX/data.json"

# Eight visible files + dotfiles + a hidden dir for the ROYGBIV cycle.
RAIN="$WORK/rain"
mkdir -p "$RAIN/.hiddendir"
for i in 1 2 3 4 5 6 7 8; do : > "$RAIN/f$i"; done
mkdir -p "$RAIN/subdir"
: > "$RAIN/.hidden1"
: > "$RAIN/.hidden2"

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

# Extract the ANSI code immediately wrapped around a given filename token.
ansi_for() {
  local out=$1 name=$2
  perl -ne 'while (/\e\[([0-9;]+)m'$name'\e\[0m/g) { print "$1\n"; exit }' "$out"
}

# True when every token beginning with a dot is plain (no escape wrapper).
dot_plain() {
  perl -ne 'exit 1 if /\e\[[0-9;]*m\./' "$1"
}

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

# ---------------------------------------------------------------- palette ----
colors=$(zsh -f -c 'source "$1"; print -l -- "${COLOR_EGG_COLORS[@]}"' _ "$ROOT/palette.zsh")
names=$(zsh -f -c 'source "$1"; print -l -- "${COLOR_EGG_COLOR_NAMES[@]}"' _ "$ROOT/palette.zsh")
expected_colors=$'31\n38;5;208\n33\n32\n34\n38;5;63\n35'
expected_names=$'red\norange\nyellow\ngreen\nblue\nindigo\nviolet'
if [[ $colors == "$expected_colors" && $names == "$expected_names" ]]; then
  pass "palette.zsh is one ROYGBIV sequence (7 colors)"
else
  fail "palette.zsh is one ROYGBIV sequence (7 colors)" "colors=[$colors] names=[$names]"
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

tty_run "$WORK/off" "export COLOR_EGG=off; ls --always $FIX"
tty_run "$WORK/off-ref" "command ls $FIX"
if ! has_esc "$WORK/off" && cmp -s "$WORK/off" "$WORK/off-ref"; then
  pass "COLOR_EGG=off: plain ls even with --always"
else
  fail "COLOR_EGG=off: plain ls even with --always"
fi

tty_run "$WORK/nocolor" "export NO_COLOR=1; ls --always $RAIN"
if ! has_esc "$WORK/nocolor"; then
  pass "NO_COLOR: plain ls even with --always"
else
  fail "NO_COLOR: plain ls even with --always" "$(show "$WORK/nocolor")"
fi

# -------------------------------------------------------- ROYGBIV trigger ----
tty_run "$WORK/always" "ls --always $RAIN"
if has_esc "$WORK/always"; then
  pass "--always: triggers and emits ANSI escapes"
else
  fail "--always: triggers and emits ANSI escapes" "$(show "$WORK/always")"
fi

c1=$(ansi_for "$WORK/always" f1)
c2=$(ansi_for "$WORK/always" f2)
c8=$(ansi_for "$WORK/always" f8)
if [[ $c1 == 31 && $c2 == '38;5;208' && $c8 == 31 ]]; then
  pass "cycle: file 1 red, file 2 orange, file 8 back to red (got $c1/$c2/$c8)"
else
  fail "cycle: file 1 red, file 2 orange, file 8 back to red" "got $c1/$c2/$c8"
fi

tty_run "$WORK/all" "ls --always -a $RAIN"
ca1=$(ansi_for "$WORK/all" f1)
if dot_plain "$WORK/all"; then
  pass "-a: dotfiles stay uncolored"
else
  fail "-a: dotfiles stay uncolored" "$(show "$WORK/all")"
fi
if [[ $ca1 == 31 ]]; then
  pass "-a: dotfiles do not consume cycle slots (f1 still red)"
else
  fail "-a: dotfiles do not consume cycle slots (f1 still red)" "f1=$ca1"
fi

csub=$(ansi_for "$WORK/always" subdir)
if [[ $csub == '38;5;208' ]]; then
  pass "cycle includes directories (subdir is entry 9, orange)"
else
  fail "cycle includes directories (subdir is entry 9, orange)" "subdir=$csub"
fi

tty_run "$WORK/rate-eq" "ls --rate=100 $RAIN"
if has_esc "$WORK/rate-eq"; then
  pass "triggered (ls --rate=100): output has ANSI escapes"
else
  fail "triggered (ls --rate=100): output has ANSI escapes" "$(show "$WORK/rate-eq")"
fi

tty_run "$WORK/rate-space" "ls --rate 100 $RAIN"
if has_esc "$WORK/rate-space" && ! grep -qi 'invalid --rate' "$WORK/rate-space"; then
  pass "triggered (ls --rate 100): flag consumed, ANSI escapes present"
else
  fail "triggered (ls --rate 100): flag consumed, ANSI escapes present" "$(show "$WORK/rate-space")"
fi

# ------------------------------------ explicit flags vs user LS_COLORS ----
USER_LSC='di=38;2;197;201;197:*.md=38;2;197;201;197'
tty_run "$WORK/always-lsc" "export LS_COLORS=\"$USER_LSC\"; ls --always $RAIN"
clsc1=$(ansi_for "$WORK/always-lsc" f1)
if [[ $clsc1 == 31 ]] && ! grep -q '38;2;197;201;197' "$WORK/always-lsc"; then
  pass "--always overrides user LS_COLORS (f1 red, theme color not used)"
else
  fail "--always overrides user LS_COLORS (f1 red, theme color not used)" "f1=$clsc1"
fi

tty_run "$WORK/rate-lsc" "export LS_COLORS=\"$USER_LSC\"; ls --rate=100 $RAIN"
clsc2=$(ansi_for "$WORK/rate-lsc" f1)
if [[ $clsc2 == 31 ]] && ! grep -q '38;2;197;201;197' "$WORK/rate-lsc"; then
  pass "--rate=100 overrides user LS_COLORS (f1 red, theme color not used)"
else
  fail "--rate=100 overrides user LS_COLORS (f1 red, theme color not used)" "f1=$clsc2"
fi

# ---------------------------------------------------------------- pipes -------
tty_run "$WORK/pipe-tty" "ls --always $RAIN | cat"
plain_run "$WORK/pipe-plain" "ls --always $RAIN | cat"
if ! has_esc "$WORK/pipe-tty" && ! has_esc "$WORK/pipe-plain"; then
  pass "piped (tty and non-tty): no ANSI escapes with --always"
else
  fail "piped (tty and non-tty): no ANSI escapes with --always"
fi

# ------------------------------------------------------- args passthrough ----
tty_run "$WORK/out/la-a" "export COLOR_EGG_RATE=0; ls -la $FIX"
tty_run "$WORK/out/la-b" "export COLOR_EGG_RATE=0; command ls -la $FIX"
if cmp -s "$WORK/out/la-a" "$WORK/out/la-b"; then
  pass "ls -la <dir>: byte-identical to command ls -la"
else
  fail "ls -la <dir>: byte-identical to command ls -la" "$(diff -u <(show "$WORK/out/la-a") <(show "$WORK/out/la-b") | head -20)"
fi

tty_run "$WORK/never-a" "ls --always --color=never $FIX"
tty_run "$WORK/never-b" "command ls --color=never $FIX"
if ! has_esc "$WORK/never-a" && cmp -s "$WORK/never-a" "$WORK/never-b"; then
  pass "ls --color=never: never rainbow, byte-identical to command ls"
else
  fail "ls --color=never: never rainbow, byte-identical to command ls"
fi

# --------------------------------------------------------- bypass routes ------
tty_run "$WORK/cmd2" "command ls $RAIN"
tty_run "$WORK/backslash" "\\ls $RAIN"
if ! has_esc "$WORK/cmd2"; then
  pass "command ls untouched"
else
  fail "command ls untouched"
fi
if ! has_esc "$WORK/backslash"; then
  pass "\\\\ls untouched"
else
  fail "\\\\ls untouched"
fi

# ------------------------------- automatic path respects user LS_COLORS ----
tty_run "$WORK/lsc" "export LS_COLORS=\"di=01;37\"; export COLOR_EGG_RATE=100; ls --color=auto $FIX"
if grep -q '01;37' "$WORK/lsc" && ! grep -q '38;5;' "$WORK/lsc" && ! grep -q $'\e\[31m' "$WORK/lsc"; then
  pass "automatic path (COLOR_EGG_RATE=100) still respects user LS_COLORS"
else
  fail "automatic path (COLOR_EGG_RATE=100) still respects user LS_COLORS" "$(show "$WORK/lsc")"
fi

# Default 5% path with LS_COLORS set: 200 invocations must never replace the
# user's theme, no matter what the random draw says.
script -qec "zsh -i -c 'export LS_COLORS=\"di=01;37\"; for i in {1..200}; do print -n \"LSC\$i \"; ls --color=auto $RAIN; done'" /dev/null > "$WORK/lsc-sample" 2>&1
if ! grep -q '38;5;' "$WORK/lsc-sample" && ! grep -q $'\e\[31m' "$WORK/lsc-sample" && grep -q '01;37' "$WORK/lsc-sample"; then
  pass "default 5% path: user LS_COLORS kept across 200 invocations"
else
  fail "default 5% path: user LS_COLORS kept across 200 invocations" "$(show "$WORK/lsc-sample" | head -4)"
fi

tty_run "$WORK/leak" "ls --always $RAIN; print -r -- \"LS_COLORS=\${LS_COLORS-unset}\""
if grep -q '^LS_COLORS=unset' "$WORK/leak"; then
  pass "triggered run does not leak LS_COLORS into the shell"
else
  fail "triggered run does not leak LS_COLORS into the shell" "$(grep '^LS_COLORS=' "$WORK/leak")"
fi

# ------------------------------------------------- default rate (200 draws) ---
# One interactive shell, 200 invocations. RANDOM is seeded so the test is
# deterministic; the observed rate is still counted from real trigger output.
script -qec "zsh -i -c 'RANDOM=4242; for i in {1..200}; do print -n \"RUN\$i \"; ls $RAIN; done'" /dev/null > "$WORK/rate-sample" 2>&1
triggers=$(grep -c $'^RUN[0-9]* .*\x1b' "$WORK/rate-sample")
if (( triggers >= 4 && triggers <= 16 )); then
  pass "default rate: $triggers/200 triggered (5% ± 3, expected 4..16)"
else
  fail "default rate: $triggers/200 triggered (expected 4..16)" "rate=$(( triggers * 100 / 200 ))%"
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
