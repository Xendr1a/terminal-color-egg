# palette.zsh — rainbow LS_COLORS palettes for terminal-color-egg.
#
# Every palette is a complete LS_COLORS string: directory/file-type colors plus
# extension groups spread across the hue range, so a normal listing looks like a
# little rainbow rather than one flat accent color.
#
# Sourced by color-egg.zsh. Do not set LS_COLORS globally: the wrapper applies a
# palette to a single `ls` invocation only.

typeset -ga COLOR_EGG_PALETTES

# 1) warm — sunset: red, orange, amber
COLOR_EGG_PALETTES+=(
  'di=1;31:ln=1;35:so=1;33:pi=33:ex=1;32:bd=1;33:cd=1;33:su=1;31:sg=1;31:tw=1;34:ow=1;34:mi=31:or=31;5:fi=0:no=0:*.txt=31:*.md=1;31:*.markdown=31:*.rst=33:*.log=33:*.conf=35:*.cfg=35:*.ini=35:*.yml=33:*.yaml=33:*.toml=33:*.json=35:*.xml=35:*.csv=32:*.tsv=32:*.sh=32:*.bash=32:*.zsh=32:*.fish=32:*.py=33:*.rb=31:*.js=33:*.mjs=33:*.cjs=33:*.ts=36:*.jsx=36:*.tsx=36:*.go=36:*.rs=31:*.c=35:*.h=35:*.cpp=35:*.hpp=35:*.cc=35:*.java=33:*.kt=35:*.swift=31:*.php=35:*.pl=35:*.lua=36:*.sql=33:*.html=31:*.htm=31:*.css=35:*.scss=35:*.sass=35:*.vue=32:*.png=35:*.jpg=35:*.jpeg=35:*.gif=35:*.svg=33:*.webp=35:*.ico=35:*.mp4=35:*.mkv=35:*.mov=35:*.mp3=33:*.flac=33:*.wav=33:*.ogg=33:*.zip=31:*.tar=31:*.tgz=31:*.gz=31:*.xz=31:*.zst=31:*.7z=31:*.rar=31:*.pdf=31:*.doc=35:*.docx=35:*.xls=32:*.xlsx=32:*.ppt=33:*.pptx=33:*.lock=33:*.env=31:*.bak=33'
)

# 2) cool — ocean: blue, cyan, sea green
COLOR_EGG_PALETTES+=(
  'di=1;34:ln=1;36:so=1;35:pi=36:ex=1;32:bd=1;36:cd=1;36:su=1;31:sg=1;31:tw=1;34:ow=1;34:mi=34:or=36;5:fi=0:no=0:*.txt=36:*.md=1;36:*.markdown=36:*.rst=34:*.log=34:*.conf=35:*.cfg=35:*.ini=35:*.yml=36:*.yaml=36:*.toml=36:*.json=35:*.xml=35:*.csv=32:*.tsv=32:*.sh=32:*.bash=32:*.zsh=32:*.fish=32:*.py=36:*.rb=35:*.js=36:*.mjs=36:*.cjs=36:*.ts=34:*.jsx=34:*.tsx=34:*.go=32:*.rs=35:*.c=35:*.h=35:*.cpp=35:*.hpp=35:*.cc=35:*.java=36:*.kt=35:*.swift=36:*.php=35:*.pl=35:*.lua=36:*.sql=34:*.html=36:*.htm=36:*.css=35:*.scss=35:*.sass=35:*.vue=32:*.png=35:*.jpg=35:*.jpeg=35:*.gif=35:*.svg=36:*.webp=35:*.ico=35:*.mp4=35:*.mkv=35:*.mov=35:*.mp3=36:*.flac=36:*.wav=36:*.ogg=36:*.zip=34:*.tar=34:*.tgz=34:*.gz=34:*.xz=34:*.zst=34:*.7z=34:*.rar=34:*.pdf=34:*.doc=35:*.docx=35:*.xls=32:*.xlsx=32:*.ppt=35:*.pptx=35:*.lock=36:*.env=35:*.bak=34'
)

# 3) neon — cyberpunk: bright ANSI colors
COLOR_EGG_PALETTES+=(
  'di=1;96:ln=1;95:so=1;93:pi=93:ex=1;92:bd=1;93:cd=1;93:su=1;91:sg=1;91:tw=1;94:ow=1;94:mi=1;91:or=1;95;5:fi=0:no=0:*.txt=96:*.md=1;96:*.markdown=96:*.rst=93:*.log=93:*.conf=95:*.cfg=95:*.ini=95:*.yml=93:*.yaml=93:*.toml=93:*.json=95:*.xml=95:*.csv=92:*.tsv=92:*.sh=92:*.bash=92:*.zsh=92:*.fish=92:*.py=93:*.rb=91:*.js=93:*.mjs=93:*.cjs=93:*.ts=96:*.jsx=96:*.tsx=96:*.go=92:*.rs=91:*.c=95:*.h=95:*.cpp=95:*.hpp=95:*.cc=95:*.java=93:*.kt=95:*.swift=91:*.php=95:*.pl=95:*.lua=96:*.sql=93:*.html=91:*.htm=91:*.css=95:*.scss=95:*.sass=95:*.vue=92:*.png=95:*.jpg=95:*.jpeg=95:*.gif=95:*.svg=93:*.webp=95:*.ico=95:*.mp4=95:*.mkv=95:*.mov=95:*.mp3=93:*.flac=93:*.wav=93:*.ogg=93:*.zip=91:*.tar=91:*.tgz=91:*.gz=91:*.xz=91:*.zst=91:*.7z=91:*.rar=91:*.pdf=91:*.doc=95:*.docx=95:*.xls=92:*.xlsx=92:*.ppt=93:*.pptx=93:*.lock=93:*.env=95:*.bak=91'
)

# 4) orchid — pink & violet: magenta, purple, blue, mint
COLOR_EGG_PALETTES+=(
  'di=1;35:ln=1;95:so=1;34:pi=95:ex=1;36:bd=1;34:cd=1;34:su=1;35:sg=1;35:tw=1;34:ow=1;34:mi=35:or=95;5:fi=0:no=0:*.txt=95:*.md=1;95:*.markdown=95:*.rst=35:*.log=35:*.conf=34:*.cfg=34:*.ini=34:*.yml=35:*.yaml=35:*.toml=35:*.json=34:*.xml=34:*.csv=36:*.tsv=36:*.sh=36:*.bash=36:*.zsh=36:*.fish=36:*.py=35:*.rb=95:*.js=35:*.mjs=35:*.cjs=35:*.ts=34:*.jsx=34:*.tsx=34:*.go=36:*.rs=95:*.c=34:*.h=34:*.cpp=34:*.hpp=34:*.cc=34:*.java=35:*.kt=34:*.swift=95:*.php=34:*.pl=34:*.lua=36:*.sql=35:*.html=95:*.htm=95:*.css=34:*.scss=34:*.sass=34:*.vue=36:*.png=34:*.jpg=34:*.jpeg=34:*.gif=34:*.svg=35:*.webp=34:*.ico=34:*.mp4=34:*.mkv=34:*.mov=34:*.mp3=35:*.flac=35:*.wav=35:*.ogg=35:*.zip=95:*.tar=95:*.tgz=95:*.gz=95:*.xz=95:*.zst=95:*.7z=95:*.rar=95:*.pdf=95:*.doc=34:*.docx=34:*.xls=36:*.xlsx=36:*.ppt=35:*.pptx=35:*.lock=35:*.env=34:*.bak=95'
)

# 5) candy — bubblegum: hot pink, yellow, aqua
COLOR_EGG_PALETTES+=(
  'di=1;95:ln=1;96:so=1;93:pi=96:ex=1;92:bd=1;93:cd=1;93:su=1;95:sg=1;95:tw=1;94:ow=1;94:mi=95:or=1;93;5:fi=0:no=0:*.txt=93:*.md=1;95:*.markdown=93:*.rst=96:*.log=93:*.conf=96:*.cfg=96:*.ini=96:*.yml=93:*.yaml=93:*.toml=93:*.json=96:*.xml=96:*.csv=92:*.tsv=92:*.sh=92:*.bash=92:*.zsh=92:*.fish=92:*.py=93:*.rb=95:*.js=93:*.mjs=93:*.cjs=93:*.ts=96:*.jsx=96:*.tsx=96:*.go=92:*.rs=95:*.c=96:*.h=96:*.cpp=96:*.hpp=96:*.cc=96:*.java=93:*.kt=96:*.swift=95:*.php=96:*.pl=96:*.lua=92:*.sql=93:*.html=95:*.htm=95:*.css=96:*.scss=96:*.sass=96:*.vue=92:*.png=96:*.jpg=96:*.jpeg=96:*.gif=96:*.svg=93:*.webp=96:*.ico=96:*.mp4=96:*.mkv=96:*.mov=96:*.mp3=93:*.flac=93:*.wav=93:*.ogg=93:*.zip=95:*.tar=95:*.tgz=95:*.gz=95:*.xz=95:*.zst=95:*.7z=95:*.rar=95:*.pdf=95:*.doc=96:*.docx=96:*.xls=92:*.xlsx=92:*.ppt=93:*.pptx=93:*.lock=93:*.env=96:*.bak=95'
)

# 6) forest — moss, leaf, lime, sky
COLOR_EGG_PALETTES+=(
  'di=1;32:ln=1;36:so=1;33:pi=36:ex=1;92:bd=1;33:cd=1;33:su=1;32:sg=1;32:tw=1;34:ow=1;34:mi=32:or=33;5:fi=0:no=0:*.txt=36:*.md=1;32:*.markdown=36:*.rst=33:*.log=33:*.conf=35:*.cfg=35:*.ini=35:*.yml=33:*.yaml=33:*.toml=33:*.json=35:*.xml=35:*.csv=32:*.tsv=32:*.sh=92:*.bash=92:*.zsh=92:*.fish=92:*.py=33:*.rb=35:*.js=33:*.mjs=33:*.cjs=33:*.ts=36:*.jsx=36:*.tsx=36:*.go=36:*.rs=35:*.c=35:*.h=35:*.cpp=35:*.hpp=35:*.cc=35:*.java=33:*.kt=35:*.swift=32:*.php=35:*.pl=35:*.lua=36:*.sql=33:*.html=32:*.htm=32:*.css=35:*.scss=35:*.sass=35:*.vue=92:*.png=35:*.jpg=35:*.jpeg=35:*.gif=35:*.svg=33:*.webp=35:*.ico=35:*.mp4=35:*.mkv=35:*.mov=35:*.mp3=33:*.flac=33:*.wav=33:*.ogg=33:*.zip=32:*.tar=32:*.tgz=32:*.gz=32:*.xz=32:*.zst=32:*.7z=32:*.rar=32:*.pdf=32:*.doc=35:*.docx=35:*.xls=32:*.xlsx=32:*.ppt=33:*.pptx=33:*.lock=33:*.env=32:*.bak=32'
)
