# Plan, risks and what's different from the prompt

`WAXWING-PROMPT.md` is what this was built from. This page says where the real
thing is different, and why.

## Choices that differ

- **No `niri-ipc` crate.** It changes with every niri release, and one unknown
  field would stop the whole daemon. The daemon reads niri's JSON directly and
  skips what it doesn't know. A recording from niri 26.12 is in the tests.
- **The scratchpad workspace isn't there all the time.** A fixed named workspace
  became the first one, so you logged in to it. Now it's made when you first
  use the scratchpad and goes away when it's empty. You can still scroll to it with
  the keyboard, but the bar doesn't show it.
- **The default wallpaper isn't rowan berries.** I couldn't find a photo with a
  licence I could check. The default is snowy pines by Jan Makovecki. The
  prompt said to ask, so if you have a berry photo, put it in `data/wallpapers`,
  add it to `credits.json`, and change the file name in `standard` in `crates/waxwingd/src/wallpaper.rs`.
- **Other programs do some of the work.** Wallpapers use `awww` or `swaybg`,
  night light uses `gammastep`, and the clipboard uses `wl-clipboard`.
- **No currency conversion.** It needs a server, and nothing in Waxwing
  goes online unless you turn it on.
- **There's no battery hook.** The other hooks from the prompt are there.

## Not built yet

These were marked "soon after" or "later" in the prompt:

- the login screen (greetd)
- drawing on screenshots, screen recording, copying text from pictures
- saving and reopening a group of windows
- an updates widget, phone link, removable drives, quick notes, on-screen keyboard
- hotspot, Wi-Fi QR codes, battery charge limit
- game mode, picture-in-picture memory
- desktop widgets
- translations. All text goes through `qsTr()`, so it's ready for them, but
  there are no language files and nothing loads them.

## Risks

| Risk | What helps |
|---|---|
| Quickshell has to match the exact Qt version it was built with | Packages depend on it, and `waxwing doctor` checks that it starts |
| The lock screen is the part that must never fail | It's a separate program. If it crashes, niri keeps the screen covered, and it's started again |
| A wrong PAM file could lock you out | `waxwing lock` refuses when there's no PAM file |
| NVIDIA cards can use a lot of memory with niri | A driver profile is in `session/nvidia` |
| niri changes its config between versions | Newer parts are only written when niri is new enough, and `niri validate` checks everything first |
