# Guide for AI assistants

For an AI assistant helping someone run Profit (Nelogica), or another Windows program, on KDE Plasma Wayland with this
project. Read [README.md](README.md) first. Answer in the user's language; many will write in Portuguese.

If you can't run commands, give them to the user one step at a time and ask for the output.

## Rules

- **Never click, type or send orders in a trading platform**, and don't use `xdotool` or XTest: Plasma opens a permission
  dialog that can block the mouse. The user does every mouse test.
- **Don't delete, recreate or reset the Wine prefix.** It holds the login, layouts and settings.
- **Don't run `wineserver -k` while the program is open.** Ask the user to close it first.
- Ask before closing the program, using `sudo`, or changing system packages, the registry or Plasma settings.
- Ask the user to test when they are not trading.
- Don't ask for passwords, or for screenshots that show account data.
- Don't report it as fixed until the user has dragged the window with a real mouse.
- Don't submit the patches to Wine. See "Status" in the README.

## 1. Check that this is the right fix

    echo "$XDG_SESSION_TYPE $XDG_CURRENT_DESKTOP"                 # expected: wayland KDE
    plasmashell --version                                         # expected: 6.x
    xrandr --listmonitors
    kreadconfig6 --file kwinrc --group Xwayland --key Scale       # highest monitor scale; empty means 1
    /opt/wine-stable/bin/wine --version                           # must be exactly wine-11.0

It probably doesn't apply on GNOME, X11 sessions or other compositors, or if the program doesn't start at all.

For flicker, with the program open and maximized, find the window id with `xwininfo -root -tree | grep -i profit` (the
main window has the version in its title), then sample its geometry without touching the mouse:

    for i in $(seq 20); do xwininfo -id WINDOW_ID | awk '/Absolute|Width|Height/{printf "%s ",$NF} END{print ""}'; sleep .25; done | sort | uniq -c

One line means a stable window. Several lines mean a resize loop, which is what `kwin-workareas.py` addresses.

## 2. Requirements

- **Wine 11.0 exactly.** Follow WineHQ's instructions for the distribution. If the repository has moved on, install the
  11.0 version explicitly (`apt-cache madison winehq-stable` lists what is available). `install.sh` refuses others.
  If another version is installed, ask before replacing it.
- **Debian/Ubuntu packages:** `curl x11-utils x11-xserver-utils python3-gi libkf6config-bin`, and Docker. Package names
  differ on other distributions.
- **Profit itself.** The user must get the installer from Nelogica or their broker. Don't download it from anywhere else.
  Installing it from scratch with `wine-kwin` has not been tested; the tests used an existing prefix.
- **The prefix.** If Profit already runs, find its prefix in the shortcut or launcher (`WINEPREFIX=`). The default is
  `~/.wine`. Before the first run, offer to copy the prefix as a backup, with the program closed.

## 3. Install

    git clone https://github.com/edemir206/wine-kwin-multimonitor-fix.git
    cd wine-kwin-multimonitor-fix
    ./build.sh
    ./install.sh

If the build fails, read `build/out/apt.log`, `configure.log` and `make.log`. `MIRROR=` changes a slow Ubuntu mirror.
Don't work around the checks in `install.sh`: they prevent mixing Wine versions.

## 4. Run

With the program closed, stop the old server of **that prefix only**, then start the program:

    export WINEPREFIX=~/my-prefix
    ~/.local/opt/wine-kwin-fix/bin/wineserver -k
    wine-kwin 'C:\users\USER\AppData\Roaming\Nelogica\Profit\profitchart.exe'

`USER` is the folder name in `$WINEPREFIX/drive_c/users/`. If Profit stays on the splash screen for more than about 30
seconds, before login, with idle CPU, it's the known startup hang: close it and start again.

Offer to change the user's shortcut only after everything below works, and keep a copy of the old one.

## 5. Verify

1. The patched libraries are loaded. Both paths must be under `wine-kwin-fix`:

       grep -hE '/(winex11|win32u)\.so' /proc/$(pgrep -x profitchart.exe | head -1)/maps | awk '{print $6}' | sort -u

2. The work areas are set, with four numbers (x, y, width, height) per monitor: `xprop -root _GTK_WORKAREAS_D0`
3. The sampling command from step 1 prints a single line with the window maximized. That line should match the area of the
   monitor the window is on.
4. **The user** maximizes the window on each monitor, drags it between monitors, and then moves the mouse over buttons
   without clicking to see if the highlight follows the cursor. If they use floating windows, such as Times & Trades,
   they drag one too. They also minimize and restore it from the taskbar: it should disappear once, without a flash.

## 6. If it still fails

| Result | Try |
|---|---|
| Libraries loaded from another path | The shortcut still uses the old Wine, or an old `wineserver` was running. Repeat step 4 |
| Windows open on the wrong monitor | Close the program, `wineserver -k` for that prefix, start again |
| Loop after changing monitors, scale or panels | Restart the program with `wine-kwin` |
| Interface too small or too large | `LogPixels` = 96 × highest scale. Note the old value first |
| Blurry text on a monitor with a lower scale than the highest one | Start with `WINE_SCALE_FILTER=nearest`. Warn that strokes may look uneven on the highest-scale monitors, and let the user compare |
| Drag still wrong | Collect a trace as described in the README |

If nothing helps, `./uninstall.sh` removes the patched copy. Restore the old shortcut if it was changed. Help the user open
an issue with the distribution, Plasma, Wine and program versions, the output of `xrandr --listmonitors` and what each
check returned. Remove user names and account data, and let the user review it before posting.
