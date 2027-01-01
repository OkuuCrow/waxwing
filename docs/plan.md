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
  licence I could check. The default is an autumn path by the5heepdev. The
  prompt said to ask, so if you have a berry photo, put it in `data/wallpapers`,
  add it to `credits.json`, and change the file name in `standard` in `crates/waxwingd/src/wallpaper.rs`.
- **It isn't quiet anymore.** The prompt asked for one colour on small things and
  short animations. Jacob wanted it to be more fun, so since 0.3 the bar drips, things
  bounce and icons have colours. Since 0.5 the drips and moving flames are off at first. The look
  called Quiet goes back even further.
- **Still niri, not Hyprland.** We looked at it again for 0.3. See the design log.
- **The logo isn't only the four files from the prompt anymore.** It was drawn again for 0.4 with
  real feathers, and there's a 3D one.
- **The 3D bird isn't live 3D.** It's 96 pictures made ahead of time. Real 3D would need QtQuick3D,
  which is a big extra package and keeps the graphics card awake for one small bird.
- **Other programs do some of the work.** Night light
  uses `gammastep`, the clipboard uses `wl-clipboard`, and the dancing bars use `cava`.
- **No currency conversion.** It needs a server, and nothing in Waxwing
  goes online unless you turn it on.
- **The charge limit has no number.** UPower only lets us turn the laptop's own
  limit on or off, which is around 80%. Anything else needs root.
- **Saved workspaces only know the apps.** Not the file or page that was open.
- **The updates widget never installs by itself.** It opens a terminal with the command.
- **Phone, drives and recording use other programs**: KDE Connect, udisks2 and
  wf-recorder.

## Not built yet

Everything the prompt marked "soon after" is here now. These are left:

- a shared clipboard between computers
- translating text from the screen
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
