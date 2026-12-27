#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Ghostty CRT + Catppuccin Mocha + Powerlevel10k macOS Bootstrap Script
# Supports both Apple Silicon (arm64) and Intel (x86_64) Macs.
#
# Usage:
#   ./install.sh                    # Full install (Dark Phosphor Pills prompt)
#   ./install.sh --p10k=lean        # Use CRT Lean Phosphor prompt (borderless)
#   ./install.sh --p10k=rainbow     # Use Catppuccin Rainbow Pills prompt
#   ./install.sh --skip-ghostty     # Skip auto-installing Ghostty.app
#   ./install.sh --skip-fonts       # Skip downloading Maple Mono NF CN font
#   ./install.sh --skip-cli         # Skip downloading lsd/bat/fzf/zoxide/fastfetch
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
    *) echo "Unknown argument: $arg" >&2; exit 1 ;;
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
    warn "Backed up existing file: $bak"
  fi
}

step "1/7 Checking & installing Ghostty"
if [[ "$SKIP_GHOSTTY" == false ]]; then
  if [[ -d "/Applications/Ghostty.app" || -d "$HOME/Applications/Ghostty.app" ]] || command -v ghostty >/dev/null 2>&1; then
    info "Ghostty is already installed, skipping"
  else
    INSTALLED_VIA_BREW=false
    if command -v brew >/dev/null 2>&1; then
      warn "Ghostty not found, attempting installation via Homebrew..."
      if brew install --cask ghostty 2>/dev/null; then
        INSTALLED_VIA_BREW=true
        info "Installed Ghostty via Homebrew"
      fi
    fi

    if [[ "$INSTALLED_VIA_BREW" == false ]]; then
      warn "Downloading official universal macOS Ghostty.dmg from ghostty.org..."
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
        info "Installed Ghostty to /Applications/Ghostty.app"
      else
        mkdir -p "$HOME/Applications"
        cp -R "$MOUNT_DIR/Ghostty.app" "$HOME/Applications/Ghostty.app"
        xattr -dr com.apple.quarantine "$HOME/Applications/Ghostty.app" 2>/dev/null || true
        info "Installed Ghostty to $HOME/Applications/Ghostty.app"
      fi
      hdiutil detach -quiet "$MOUNT_DIR" || true
      rm -rf "$TMP_GHOSTTY"
    fi
  fi
else
  warn "Skipped Ghostty installation"
fi

step "2/7 Installing Maple Mono NF CN font (CJK + ligatures + Nerd Font v3)"
if [[ "$SKIP_FONTS" == false ]]; then
  mkdir -p "$HOME/Library/Fonts"
  if ls "$HOME/Library/Fonts"/MapleMono-NF-CN*.ttf >/dev/null 2>&1; then
    info "Maple Mono NF CN is already installed, skipping"
  else
    TMP_FONT="$(mktemp -d)"
    curl -fL -o "$TMP_FONT/MapleMono-NF-CN-unhinted.zip" \
      "https://github.com/subframe7536/maple-font/releases/download/v7.9/MapleMono-NF-CN-unhinted.zip"
    unzip -o -j "$TMP_FONT/MapleMono-NF-CN-unhinted.zip" '*.ttf' -d "$HOME/Library/Fonts" >/dev/null
    rm -rf "$TMP_FONT"
    info "Installed Maple Mono NF CN v7.9"
  fi
else
  warn "Skipped font installation"
fi

step "3/7 Checking Zsh & installing Oh My Zsh, Powerlevel10k, and plugins"
if ! command -v zsh >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    warn "zsh not found, installing via Homebrew..."
    brew install zsh
  else
    echo "Error: zsh not found. Please install zsh and re-run this script." >&2
    exit 1
  fi
fi

ZSH_PATH="$(command -v zsh)"
if [[ "${SHELL:-}" != *zsh ]]; then
  warn "Current login shell is not zsh ($SHELL), switching default shell to $ZSH_PATH..."
  chsh -s "$ZSH_PATH" || warn "Could not change default shell automatically; run manually: chsh -s $ZSH_PATH"
fi

if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
  warn "Oh My Zsh not found, installing..."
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
info "Zsh + Oh My Zsh + Powerlevel10k + plugins are ready"

step "4/7 Deploying Ghostty config, GLSL shaders, and wallpaper"
mkdir -p "$HOME/.config/ghostty/shaders" "$HOME/.config/ghostty/backgrounds"
backup_if_exists "$HOME/.config/ghostty/config"
sed "s|__HOME__|$HOME|g" "$SCRIPT_DIR/ghostty/config.template" > "$HOME/.config/ghostty/config"
cp "$SCRIPT_DIR"/ghostty/shaders/*.glsl "$HOME/.config/ghostty/shaders/"
cp "$SCRIPT_DIR"/ghostty/backgrounds/* "$HOME/.config/ghostty/backgrounds/"
info "Deployed Ghostty config, shaders, and M3 wallpaper"

step "5/7 Deploying Powerlevel10k presets (default: $P10K_PRESET) & updating ~/.zshrc"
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
info "Configured Powerlevel10k and ~/.zshrc"

step "6/7 Installing modern CLI tools (lsd / bat / fzf / zoxide / fastfetch · $ARCH)"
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
  info "Installed CLI tools and built bat Catppuccin Mocha theme cache"
else
  warn "Skipped CLI binary downloads (copied configs only)"
fi

step "7/7 Validating Ghostty configuration"
GHOSTTY_BIN="$(command -v ghostty || true)"
if [[ -z "$GHOSTTY_BIN" && -x "/Applications/Ghostty.app/Contents/MacOS/ghostty" ]]; then
  GHOSTTY_BIN="/Applications/Ghostty.app/Contents/MacOS/ghostty"
elif [[ -z "$GHOSTTY_BIN" && -x "$HOME/Applications/Ghostty.app/Contents/MacOS/ghostty" ]]; then
  GHOSTTY_BIN="$HOME/Applications/Ghostty.app/Contents/MacOS/ghostty"
fi
if [[ -n "$GHOSTTY_BIN" && -x "$GHOSTTY_BIN" ]]; then
  "$GHOSTTY_BIN" +validate-config
  info "Ghostty configuration validated successfully"
else
  warn "Ghostty binary not found; please verify Ghostty.app is installed"
fi

printf "\n\033[1;32m🎉 All done!\033[0m\n"
printf "1. Press \033[1mCmd + Shift + ,\033[0m in Ghostty to reload (or relaunch Ghostty for Dock icon & global hotkey).\n"
printf "2. Run \033[1mexec zsh && fastfetch\033[0m in Ghostty to verify everything!\n"
