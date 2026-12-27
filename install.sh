#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Ghostty CRT + Catppuccin Mocha + Powerlevel10k macOS Bootstrap Script
# Supports both Apple Silicon (arm64) and Intel (x86_64) Macs.
#
# Usage:
#   ./install.sh                    # Full install (auto-detects EN / ZH locale)
#   ./install.sh --lang=en          # Force English output
#   ./install.sh --lang=zh          # Force Simplified Chinese output
#   ./install.sh --p10k=pills       # Dark Phosphor Pills prompt (default)
#   ./install.sh --p10k=lean        # CRT Lean Phosphor prompt (borderless)
#   ./install.sh --p10k=rainbow     # Catppuccin Rainbow Pills prompt
#   ./install.sh --skip-ghostty     # Skip auto-installing Ghostty.app
#   ./install.sh --skip-fonts       # Skip downloading Maple Mono NF CN font
#   ./install.sh --skip-cli         # Skip downloading lsd/bat/fzf/zoxide/fastfetch
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
P10K_PRESET="pills"
SKIP_GHOSTTY=false
SKIP_FONTS=false
SKIP_CLI=false

# Auto-detect UI language from system locale (override with --lang=en or --lang=zh)
LOCALE_HINT="${LC_ALL:-${LANG:-}}"
if [[ -z "$LOCALE_HINT" && "$(uname -s)" == "Darwin" ]]; then
  LOCALE_HINT="$(defaults read -g AppleLanguages 2>/dev/null | head -n 2 || true)"
fi
if [[ "$LOCALE_HINT" == *zh* || "$LOCALE_HINT" == *ZH* ]]; then
  UI_LANG="zh"
else
  UI_LANG="en"
fi

for arg in "$@"; do
  case "$arg" in
    --lang=en)      UI_LANG="en" ;;
    --lang=zh)      UI_LANG="zh" ;;
    --p10k=pills)   P10K_PRESET="pills" ;;
    --p10k=lean)    P10K_PRESET="lean" ;;
    --p10k=rainbow) P10K_PRESET="rainbow" ;;
    --skip-ghostty) SKIP_GHOSTTY=true ;;
    --skip-fonts)   SKIP_FONTS=true ;;
    --skip-cli)     SKIP_CLI=true ;;
    *)
      if [[ "$UI_LANG" == "zh" ]]; then
        echo "未知参数: $arg" >&2
      else
        echo "Unknown argument: $arg" >&2
      fi
      exit 1
      ;;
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

t() {
  if [[ "$UI_LANG" == "zh" ]]; then
    printf "%s" "$2"
  else
    printf "%s" "$1"
  fi
}

info()  { printf "\033[1;32m[✓]\033[0m %s\n" "$(t "$1" "$2")"; }
step()  { printf "\n\033[1;36m==>\033[0m %s\n" "$(t "$1" "$2")"; }
warn()  { printf "\033[1;33m[!]\033[0m %s\n" "$(t "$1" "$2")"; }

backup_if_exists() {
  local target="$1"
  if [[ -f "$target" ]]; then
    local bak="${target}.bak.$(date +%Y%m%d%H%M%S)"
    cp "$target" "$bak"
    warn "Backed up existing file: $bak" "已备份原文件: $bak"
  fi
}

step "1/7 Checking & installing Ghostty" \
     "1/7 检查并自动安装 Ghostty"
if [[ "$SKIP_GHOSTTY" == false ]]; then
  if [[ -d "/Applications/Ghostty.app" || -d "$HOME/Applications/Ghostty.app" ]] || command -v ghostty >/dev/null 2>&1; then
    info "Ghostty is already installed, skipping" "检测到 Ghostty 已安装，跳过下载"
  else
    INSTALLED_VIA_BREW=false
    if command -v brew >/dev/null 2>&1; then
      warn "Ghostty not found, attempting installation via Homebrew..." "未检测到 Ghostty，尝试通过 Homebrew 安装..."
      if brew install --cask ghostty 2>/dev/null; then
        INSTALLED_VIA_BREW=true
        info "Installed Ghostty via Homebrew" "已通过 Homebrew 安装 Ghostty"
      fi
    fi

    if [[ "$INSTALLED_VIA_BREW" == false ]]; then
      warn "Downloading official universal macOS Ghostty.dmg from ghostty.org..." "正在从 ghostty.org 下载官方 macOS 通用版 Ghostty.dmg..."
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
        info "Installed Ghostty to /Applications/Ghostty.app" "已安装 Ghostty 至 /Applications/Ghostty.app"
      else
        mkdir -p "$HOME/Applications"
        cp -R "$MOUNT_DIR/Ghostty.app" "$HOME/Applications/Ghostty.app"
        xattr -dr com.apple.quarantine "$HOME/Applications/Ghostty.app" 2>/dev/null || true
        info "Installed Ghostty to $HOME/Applications/Ghostty.app" "已安装 Ghostty 至 $HOME/Applications/Ghostty.app"
      fi
      hdiutil detach -quiet "$MOUNT_DIR" || true
      rm -rf "$TMP_GHOSTTY"
    fi
  fi
else
  warn "Skipped Ghostty installation" "已跳过 Ghostty 安装"
fi

step "2/7 Installing Maple Mono NF CN font (CJK + ligatures + Nerd Font v3)" \
     "2/7 安装 Maple Mono NF CN 字体（中文 + 代码连字 + Nerd Font v3 图标）"
if [[ "$SKIP_FONTS" == false ]]; then
  mkdir -p "$HOME/Library/Fonts"
  if ls "$HOME/Library/Fonts"/MapleMono-NF-CN*.ttf >/dev/null 2>&1; then
    info "Maple Mono NF CN is already installed, skipping" "检测到 Maple Mono NF CN 已安装，跳过下载"
  else
    TMP_FONT="$(mktemp -d)"
    curl -fL -o "$TMP_FONT/MapleMono-NF-CN-unhinted.zip" \
      "https://github.com/subframe7536/maple-font/releases/download/v7.9/MapleMono-NF-CN-unhinted.zip"
    unzip -o -j "$TMP_FONT/MapleMono-NF-CN-unhinted.zip" '*.ttf' -d "$HOME/Library/Fonts" >/dev/null
    rm -rf "$TMP_FONT"
    info "Installed Maple Mono NF CN v7.9" "Maple Mono NF CN v7.9 安装完成"
  fi
else
  warn "Skipped font installation" "已跳过字体安装"
fi

step "3/7 Checking Zsh & installing Oh My Zsh, Powerlevel10k, and plugins" \
     "3/7 检查 Zsh 并安装 Oh My Zsh、Powerlevel10k 与增强插件"
if ! command -v zsh >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    warn "zsh not found, installing via Homebrew..." "未检测到 zsh，正在通过 Homebrew 安装..."
    brew install zsh
  else
    printf "%s\n" "$(t "Error: zsh not found. Please install zsh and re-run this script." "错误: 未检测到 zsh，请先安装 zsh 后重试。")" >&2
    exit 1
  fi
fi

ZSH_PATH="$(command -v zsh)"
if [[ "${SHELL:-}" != *zsh ]]; then
  warn "Current login shell is not zsh ($SHELL), switching default shell to $ZSH_PATH..." \
       "当前默认 Shell 不是 zsh ($SHELL)，尝试切换默认 Shell 为 $ZSH_PATH..."
  chsh -s "$ZSH_PATH" || warn "Could not change default shell automatically; run manually: chsh -s $ZSH_PATH" \
                              "自动切换默认 Shell 未完成，安装后可手动执行: chsh -s $ZSH_PATH"
fi

if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
  warn "Oh My Zsh not found, installing..." "未检测到 Oh My Zsh，正在自动安装..."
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
info "Zsh + Oh My Zsh + Powerlevel10k + plugins are ready" "Zsh + Oh My Zsh + Powerlevel10k + 插件已就绪"

step "4/7 Deploying Ghostty config, GLSL shaders, and wallpaper" \
     "4/7 部署 Ghostty 配置、GLSL 着色器与壁纸"
mkdir -p "$HOME/.config/ghostty/shaders" "$HOME/.config/ghostty/backgrounds"
backup_if_exists "$HOME/.config/ghostty/config"
sed "s|__HOME__|$HOME|g" "$SCRIPT_DIR/ghostty/config.template" > "$HOME/.config/ghostty/config"
cp "$SCRIPT_DIR"/ghostty/shaders/*.glsl "$HOME/.config/ghostty/shaders/"
cp "$SCRIPT_DIR"/ghostty/backgrounds/* "$HOME/.config/ghostty/backgrounds/"
info "Deployed Ghostty config, shaders, and M3 wallpaper" "Ghostty 配置、全部着色器与 M3 壁纸已部署"

step "5/7 Deploying Powerlevel10k presets (default: $P10K_PRESET) & updating ~/.zshrc" \
     "5/7 部署 Powerlevel10k 预设（默认: $P10K_PRESET）并更新 ~/.zshrc"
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

# Inject Powerlevel10k Instant Prompt near the top of ~/.zshrc (idempotent)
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

# Ensure ~/.zshrc loads Oh My Zsh, theme, and plugins (safe on fresh Macs)
if ! grep -q "oh-my-zsh.sh" "$HOME/.zshrc"; then
  cat <<'EOF' >> "$HOME/.zshrc"

# Oh My Zsh bootstrap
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

# Idempotently append/replace the dotfiles Zsh snippet
if grep -q "# === ghostty-crt-dotfiles START ===" "$HOME/.zshrc"; then
  awk '/# === ghostty-crt-dotfiles START ===/{skip=1} !skip{print} /# === ghostty-crt-dotfiles END ===/{skip=0}' \
    "$HOME/.zshrc" > "$HOME/.zshrc.tmp" && mv "$HOME/.zshrc.tmp" "$HOME/.zshrc"
fi
printf "\n" >> "$HOME/.zshrc"
cat "$SCRIPT_DIR/zsh/snippet.zsh" >> "$HOME/.zshrc"
info "Configured Powerlevel10k and ~/.zshrc" "Powerlevel10k 与 ~/.zshrc 配置完成"

step "6/7 Installing modern CLI tools (lsd / bat / fzf / zoxide / fastfetch · $ARCH)" \
     "6/7 安装现代 CLI 工具 (lsd / bat / fzf / zoxide / fastfetch · $ARCH)"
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
  info "Installed CLI tools and built bat Catppuccin Mocha theme cache" \
       "全部 CLI 工具安装完成并已构建 bat Catppuccin Mocha 主题缓存"
else
  warn "Skipped CLI binary downloads (copied configs only)" "已跳过 CLI 二进制安装（仅复制配置文件）"
fi

step "7/7 Validating Ghostty configuration" \
     "7/7 校验 Ghostty 配置"
GHOSTTY_BIN="$(command -v ghostty || true)"
if [[ -z "$GHOSTTY_BIN" && -x "/Applications/Ghostty.app/Contents/MacOS/ghostty" ]]; then
  GHOSTTY_BIN="/Applications/Ghostty.app/Contents/MacOS/ghostty"
elif [[ -z "$GHOSTTY_BIN" && -x "$HOME/Applications/Ghostty.app/Contents/MacOS/ghostty" ]]; then
  GHOSTTY_BIN="$HOME/Applications/Ghostty.app/Contents/MacOS/ghostty"
fi
if [[ -n "$GHOSTTY_BIN" && -x "$GHOSTTY_BIN" ]]; then
  "$GHOSTTY_BIN" +validate-config
  info "Ghostty configuration validated successfully" "Ghostty 配置校验通过"
else
  warn "Ghostty binary not found; please verify Ghostty.app is installed" "未检测到 Ghostty 可执行文件，请检查是否已安装 Ghostty.app"
fi

if [[ "$UI_LANG" == "zh" ]]; then
  printf "\n\033[1;32m🎉 全部部署完成！\033[0m\n"
  printf "1. 在 Ghostty 按 \033[1mCmd + Shift + ,\033[0m 重载配置（或重启 Ghostty 生效 Dock 图标与全局下拉热键）。\n"
  printf "2. 在终端运行 \033[1mexec zsh && fastfetch\033[0m 立即体验！\n"
else
  printf "\n\033[1;32m🎉 All done!\033[0m\n"
  printf "1. Press \033[1mCmd + Shift + ,\033[0m in Ghostty to reload (or relaunch Ghostty for Dock icon & global hotkey).\n"
  printf "2. Run \033[1mexec zsh && fastfetch\033[0m in Ghostty to verify everything!\n"
fi
