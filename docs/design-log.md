# Design log

What we looked at and what changed, newest first. The rules are in section 3 of
`WAXWING-PROMPT.md`.


## 31 December 2026, really the last one

Jacob wanted icons from the KDE Store too. Adding the shelf was easy. But the bar didn't care about the
icon theme at all: Quickshell reads it once, when it starts. Starting it again would close Settings
in your face. So now the background service finds the icons, the bar asks for the names it needs,
all at once, and a new theme shows right away.

Papirus is about 80,000 files. They get moved instead of copied, which took two seconds here.

## 31 December 2026, last one

Jacob liked all of it except the small things that fall and burn. They were everywhere: wax under
the bar, flames that fly and smoke, loose feathers and sparks around the bird, windows that melt
when you close them. Fun for a minute, tiring for a day. Now each has a switch and they start
off or still. The candles stay, because they tell you something.

**Cursors.** They had to look normal, so: an arrow, a hand, a text bar, and no birds. The only
colours are on the small signs for copy, link and no. Every cursor is drawn at five sizes instead
of being stretched. We looked at each one at 24 pixels on light and dark.

**The KDE Store.** Uploads come from strangers. So a download gets unpacked in a private folder, and
only files that start with "Xcur" are copied. Links have to stay inside the download.

## 31 December 2026, later

The logo, and things for every day.

**The bird.** Jacob asked for a more detailed logo, and then for one that looks natural and turns
around in 3D. So the 3D one came first: a script builds a soft body and lays about 3,300 feathers over it.
Then the logo was made from the same feathers, seen from the side, with the face, candle and
niri's flame drawn by hand. That's why the two match. At 24 pixels feathers turn to mud, so
the small one is a simple head.

**Making it cheap.** Measured here without a graphics card, turning all the time at 12 pictures a second:

| | Shell | Memory |
|---|---|---|
| Not turning | 0.5% of one core | 199 MB |
| As a part of the bar | 4.0% | 200 MB |
| In its own tiny window | 1.3% | 211 MB |

A part of the bar means the whole bar is new each time. In its own window it's a square of 34 by 34
pixels. niri's own view of what it redraws shows only that square.

Changed after trying it:

- Putting a backup back did nothing, because the safety copy used the same folder. There's a test for that now.
- Fireworks were thin lines that nobody would have seen.
- The close-up bird turned around the candle, so its head kept leaving the picture.
- Two candles were on the bar when both the clock and the focus widget showed the timer.

## 31 December 2026

Jacob asked for something more fun to look at. The old design was careful: one
colour, thin lines, short fades. It was easy to read and a bit boring.

What we added comes from the bird, not from other desktops. A waxwing has wing tips
that look dipped in wax, a yellow tail, and lives on berries:

- **The bar is dipped in wax** and drips. Every monitor gets its own drops.
- **The flame flies** from one candle to the next when you switch workspace, and
  the old candle smokes.
- **The bird is alive.** It blinks, hops, nods to music and sleeps.
- **Windows** open and close with one of nine effects. Wax and flames use the
  colours of your wallpaper.
- **Volume is a candle.** Mute blows it out.
- **Berries** are another way to show workspaces, one berry for each window.
- **Colours**: five that go together, made from the wallpaper's accent. Before,
  icons were all the same grey.

Changed after looking at it:

- The first drips had the bar's own colour, and nobody would have noticed them.
- Melting windows ended in thin spikes. Now they're round drops.
- The burning edge was spots all over the window. Now it climbs from the bottom.
- Readings slid to their new value every two seconds, which kept the graphics card
  busy all day. Now only rings and jars do that, and only for a moment.
- Weather keeps still when windows cover it, on battery and in game mode.

**niri or Hyprland?** We thought about switching. niri lets us write a small program
for how each window opens and closes, works out the blur behind panels only once per
wallpaper, and already has the strip that everything here is built around. Hyprland has
more effects ready to use, but its config moved to Lua this year and the old kind stopped
working in 0.57, so half of Waxwing would have to be written again. We didn't measure
which one is faster, because that needs a real graphics card.

Still to do:

- Look at the animations on a real screen. Here they ran without a graphics card, so
  we only know each frame looks right, not how fast it feels.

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

- **The desktop clock** was white text on the wallpaper, and you couldn't read it on
  a bright photo. It's on a card now.
- **Hidden bar widgets** left a gap.
- **Drawing on pictures**: undo didn't bring back a cropped picture, and arrows moved
  when you drew the next thing.
- **Recording** kept going after you stopped it, until something on the screen moved.

Kept on purpose:

- One strong colour, and only on small things: the lit candle, the line under a tab,
  sliders, today.
- Panels hang from the bar with square corners at the top. Dialogs are round all over.
- No blur, no gradients, no glow. Blur can be turned on.

Still to do:

- Nobody who didn't work on it has used it yet. Do that before changing more.
- Look at it on a real screen. Screenshots don't show how animations feel.
