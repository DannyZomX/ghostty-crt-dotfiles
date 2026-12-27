# Ghostty CRT Dotfiles

一套开箱即用的 **Ghostty + Catppuccin Mocha + 老式 P31 荧光绿 CRT 着色器 + Powerlevel10k + 现代彩色 CLI** macOS 终端美化配置，支持 **Apple Silicon（M1–M4）** 与 **Intel Mac** 一键复刻。

## 包含内容

- **Ghostty 1.4+ 配置**（`ghostty/config.template`）
  - Catppuccin Mocha 配色 + Display P3 广色域 + 轻度毛玻璃（`0.90` 透明 + `20` 模糊）
  - 透明融合标题栏 + 全息炫彩 Dock 图标（`holographic`）
  - 全局顶部下拉快捷终端（`Cmd + Shift + T`）
  - 隐藏滚动条、最低对比度保护、选中即复制、输入隐藏鼠标
- **自研 GLSL 着色器合集**（`ghostty/shaders/`）
  - `cursor_smear.glsl` — 平滑光标拖尾
  - `crt_ripple.glsl` — 细腻 3px CRT 扫描线 + P31 荧光绿阴极射线灼烧余晖
  - `crt_world_bug.glsl` — 输入活跃度联动的 35%–50% 细长横向撕裂 + 烧屏绿码残影
  - `atmosphere.glsl` — 柔和文字霓虹微光 + 电影感暗角
  - 备用：`floating_particles.glsl`（三层微光粒子）、`matrix_rain.glsl`（细丝 P31 绿数字雨）
- **背景壁纸**（`ghostty/backgrounds/`）：`M3.jpeg`、`Autumn_Palette.jpg`、`earth.jpeg`
- **字体**：自动安装 **Maple Mono NF CN v7.9**（原生中文 + 代码连字 + Nerd Font 图标）
- **Powerlevel10k 三套预设**（`p10k/`） + `zsh-autosuggestions` + `zsh-syntax-highlighting`
  - `.p10k.crt-pills.zsh` — 暗黑荧光胶囊风（默认，最搭 CRT）
  - `.p10k.crt-lean.zsh` — 极简无底 CRT 绿屏风
  - `.p10k.rainbow.zsh` — Catppuccin 彩虹糖果胶囊风
- **现代 CLI 生态**（`cli/`）：自动安装 `lsd`、`bat`（Catppuccin Mocha 主题）、`fzf`、`zoxide`、`fastfetch`

---

## 在新 Mac 上一键安装

无需提前安装 Ghostty、Oh My Zsh 或字体——脚本会自动检测并在缺失时自动安装 Ghostty、校验并切换默认 Zsh、安装 Oh My Zsh / Powerlevel10k / 插件及全部 CLI 工具：

```zsh
git clone git@github.com:DannyZomX/ghostty-crt-dotfiles.git ~/ghostty-crt-dotfiles
cd ~/ghostty-crt-dotfiles
chmod +x install.sh
./install.sh
```

可选参数：
```zsh
./install.sh --p10k=lean      # 默认用极简无底 CRT 绿屏提示符
./install.sh --p10k=rainbow   # 默认用彩虹胶囊提示符
./install.sh --skip-ghostty   # 跳过自动安装 Ghostty.app
./install.sh --skip-fonts     # 跳过字体下载
./install.sh --skip-cli       # 跳过 CLI 工具下载
```

安装完成后：
- 重启 Ghostty（首次启用全局下拉热键 `Cmd + Shift + T` 需在「系统设置 → 隐私与安全性 → 辅助功能」勾选 Ghostty）。
- 运行 `exec zsh && fastfetch` 验收效果。

---

## 日常切换速查

- **切换 P10k 风格**：
  ```zsh
  source ~/.p10k.crt-lean.zsh   # 临时预览
  cp ~/.p10k.crt-lean.zsh ~/.p10k.zsh && source ~/.p10k.zsh  # 设为永久默认
  ```
- **切换背景图 / 着色器**：编辑 `~/.config/ghostty/config` 对应行，按 **`Cmd + Shift + ,`** 实时热重载。
- **常用快捷键**：
  - `Cmd + Shift + T`：全局顶部下拉终端
  - `Cmd + Shift + ,`：热重载 Ghostty 配置
  - `Cmd + D` / `Cmd + Shift + D`：右分屏 / 下分屏
  - `Cmd + Shift + Enter`：放大 / 还原当前分屏
  - `Cmd + K`：清屏
  - `Ctrl + R`：fzf 模糊搜历史命令
  - `z <关键词>` / `zi`：zoxide 智能目录跳转
