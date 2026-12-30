# Design log

What we looked at and what changed, newest first. The rules are in section 3 of
`WAXWING-PROMPT.md`.

## 30 December 2026

Every screen was opened in niri 26.12 and looked at, in dark and light, with six
photos and one picture that's half black and half white. Also at 1366x768, with
text at 150% and 200%, and with the bar at the bottom.

Changed because of it:

- **Panel shadows** looked like steps on a light wallpaper. Now they're one soft
  shadow, and everything that floats shares it (`parts/Shadow.qml`).
- **Text on the active colour** was always black, also on dark red. QML thinks a
  name like `onTip` is a signal. It's called `tipInk` now.
- **Cut off numbers.** "10..." instead of "100%" with big text, and "RAM" running
  into its number. Widths now grow with the text.
- **Moving things on the bar** covered the widgets with cut off names. Now you see
  the widgets themselves, with a small cross on each.
- **Power profiles** showed up on computers that don't have them.
- **System panel**: reading and writing are next to each other now, and so are
  download and upload.

Kept on purpose:

- One strong colour, and only on small things: the lit candle, the line under a tab,
  sliders, today.
- Panels hang from the bar with square corners at the top. Dialogs are round all over.
- No blur, no gradients, no glow. Blur can be turned on.

Still to do:

- Nobody who didn't work on it has used it yet. Do that before changing more.
- Look at it on a real screen. Screenshots don't show how animations feel.
