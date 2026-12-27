<div align="center">

# Ghostty CRT Dotfiles

**复古 P31 荧光绿 CRT 质感 × Catppuccin Mocha × Powerlevel10k × 现代彩色 CLI**

一套面向 macOS（Apple Silicon & Intel 通用）的开箱即用终端美化方案。  
一条命令从零部署 Ghostty、中英连字字体、Oh My Zsh、自研 GLSL 着色器管线与全套彩色 CLI 工具。

<p>
  <img src="https://img.shields.io/badge/macOS-Apple%20Silicon%20%26%20Intel-181825?style=for-the-badge&logo=apple&logoColor=47ff7a" alt="macOS" />
  <img src="https://img.shields.io/badge/Ghostty-1.4%2B-24273a?style=for-the-badge&logoColor=89b4fa" alt="Ghostty" />
  <img src="https://img.shields.io/badge/Theme-Catppuccin%20Mocha-313244?style=for-the-badge&logoColor=cba6f7" alt="Catppuccin Mocha" />
  <img src="https://img.shields.io/badge/Font-Maple%20Mono%20NF%20CN-181825?style=for-the-badge&logoColor=a6e3a1" alt="Maple Mono" />
</p>

<br />

<img src="assets/preview.jpg" alt="Ghostty CRT Dotfiles Preview" width="92%" />

</div>

---

## 核心亮点

### 1. 自研多段式 GLSL 着色器管线（Ghostty 原生 Metal 渲染）

```mermaid
flowchart LR
    BG["壁纸 + 轻度毛玻璃<br/>Catppuccin Mocha"] --> S1["cursor_smear.glsl<br/>平滑光标拖尾"]
    S1 --> S2["crt_ripple.glsl<br/>3px 扫描线 + P31 荧光灼烧"]
    S2 --> S3["crt_world_bug.glsl<br/>输入联动细长撕裂与烧屏残影"]
    S3 --> S4["atmosphere.glsl<br/>柔和文字微光 + 电影暗角"]
```

- **真实老式 CRT 质感**：细腻 `3px` 扫描线 + 慢速 P31 荧光绿刷新光带，光标移动时在旧位置留下指数衰减的荧光粉余晖。
- **输入活跃度联动的“世界 Bug”**：安静读代码时 100% 稳定零干扰；连续快速敲键盘时，偶尔触发 `35%–50%` 宽度的极细横向行同步撕裂，烧出 P31 荧光绿微码并缓缓淡出（自动避让前景文字，不挡代码）。
- **另附 2 款备用着色器**：`floating_particles.glsl`（三层景深微光粒子）与 `matrix_rain.glsl`（纤细 P31 绿数字雨），改一行注释随时切换。

### 2. 全套开箱即用的终端视觉生态

| 模块 | 工具 / 方案 | 说明 |
| :--- | :--- | :--- |
| **终端本体** | `Ghostty 1.4+` | Display P3 广色域、全息 Dock 图标、隐藏滚动条、`Cmd+Shift+T` 全局下拉快捷终端 |
| **字体排版** | `Maple Mono NF CN v7.9` | 原生中文 + 代码连字（`=>` `!=` `===`）+ 斜杠零（`+zero`）+ Nerd Font v3 图标 |
| **提示符** | `Powerlevel10k` × 3 套预设 | 暗黑荧光胶囊（默认）/ 极简 CRT 无底绿屏 / Catppuccin 彩虹胶囊，含瞬态提示符 |
| **Shell 增强** | `Oh My Zsh` + 双插件 | `zsh-autosuggestions` 自动补全建议 + `zsh-syntax-highlighting` 实时语法高亮 |
| **现代 CLI** | `lsd` / `bat` / `fzf` / `zoxide` / `fastfetch` | 彩色图标文件列表、语法高亮 `cat`、`Ctrl+R` 模糊历史搜索、`z` 智能跳转、系统信息卡片 |

### 3. 内置精选壁纸

仓库已自带 3 张轻量高质感壁纸（合计 < 500 KB），安装后默认启用 `M3.jpeg`，可在 `~/.config/ghostty/config` 一键切换：

| `M3.jpeg`（默认） | `Autumn_Palette.jpg` | `earth.jpeg` |
| :---: | :---: | :---: |
| <img src="ghostty/backgrounds/M3.jpeg" width="260" alt="M3 Wallpaper" /> | <img src="ghostty/backgrounds/Autumn_Palette.jpg" width="260" alt="Autumn Palette Wallpaper" /> | <img src="ghostty/backgrounds/earth.jpeg" width="260" alt="Earth Wallpaper" /> |

---

## 快速开始（新 Mac 一键部署）

> 无需提前安装 Ghostty、Homebrew、Oh My Zsh 或字体，脚本会自动检测并补齐缺失组件，同时自动备份原有配置文件（`*.bak.<时间戳>`）。

### 第一步：克隆并运行安装脚本

打开系统自带的「终端（Terminal.app）」，执行：

```zsh
git clone git@github.com:DannyZomX/ghostty-crt-dotfiles.git ~/ghostty-crt-dotfiles
cd ~/ghostty-crt-dotfiles
./install.sh
```

> 如果新电脑尚未配置 GitHub SSH 密钥，也可以改用 HTTPS 克隆：
> ```zsh
> git clone https://github.com/DannyZomX/ghostty-crt-dotfiles.git ~/ghostty-crt-dotfiles
> ```

#### 可选安装参数

| 参数 | 作用 |
| :--- | :--- |
| `./install.sh` | 默认全量安装（提示符使用 **暗黑荧光胶囊风**） |
| `./install.sh --p10k=lean` | 使用 **极简 CRT 无底绿屏风** 提示符 |
| `./install.sh --p10k=rainbow` | 使用 **Catppuccin 彩虹糖果胶囊** 提示符 |
| `./install.sh --skip-ghostty` | 跳过自动安装 `Ghostty.app` |
| `./install.sh --skip-fonts` | 跳过下载 `Maple Mono NF CN` 字体 |
| `./install.sh --skip-cli` | 跳过下载 `lsd` / `bat` / `fzf` / `zoxide` / `fastfetch` |

### 第二步：启动 Ghostty 并验收效果

1. 从「应用程序」打开 **Ghostty**（若已打开，请完全退出后重启一次以加载全息 Dock 图标与全局热键）。
2. 在 Ghostty 中运行以下命令刷新 Shell 并查看最终效果：
   ```zsh
   exec zsh && fastfetch
   ```
3. **开启全局下拉快捷终端权限（可选）**：首次按下 **`Cmd + Shift + T`** 时，若系统提示权限，请前往 **系统设置 → 隐私与安全性 → 辅助功能**，勾选 `Ghostty` 即可在任何应用上方随时呼出/隐藏悬浮终端。

---

## 日常切换与个性化微调

### 1. 切换 Powerlevel10k 提示符风格

安装脚本会自动部署全部 3 套预设到家目录，支持**零风险实时预览**：

```zsh
# 当前窗口立即预览
source ~/.p10k.crt-pills.zsh  # 方案 A：暗黑荧光胶囊（默认，最搭 CRT）
source ~/.p10k.crt-lean.zsh   # 方案 B：极简 CRT 无底绿屏
source ~/.p10k.rainbow.zsh    # 彩虹版：Catppuccin 糖果胶囊

# 选中喜欢的方案后设为永久默认（以方案 B 为例）
cp ~/.p10k.crt-lean.zsh ~/.p10k.zsh && source ~/.p10k.zsh
```

### 2. 切换壁纸或着色器

编辑 `~/.config/ghostty/config`，取消对应行的注释，然后在 Ghostty 中按 **`Cmd + Shift + ,`** 即可实时热重载：

- **壁纸透明度**：调整 `background-image-opacity`（默认 `0.22`，范围 `0.10`–`0.40`）。
- **世界 Bug 频率**：编辑 `~/.config/ghostty/shaders/crt_world_bug.glsl` 顶部的 `TRIGGER_WINDOW` 与 `ARMED_PROB`。
- **CRT 扫描线强度**：编辑 `~/.config/ghostty/shaders/crt_ripple.glsl` 顶部的 `SCANLINE_STRENGTH`。

### 3. 高频快捷键与命令速查

| 快捷键 / 命令 | 功能 |
| :--- | :--- |
| `Cmd + Shift + T` | 全局顶部下拉 / 隐藏快捷终端 |
| `Cmd + Shift + ,` | 实时热重载 Ghostty 配置与着色器 |
| `Cmd + D` / `Cmd + Shift + D` | 向右分屏 / 向下分屏 |
| `Cmd + Option + 方向键` | 在分屏之间切换焦点 |
| `Cmd + Shift + Enter` | 放大 / 还原当前分屏 |
| `Cmd + K` | 清空屏幕与回滚缓存 |
| `Ctrl + R` | `fzf` 模糊搜索历史命令 |
| `ll` / `lt` | `lsd` 彩色图标详细列表 / 两层目录树 |
| `cat <文件>` | `bat` 带行号与 Catppuccin 语法高亮查看 |
| `z <目录关键词>` / `zi` | `zoxide` 智能目录跳转 / 交互式搜索跳转 |

---

## 仓库目录结构

```text
ghostty-crt-dotfiles/
├── install.sh                    # 跨芯片 (arm64 / x86_64) 一键部署脚本
├── assets/
│   └── preview.jpg               # 终端效果展示图
├── ghostty/
│   ├── config.template           # Ghostty 主配置模板（自动替换 $HOME）
│   ├── backgrounds/              # 内置精选壁纸 (M3 / Autumn_Palette / earth)
│   └── shaders/                  # 自研 GLSL 着色器合集 (CRT / 世界Bug / 拖尾 / 辉光等)
├── p10k/                         # Powerlevel10k 三套配色预设
├── zsh/
│   └── snippet.zsh               # Zsh 高亮配色与 CLI 别名片段
└── cli/                          # bat / lsd / fastfetch 配置文件与主题
```

## 常见问题

- **原有配置会被覆盖吗？**  
  不会丢失。`install.sh` 在修改 `~/.config/ghostty/config` 和 `~/.zshrc` 前会自动生成带时间戳的备份文件（如 `~/.zshrc.bak.20261227...`），随时可以还原。
- **想换成自己电脑上的其他图片做壁纸？**  
  把 PNG/JPG 放进 `~/.config/ghostty/backgrounds/`，修改 `~/.config/ghostty/config` 中的 `background-image` 路径后按 `Cmd + Shift + ,` 即可（若是 `.webp` / `.heic`，可用 `sips -s format png 原图.webp --out bg.png` 转换）。
