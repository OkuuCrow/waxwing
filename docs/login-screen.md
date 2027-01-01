# The Waxwing login screen

You don't need this. Waxwing works from the login screen you already have, like
GDM or SDDM. This one is for people who want it to match.

It runs on [greetd](https://git.sr.ht/~kennylevinsen/greetd), a small program that
checks passwords and starts desktops. The Waxwing part only draws the screen and
passes on what you type.

**It hasn't been used on a real computer yet.** It was tested against a small
stand-in for greetd. A login screen that doesn't start leaves you at a black
screen, so read "If it goes wrong" before you begin.

## Set it up

1. Install `greetd` from your distro. Check that it made a user called `greeter`
   with `id greeter`. On some distros the user is called `_greetd` or `greetd`. Use
   that name in the next steps.

2. Make a folder where it can remember who logged in last:

   ```
   sudo install -d -o greeter -g greeter /var/lib/waxwing-greeter
   ```

3. Keep a copy of greetd's settings, then use ours:

   ```
   sudo cp /etc/greetd/config.toml /etc/greetd/config.toml.old
   sudo cp /usr/local/share/waxwing/greeter/config.toml /etc/greetd/config.toml
   ```

   With a package the file is in `/usr/share/waxwing/greeter/`. If the user isn't
   called `greeter`, change the `user` line.

4. Give it your colours and wallpaper. Do this again when you want it to change:

   ```
   sudo waxwing-greeter copy-look
   ```

5. Switch from your old login screen to greetd. This takes effect after a restart:

   ```
   sudo systemctl disable gdm        # or sddm, lightdm
   sudo systemctl enable greetd
   ```

## If it goes wrong

Press `Ctrl+Alt+F3` for a text login, log in, and go back to your old one:

```
sudo systemctl disable greetd
sudo systemctl enable gdm         # or sddm, lightdm
sudo reboot
```

`journalctl -b -u greetd` usually says what happened.

## What it does

- Shows everybody with a normal account, and every Wayland desktop you have.
  Desktops that only run on X11 aren't listed.
- Remembers who logged in last and with which desktop, in
  `/var/lib/waxwing-greeter/last.json`. Nothing else is saved.
- Asks more than one question if your system does, like a code from your phone.
- Can put the computer to sleep, restart it or shut it down.
- Has no keyboard shortcuts, so nobody can start a program from it.
