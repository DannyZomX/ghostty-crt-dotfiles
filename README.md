<div align="center">

# Ghostty CRT Dotfiles

**Vintage P31 Phosphor-Green CRT × Catppuccin Mocha × Powerlevel10k × Modern CLI**

**English** | [简体中文](README.zh-CN.md)

A plug-and-play macOS terminal rice for both **Apple Silicon** and **Intel** Macs.  
One command bootstraps Ghostty, Maple Mono NF CN, Oh My Zsh, custom GLSL CRT shaders, and a full Catppuccin-themed CLI suite from scratch.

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

## Highlights

### 1. Multi-Stage Custom GLSL Shader Pipeline (Native Metal Rendering)

```mermaid
flowchart LR
    BG["M3 Wallpaper + Frosted Glass<br/>Catppuccin Mocha"] --> S1["cursor_smear.glsl<br/>Smooth Cursor Trail"]
    S1 --> S2["crt_ripple.glsl<br/>3px Scanlines + P31 Phosphor Burn"]
    S2 --> S3["crt_world_bug.glsl<br/>Typing-Driven World-Bug Scar"]
    S3 --> S4["atmosphere.glsl<br/>Subtle Bloom + Vignette"]
```

- **Authentic Vintage CRT Feel**: Fine `3px` horizontal scanlines + slow P31 phosphor-green refresh gleam, plus localized phosphor burn-in afterglow where the cursor leaves and a tight horizontal scanline strike where it lands.
- **Typing-Driven "World Bug" Glitch**: 100% calm and distraction-free while reading code; sustained brisk typing occasionally overloads the cathode ray into a razor-thin `35%–50%` wide horizontal sync tear that burns P31 phosphor-green micro-code into the background and slowly decays (automatically yields to bright foreground text).
- **2 Bonus Shaders Included**: `floating_particles.glsl` (3-layer parallax shimmering dust) and `matrix_rain.glsl` (fine P31 green digital rain) — toggle with a single comment line.

### 2. Full Cohesive Terminal Ecosystem

| Component | Stack | Highlights |
| :--- | :--- | :--- |
| **Terminal** | `Ghostty 1.4+` | Display P3 colorspace, `holographic` Dock icon, hidden scrollbar, `Cmd+Shift+T` global dropdown quick terminal |
| **Typography** | `Maple Mono NF CN v7.9` | Native CJK + ligatures (`=>` `!=` `===`) + slashed zero (`+zero`) + Nerd Font v3 icons |
| **Prompt** | `Powerlevel10k` × 3 Presets | Dark Phosphor Pills (default) / CRT Lean Phosphor / Catppuccin Rainbow Pills, with Transient Prompt |
| **Shell** | `Oh My Zsh` + Plugins | `zsh-autosuggestions` + `zsh-syntax-highlighting` tuned to Catppuccin Mocha |
| **Modern CLI** | `lsd` / `bat` / `fzf` / `zoxide` / `fastfetch` | Nerd Font file icons, syntax-highlighted `cat`, `Ctrl+R` fuzzy history, smart `z` jumps, compact system card |

### 3. Built-in Wallpaper

Includes the lightweight **`M3.jpeg`** wallpaper (`1472×736`, 109 KB), blended at `0.22` opacity beneath the frosted-glass CRT scanlines:

<div align="center">
  <img src="ghostty/backgrounds/M3.jpeg" width="520" alt="M3 Wallpaper" />
</div>

---

## Quick Start (One-Command macOS Setup)

> No need to pre-install Ghostty, Homebrew, Oh My Zsh, or fonts. The installer detects missing dependencies automatically and backs up any existing configs (`*.bak.<timestamp>`) before making changes.

### Step 1: Clone & Run the Installer

Open macOS **Terminal.app** and run:

```zsh
git clone git@github.com:DannyZomX/ghostty-crt-dotfiles.git ~/ghostty-crt-dotfiles
cd ~/ghostty-crt-dotfiles
./install.sh
```

> Without GitHub SSH keys configured yet, use HTTPS instead:
> ```zsh
> git clone https://github.com/DannyZomX/ghostty-crt-dotfiles.git ~/ghostty-crt-dotfiles
> ```

#### Installer Flags

| Flag | Description |
| :--- | :--- |
| `./install.sh` | Full install with **Dark Phosphor Pills** prompt (auto-detects EN / ZH locale) |
| `./install.sh --lang=en` / `--lang=zh` | Force English or Simplified Chinese installer output |
| `./install.sh --p10k=lean` | Use **CRT Lean Phosphor** (borderless green prompt) |
| `./install.sh --p10k=rainbow` | Use **Catppuccin Rainbow Pills** prompt |
| `./install.sh --skip-ghostty` | Skip auto-installing `Ghostty.app` |
| `./install.sh --skip-fonts` | Skip downloading `Maple Mono NF CN` |
| `./install.sh --skip-cli` | Skip downloading `lsd` / `bat` / `fzf` / `zoxide` / `fastfetch` |

### Step 2: Launch Ghostty & Verify

1. Open **Ghostty** from Applications (if already running, quit and relaunch once so the `holographic` Dock icon and global hotkey take effect).
2. Reload Zsh and inspect the setup:
   ```zsh
   exec zsh && fastfetch
   ```
3. **Enable Global Quick Terminal (Optional)**: On first press of **`Cmd + Shift + T`**, grant **Ghostty** permission under **System Settings → Privacy & Security → Accessibility** to summon/hide the dropdown terminal from any app.

---

## Customization & Presets

### 1. Switch Powerlevel10k Prompt Style

All 3 presets are installed to your home directory for instant live preview:

```zsh
# Live preview in current terminal
source ~/.p10k.crt-pills.zsh  # Preset A: Dark Phosphor Pills (default, best for CRT)
source ~/.p10k.crt-lean.zsh   # Preset B: Minimal Borderless CRT Green
source ~/.p10k.rainbow.zsh    # Preset C: Catppuccin Rainbow Pills

# Make your favorite preset permanent (example: Preset B)
cp ~/.p10k.crt-lean.zsh ~/.p10k.zsh && source ~/.p10k.zsh
```

### 2. Tune Wallpaper & Shaders

Edit `~/.config/ghostty/config` and press **`Cmd + Shift + ,`** inside Ghostty to hot-reload:

- **Wallpaper opacity**: Adjust `background-image-opacity` (default `0.22`).
- **World-bug frequency**: Tune `TRIGGER_WINDOW` and `ARMED_PROB` at the top of `~/.config/ghostty/shaders/crt_world_bug.glsl`.
- **Scanline intensity**: Tune `SCANLINE_STRENGTH` at the top of `~/.config/ghostty/shaders/crt_ripple.glsl`.

### 3. Keybindings & CLI Cheat Sheet

| Shortcut / Command | Action |
| :--- | :--- |
| `Cmd + Shift + T` | Toggle global top dropdown Quick Terminal |
| `Cmd + Shift + ,` | Hot-reload Ghostty config & shaders |
| `Cmd + D` / `Cmd + Shift + D` | Split pane right / down |
| `Cmd + Option + Arrows` | Move focus between splits |
| `Cmd + Shift + Enter` | Zoom / unzoom active split |
| `Cmd + K` | Clear screen & scrollback |
| `Ctrl + R` | Fuzzy search command history (`fzf`) |
| `ll` / `lt` | Color icon listing / 2-level directory tree (`lsd`) |
| `cat <file>` | Syntax-highlighted file viewer (`bat`) |
| `z <dir>` / `zi` | Smart directory jump / interactive picker (`zoxide`) |

---

## Repository Structure

```text
ghostty-crt-dotfiles/
├── install.sh                    # Universal macOS (arm64 / x86_64) bootstrapper
├── README.md                     # English documentation
├── README.zh-CN.md               # Simplified Chinese documentation
├── assets/
│   └── preview.jpg               # Terminal showcase preview
├── ghostty/
│   ├── config.template           # Portable Ghostty config template
│   ├── backgrounds/
│   │   └── M3.jpeg               # Default background wallpaper
│   └── shaders/                  # Custom GLSL shader collection
├── p10k/                         # 3 Powerlevel10k presets
├── zsh/
│   └── snippet.zsh               # Zsh Catppuccin colors & CLI aliases
└── cli/                          # bat / lsd / fastfetch configs & themes
```

## FAQ

- **Will this overwrite my existing configs?**  
  Your original `~/.config/ghostty/config` and `~/.zshrc` are automatically backed up with timestamps (`*.bak.<timestamp>`) before any edits.
- **How do I use my own wallpaper?**  
  Drop a PNG/JPG into `~/.config/ghostty/backgrounds/`, update `background-image` in `~/.config/ghostty/config`, and press `Cmd + Shift + ,` (for `.webp`/`.heic`, convert via `sips -s format png input.webp --out bg.png`).
