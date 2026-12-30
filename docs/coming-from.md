# Coming from Waybar, GNOME or KDE

## From Waybar (or your own niri setup)

Waxwing has its own session and its own folder. Your `~/.config/niri` and
`~/.config/waybar` stay exactly as they are, and you can still log in to plain
niri whenever you want.

- **Your scripts work.** Waybar's `custom/` modules that print text or JSON can
  go straight on the bar. See [customize.md](customize.md#show-what-a-script-prints).
- **Your shortcuts and rules** go in `~/.config/waxwing/niri/user.kdl`. It's
  normal niri config, it's read last, and Waxwing never writes to it.
- **CSS doesn't carry over.** There are settings and design tokens instead.
- Turn off your own mako, swayidle, swaylock, waybar and wallpaper programs in
  Waxwing. It does those jobs, and two notification programs can't run at once.

## From GNOME

| GNOME | Waxwing |
|---|---|
| Tap Super for the overview | The same on niri 26.12. `Super+O` on older ones. |
| Dash | Pinned apps in the middle of the bar |
| Workspaces side by side | Workspaces above and below, windows side by side |
| Extensions | Settings first, then plugins |
| Tweaks | Settings |

Files, Settings portals and dark mode for GNOME apps keep working. GNOME
Shell extensions don't.

## From KDE Plasma

| Plasma | Waxwing |
|---|---|
| KRunner, `Alt+Space` | Launcher, `Super+Space` |
| Panel edit mode | Right click the bar, "Move things around" |
| Window rules | Settings, Windows, "Rules" |
| Klipper | `Super+Y` |
| Minimize | There isn't one in niri. Use another workspace, or the scratchpad: `Super+Shift+`` ` `` to put a window away, `Super+`` ` `` to get it back. |
| Desktop icons | There aren't any |

Qt apps get your colours through qt6ct. Turn that on in Settings, App colours.

## Things niri does differently

- Windows don't overlap unless they float.
- There's no minimize and no desktop to put icons on.
- Older X11 apps need `xwayland-satellite`. `waxwing doctor` checks for it.
