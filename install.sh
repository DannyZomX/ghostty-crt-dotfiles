#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Ghostty CRT + Catppuccin Mocha + Powerlevel10k 一键部署脚本 (macOS arm64/x86_64)
# 用法:
#   ./install.sh                    # 默认安装（方案 A 暗黑荧光胶囊）
#   ./install.sh --p10k=lean        # 使用方案 B（极简 CRT 无底绿屏）
#   ./install.sh --p10k=rainbow     # 使用彩虹糖果胶囊版
#   ./install.sh --skip-ghostty     # 跳过自动安装 Ghostty.app
#   ./install.sh --skip-fonts       # 跳过下载 Maple Mono 字体
#   ./install.sh --skip-cli         # 跳过下载 lsd/bat/fzf/zoxide/fastfetch
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
P10K_PRESET="pills"
SKIP_GHOSTTY=false
SKIP_FONTS=false
SKIP_CLI=false

for arg in "$@"; do
  case "$arg" in
    --p10k=pills)   P10K_PRESET="pills" ;;
    --p10k=lean)    P10K_PRESET="lean" ;;
    --p10k=rainbow) P10K_PRESET="rainbow" ;;
    --skip-ghostty) SKIP_GHOSTTY=true ;;
    --skip-fonts)   SKIP_FONTS=true ;;
    --skip-cli)     SKIP_CLI=true ;;
    *) echo "未知参数: $arg" >&2; exit 1 ;;
  esac
done

ARCH="$(uname -m)"
if [[ "$ARCH" == "arm64" ]]; then
  RUST_TARGET="aarch64-apple-darwin"
  GO_ARCH="arm64"
else
  RUST_TARGET="x86_64-apple-darwin"
  GO_ARCH="amd64"
fi

info()  { printf "\033[1;32m[✓]\033[0m %s\n" "$1"; }
step()  { printf "\n\033[1;36m==>\033[0m %s\n" "$1"; }
warn()  { printf "\033[1;33m[!]\033[0m %s\n" "$1"; }

backup_if_exists() {
  local target="$1"
  if [[ -f "$target" ]]; then
    local bak="${target}.bak.$(date +%Y%m%d%H%M%S)"
    cp "$target" "$bak"
    warn "已备份原文件: $bak"
  fi
}

step "1/7 检查并自动安装 Ghostty"
if [[ "$SKIP_GHOSTTY" == false ]]; then
  if [[ -d "/Applications/Ghostty.app" || -d "$HOME/Applications/Ghostty.app" ]] || command -v ghostty >/dev/null 2>&1; then
    info "检测到 Ghostty 已安装，跳过下载"
  else
    INSTALLED_VIA_BREW=false
    if command -v brew >/dev/null 2>&1; then
      warn "未检测到 Ghostty，尝试通过 Homebrew 安装..."
      if brew install --cask ghostty 2>/dev/null; then
        INSTALLED_VIA_BREW=true
        info "已通过 Homebrew 安装 Ghostty"
      fi
    fi

    if [[ "$INSTALLED_VIA_BREW" == false ]]; then
      warn "正在从 ghostty.org 下载官方 macOS 通用版 Ghostty.dmg..."
      DMG_URL="$(curl -fsSL https://ghostty.org/download | grep -oE 'https://[^"]+Ghostty\.dmg' | head -n 1 || true)"
      DMG_URL="${DMG_URL:-https://release.files.ghostty.org/1.4.0/Ghostty.dmg}"
      TMP_GHOSTTY="$(mktemp -d)"
      MOUNT_DIR="$TMP_GHOSTTY/mnt"
      mkdir -p "$MOUNT_DIR"
      curl -fL -o "$TMP_GHOSTTY/Ghostty.dmg" "$DMG_URL"
      hdiutil attach -nobrowse -quiet -mountpoint "$MOUNT_DIR" "$TMP_GHOSTTY/Ghostty.dmg"
      if [[ -w "/Applications" ]]; then
        cp -R "$MOUNT_DIR/Ghostty.app" "/Applications/Ghostty.app"
        xattr -dr com.apple.quarantine "/Applications/Ghostty.app" 2>/dev/null || true
        info "已安装 Ghostty 至 /Applications/Ghostty.app"
      else
        mkdir -p "$HOME/Applications"
        cp -R "$MOUNT_DIR/Ghostty.app" "$HOME/Applications/Ghostty.app"
        xattr -dr com.apple.quarantine "$HOME/Applications/Ghostty.app" 2>/dev/null || true
        info "已安装 Ghostty 至 $HOME/Applications/Ghostty.app"
      fi
      hdiutil detach -quiet "$MOUNT_DIR" || true
      rm -rf "$TMP_GHOSTTY"
    fi
  fi
else
  warn "已跳过 Ghostty 安装"
fi

step "2/7 安装 Maple Mono NF CN 字体（支持中文、连字与 Nerd Font 图标）"
if [[ "$SKIP_FONTS" == false ]]; then
  mkdir -p "$HOME/Library/Fonts"
  if ls "$HOME/Library/Fonts"/MapleMono-NF-CN*.ttf >/dev/null 2>&1; then
    info "检测到 Maple Mono NF CN 已安装，跳过下载"
  else
    TMP_FONT="$(mktemp -d)"
    curl -fL -o "$TMP_FONT/MapleMono-NF-CN-unhinted.zip" \
      "https://github.com/subframe7536/maple-font/releases/download/v7.9/MapleMono-NF-CN-unhinted.zip"
    unzip -o -j "$TMP_FONT/MapleMono-NF-CN-unhinted.zip" '*.ttf' -d "$HOME/Library/Fonts" >/dev/null
    rm -rf "$TMP_FONT"
    info "Maple Mono NF CN v7.9 安装完成"
  fi
else
  warn "已跳过字体安装"
fi

step "3/7 检查 Zsh 并安装 Oh My Zsh、Powerlevel10k 与增强插件"
if ! command -v zsh >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    warn "未检测到 zsh，正在通过 Homebrew 安装..."
    brew install zsh
  else
    echo "错误: 未检测到 zsh，请先安装 zsh 后重试。" >&2
    exit 1
  fi
fi

ZSH_PATH="$(command -v zsh)"
if [[ "${SHELL:-}" != *zsh ]]; then
  warn "当前默认 Shell 不是 zsh ($SHELL)，尝试切换默认 Shell 为 $ZSH_PATH..."
  chsh -s "$ZSH_PATH" || warn "自动切换默认 Shell 未完成，安装后可手动执行: chsh -s $ZSH_PATH"
fi

if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
  warn "未检测到 Oh My Zsh，正在自动安装..."
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
mkdir -p "$ZSH_CUSTOM/themes" "$ZSH_CUSTOM/plugins"

if [[ ! -d "$ZSH_CUSTOM/themes/powerlevel10k" ]]; then
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$ZSH_CUSTOM/themes/powerlevel10k"
fi
if [[ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]]; then
  git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions.git "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
fi
if [[ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]]; then
  git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
fi
info "Zsh + Oh My Zsh + Powerlevel10k + 插件已就绪"

step "4/7 部署 Ghostty 配置、GLSL 着色器与背景图"
mkdir -p "$HOME/.config/ghostty/shaders" "$HOME/.config/ghostty/backgrounds"
backup_if_exists "$HOME/.config/ghostty/config"
sed "s|__HOME__|$HOME|g" "$SCRIPT_DIR/ghostty/config.template" > "$HOME/.config/ghostty/config"
cp "$SCRIPT_DIR"/ghostty/shaders/*.glsl "$HOME/.config/ghostty/shaders/"
cp "$SCRIPT_DIR"/ghostty/backgrounds/* "$HOME/.config/ghostty/backgrounds/"
info "Ghostty 配置与全部着色器/壁纸已部署"

step "5/7 部署 Powerlevel10k 预设（默认: $P10K_PRESET）与 ~/.zshrc"
cp "$SCRIPT_DIR/p10k/.p10k.crt-pills.zsh" "$HOME/.p10k.crt-pills.zsh"
cp "$SCRIPT_DIR/p10k/.p10k.crt-lean.zsh"  "$HOME/.p10k.crt-lean.zsh"
cp "$SCRIPT_DIR/p10k/.p10k.rainbow.zsh"   "$HOME/.p10k.rainbow.zsh"

case "$P10K_PRESET" in
  pills)   cp "$HOME/.p10k.crt-pills.zsh" "$HOME/.p10k.zsh" ;;
  lean)    cp "$HOME/.p10k.crt-lean.zsh"  "$HOME/.p10k.zsh" ;;
  rainbow) cp "$HOME/.p10k.rainbow.zsh"   "$HOME/.p10k.zsh" ;;
esac

touch "$HOME/.zshrc"
backup_if_exists "$HOME/.zshrc"

# 在 ~/.zshrc 顶部注入 Instant Prompt（幂等）
if ! grep -q "p10k-instant-prompt" "$HOME/.zshrc"; then
  TMP_ZSHRC="$(mktemp)"
  cat <<'EOF' > "$TMP_ZSHRC"
# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

EOF
  cat "$HOME/.zshrc" >> "$TMP_ZSHRC"
  mv "$TMP_ZSHRC" "$HOME/.zshrc"
fi

# 确保 ~/.zshrc 正确加载 Oh My Zsh、主题与插件（兼容全新空白机器）
if ! grep -q "oh-my-zsh.sh" "$HOME/.zshrc"; then
  cat <<'EOF' >> "$HOME/.zshrc"

# Oh My Zsh 基础初始化
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"
plugins=(git zsh-autosuggestions zsh-syntax-highlighting)
source "$ZSH/oh-my-zsh.sh"
EOF
else
  if grep -q '^ZSH_THEME=' "$HOME/.zshrc"; then
    sed -i '' 's|^ZSH_THEME=.*|ZSH_THEME="powerlevel10k/powerlevel10k"|' "$HOME/.zshrc"
  else
    printf '\nZSH_THEME="powerlevel10k/powerlevel10k"\n' >> "$HOME/.zshrc"
  fi

  if grep -q '^plugins=(' "$HOME/.zshrc"; then
    sed -i '' 's|^plugins=(.*)|plugins=(git zsh-autosuggestions zsh-syntax-highlighting)|' "$HOME/.zshrc"
  else
    printf 'plugins=(git zsh-autosuggestions zsh-syntax-highlighting)\n' >> "$HOME/.zshrc"
  fi
fi

# 幂等写入/更新配置片段
if grep -q "# === ghostty-crt-dotfiles START ===" "$HOME/.zshrc"; then
  awk '/# === ghostty-crt-dotfiles START ===/{skip=1} !skip{print} /# === ghostty-crt-dotfiles END ===/{skip=0}' \
    "$HOME/.zshrc" > "$HOME/.zshrc.tmp" && mv "$HOME/.zshrc.tmp" "$HOME/.zshrc"
fi
printf "\n" >> "$HOME/.zshrc"
cat "$SCRIPT_DIR/zsh/snippet.zsh" >> "$HOME/.zshrc"
info "Powerlevel10k 与 ~/.zshrc 配置完成"

step "6/7 安装现代 CLI 工具 (lsd / bat / fzf / zoxide / fastfetch · $ARCH)"
mkdir -p "$HOME/.local/bin" "$HOME/.config/bat/themes" "$HOME/.config/lsd" "$HOME/.config/fastfetch"
cp "$SCRIPT_DIR/cli/bat/config" "$HOME/.config/bat/config"
cp "$SCRIPT_DIR/cli/bat/themes/Catppuccin Mocha.tmTheme" "$HOME/.config/bat/themes/"
cp "$SCRIPT_DIR/cli/lsd/config.yaml" "$HOME/.config/lsd/config.yaml"
cp "$SCRIPT_DIR/cli/lsd/colors.yaml" "$HOME/.config/lsd/colors.yaml"
cp "$SCRIPT_DIR/cli/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"

if [[ "$SKIP_CLI" == false ]]; then
  TMP_CLI="$(mktemp -d)"
  mkdir -p "$TMP_CLI/extract"

  curl -fsSL -o "$TMP_CLI/lsd.tar.gz" \
    "https://github.com/lsd-rs/lsd/releases/download/v1.2.0/lsd-v1.2.0-${RUST_TARGET}.tar.gz"
  curl -fsSL -o "$TMP_CLI/bat.tar.gz" \
    "https://github.com/sharkdp/bat/releases/download/v0.27.0/bat-v0.27.0-${RUST_TARGET}.tar.gz"
  curl -fsSL -o "$TMP_CLI/fzf.tar.gz" \
    "https://github.com/junegunn/fzf/releases/download/v0.76.0/fzf-0.76.0-darwin_${GO_ARCH}.tar.gz"
  curl -fsSL -o "$TMP_CLI/zoxide.tar.gz" \
    "https://github.com/ajeetdsouza/zoxide/releases/download/v0.11.0/zoxide-0.11.0-${RUST_TARGET}.tar.gz"
  curl -fsSL -o "$TMP_CLI/fastfetch.tar.gz" \
    "https://github.com/fastfetch-cli/fastfetch/releases/download/2.73.1/fastfetch-macos-universal.tar.gz"

  tar -xzf "$TMP_CLI/lsd.tar.gz"       -C "$TMP_CLI/extract"
  tar -xzf "$TMP_CLI/bat.tar.gz"       -C "$TMP_CLI/extract"
  tar -xzf "$TMP_CLI/fzf.tar.gz"       -C "$TMP_CLI/extract"
  tar -xzf "$TMP_CLI/zoxide.tar.gz"    -C "$TMP_CLI/extract"
  tar -xzf "$TMP_CLI/fastfetch.tar.gz" -C "$TMP_CLI/extract"

  cp "$TMP_CLI"/extract/lsd-*/lsd                     "$HOME/.local/bin/lsd"
  cp "$TMP_CLI"/extract/bat-*/bat                     "$HOME/.local/bin/bat"
  cp "$TMP_CLI"/extract/fzf                           "$HOME/.local/bin/fzf"
  cp "$TMP_CLI"/extract/zoxide                        "$HOME/.local/bin/zoxide"
  cp "$TMP_CLI"/extract/fastfetch-*/usr/bin/fastfetch "$HOME/.local/bin/fastfetch"

  chmod +x "$HOME/.local/bin"/{lsd,bat,fzf,zoxide,fastfetch}
  xattr -dr com.apple.quarantine "$HOME/.local/bin"/{lsd,bat,fzf,zoxide,fastfetch} 2>/dev/null || true
  rm -rf "$TMP_CLI"

  "$HOME/.local/bin/bat" cache --build >/dev/null
  info "全部 CLI 工具安装完成并已构建 bat Catppuccin Mocha 主题缓存"
else
  warn "已跳过 CLI 二进制安装（仅复制配置文件）"
fi

step "7/7 校验配置"
GHOSTTY_BIN="$(command -v ghostty || true)"
if [[ -z "$GHOSTTY_BIN" && -x "/Applications/Ghostty.app/Contents/MacOS/ghostty" ]]; then
  GHOSTTY_BIN="/Applications/Ghostty.app/Contents/MacOS/ghostty"
elif [[ -z "$GHOSTTY_BIN" && -x "$HOME/Applications/Ghostty.app/Contents/MacOS/ghostty" ]]; then
  GHOSTTY_BIN="$HOME/Applications/Ghostty.app/Contents/MacOS/ghostty"
fi
if [[ -n "$GHOSTTY_BIN" && -x "$GHOSTTY_BIN" ]]; then
  "$GHOSTTY_BIN" +validate-config
  info "Ghostty 配置校验通过"
else
  warn "未检测到 Ghostty 可执行文件，请检查是否已安装 Ghostty.app"
fi

printf "\n\033[1;32m🎉 全部部署完成！\033[0m\n"
printf "1. 在 Ghostty 按 \033[1mCmd + Shift + ,\033[0m 重载配置（或重启 Ghostty 生效 Dock 图标与全局下拉热键）。\n"
printf "2. 在终端运行 \033[1mexec zsh && fastfetch\033[0m 立即体验！\n"
