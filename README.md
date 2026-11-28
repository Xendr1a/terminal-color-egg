# terminal-color-egg 🌈

`ls` 偶尔把文件名涂成彩虹色，心情 +10%。

> 给 seriousness 一点不 seriousness。

## 安装

```sh
git clone --depth 1 https://github.com/Xendr1a/terminal-color-egg.git && cd terminal-color-egg && ./install.sh
```

不想 clone：

```sh
curl -fsSL https://raw.githubusercontent.com/Xendr1a/terminal-color-egg/main/install.sh | bash
```

需要 `zsh` + GNU coreutils 的 `ls`（Linux；macOS 自带的 BSD `ls` 不支持 `--color=always`）。

## 它是怎么工作的

每次在交互式 zsh 里敲 `ls`，95% 的时间它什么都不做——只有下面全部满足才会彩虹：

- stdout 是 tty
- 且你没有自己设置 `LS_COLORS`（自动路径；显式 `--always` / `--rate` 不受此限）
- 且没有 `NO_COLOR` / `COLOR_EGG=off`
- 且没写 `--color=never`
- 且这次随机命中（默认 5%）

以上全满足时，它按 `ls` 的显示顺序给可见文件/目录循环上色：
红 → 橙 → 黄 → 绿 → 蓝 → 靛 → 紫，第 8 个回到红。
隐藏文件（dotfiles，包括 `.`/`..`）一律保持原色，也不占用循环位置。
实现上只为这次调用生成一份 `LS_COLORS`，跑一次 `command ls --color=always "$@"`，再把刻意留空的条目还原成纯文本。

其他任何情况，它都只是 `command ls "$@"` —— **输出与原版逐字节一致**。
如果你已经自定义了 `LS_COLORS`（很多终端主题会设置），自动触发的彩蛋会闭嘴，不抢你的配色；
但显式 `--always` / `--rate=100` 会强制 ROYGBIV，因为那是你这一次明确要的。

安装的是一层 alias（`ls` → `_color_egg_ls` 函数），所以：

- `\ls`、`command ls` 直接绕过，完全不受影响
- 脚本里（非交互 shell）的 `ls` 也不会加载它
- 管道 / 重定向永远不加颜色

## 调概率

```sh
./install.sh --rate 20      # 重装并改成 20%
ls --always                 # 只这一次必定彩虹（比 --rate 100 好读）
ls --rate=100               # 只这一次必定彩虹
ls --rate 100               # 同上
COLOR_EGG_RATE=0 ls         # 只这一次不彩虹
```

`--rate` 取值 0–100，默认 5。`--always` 等价于一次性的 rate=100。

**优先级：显式 flag（`--always`、`--rate=100`） > 用户自设 `LS_COLORS` > 默认 5% 随机。**

- 显式 `--always` / `--rate=100`：强制 ROYGBIV，即使 `LS_COLORS` 已被 `.zshrc`/p10k 设成别的颜色。
- 没有显式 flag 时：检测到 `LS_COLORS` 就完全不碰用户主题，自动 5% 不会触发。
- `tty`、`NO_COLOR`、`--color=never` 仍是硬门，任何 flag 都不能把颜色写进管道或覆盖 no-color 请求。

## 关掉 / 卸载

```sh
export COLOR_EGG=off        # 当前 shell 临时关闭
NO_COLOR=1 ls               # 标准的 no-color 开关，同样生效
./install.sh --uninstall    # 彻底移除，.zshrc 逐字节还原
```

关掉之后，`ls` 的 stdout 与没装时逐字节一致。

## 动了哪些文件

| 路径 | 作用 |
|---|---|
| `~/.zshrc` | 追加一个受管区块（`# >>> terminal-color-egg >>>` … `# <<< terminal-color-egg <<<`），重复安装只会替换它 |
| `~/.zshrc.color-egg.bak` | 首次安装前的原始 `.zshrc` 备份，卸载时删除 |
| `~/.zshrc.color-egg.was-absent` | 仅当安装前没有 `.zshrc` 时存在的标记，卸载时连文件一起移除 |
| `${XDG_DATA_HOME:-~/.local/share}/terminal-color-egg/` | `color-egg.zsh` + `palette.zsh` |

不改系统文件，不碰你的其他 dotfiles。

## 配色

`palette.zsh` 里只有一条 ROYGBIV 序列：红 `31` → 橙 `38;5;208` → 黄 `33` → 绿 `32` → 蓝 `34` → 靛 `38;5;63` → 紫 `35`，循环使用。橙和靛用 256 色，普通终端也能看出区别。

## 测试

```sh
./tests/run.sh
```

临时 `HOME` + `zsh -i` + 伪终端，验证未触发路径逐字节一致、ROYGBIV 第 1/2/8 个颜色、dotfiles 无 ANSI、`--always`、显式 flag 覆盖用户 `LS_COLORS`、自动路径尊重用户 `LS_COLORS`、管道无颜色、默认 5% 的 200 次抽样、参数透传、卸载后 `.zshrc` 逐字节复原。

## License

MIT — 见 [LICENSE](LICENSE)。
