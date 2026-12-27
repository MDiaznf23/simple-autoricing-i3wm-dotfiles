#!/bin/bash
set -e

# Always work from the repo folder, wherever the script was started from
cd "$(dirname "$(readlink -f "$0")")"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

error() { echo -e "${RED}✗ $1${NC}"; }
success() { echo -e "${GREEN}✓ $1${NC}"; }
warning() { echo -e "${YELLOW}⚠ $1${NC}"; }
title() { echo; echo "================================"; echo "$1"; echo "================================"; }

title "Installing Dotfiles"

# ── Checks ──────────────────────────────────────────────────────────────────
if [ "$(id -u)" = 0 ]; then
    error "Run this as your normal user, not root. It asks for sudo when needed."
    exit 1
fi
if ! command -v pacman &>/dev/null; then
    error "pacman not found. This script is for Arch-based distros only."
    exit 1
fi

DISTRO=$(grep "^ID=" /etc/os-release | cut -d= -f2 | tr -d '"')
if [[ "$DISTRO" == "cachyos" || "$DISTRO" == "endeavouros" || "$DISTRO" == "manjaro" ]]; then
    warning "Distro '$DISTRO' detected. Some packages may conflict with distro defaults."
    read -rp "Continue installation? (y/N): " confirm
    [[ "$confirm" != "y" ]] && exit 1
fi

# ── Packages ────────────────────────────────────────────────────────────────
title "Installing packages"
sudo pacman -S --needed --noconfirm base-devel git

if ! command -v yay &>/dev/null && ! command -v paru &>/dev/null; then
    echo "Installing yay (AUR helper)..."
    BUILD=$(mktemp -d)
    git clone https://aur.archlinux.org/yay.git "$BUILD/yay"
    (cd "$BUILD/yay" && makepkg -si --noconfirm)
fi
AUR_HELPER=$(command -v yay || command -v paru)

sudo pacman -S --needed --noconfirm \
    xorg-server xorg-xrdb xorg-xset xorg-setxkbmap \
    i3-wm alacritty pcmanfm picom feh scrot xclip dex xss-lock \
    brightnessctl firefox dolphin lm_sensors imagemagick xsettingsd \
    python python-pip python-pipx lxsession fish redshift gpick libnotify networkmanager bluez libpulse librsvg pciutils \
    jq bc curl rsync fastfetch cava tex-gyre-fonts kde-cli-tools konsole archlinux-xdg-menu python-dbus \
    xdg-desktop-portal-gtk gsettings-desktop-schemas

sudo pacman -S --needed --noconfirm \
    noto-fonts noto-fonts-cjk noto-fonts-emoji noto-fonts-extra \
    ttf-jetbrains-mono inter-font ttf-fira-code ttf-dejavu \
    ttf-liberation ttf-font-awesome

# The desktop does not work without these
$AUR_HELPER -S --needed --noconfirm yazna m3wal

# Nice to have: one that fails to build does not stop the installation
for pkg in warnaza ttf-jetbrains-mono-nerd ttf-iosevka-nerd ttf-twemoji ueberzugpp qt5ct-kde qt6ct-kde mpd-mpris; do
    $AUR_HELPER -S --needed --noconfirm "$pkg" || warning "Could not install $pkg, skipped"
done
success "Packages installed"

# ── Fonts and icons ─────────────────────────────────────────────────────────
title "Installing fonts and icons"
mkdir -p ~/.local/share/fonts
cp -rf fonts/* ~/.local/share/fonts/
fc-cache -f
success "Fonts installed"

if [ -d ~/.local/share/icons/Tela ] || [ -d /usr/share/icons/Tela ]; then
    success "Tela icon theme is already installed"
else
    BUILD=$(mktemp -d)
    if git clone --depth 1 https://github.com/vinceliuice/Tela-icon-theme.git "$BUILD/tela" && (cd "$BUILD/tela" && ./install.sh); then
        success "Tela icon theme installed"
    else
        warning "Could not install the Tela icon theme. Pick another one in Settings > Appearance"
    fi
fi

# ── Dotfiles ────────────────────────────────────────────────────────────────
title "Copying dotfiles"
BACKUP_DIR=~/dotfiles_backup_$(date +%Y%m%d_%H%M%S)
mkdir -p "$BACKUP_DIR" ~/.config ~/.local/{share,bin} ~/.cache/yazna

# Every file that gets replaced is kept in the backup folder. Your own Yazna settings are not replaced.
KEEP=()
for f in pengaturan.lua assets/profile.jpg; do
    [ -f ~/.config/i3/yazna/"$f" ] && KEEP+=(--exclude="/i3/yazna/$f")
done
rsync -a --backup --backup-dir="$BACKUP_DIR/.config" "${KEEP[@]}" .config/ ~/.config/
rsync -a --backup --backup-dir="$BACKUP_DIR/.local" .local/ ~/.local/
for f in .Xresources .xprofile; do
    [ -f ~/"$f" ] && cp ~/"$f" "$BACKUP_DIR/"
    cp "$f" ~/
done
success "Dotfiles copied, replaced files are in $BACKUP_DIR"

mkdir -p ~/Pictures/Wallpapers ~/Pictures/Screenshots
cp -rn Wallpapers/. ~/Pictures/Wallpapers/ || true
success "Wallpapers copied"

find ~/.config/{i3,m3-colors,warnaza} -type f -name "*.sh" -exec chmod +x {} +
chmod +x ~/.local/bin/lock

# ── Shell ───────────────────────────────────────────────────────────────────
title "Setting up fish"
FISH_PATH=$(command -v fish)
grep -qxF "$FISH_PATH" /etc/shells || echo "$FISH_PATH" | sudo tee -a /etc/shells
sudo chsh -s "$FISH_PATH" "$USER"
mkdir -p ~/.config/fish
if ! grep -q "fish_add_path.*\.local/bin" ~/.config/fish/config.fish 2>/dev/null; then
    echo 'fish_add_path ~/.local/bin' >> ~/.config/fish/config.fish
fi
success "Default shell changed to fish"

# ── First theme ─────────────────────────────────────────────────────────────
title "Applying the first theme"
if [ -s ~/.cache/yazna/colors.json ]; then
    ~/.config/i3/theme.sh && success "Applied your last wallpaper again" || warning "Could not apply the theme, pick a wallpaper with Super+Shift+B"
else
    m3wal ~/Pictures/Wallpapers/mountain.jpg --full || warning "Could not apply the theme yet. After login, press Super+Shift+B and pick a wallpaper"
fi

title "Installation Complete!"
echo "Replaced files: $BACKUP_DIR"
echo ""
echo "Next steps:"
echo "  1. Log out, then choose i3 on the login screen"
echo "  2. Super+Shift+B changes the wallpaper and all colors"
echo "  3. Super+Shift+H shows every shortcut"
echo "  4. Set your city for the weather in ~/.config/i3/yazna/pengaturan.lua"
echo ""
if pgrep -x eww >/dev/null || pgrep -x dunst >/dev/null; then
    warning "Eww or Dunst is still running. Log out before you use the new desktop."
fi
