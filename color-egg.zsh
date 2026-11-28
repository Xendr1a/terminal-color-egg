# color-egg.zsh — `ls` occasionally paints filenames in a random rainbow.
#
# Sourced from a managed block in ~/.zshrc (written by install.sh).
#
# Design rules:
#   * The wrapper is an alias + function, so `\ls`, `command ls`, and
#     non-interactive scripts keep using the real ls untouched.
#   * Untriggered: literally `command ls "$@"` — same bytes as the original.
#   * Triggered: one `env LS_COLORS=<random palette> ls --color=always ...`.
#   * Never triggers when stdout is not a tty, when the user already set
#     LS_COLORS, when COLOR_EGG=off, or on an explicit --color=never.
#
# Knobs:
#   COLOR_EGG_RATE=0..100   chance per invocation (default 5)
#   COLOR_EGG=off           disable temporarily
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

# Remember a pre-existing `ls` alias (e.g. oh-my-zsh's `ls --color=auto`) so the
# untriggered path keeps the user's exact behavior instead of silently dropping
# their flags.
if [[ -z ${_COLOR_EGG_ALIAS_SAVED-} ]]; then
  typeset -g _COLOR_EGG_ALIAS_SAVED=1
  if [[ -n ${aliases[ls]-} && ${aliases[ls]} != _color_egg_ls ]]; then
    typeset -g _COLOR_EGG_USER_ALIAS=${aliases[ls]}
  fi
fi

_color_egg_ls() {
  emulate -L zsh
  setopt localoptions extendedglob

  local -i rate=$COLOR_EGG_DEFAULT_RATE
  if [[ ${COLOR_EGG_RATE-} == <-> ]]; then
    rate=$COLOR_EGG_RATE
  fi

  local -a args
  args=("$@")

  # One-shot chance override, stripped before ls sees the arguments.
  if [[ ${args[1]-} == --rate=* ]]; then
    local rate_arg=${args[1]#--rate=}
    if [[ $rate_arg == <-> ]]; then
      rate=$rate_arg
      shift args
    else
      print -ru2 -- "ls: invalid --rate value: $rate_arg (expected 0-100)"
      return 2
    fi
  elif [[ ${args[1]-} == --rate ]]; then
    if [[ ${args[2]-} == <-> ]]; then
      rate=$args[2]
      shift 2 args
    else
      print -ru2 -- "ls: --rate needs a value from 0 to 100"
      return 2
    fi
  fi
  (( rate < 0 )) && rate=0
  (( rate > 100 )) && rate=100

  local -i plain=0
  if [[ ${COLOR_EGG-} == (off|OFF|0|false|no) ]]; then
    plain=1
  fi
  [[ -n ${LS_COLORS-} ]] && plain=1
  [[ -t 1 ]] || plain=1
  (( rate <= 0 )) && plain=1
  (( ${#COLOR_EGG_PALETTES} < 1 )) && plain=1

  # Explicit no-color request always wins, even if the dice say rainbow.
  local arg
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
    if [[ -n ${_COLOR_EGG_USER_ALIAS-} ]]; then
      eval "command ${_COLOR_EGG_USER_ALIAS} ${(j: :)${(q)args}}"
    else
      command ls "${args[@]}"
    fi
    return
  fi

  # Triggered: normalize any color option so our --color=always is the one that
  # sticks, then run exactly one ls with a random palette.
  local -a wire
  for arg in "${args[@]}"; do
    case $arg in
      (--color|--colour|--color=auto|--color=always|--color=yes|--color=force|--colour=auto|--colour=always|--colour=yes|--colour=force)
        wire+=(--color=always)
        ;;
      (*)
        wire+=("$arg")
        ;;
    esac
  done

  local palette=${COLOR_EGG_PALETTES[$(( RANDOM % ${#COLOR_EGG_PALETTES} + 1 ))]}
  command env LS_COLORS="$palette" ls --color=always "${wire[@]}"
}

# Alias, not a plain function: `\ls` must bypass us, and `command ls` must too.
alias ls='_color_egg_ls'
