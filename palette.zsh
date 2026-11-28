# palette.zsh — single ROYGBIV cycle for terminal-color-egg.
#
# Colors are applied to visible regular files in `ls` display order:
# file 1 red, file 2 orange, file 3 yellow, file 4 green, file 5 blue,
# file 6 indigo, file 7 violet, file 8 red again, and so on.
#
# 31/33/32/34/35 are the basic ANSI colors; orange and indigo need the
# 256-color palette to stay recognizably orange/indigo on normal terminals.

typeset -ga COLOR_EGG_COLORS
COLOR_EGG_COLORS=(
  '31'        # 1 red
  '38;5;208'  # 2 orange
  '33'        # 3 yellow
  '32'        # 4 green
  '34'        # 5 blue
  '38;5;63'   # 6 indigo
  '35'        # 7 violet
)

typeset -ga COLOR_EGG_COLOR_NAMES
COLOR_EGG_COLOR_NAMES=(red orange yellow green blue indigo violet)
