# terminal-color-egg 🌈

`ls` 偶尔把文件名涂成彩虹色，心情 +10%。

## 装法

```sh
git clone --depth 1 https://github.com/Xendr1a/terminal-color-egg.git && cd terminal-color-egg && ./install.sh
```

不想 clone：

```sh
curl -fsSL https://raw.githubusercontent.com/Xendr1a/terminal-color-egg/main/install.sh | bash
```

需要 zsh + GNU coreutils 的 `ls`（Linux；macOS 自带的 BSD `ls` 不支持 `--color=always`）。

## 用法

平时什么都不做：交互式 zsh 里敲 `ls`，95% 的时候就是原样。只有 stdout 是 tty、你没自设 `LS_COLORS`、没有 `NO_COLOR` / `COLOR_EGG=off`、没写 `--color=never`、且这次随机命中（默认 5%）时，才按 `ls` 的显示顺序给可见文件循环上 ROYGBIV 七色，隐藏文件保持原色、不占循环位。

```sh
./install.sh --rate 20      # 重装并把概率改成 20%（0–100）
ls --always                 # 只这一次必定彩虹
ls --rate=100               # 同上
COLOR_EGG_RATE=0 ls         # 只这一次不彩虹
export COLOR_EGG=off        # 当前 shell 临时关闭
NO_COLOR=1 ls               # 标准的 no-color 开关，同样生效
```

优先级：显式 `--always` / `--rate=100` 强制彩虹（就算你设了别的 `LS_COLORS`）；没有显式 flag 时，检测到你自设的 `LS_COLORS` 就完全不碰你的配色；`NO_COLOR` 与管道/重定向是硬门，任何 flag 都不能越过。

## 卸载

```sh
./install.sh --uninstall
```

彻底移除，`.zshrc` 逐字节还原；关掉之后 `ls` 的输出与没装时逐字节一致。

## 行为边界

- 装的是一层 alias（`ls` → `_color_egg_ls` 函数）：`\ls`、`command ls` 直接绕过，脚本和非交互 shell 里的 `ls` 不加载它，管道 / 重定向永远不加颜色。
- 未触发时输出与原版逐字节一致；触发时只为这一次调用生成一份 `LS_COLORS`，跑一次 `command ls --color=always "$@"`，再把刻意留空的条目还原成纯文本。
- 配色固定一条 ROYGBIV 序列（橙、靛用 256 色），第 8 个文件回到红。
- 动的文件只有：`.zshrc` 一个受管区块（首次安装前备份到 `~/.zshrc.color-egg.bak`）和 `${XDG_DATA_HOME:-~/.local/share}/terminal-color-egg/` 两件（`color-egg.zsh`、`palette.zsh`）；重复安装只替换区块。不改系统文件，不碰其他 dotfiles。
- 验收：`./tests/run.sh`，临时 `HOME` + `zsh -i` + 伪终端，覆盖未触发路径逐字节一致、颜色位次、优先级、默认 5% 的 200 次抽样、卸载复原。

## License

MIT — 见 [LICENSE](LICENSE)。

> English: [README.md](README.md)
