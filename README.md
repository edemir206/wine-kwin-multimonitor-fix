# Wine multi-monitor fixes for KWin (KDE Plasma, Wayland)

[Português](README.pt-BR.md)

Patches for **Wine 11.0** and a small helper that fix how Windows programs move and maximize on KDE Plasma Wayland
with several monitors and fractional scaling. Made to run the Brazilian trading platform **Profit** (Nelogica) on Linux.

| Symptom | Cause | Fix |
|---|---|---|
| Maximized window flickers or resizes forever | KWin publishes one work area for all monitors, and Wine derives a slightly different size from the one KWin uses | `scripts/kwin-workareas.py` |
| Maximizing on a secondary monitor sends the window to the primary one | Wine doesn't offset `ptMaxPosition` to the window's monitor | patch 0001 |
| After dragging, clicks land away from the cursor | KWin drops position requests during a drag, and Wine waits forever for the reply | patches 0002, 0003 |
| Window sticks to the cursor, or the program freezes after a drag | The program sees mouse moves during the drag and starts another one inside it; XWayland can miss the button release | patch 0004 |
| Window flashes when minimized from the taskbar | The program plays its own animation before minimizing, and Wine shows the window again meanwhile | patch 0006 |
| Blurry text on a monitor with a lower scale than the others | Wine enlarges the window and KWin shrinks it back, blending pixels both times | patch 0005, [optional](#sharper-text) |

**Using an AI assistant?** Give it this repository's link and ask it to follow [`AGENTS.md`](AGENTS.md).

## Status

Experimental. It works on **one machine**: Ubuntu 26.04, Plasma 6.6.7, three monitors at scales 1 and 1.75, with
Profit 5.0.4.51, a 32-bit Delphi program that draws its own title bar. Other programs, window managers and Wine versions are
untested. Reports are welcome, including "it didn't help".

The patches were written with AI assistance (Claude) and tested by hand. **Please don't submit them to Wine:** the
project reportedly doesn't accept AI-generated code (see its Developer FAQ). Bug reports with your own steps and logs
are a better way to get this fixed there.

## Requirements

- KDE Plasma 6 on Wayland, with programs using Wine's X11 driver
- Wine 11.0 in its own directory, such as WineHQ's `winehq-stable` in `/opt/wine-stable`
- Docker, to build
- `curl`, `xrandr`, `kreadconfig6`, Python 3 with PyGObject (`python3-gi`)
- About 2 GB of disk space

## Install

    ./build.sh       # builds win32u.so and winex11.so in a container; takes a few minutes
    ./install.sh     # copies your Wine to ~/.local/opt/wine-kwin-fix and patches the copy

Your original Wine and your prefixes are not changed. No binaries are provided: build them yourself.
The container uses Ubuntu 24.04. If your system has an older glibc, set `IMAGE` to an older Ubuntu.

## Use

    WINEPREFIX=~/my-prefix wine-kwin 'C:\path\to\program.exe'

- `wineserver` keeps the monitor layout of the previous session. If windows open in the wrong place, close every
  program in that prefix and run `WINEPREFIX=~/my-prefix ~/.local/opt/wine-kwin-fix/bin/wineserver -k`. This kills
  whatever is still running in the prefix.
- Restart the program after changing monitors, scale or panels.
- If programs look too small, set the DPI to 96 × your highest monitor scale, for example 168 for 1.75:

      wine-kwin reg add 'HKCU\Control Panel\Desktop' /v LogPixels /t REG_DWORD /d 168 /f

## Sharper text

If text looks blurry on a monitor with a lower scale than your highest one, set `WINE_SCALE_FILTER=nearest`:

    WINE_SCALE_FILTER=nearest WINEPREFIX=~/my-prefix wine-kwin 'C:\path\to\program.exe'

Wine then repeats pixels instead of blending them, and KWin's reduction nearly restores the original image. On a
scale 1 monitor next to 1.75 ones, the contrast of 1-pixel lines on screen went from 48% to 94%.

It's off by default because on the monitors with the highest scale nothing shrinks the image back: text gets sharp, but
with strokes of uneven thickness. It only affects programs that Wine enlarges, meaning DPI unaware ones with `LogPixels`
above 96. Turning off font smoothing doesn't help, since the blur comes from the scaling.

## Profit (Nelogica)

With Profit already installed in the prefix, and your user name instead of `USER`:

    WINEPREFIX=~/my-prefix wine-kwin 'C:\users\USER\AppData\Roaming\Nelogica\Profit\profitchart.exe'

- With 1.75 as the highest monitor scale, `LogPixels=168` gave the right interface size.
- Text is much sharper on the scale 1 monitor with `WINE_SCALE_FILTER=nearest`. See [Sharper text](#sharper-text).
- Not fixed: Profit sometimes hangs on the splash screen, before login. Close it and open it again.
- Use at your own risk. Try the simulator before trading, and keep another way to reach your broker.

## If it doesn't work

Compare KWin's areas, printed by `python3 scripts/kwin-workareas.py` as x, y, width, height for each monitor, with the
window shown by `xwininfo`. For a trace of a drag:

    WINEDEBUG=+x11drv,+cursor,+timestamp wine-kwin program.exe 2> trace.log

Look for `move_resize_window`, `lost ` and `delaying request`. Traces can contain window titles and paths, so read them
before posting.

## Known limits

- The patches use practical thresholds: 500 ms for a lost reply, 2 px for rounding, 250 ms for the end of a drag,
  5 s for a program to minimize.
- A program that resizes its own window by 1 or 2 px may have that ignored.
- The libraries only work with exactly Wine 11.0.

## Uninstall

    ./uninstall.sh

## License

- `patches/`: LGPL 2.1 or later, like Wine. See [`patches/COPYING.LIB`](patches/COPYING.LIB).
- Everything else: MIT. See [`LICENSE`](LICENSE).

Unofficial project, not affiliated with or endorsed by Nelogica, WineHQ or KDE. Profit is a product of Nelogica and is
not included here. Names are used only to describe compatibility.
