# color-egg.zsh — `ls` occasionally paints filenames in a ROYGBIV cycle.
#
# Sourced from a managed block in ~/.zshrc (written by install.sh).
#
# Design rules:
#   * The wrapper is an alias + function, so `\ls`, `command ls`, and
#     non-interactive scripts keep using the real ls untouched.
#   * Untriggered: literally `command ls "$@"` — same bytes as the original.
#   * Triggered: build a one-shot LS_COLORS that maps each visible regular
#     file to the next ROYGBIV color in `ls` order, then run one
#     `command ls --color=always`. Dotfiles get no rule and stay plain.
#   * Never triggers when stdout is not a tty, when the user already set
#     LS_COLORS (unless they passed an explicit --always / --rate), when
#     NO_COLOR is set, when COLOR_EGG=off, or on an explicit --color=never.
#   * Explicit one-shot flags (--always, --rate=N) outrank the user's global
#     LS_COLORS, because the user asked for this invocation specifically.
#
# Knobs:
#   COLOR_EGG_RATE=0..100   chance per invocation (default 5)
#   COLOR_EGG=off           disable temporarily
#   NO_COLOR=1              standard no-color switch
#   ls --always             one-shot, force the egg (rate=100)
#   ls --rate=100           one-shot chance override (also: ls --rate 100)

if [[ -n ${_COLOR_EGG_LOADED-} ]]; then
  return 0
fi
typeset -g _COLOR_EGG_LOADED=1
typeset -g _COLOR_EGG_DIR=${${(%):-%x}:A:h}
if [[ -r $_COLOR_EGG_DIR/palette.zsh ]]; then
  source "$_COLOR_EGG_DIR/palette.zsh"
fi

: ${COLOR_EGG_DEFAULT_RATE:=5}

typeset -g _COLOR_EGG_LSC=''
typeset -gA _COLOR_EGG_DIR_MAP=()

# Remember a pre-existing `ls` alias (e.g. oh-my-zsh's `ls --color=auto`) so the
# untriggered path keeps the user's exact behavior instead of silently dropping
# their flags.
if [[ -z ${_COLOR_EGG_ALIAS_SAVED-} ]]; then
  typeset -g _COLOR_EGG_ALIAS_SAVED=1
  if [[ -n ${aliases[ls]-} && ${aliases[ls]} != _color_egg_ls ]]; then
    typeset -g _COLOR_EGG_USER_ALIAS=${aliases[ls]}
  fi
fi

# Plain path: either the real ls or the user's saved alias, byte-for-byte.
_color_egg_plain() {
  emulate -L zsh
  if [[ -n ${_COLOR_EGG_USER_ALIAS-} ]]; then
    eval "command ${_COLOR_EGG_USER_ALIAS} ${(j: :)${(q)@}}"
  else
    command ls "$@"
  fi
}

# Build a one-shot LS_COLORS string for this invocation.
#
# Returns 1 when the invocation is too exotic to map safely (recursive,
# sort-order flags, -d, multiple operands, non-directory operand). The caller
# then falls back to plain ls.
_color_egg_build_ls_colors() {
  emulate -L zsh
  setopt localoptions extendedglob

  local -a args operands
  args=("$@")
  local arg
  local -i saw_d=0 endopts=0
  for arg in "${args[@]}"; do
    if (( endopts )); then
      operands+=("$arg")
      continue
    fi
    case $arg in
      (--)
        endopts=1
        ;;
      (--directory|--recursive|--sort|--sort=*|--time|--time=*|--size|--size=*|--no-sort|--group-directories-first)
        return 1
        ;;
      (--*)
        # Other long options don't affect listing order.
        ;;
      (-*)
        [[ $arg == *d* ]] && saw_d=1
        [[ $arg == *[tSUXRrv]* ]] && return 1
        ;;
      (*)
        operands+=("$arg")
        ;;
    esac
  done

  (( saw_d )) && return 1
  (( ${#operands} > 1 )) && return 1

  local target=.
  if (( ${#operands} == 1 )); then
    [[ -d ${operands[1]} ]] || return 1
    target=${operands[1]}
  fi

  local -a names
  names=("${(@f)$(command ls -1 -- "$target" 2>/dev/null)}")
  (( ${#names} == 0 )) && return 1

  # di uses a unique sentinel: GNU ls cannot express per-directory patterns,
  # so directories get repainted after the run (see _color_egg_ls).
  local lsc='di=38;5;250:ln=0:so=0:pi=0:ex=0:bd=0:cd=0:su=0:sg=0:tw=0:ow=0:st=0:mi=0:or=0:fi=0'
  local -i i=0 idx
  local name esc
  _COLOR_EGG_DIR_MAP=()
  for name in "${names[@]}"; do
    (( i++ ))
    idx=$(( (i - 1) % ${#COLOR_EGG_COLORS} + 1 ))
    # Symlinks, fifos etc. consume a position in the cycle but stay plain.
    [[ -L $target/$name ]] && continue
    if [[ -d $target/$name ]]; then
      # LS_COLORS cannot express ':' in a name; leave such entries plain.
      [[ $name == *:* || $name == *$'\n'* ]] && continue
      _COLOR_EGG_DIR_MAP[$name]=${COLOR_EGG_COLORS[$idx]}
      continue
    fi
    [[ -f $target/$name ]] || continue
    [[ $name == *:* || $name == *$'\n'* ]] && continue
    esc=$name
    esc=${esc//\\/\\\\}
    esc=${esc//\*/\\*}
    esc=${esc//\?/\\?}
    esc=${esc//\[/\\[}
    esc=${esc//\]/\\]}
    lsc+=":*${esc}=${COLOR_EGG_COLORS[$idx]}"
  done

  # Linux caps a single env var around 128 KiB; fall back instead of failing.
  (( ${#lsc} > 60000 )) && return 1

  typeset -g _COLOR_EGG_LSC=$lsc
  return 0
}

_color_egg_ls() {
  emulate -L zsh
  setopt localoptions extendedglob

  local -i rate=$COLOR_EGG_DEFAULT_RATE
  if [[ ${COLOR_EGG_RATE-} == <-> ]]; then
    rate=$COLOR_EGG_RATE
  fi

  local -i always=0 explicit=0 endopts=0
  local -a args
  local arg
  while (( $# > 0 )); do
    if (( endopts )); then
      args+=("$1")
      shift
      continue
    fi
    case $1 in
      (--)
        endopts=1
        args+=("$1")
        shift
        ;;
      (--always)
        always=1
        explicit=1
        shift
        ;;
      (--rate=*)
        arg=${1#--rate=}
        if [[ $arg == <-> ]]; then
          rate=$arg
          explicit=1
          shift
        else
          print -ru2 -- "ls: invalid --rate value: $arg (expected 0-100)"
          return 2
        fi
        ;;
      (--rate)
        if [[ ${2-} == <-> ]]; then
          rate=$2
          explicit=1
          shift 2
        else
          print -ru2 -- "ls: --rate needs a value from 0 to 100"
          return 2
        fi
        ;;
      (*)
        args+=("$1")
        shift
        ;;
    esac
  done

  if (( always )); then
    rate=100
  fi
  (( rate < 0 )) && rate=0
  (( rate > 100 )) && rate=100

  local -i plain=0
  if [[ ${COLOR_EGG-} == (off|OFF|0|false|no) ]]; then
    plain=1
  fi
  [[ -n ${NO_COLOR-} ]] && plain=1
  # Explicit one-shot flags outrank the user's global LS_COLORS. The automatic
  # path still refuses to overwrite the user's theme.
  if [[ -n ${LS_COLORS-} ]] && (( ! explicit )); then
    plain=1
  fi
  [[ -t 1 ]] || plain=1
  (( rate <= 0 )) && plain=1
  (( ${#COLOR_EGG_COLORS} < 1 )) && plain=1

  # Explicit no-color request always wins, even if the dice say rainbow.
  for arg in "${args[@]}"; do
    case $arg in
      (--color=never|--colour=never|--color=no|--colour=no|--color=none|--colour=none)
        plain=1
        break
        ;;
    esac
  done

  if (( ! plain )); then
    if (( RANDOM % 100 >= rate )); then
      plain=1
    fi
  fi

  if (( plain )); then
    _color_egg_plain "${args[@]}"
    return
  fi

  if ! _color_egg_build_ls_colors "${args[@]}"; then
    _color_egg_plain "${args[@]}"
    return
  fi
  local lsc=$_COLOR_EGG_LSC

  # Normalize color options so `--color=auto` cannot disarm us once stdout is
  # the temp file used for post-processing.
  local -a wire
  local -i add_columns=1
  local -i has_width=0
  for arg in "${args[@]}"; do
    case $arg in
      (--color|--colour|--color=auto|--color=always|--color=yes|--color=force|--color=tty|--color=if-tty|--colour=auto|--colour=always|--colour=yes|--colour=force|--colour=tty|--colour=if-tty)
        wire+=(--color=always)
        ;;
      (--format|--format=*|--long|--numeric-uid-gid)
        add_columns=0
        wire+=("$arg")
        ;;
      (--*)
        wire+=("$arg")
        ;;
      (-*)
        [[ $arg == *[1lCxmgon]* ]] && add_columns=0
        [[ $arg == *w* ]] && has_width=1
        wire+=("$arg")
        ;;
      (*)
        wire+=("$arg")
        ;;
    esac
  done
  local -i cols=${COLUMNS:-0}
  if (( add_columns )); then
    wire+=(-C)
    if (( ! has_width )); then
      if (( cols <= 0 )); then
        cols=$(command tput cols 2>/dev/null)
        [[ $cols == <-> ]] || cols=80
      fi
      (( cols <= 0 )) && cols=80
    fi
  fi

  # Run the real ls once with our generated palette, then turn entries we
  # deliberately left at "color 0" back into plain text. This keeps dotfiles,
  # directories and other non-regular entries exactly as the user's ls would
  # show them, without any reset-code residue.
  local tmp
  tmp=$(mktemp "${TMPDIR:-/tmp}/color-egg.XXXXXX") || {
    _color_egg_plain "${args[@]}"
    return
  }
  local -a env_args
  env_args=(LS_COLORS="$lsc")
  if (( add_columns && ! has_width )); then
    env_args+=(COLUMNS="$cols")
  fi
  command env "${env_args[@]}" ls --color=always "${wire[@]}" > "$tmp"
  local -i ls_status=$?

  local mapfile
  mapfile=$(mktemp "${TMPDIR:-/tmp}/color-egg-map.XXXXXX")
  local dname
  for dname in "${(@k)_COLOR_EGG_DIR_MAP}"; do
    [[ $dname == *$'\t'* || $dname == *$'\n'* ]] && continue
    printf '%s\t%s\n' "$dname" "${_COLOR_EGG_DIR_MAP[$dname]}"
  done > "$mapfile"

  command perl -e '
    my %map;
    if (@ARGV && open(my $fh, "<", $ARGV[0])) {
      while (<$fh>) {
        chomp;
        my ($n, $c) = split(/\t/, $_, 2);
        $map{$n} = $c if defined $n && defined $c;
      }
      close $fh;
    }
    my @names = sort { length($b) <=> length($a) } keys %map;
    while (my $line = <STDIN>) {
      $line =~ s/\e\[0*m([^\s\e]+)\e\[0*m/$1/g;
      for my $n (@names) {
        my $code = $map{$n};
        $line =~ s/(?:\e\[0*m)*\e\[38;5;250m\Q$n\E\e\[0m/\e[${code}m$n\e[0m/g;
      }
      $line =~ s/(?:\e\[0*m)*\e\[38;5;250m([^\s\e]+)\e\[0m/$1/g;
      print $line;
    }
  ' "$mapfile" < "$tmp"
  rm -f "$tmp" "$mapfile"
  return $ls_status
}

# Alias, not a plain function: `\ls` must bypass us, and `command ls` must too.
alias ls='_color_egg_ls'
