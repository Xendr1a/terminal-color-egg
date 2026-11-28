# terminal-color-egg

> 中文说明：[README.zh-CN.md](README.zh-CN.md)

Every so often, `ls` paints your filenames like a rainbow.

## Install

```sh
git clone --depth 1 https://github.com/Xendr1a/terminal-color-egg.git && cd terminal-color-egg && ./install.sh
```

Without cloning:

```sh
curl -fsSL https://raw.githubusercontent.com/Xendr1a/terminal-color-egg/main/install.sh | bash
```

Default trigger chance is 5% per `ls`. Change it:

```sh
./install.sh --rate 10
```

## How it works

Installation adds one alias (`ls` → `_color_egg_ls`). On each interactive `ls` it checks a few conditions first: stdout is a tty, no custom `LS_COLORS`, no `NO_COLOR` or `COLOR_EGG=off`, and this call hits the random chance.

Only then does it cycle colours over the visible files and directories in display order — red, orange, yellow, green, blue, indigo, violet — by building a one-shot `LS_COLORS` for that call and running `command ls --color=always`. In every other case it is plain `command ls "$@"`, byte-identical to the original output.

## Uninstall

```sh
./install.sh --uninstall
```

Removes the managed `.zshrc` block and the installed files, restoring the original file bytes.

## Known limits

- Needs GNU coreutils `ls` (Linux). The BSD `ls` shipped with macOS does not support `--color=always`.
- If you already set `LS_COLORS`, the automatic egg stays quiet so it never fights your theme; use `ls --rate=100` to force it.
- Hidden files, including `.` and `..`, keep their colour and do not consume a slot in the cycle.
- `\ls`, `command ls`, `ls` inside scripts, pipelines and redirections are never affected.
