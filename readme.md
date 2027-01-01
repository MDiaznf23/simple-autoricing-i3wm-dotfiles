# Simple Auto-Ricing i3wm Dotfiles

<div align="center">

**Minimal i3wm with automated Material 3 theming from wallpapers**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
[![Arch Linux](https://img.shields.io/badge/Arch-Linux-1793D1?logo=arch-linux&logoColor=fff)](https://archlinux.org/)
[![i3wm](https://img.shields.io/badge/WM-i3-orange)](https://i3wm.org/)

</div>

---

> [!NOTE]
> **Eww is gone.** The bar, dock, start menu, dashboard, notifications, launcher, and lock screen now run on
> **[Yazna](https://github.com/MDiaznf23/yazna)**, one small program written in C and Lua. Rofi, Dunst, and i3lock are no longer needed.
>
> The Eww version is still here, in the [`eww-version`](https://github.com/MDiaznf23/simple-autoricing-i3wm-dotfiles/tree/eww-version) tag.
>
> Coming from the Eww version? Your `config-dotfiles` still works, and the dock imports its apps from the old `~/.config/eww/apps.json` the first time it runs.

---

## Screenshots

Six wallpapers, one desktop. Every color follows the image.

![Capsules that open one by one, each showing the desktop in the colors of its wallpaper](./Screenshot/showcase.webp)

**Every wallpaper, its colors, and the desktop you get**

![Start menu, launcher, controls, settings, wallpaper picker, and shortcuts, each with its own wallpaper](./Screenshot/gallery.png)

Make the same pictures with your own wallpapers: `Screenshot/showcase.sh first.jpg second.png`

---

## Features

- **Auto Material 3 Theming** - Colors extracted from wallpapers via m3wal
- **Pixel Colors** - Or use only colors that really exist in the image, via warnaza
- **Lightweight** - Minimal resources, fast performance
- **Complete Setup** - i3wm, Yazna, Alacritty, Fish, all themed
- **One-Click Install** - Automated with backup
- **System Info** - CPU, RAM, disk, and hardware details in the dashboard
- **Persistent Workspaces** - Always visible in the bar, does not modify i3 behavior
- **Settings** - Four bar styles, drag-and-drop bar modules, dock position and size, color engine and variants, clock format, corner radius for panels and windows, icon theme, and more
- **Shortcut Editor** - Add, change, or remove i3 shortcuts from Settings, checked by i3 before they are saved
- **Updates in Settings** - One click, your own changes are kept
- **Integrated Dock & Start Menu** - Bottom dock linked to start menu, manage dock apps without touching config files

---

## Stack

| Component     | App       |
| :------------ | :-------- |
| WM            | i3-wm     |
| Bar, dock, popups | [Yazna](https://github.com/MDiaznf23/yazna) |
| Theming       | m3wal, warnaza |
| Compositor    | Picom     |
| Terminal      | Alacritty |
| Shell         | Fish      |

---

## Installation

```bash
git clone https://github.com/MDiaznf23/simple-autoricing-i3wm-dotfiles.git
cd simple-autoricing-i3wm-dotfiles
chmod +x install.sh
./install.sh
```

**Script will:**

- Install all packages (repos + AUR)
- Keep every file it replaces in `~/dotfiles_backup_YYYYMMDD_HHMMSS`
- Install yay if needed
- Install Yazna, m3wal, and warnaza from the AUR
- Copy all dotfiles
- Set Fish as default shell
- Apply initial theme

Running it again later is safe: your theme, `pengaturan.lua`, and profile picture stay as they are.

**Then:** Logout → Select i3 → Login

---

## Usage

### Keybindings

| Key                 | Action           |
| :------------------ | :--------------- |
| `Super + Enter`     | Terminal         |
| `Super + Shift + q` | Close window     |
| `Super + arrows`    | Focus            |
| `Super + 1-9`       | Workspace        |
| `Super + d`         | Launcher         |
| `Super + Shift + r` | Restart i3       |
| `Super + Shift + h` | Show all shortcuts |
| `Super + Shift + b` | Change wallpaper |
| `Super + Shift + e` | Power menu |
| `Super + l`         | Lock screen |
| `Ctrl + Super + ←/→` | Previous / next workspace |

### Theming

**Change wallpaper:**

```bash
m3wal /path/to/wallpaper.jpg --full
```

**With options:**

```bash
m3wal wallpaper.jpg --full --mode dark --variant VIBRANT
m3wal wallpaper.jpg --full --mode light --variant EXPRESSIVE
m3wal wallpaper.jpg --full  # auto-detect (recommended)
```

**Variants:** `CONTENT` (default), `VIBRANT`, `EXPRESSIVE`, `NEUTRAL`, `TONALSPOT`, `FIDELITY`, `MONOCHROME`

**Modes:** `auto` (default), `light`, `dark`

---

## Configuration

### Color Engine

Pick m3wal or warnaza in **Settings > Appearance**. The wallpaper picker and the next login keep using the one you chose. From a terminal:

```bash
warnaza /path/to/wallpaper.jpg
```

Its config, templates, and hooks are in `~/.config/warnaza/`.

### Shortcuts

Open **Settings > Shortcuts**, or press `Super + Shift + h` and click a shortcut. Changes go to `~/.config/i3/config`, and the previous version stays in `config.bak`.

### Updates

Open **Settings > Updates** and click **Update**. There is no need to clone the repository again.

- Files you never touched are replaced, files you edited are merged. Shortcuts, bar layout, and colors stay.
- If the update needs new packages, a terminal opens first and asks for your password.
- A backup is made before every update. **Undo last update** restores it.
- The desktop looks for a new version once a day and tells you with a notification. You can turn that off in the same tab.

From a terminal:

```bash
~/.config/i3/update.sh check    # look for a newer version
~/.config/i3/update.sh apply    # install it
~/.config/i3/update.sh undo     # go back
```

### m3wal Config

`~/.config/m3-colors/m3-colors.conf`

```ini
[General]
mode = auto              # auto, light, dark
variant = CONTENT        # Color variant
operation_mode = full    # generator or full

[Features]
set_wallpaper = true
apply_xresources = true
generate_palette_preview = true
```

### Custom Templates

Create in `~/.config/m3-colors/templates/`:

```
# myapp.conf.template
background={{m3surface}}
foreground={{m3onSurface}}
primary={{m3primary}}
```

Deploy via `~/.config/m3-colors/deploy.json`:

```json
{
  "deployments": [
    { "source": "myapp.conf", "destination": "~/.config/myapp/colors.conf" }
  ]
}
```

### Hook Scripts

Create in `~/.config/m3-colors/hooks/`:

```bash
# Colors are available as environment variables
echo "Primary color: $M3_M3PRIMARY"
echo "Mode: $M3_MODE"
echo "Wallpaper: $M3_WALLPAPER"

# Reload applications
killall -USR1 kitty
i3-msg reload
notify-send "Theme Updated" "Applied $M3_MODE mode"
```

Enable:

```ini
[Hook.Scripts]
enabled = true
scripts = reload-apps.sh
```

---

## File Structure

```
~/.config/
├── i3/           # Window manager
│   └── yazna/         # Bar, dock, popups, lock screen
├── alacritty/    # Terminal
├── m3-colors/    # Theming
│   ├── templates/     # Color templates
│   ├── hooks/         # Scripts
│   └── deploy.json    # Deployment
├── warnaza/      # Theming (pixel engine)
└── fish/         # Shell

~/.local/bin/     # Scripts
~/Pictures/Wallpapers/  # Your wallpapers
```

---

## Customizing the desktop

Everything lives in `~/.config/i3/yazna/`. Save a file and Yazna reloads by itself. If there is an error, the previous version keeps running.

| File | What it does |
|---|---|
| `pengaturan.lua` | City for the weather, wallpaper folder, starting dock apps. **Start here** |
| `ui.lua` | The design: colors, corner radius, buttons. Change it here and every panel follows |
| `bar.lua`, `dock.lua` | The bar and the dock |
| `panel/` | One file per popup |

- **Start menu**: right-click an app to add it to your favorites or to the dock.
- **Dock**: hides while a window is open, touch the screen edge to bring it back. Right-click an icon for more.
- **Settings**: the gear in the start menu, or `yazna msg settings`.
  - **Bar**: Islands, Full, Floating, or Classic (the original look), at the top or bottom. Drag modules between left, center, right, and hidden. Every style keeps its own layout.
  - **Dock**: attached or floating, left, bottom, or right edge, three sizes, and the order of your apps.
- **Lock screen**: uses your login password. Keep another TTY ready (`Ctrl+Alt+F2`) the first time you try it.

---

## Troubleshooting

**Fonts missing:**

```bash
fc-cache -fv
```

**Transparency broken:**

```bash
picom --config ~/.config/picom/picom.conf &
```

**Manual wallpaper:**

```bash
feh --bg-scale /path/to/wallpaper.jpg
```

---

## Advanced

### Python API

```python
from m3wal import M3WAL

m3 = M3WAL("wallpaper.jpg")
m3.analyze_wallpaper()
m3.generate_scheme(mode="dark", variant="VIBRANT")
m3.apply_all_templates()
m3.deploy_configs()
```

### Random Wallpaper

```bash
m3wal $(find ~/Pictures/Wallpapers -type f | shuf -n1) --full
```

---

## Support this project

These dotfiles are free and open source. If they make your desktop nicer, you can buy the developer a coffee ☕

[![PayPal](https://img.shields.io/badge/PayPal-mdiaznf23-00457C?style=for-the-badge&logo=paypal&logoColor=white)](https://www.paypal.com/paypalme/mdiaznf23)
[![Trakteer](https://img.shields.io/badge/Trakteer-mdiaznf23-BE1E2D?style=for-the-badge)](https://trakteer.id/mdiaznf23)

- **PayPal** — for supporters outside Indonesia.
- **Trakteer** — for supporters in Indonesia (QRIS, e-wallets, bank transfer).

Other kinds of support mean a lot too: star ⭐ this repo, report bugs in [Issues](https://github.com/MDiaznf23/simple-autoricing-i3wm-dotfiles/issues), or send a pull request.

---

## Links

- [GitHub Issues](https://github.com/MDiaznf23/simple-autoricing-i3wm-dotfiles/issues)
- [m3wal](https://github.com/MDiaznf23/m3wal)
- [warnaza](https://github.com/MDiaznf23/warnaza)
- [Arch Wiki - i3](https://wiki.archlinux.org/title/I3)

---

<div align="center">

**Made with ❤️ for Arch Linux**

⭐ Star if helpful!

</div>
