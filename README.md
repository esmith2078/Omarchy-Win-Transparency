# Window Transparency (`io.github.esmith2078.win-alpha`)

Theme-aware per-window opacity controls, global defaults, persistent per-app rules, and a bar widget with popup card for Omarchy + Hyprland (0.57+).

![Window Transparency preview](preview.png)

## Features

- **Compact Bar Widget:** Shows the active opacity of the focused window.
  - **Left-click:** Toggle popup card.
  - **Scroll up / down:** Step active & inactive opacity by `±0.05` (60 ms debounced).
  - **Middle / Right-click:** Toggle solid (`100%`) session override.
- **Popup Card:** Active/Inactive opacity sliders, quick presets (`Solid`, `Glassy`, `Transparent`, `Reset to Theme`), per-app rule management, collapsible Global Defaults, and Theme Sync toggle.
- **Auto-apply via Hyprland Events:** Listens to `openwindow`, `windowtitlev2`, `activewindow`/`activewindowv2`, and `closewindow` directly in Quickshell (no background daemon).
- **Zero-Dependency CLI:** `bin/omarchy-win-transparency` uses only `bash`, `jq`, `hyprctl`, and `flock`.

## Priority Resolution (Highest → Lowest)

1. **Session override** (transient, keyed by window `address` in `$XDG_RUNTIME_DIR/omarchy-win-transparency/session.json`)
2. **Per-app rule: `class` + exact `title`** (`~/.config/omarchy-win-transparency/config.json`)
3. **Per-app rule: `class`-only** (`~/.config/omarchy-win-transparency/config.json`)
4. **Global defaults** (when enabled)
5. **Omarchy / Hyprland theme preset** (resets props to `1.0` / `false` because Hyprland `0.57.2` rejects `value = "unset"` on float opacity props)

## Dependencies

- `bash`
- `jq`
- `hyprctl` (Hyprland 0.57+ with Lua `hl.dsp.window.set_prop` support)
- `flock` (from `util-linux`)

## Installation

### Option 1: Omarchy CLI
```bash
omarchy plugin add /path/to/Omarchy-Win-Transparency --enable
omarchy bar put io.github.esmith2078.win-alpha --section right
```

### Option 2: Manual Copy
```bash
cp -r /path/to/Omarchy-Win-Transparency ~/.config/omarchy/plugins/io.github.esmith2078.win-alpha
omarchy bar put io.github.esmith2078.win-alpha --section right
```

## Removal

```bash
omarchy plugin remove io.github.esmith2078.win-alpha
```

If you installed the plugin manually or want a clean shell reload afterward:
```bash
rm -rf ~/.config/omarchy/plugins/io.github.esmith2078.win-alpha
omarchy-restart-shell
```

To also remove saved rules, defaults, and session state:
```bash
rm -rf ~/.config/omarchy-win-transparency "${XDG_RUNTIME_DIR:-/tmp}/omarchy-win-transparency"
```

If you added keybinds or a `reapply` hook to `~/.config/hypr/bindings.lua`, remove those lines as well.

## Recommended Keybinds (`~/.config/hypr/bindings.lua`)

`omarchy plugin add` does not add plugin `bin/` folders to `$PATH`, so reference the full path:

```lua
local win_alpha = os.getenv("HOME") .. "/.config/omarchy/plugins/io.github.esmith2078.win-alpha/bin/omarchy-win-transparency"

hl.bind("SUPER ALT, bracketleft",  hl.dsp.exec_cmd(win_alpha .. " step -0.05"))
hl.bind("SUPER ALT, bracketright", hl.dsp.exec_cmd(win_alpha .. " step +0.05"))
hl.bind("SUPER ALT, backslash",    hl.dsp.exec_cmd(win_alpha .. " toggle-solid"))
hl.bind("SUPER ALT, BackSpace",    hl.dsp.exec_cmd(win_alpha .. " reset"))

-- Optional hotkey to toggle the popup card via ShellIpc
hl.bind("SUPER ALT, o", hl.dsp.exec_cmd("omarchy-shell io.github.esmith2078.win-alpha toggle"))
```

## CLI Usage

```bash
CLI=~/.config/omarchy/plugins/io.github.esmith2078.win-alpha/bin/omarchy-win-transparency

$CLI status --json
$CLI set 0.85 0.72 --json
$CLI step -0.05 --json
$CLI toggle-solid --json
$CLI reset --json
$CLI rule-add --class firefox --active 1.00 --inactive 1.00 --json
$CLI rule-add --class foot --title "btop" --active 0.85 --inactive 0.75 --json
$CLI rule-remove --class foot --title "btop" --json
$CLI global-set --enabled true --active 0.90 --inactive 0.78 --apply-existing true --json
$CLI theme-sync true --json
$CLI reapply --json
```

## Optional `reapply` Hook After `hyprctl reload`

If you reload Hyprland config manually, run:
```bash
~/.config/omarchy/plugins/io.github.esmith2078.win-alpha/bin/omarchy-win-transparency reapply
```

## State Files

- Persistent config: `~/.config/omarchy-win-transparency/config.json`
- Transient session overrides: `$XDG_RUNTIME_DIR/omarchy-win-transparency/session.json`

This plugin never modifies files under `$OMARCHY_PATH`, generated themes, or `looknfeel.lua`.

## License

MIT
