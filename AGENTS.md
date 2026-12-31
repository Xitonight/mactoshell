# AGENTS.md

Repository orientation guide for AI agents working on this Quickshell desktop shell.

## Overview

- **Stack:** Quickshell `0.3.2`, Qt `6.12` QML, Hyprland, `matugen` dynamic theming, `devenv` (`devenv.nix`).
- **Design System:** Google Material Design 3 (M3) tonal surfaces, `Roboto` UI typography, `Google Sans Flex` lockscreen display typography, `Material Symbols Rounded` ligature icons, full-width solid top bar, top-center notifications.
- **External Configs (outside repo):**
  - Matugen templates & config: `~/.mactoflake/modules/desktop/matugen/source/` (symlinked to `~/.config/matugen`).
  - System fonts: `~/.mactoflake/modules/system/fonts.nix`.

## Design Guidelines (Material Design 3)

- **Always consult [`https://m3.material.io`](https://m3.material.io)** when designing anything new or redesigning any part of the shell—specifically check the relevant component anatomy, [motion specs](https://m3.material.io/styles/motion/overview/specs), [typography](https://m3.material.io/styles/typography/overview), color roles, and shape tokens so new UI matches Material 3 Expressive standards accurately.

## Directory Layout

```text
.
├── devenv.nix / devenv.yaml / devenv.lock   # Local dev shell (quickshell + qtdeclarative)
├── matugen/
│   └── colors-quickshell.json               # Source copy of the matugen M3 color template
└── src/
    ├── shell.qml                            # Entry point: Bar + NotificationPopups + NotificationCenter
    ├── Bar.qml                              # Full-width solid M3 top bar (left/center/right layout)
    ├── Theme.qml                            # Singleton: M3 color tokens, typography, metrics, live matugen FileView
    ├── Time.qml                             # Singleton: SystemClock formatting (HH:mm, HH:mm:ss, ddd, d MMM)
    ├── Notifications.qml                    # Singleton: NotificationServer, history, popups, coalescing, DND, IPC
    └── components/
        ├── ActiveWindow.qml                 # Focused Hyprland toplevel title (auto-hides)
        ├── Clock.qml                        # Clock & date chip (click toggles seconds)
        ├── M3Pill.qml                       # Reusable M3 tonal pill container with state layer
        ├── Media.qml                        # Auto-hiding MPRIS now-playing chip
        ├── Network.qml                      # nmcli network status icon chip
        ├── NotificationButton.qml           # Bar bell chip (LMB: panel, RMB: DND)
        ├── NotificationCard.qml             # Shared M3 card (actions, image, critical style, inline reply)
        ├── NotificationCenter.qml           # Top-center Notification Center drawer
        ├── NotificationPopups.qml           # Top-center toast popup stack (ScriptModel + smooth animations)
        ├── Tray.qml                         # Auto-hiding StatusNotifier system tray
        ├── Volume.qml                       # PipeWire volume chip (click mute, scroll ±5%)
        └── Workspaces.qml                   # Hyprland workspace pill indicators (click/scroll)
```

## Key Conventions & Gotchas

1. **Qt 6.12 property naming (`on<Upper>` collision):**
   - Never declare a QML property starting with `on` followed by an uppercase letter (e.g. `onError`, `onSurface`). Qt 6.12 parses it as a signal handler and fails with `Cannot assign a value to a signal`.
   - Use snake_case in `Theme.qml` (`on_background`, `on_surface`, `on_surface_variant`, `on_primary`, `on_primary_container`, `on_secondary`, `on_secondary_container`, `on_tertiary`, `on_tertiary_container`, `on_error`, `on_error_container`). `Theme.applyPalette()` maps camelCase JSON keys from `matugen` automatically.

2. **Live `matugen` theme reloading:**
   - `Theme.qml` watches `~/.cache/matugen/quickshell-colors.json` via `FileView { watchChanges: true; printErrors: false }`.
   - Wallpaper changes update colors automatically without requiring `quickshell` globally in `PATH`. `qs ipc call theme reload` is also exposed as an optional hook.

3. **Icons (`Material Symbols Rounded`):**
   - Icons use OpenType ligature strings (e.g. `"volume_up"`, `"wifi"`, `"notifications"`, `"play_arrow"`, `"close"`, `"send"`), not Nerd Font codepoints.
   - If new system fonts are installed via Nix, Quickshell must be **restarted** (not just hot-reloaded) to pick up the updated fontconfig cache.

4. **Notifications (`Quickshell.Services.Notifications`):**
   - `NotificationServer` runs with `keepOnReload: true`. Check `notification.lastGeneration` so carried-over notifications stay in `history` without re-popping as toasts on hot-reload.
   - `Notification.expireTimeout` is handled in **both** milliseconds (`>= 100`) and seconds (`< 100`), capped at `30000ms`. `Critical` urgency never auto-expires.
   - Only one `org.freedesktop.Notifications` daemon can own DBus at a time. Stop `swaync` (`pkill swaync`) if testing notifications.
   - Synchronous-hint notifications (`x-canonical-private-synchronous`, `synchronous`) replace in place in `Notifications.qml`. Non-sync notifications sharing `appName + summary` stack Android-style in `Notifications.groupedMessages` (rendered by `NotificationCard.qml` with a count badge and up to 5 visible lines).

5. **Wayland Layer-Shell popups:**
   - Keep a small transparent `surfacePad` around `NotificationPopups.qml` so rounded card borders never clip against the Wayland surface edge during resize.
   - `WlrLayershell.keyboardFocus` stays `WlrKeyboardFocus.None` normally and switches to `WlrKeyboardFocus.OnDemand` only while the Notification Center is open or an inline reply input is focused.

## IPC Commands

```bash
qs -p src ipc show
qs -p src ipc call theme reload
qs -p src ipc call notifications smartAction   # Super + N: focus reply -> dismiss -> toggle panel
qs -p src ipc call notifications togglePanel
qs -p src ipc call notifications toggleDnd     # Suppresses popups, keeps history
qs -p src ipc call notifications clearAll
```

## Documentation

- **Keep [`README.md`](README.md) up to date:** Whenever you add, remove, or change user-facing features, components, bar interactions, IPC commands, theming configuration, dependencies, or directory layout, update `README.md` in the same change so it stays accurate.

## Running & Verifying

```bash
# Run the shell (hot-reloads automatically on QML edits)
qs -p /home/xitonight/projects/active/shell/src

# Test notifications
notify-send "Test" "Hello from Quickshell"
notify-send -u low "Low" "Auto-expires in 3.5s"
notify-send -u critical "Critical" "Stays until dismissed"
notify-send -h string:x-canonical-private-synchronous:volume "Volume" "60%"
```
