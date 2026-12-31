# mactoshell (Quickshell Desktop Shell)

A lightweight, Material Design 3 (M3) desktop shell built with [Quickshell](https://quickshell.outfoxxed.me/) for Hyprland, packaged for Nix / NixOS as **`mactoshell`**. It features a full-width solid top bar with concave corner fillets, live dynamic theming via [`matugen`](https://github.com/InioX/matugen), a lower-center M3 OSD pill for volume & brightness, and a complete notification system with floating toast popups, coalescing, inline replies, Do Not Disturb, and a Notification Center drawer.

## Features

- **Material Design 3 Top Bar (`Bar.qml`):** Full-width solid tonal surface with a subtle top highlight sheen, bottom hairline divider, and click-through concave rounded screen corners (`BarCorner.qml`). Multi-monitor ready via `Quickshell.screens`.
- **Hyprland Integration:** M3 Expressive connected button group workspace indicator (`Workspaces.qml`) with dynamic inner/outer corner radii, a leading `check` cue on the active capsule, high-contrast urgent styling, and empty dots that reveal their number on hover, plus an auto-hiding focused window title (`ActiveWindow.qml`).
- **System Status & Media Chips:** Tabular-numeral clock & date (`Clock.qml`), auto-hiding MPRIS now-playing chip with progress fill and animated pulse (`Media.qml`), auto-hiding StatusNotifier system tray (`Tray.qml`), PipeWire volume control (`Volume.qml`), `nmcli` network indicator (`Network.qml`), and auto-hiding `UPower` battery indicator (`Battery.qml`).
- **Notification System (`Notifications.qml`):**
  - Full `org.freedesktop.Notifications` daemon via `Quickshell.Services.Notifications` (`keepOnReload: true`).
  - Smoothly animated top-center floating toast stack (`NotificationPopups.qml`) and scrollable Notification Center drawer (`NotificationCenter.qml`).
  - Shared M3 card (`NotificationCard.qml`) supporting app icons, images, actions, critical urgency styling, and inline replies.
  - Android-style message grouping for repeated notifications from the same `appName + summary` (stacking up to 5 visible lines with a count badge), plus in-place coalescing for synchronous hints (`x-canonical-private-synchronous`, `synchronous`).
  - Do Not Disturb (DND) mode that suppresses popups while still recording history.
  - Smart `Super + N` IPC action (`smartAction`): focus inline reply → dismiss → toggle Notification Center.
- **On-Screen Display (`Osd.qml`):** Click-through lower-center Material Design 3 Expressive Large slider with a split rounded track, vertical pill handle, inset icon, trailing stop indicator dot, outer drop shadow, and floating value indicator bubble for volume, brightness, or custom values—triggered via `mactoshell osd` with configurable backend commands.
- **WhichKey Chord Overlay (`WhichKey.qml`):** Native `wlr-which-key` replacement with M3 Expressive modal styling, exclusive keyboard focus on the active monitor, live-reloading JSON config (`~/.config/mactoshell/whichkey.json` with `/etc/mactoshell/whichkey.json` fallback), NixOS/Home Manager options (`programs.mactoshell.whichKey.settings`), auto-flowing multi-column grid, clickable breadcrumb navigation, directional submenu transitions, per-item `Material Symbols` icons, `danger` styling, and `keepOpen: true` support for repeatable actions.
- **Region Selector (`RegionSelector.qml`):** Native M3 Expressive `slurp` substitute inspired by HyprQuickFrame. Renders live over all monitors with dynamic `matugen` colors, a `16px` rounded-corner cutout, segmented external crosshair/edge guidelines, live `W × H` badge, instant confirm on release/click, and a bottom-center M3 Expressive connected button group (`R` Region, `W` Window, `S` Screen) with spring-animated morphing. Pipe stdout straight into `grim` or `gpu-screen-recorder` via `mactoshell region`.
- **Native Wallpaper (`Wallpaper.qml`, `Background.qml`):** Built-in desktop background rendered on `WlrLayer.Background` with smooth two-buffer crossfades (replacing `awww`/`swww`/`hyprpaper`). Persists the current path to `~/.cache/quickshell/wallpaper` and shares the cached image directly with the lockscreen.
- **Two-Stage Lockscreen (`Lockscreen.qml`, `LockscreenView.qml`, `LockscreenSurface.qml`, `LockscreenTransitionOverlay.qml`):** Minimalist Wayland `WlSessionLock` lockscreen featuring a seamless frosted-glass blur entrance transition (`MultiEffect`, `blurMax: 64`, atomic `WlSessionLock.secure` handoff), `Google Sans Flex` stacked vertical 24h clock (no seconds), `ddd, MMM d` date, `Material Symbols` lock icon animating to `lock_open`, blurred dimmed wallpaper backdrop, subtle auto-hiding `UPower` battery readout, borderless M3 Expressive rounded password pill with animated dots (pop-in on type, shrink-out on delete) and 7-shape morphing `M3LoadingIndicator.qml` below the pill during PAM verification, active-monitor-only input pill, and a safe non-locking preview mode with live visual variant toggles.
- **Nix Packaging & `mactoshell` CLI (`flake.nix`, `nix/`):** Reproducible `x86_64-linux` Nix flake exporting the `mactoshell` package/CLI, NixOS module, and Home Manager module.
- **Live Dynamic Theming (`Theme.qml`):** Watches `~/.cache/matugen/quickshell-colors.json` and smoothly animates M3 color tokens whenever your wallpaper palette updates—with a built-in M3 dark fallback palette if the file is absent.

## Tech Stack & Requirements

- **Shell & Runtime:** Quickshell `0.3.2`, Qt `6.12` QML
- **Compositor:** Hyprland (Wayland layer-shell)
- **Audio & Networking:** PipeWire (via `Quickshell.Services.Pipewire`), NetworkManager (`nmcli`)
- **Fonts:**
  - `Roboto` (UI typography)
  - `Google Sans Flex` (lockscreen display clock & date)
  - `Material Symbols Rounded` (OpenType ligature icons)
- **Optional:**
  - [`matugen`](https://github.com/InioX/matugen) for wallpaper-driven M3 palettes
  - [`devenv`](https://devenv.sh/) / Nix (`devenv.nix`) for reproducible local development

## Directory Structure

```text
.
├── .editorconfig                            # EditorConfig rules (2-space Nix/sh, 4-space QML, shfmt settings)
├── .qmlformat.ini                           # qmlformat settings (shared by nvim & pre-commit hook)
├── .github/workflows/
│   ├── ci.yml                               # GitHub Actions CI: nix flake check & nix build
│   ├── release-please.yml                   # Automated Release PR, version bump, changelog & tag
│   └── release.yml                          # Manual tag-triggered version check & GitHub Release
├── release-please-config.json               # Release Please config (updates nix/package.nix)
├── .release-please-manifest.json            # Release Please current version state
├── AGENTS.md                                # Orientation guide for AI agents
├── LICENSE                                  # Apache License 2.0
├── flake.nix / flake.lock                   # Nix flake (x86_64-linux package, NixOS & HM modules)
├── devenv.nix / devenv.yaml / devenv.lock   # Local dev shell (quickshell + qtdeclarative)
├── nix/
│   ├── package.nix                          # callPackage derivation for mactoshell
│   ├── mactoshell.sh                        # mactoshell CLI wrapper (lifecycle, IPC, OSD)
│   ├── nixos-module.nix                     # NixOS module (programs.mactoshell)
│   └── hm-module.nix                        # Home Manager module (programs.mactoshell)
├── matugen/
│   └── colors-quickshell.json               # Matugen M3 color template (also installed to share/matugen/)
└── src/
    ├── shell.qml                            # Entry point: Background + Bar + Notifications + Osd + WhichKey + RegionSelector + Lockscreen
    ├── Bar.qml                              # Full-width solid M3 top bar (left/center/right layout)
    ├── Theme.qml                            # Singleton: M3 color tokens, typography, motion specs, live matugen FileView
    ├── Time.qml                             # Singleton: SystemClock formatting (HH:mm, HH:mm:ss, ddd, d MMM, ddd, MMM d)
    ├── Network.qml                          # Singleton: Event-driven nmcli monitor & shared connection state
    ├── Wallpaper.qml                        # Singleton: Persisted wallpaper state, FileView watcher, IPC
    ├── Lockscreen.qml                       # Singleton: Two-stage lock state, PamContext, UPower battery, IPC
    ├── Notifications.qml                    # Singleton: NotificationServer, history, popups, coalescing, DND, IPC
    ├── Osd.qml                              # Singleton: OSD state, auto-hide timer, IPC handler
    ├── RegionSelector.qml                   # Singleton: M3 region/window/screen picker state, Hyprland client cache, IPC
    ├── WhichKey.qml                         # Singleton: WhichKey config watcher, navigation stack, key handler, IPC
    └── components/
        ├── ActiveWindow.qml                 # Focused Hyprland toplevel title (auto-hides)
        ├── Background.qml                   # Native WlrLayer.Background wallpaper with crossfade
        ├── BarCorner.qml                    # Concave screen-corner fillet beneath the bar
        ├── Battery.qml                      # Auto-hiding UPower battery chip (charging & low states)
        ├── Clock.qml                        # Clock & date chip (click toggles seconds)
        ├── LockscreenSurface.qml            # Shared two-stage M3 Expressive lockscreen UI
        ├── LockscreenTransitionOverlay.qml  # Glass blur pre-lock/preview entrance transition
        ├── LockscreenView.qml               # Hosts WlSessionLock, pre-lock overlay, and preview PanelWindow
        ├── M3LoadingIndicator.qml           # M3 Expressive 7-shape morphing loading indicator
        ├── M3Pill.qml                       # Reusable M3 tonal pill container with state layer
        ├── Media.qml                        # Auto-hiding MPRIS now-playing chip
        ├── Network.qml                      # Event-driven network status icon chip (hover expands label)
        ├── NotificationButton.qml           # Bar bell chip (LMB: panel, RMB: DND)
        ├── NotificationCard.qml             # Shared M3 card (actions, image, critical style, inline reply)
        ├── NotificationCenter.qml           # Top-center Notification Center drawer
        ├── NotificationPopups.qml           # Top-center toast popup stack (ScriptModel + smooth animations)
        ├── Osd.qml                          # Lower-center click-through M3 Expressive slider OSD overlay
        ├── RegionSelector.qml               # Live multi-monitor rounded cutout & connected button group picker
        ├── Tray.qml                         # Auto-hiding StatusNotifier system tray
        ├── Volume.qml                       # PipeWire volume chip (click mute, scroll ±5%)
        ├── WhichKey.qml                     # M3 Expressive WhichKey chord overlay
        └── Workspaces.qml                   # M3 Expressive connected button group for Hyprland workspaces
```

## Nix / NixOS / Home Manager Installation

This repository is a Nix flake (`x86_64-linux`) exposing:
- `packages.x86_64-linux.default` / `packages.x86_64-linux.mactoshell`
- `nixosModules.default` / `nixosModules.mactoshell`
- `homeManagerModules.default` / `homeManagerModules.mactoshell`

### 1. Add the flake input

```nix
# flake.nix
inputs.mactoshell = {
  # Track main (rolling):
  url = "github:Xitonight/mactoshell";
  # Or pin a tagged release (stable):
  # url = "github:Xitonight/mactoshell/v0.1.0";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

### 2. Enable via NixOS or Home Manager

Both modules share the same `programs.mactoshell` options (including `systemd.enable = true` and `installFonts = true` by default for `roboto` and `material-symbols`, plus optional custom OSD commands):

```nix
# NixOS:        imports = [ inputs.mactoshell.nixosModules.default ];
# Home Manager: imports = [ inputs.mactoshell.homeManagerModules.default ];

programs.mactoshell = {
  enable = true;
  # systemd.enable = true; # runs as systemd user service (auto-restarts on rebuild)
  # installFonts = true;   # installs pkgs.roboto and pkgs.material-symbols

  # Optional: override the commands run by `mactoshell osd volume|brightness ...`
  # osd = {
  #   volumeUp = "pamixer -i 5";
  #   volumeBoostUp = "wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"; # unlocked by triple-tap at 100%
  #   volumeDown = "pamixer -d 5";
  #   volumeMute = "pamixer -t";
  #   volumeGet = ''echo "$(pamixer --get-volume) $(pamixer --get-mute)"'';
  #   brightnessUp = "brightnessctl set +5%";
  #   brightnessDown = "brightnessctl set 5%-";
  #   brightnessGet = "brightnessctl -m | cut -d, -f4 | tr -d '%'";
  # };
};
```

### 3. Hyprland Keybinds

With `systemd.enable = true` (the default), `mactoshell` starts automatically with `graphical-session.target` and restarts on every NixOS / Home Manager rebuild—no `exec-once` needed (if you set `systemd.enable = false`, add `exec-once = mactoshell`).

```ini
# Notifications
bind = SUPER, N, exec, mactoshell notifications smart
bind = SUPER SHIFT, N, exec, mactoshell notifications dnd

# Volume & Brightness OSD
bindel = , XF86AudioRaiseVolume,  exec, mactoshell osd volume up
bindel = , XF86AudioLowerVolume,  exec, mactoshell osd volume down
bindl  = , XF86AudioMute,         exec, mactoshell osd volume mute
bindel = , XF86MonBrightnessUp,   exec, mactoshell osd brightness up
bindel = , XF86MonBrightnessDown, exec, mactoshell osd brightness down
```

### `mactoshell` CLI Reference

```bash
# Lifecycle (delegates to systemd user service when installed)
mactoshell                    # Start the shell (same as `mactoshell start`)
mactoshell stop               # Stop the running instance / service
mactoshell restart            # Restart the service (or background instance)
mactoshell status             # Check service / process status
mactoshell logs               # Follow systemd user service logs (journalctl)

# IPC & Shortcuts
mactoshell ipc show           # Forward any arguments to `quickshell -p <store> ipc`
mactoshell theme reload       # Reload matugen palette
mactoshell notifications smart | toggle | dnd | clear
mactoshell whichkey toggle | open [menuId] | close | reload

# OSD (On-Screen Display)
mactoshell osd volume up | down | mute | show [-- <custom cmd>]
mactoshell osd brightness up | down | show [-- <custom cmd>]
mactoshell osd show --icon volume_up --value 65 --label "65%" [--max 100] [--muted]
mactoshell osd hide

# Region Selector (slurp substitute — Unix-pipeable)
mactoshell region                                  # Output "X,Y WxH" (exit 1 on cancel)
mactoshell region --mode window                    # Start in window snap mode (region | window | screen)
mactoshell region --format gsr                     # Output "WxH+X+Y" for gpu-screen-recorder
grim -g "$(mactoshell region)" - | wl-copy         # Region screenshot to clipboard
gpu-screen-recorder -w region -region "$(mactoshell region --format gsr)" -o out.mp4

# Info
mactoshell path               # Print packaged shell & matugen template paths
mactoshell version            # Print mactoshell & quickshell versions
```

> **Note:** When using the packaged `mactoshell` binary, the `matugen` template is also installed at `share/matugen/colors-quickshell.json` inside the package (run `mactoshell path` to print its exact store path).

## Getting Started (Local Development)

### Using `devenv` (recommended for development)

Enter the dev shell, which provides `quickshell`, `qtdeclarative`, preconfigured `QML_IMPORT_PATH` / `QMLLS_BUILD_DIRS` for QML language server support, and automatic git pre-commit hooks (`nixfmt`, `shfmt`, `qmlformat`):

```bash
devenv shell
qs -p src
```

### Running directly

If `quickshell` (`qs`) is already installed on your system:

```bash
qs -p /path/to/shell/src
```

Quickshell automatically hot-reloads when QML files are edited. Because `NotificationServer` runs with `keepOnReload: true`, existing notifications are kept in history without re-popping as toasts on reload.

> **Note:** Only one `org.freedesktop.Notifications` daemon can own the DBus name at a time. If another daemon (such as `swaync`, `dunst`, or `mako`) is running, stop it before starting this shell (e.g., `pkill swaync`).

## Bar Layout & Interactions

The top bar is organized into three zones:

| Zone | Component | Behavior & Controls |
| --- | --- | --- |
| **Left** | `Workspaces` | M3 Expressive connected button group for workspaces 1–5 (plus occupied up to 9). Active morphs to a pill with a `check` cue; occupied link with tight inner corners; urgent uses high-contrast `error`; empty dots reveal their number on hover. Click to switch; scroll wheel cycles `e-1` / `e+1`. |
| **Left** | `ActiveWindow` | Displays the focused Hyprland window title (elided at 320px). Auto-hides when empty. |
| **Center** | `Clock` | `HH:mm · ddd, d MMM` with accented hour and tabular numerals. Click to toggle seconds (`HH:mm:ss`). |
| **Right** | `Media` | Auto-hiding MPRIS chip with progress sweep and one-shot play/pause & track-change pulse. **LMB:** play/pause, **RMB:** next track. |
| **Right** | `Tray` | Auto-hiding StatusNotifier tray. **LMB:** activate item, **RMB:** open context menu (when available). |
| **Right** | `Volume` | PipeWire default sink volume with spring-driven primary fill (toggleable via IPC), nudge/pop, bucket icon snap, and >100% recoil. **LMB:** toggle mute, **scroll:** ±5% (clamped 0–150%). |
| **Right** | `Network` | Event-driven via `nmcli monitor` (shared singleton, zero polling). Compact icon pill that expands to show connection name on hover. Click to refresh manually. |
| **Right** | `Battery` | Auto-hiding `UPower` battery chip (zero polling) with percentage, charging (`primaryContainer`), and low-battery (`errorContainer`, ≤20%) tonal states. |
| **Right** | `NotificationButton` | Shows bell icon (or `notifications_off` in DND) and unread count badge. **LMB:** toggle Notification Center, **RMB:** toggle DND. |

## Notifications

### Behavior

- **Timeouts:**
  - `Low` urgency defaults to `3500ms` (`Theme.notifLowTimeout`).
  - `Normal` urgency defaults to `5000ms` (`Theme.notifDefaultTimeout`).
  - `Critical` urgency never auto-expires and uses the M3 error border/accent.
  - Explicit `expireTimeout` values are accepted in both seconds (`< 100`) and milliseconds (`>= 100`), capped at `30000ms`.
  - Hovering over a toast or focusing its inline reply pauses auto-expiry.
- **Grouping & Coalescing:**
  - Notifications sharing a synchronous hint (`x-canonical-private-synchronous` or `synchronous`) replace in place inside persistent popup slots without flicker and reset the expiry timer.
  - Subsequent notifications with the same `appName` and non-empty `summary` (e.g., multiple messages from the same chat sender) update the existing card in place and stack their message lines Android-style (showing a count badge, up to 5 visible lines, and `+N earlier` when more arrive).
- **Stack Limit:** Up to `4` toast popups are shown at once (`Theme.notifMaxPopups`).
- **Notification Center Keybinds:** While open (and not focused in an inline reply input): `j`/`k` scroll, `Ctrl+d`/`Ctrl+u` half-page scroll, `d` toggles DND, `c` clears all notifications, and `Esc` closes the panel.

### Testing Notifications

```bash
notify-send "Test" "Hello from Quickshell"
notify-send -u low "Low" "Auto-expires in 3.5s"
notify-send -u critical "Critical" "Stays until dismissed"
notify-send -h string:x-canonical-private-synchronous:volume "Volume" "60%"
```

## IPC Commands

```bash
# List available IPC targets and methods
qs -p src ipc show

# Reload matugen color palette manually
qs -p src ipc call theme reload

# Toggle volume pill primary color fill
qs -p src ipc call theme toggleVolumeFill
qs -p src ipc call theme setVolumeFill false

# Wallpaper (native Background layer)
qs -p src ipc call wallpaper set /path/to/image.png
qs -p src ipc call wallpaper get
qs -p src ipc call wallpaper reload
qs -p src ipc call wallpaper clear

# Lockscreen
qs -p src ipc call lockscreen lock
qs -p src ipc call lockscreen preview              # Safe non-locking preview
qs -p src ipc call lockscreen hidePreview
qs -p src ipc call lockscreen setStage input       # "idle" | "input"
qs -p src ipc call lockscreen toggleLockContainer  # Bare icon vs M3 container
qs -p src ipc call lockscreen toggleClockShift     # Shift/scale clock on Stage 2
qs -p src ipc call lockscreen toggleClockAccent    # on_surface vs primary clock
qs -p src ipc call lockscreen simulateVerify 2000  # Preview loading indicator
qs -p src ipc call lockscreen simulateError        # Preview shake & error state
qs -p src ipc call lockscreen simulateUnlock       # Preview lock_open transition
qs -p src ipc call lockscreen replayTransition     # Replay the glass entrance transition

# OSD
qs -p src ipc call osd display volume_up 65 100 "65%" false
qs -p src ipc call osd hide

# Region Selector
qs -p src ipc call region toggle region            # Preview/toggle overlay ("region" | "window" | "screen")
qs -p src ipc call region setMode window
qs -p src ipc call region cancel

# WhichKey
qs -p src ipc call whichkey toggle
qs -p src ipc call whichkey open power
qs -p src ipc call whichkey close
qs -p src ipc call whichkey reload

# Notifications
qs -p src ipc call notifications smartAction   # Focus reply -> dismiss -> toggle panel
qs -p src ipc call notifications togglePanel   # Open/close Notification Center
qs -p src ipc call notifications toggleDnd     # Suppress popups, keep history
qs -p src ipc call notifications clearAll      # Dismiss all notifications
```

### Suggested Hyprland Keybind

```ini
bind = SUPER, N, exec, qs -p /path/to/shell/src ipc call notifications smartAction
```

`smartAction` closes the Notification Center if open; otherwise, if popups are visible, it focuses an inline reply field (or dismisses the focused/topmost popup); otherwise, it opens the Notification Center. Pressing `Escape` also closes the drawer.

## Dynamic Theming (`matugen`)

`Theme.qml` watches `~/.cache/matugen/quickshell-colors.json` using `FileView { watchChanges: true; printErrors: false }`.

To wire it into your `matugen` config, copy or symlink [`matugen/colors-quickshell.json`](matugen/colors-quickshell.json) into your templates directory and add a template entry targeting `~/.cache/matugen/quickshell-colors.json`:

```toml
[templates.quickshell]
input_path = "~/.config/matugen/templates/colors-quickshell.json"
output_path = "~/.cache/matugen/quickshell-colors.json"
```

When `matugen` writes the file, colors transition smoothly over `320ms` (`Theme.animColor`). Calling `qs ipc call theme reload` is also available if you prefer an explicit post-hook.

## Customization & Notes

- **Tokens & metrics:** Adjust bar height, corner radius, typography sizes, motion durations, notification widths, and timeouts in [`src/Theme.qml`](src/Theme.qml).
- **Qt 6.12 property naming:** Never declare a QML property starting with `on` followed by an uppercase letter (e.g., `onSurface`, `onError`), as Qt 6.12 parses it as a signal handler. `Theme.qml` uses `snake_case` (`on_surface`, `on_error`, etc.) and maps camelCase JSON keys automatically inside `applyPalette()`.
- **Fonts:** Icons use `Material Symbols Rounded` ligature strings (e.g., `"volume_up"`, `"wifi"`, `"notifications"`), not Nerd Font codepoints. After installing or updating system fonts, restart Quickshell rather than relying on hot-reload so fontconfig changes take effect.
- **Wayland layer-shell:** `NotificationPopups.qml` includes a transparent `surfacePad` (`12px`) so rounded borders never clip during resize. Keyboard focus stays `WlrKeyboardFocus.None` except while the Notification Center is open or an inline reply input is focused (`WlrKeyboardFocus.OnDemand`).

## Releases & CI

Releases use [Semantic Versioning](https://semver.org/) git tags (`vMAJOR.MINOR.PATCH`) matching `version` in [`nix/package.nix`](nix/package.nix):

- **Patch (`0.1.x`):** Bug fixes
- **Minor (`0.2.0`):** New features (backwards-compatible `programs.mactoshell` options)
- **Major (`1.0.0+`):** Stable API / breaking changes

### Automated Releases (Release Please)

Releases are automated via [Release Please](https://github.com/googleapis/release-please):

1. Push Conventional Commits (`fix:`, `feat:`, `feat!:`) to `main` as usual.
2. Release Please automatically opens (or updates) a **Release PR** with the calculated version bump, updated `nix/package.nix`, updated `.release-please-manifest.json`, and generated `CHANGELOG.md`.
3. When you are ready to release, **merge the Release PR**. Release Please creates the `vX.Y.Z` tag and publishes the GitHub Release automatically.

### GitHub Actions Workflows

- **[`.github/workflows/ci.yml`](.github/workflows/ci.yml):** Runs `nix flake check` and `nix build` on every push to `main`, every pull request, and manual dispatch.
- **[`.github/workflows/release-please.yml`](.github/workflows/release-please.yml):** Runs after `CI` succeeds on pushes to `main` to manage the Release PR and publish releases when merged.
- **[`.github/workflows/release.yml`](.github/workflows/release.yml):** Kept for manual `v*` tag pushes. Verifies the tag matches `version` in `nix/package.nix`, runs `nix flake check` and `nix build`, and creates a GitHub Release.

## License

Licensed under the [Apache License 2.0](LICENSE).
