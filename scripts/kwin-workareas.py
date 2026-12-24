#!/usr/bin/env python3
"""Publish KWin's real per-monitor maximize area as _GTK_WORKAREAS_D0 on the XWayland root window.

KWin only publishes _NET_WORKAREA, a single area for all monitors. The work area Wine derives from it can
differ by a pixel or so from the size KWin gives maximized windows, and applications that try to correct
the difference end up in a resize loop. Wine prefers _GTK_WORKAREAS_D0 when it exists.

Run it again after changing monitors, scale or panels. Prints x, y, width, height for each monitor.
"""
import ctypes, os, re, subprocess, sys, tempfile
from gi.repository import Gio, GLib

NAME, PATH = "local.WineKWin.WorkAreas", "/areas"
XML = f'<node><interface name="{NAME}"><method name="Put"><arg type="s" direction="in"/></method></interface></node>'
JS = """var r=[];for (const o of workspace.screens){const a=workspace.clientArea(KWin.MaximizeArea,o,workspace.currentDesktop);
r.push([o.name,o.geometry.x,o.geometry.y,a.x,a.y,a.width,a.height].join(" "));}
callDBus("%s","%s","%s","Put",r.join(";"));""" % (NAME, PATH, NAME)

def kwin_areas():
    bus = Gio.bus_get_sync(Gio.BusType.SESSION); loop = GLib.MainLoop(); got = []
    def on_call(_c, _s, _p, _i, _m, params, inv):
        got.append(params.unpack()[0]); inv.return_value(None); loop.quit()
    bus.register_object(PATH, Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], on_call, None, None)
    Gio.bus_own_name_on_connection(bus, NAME, Gio.BusNameOwnerFlags.NONE, None, None)
    call = lambda p, i, m, a=None: bus.call_sync("org.kde.KWin", p, i, m, a, None, 0, 3000, None)
    with tempfile.NamedTemporaryFile("w", suffix=".js") as f:
        f.write(JS); f.flush()
        n = call("/Scripting", "org.kde.kwin.Scripting", "loadScript", GLib.Variant("(ss)", (f.name, NAME))).unpack()[0]
        try:
            call(f"/Scripting/Script{n}", "org.kde.kwin.Script", "run")
            GLib.timeout_add(3000, loop.quit); loop.run()
        finally:
            call("/Scripting", "org.kde.kwin.Scripting", "unloadScript", GLib.Variant("(s)", (NAME,)))
    if not got: raise RuntimeError("no answer from KWin")
    return [(p[0], *map(float, p[1:])) for p in (s.split() for s in got[0].split(";"))]

def x_monitors():
    out = subprocess.run(["xrandr", "--listmonitors"], capture_output=True, text=True, check=True).stdout
    return {m[5]: tuple(map(int, m.groups()[:4])) for m in re.finditer(r"(\d+)/\d+x(\d+)/\d+\+(\d+)\+(\d+)\s+(\S+)", out)}

def main():
    scale = float(subprocess.run(["kreadconfig6", "--file", "kwinrc", "--group", "Xwayland", "--key", "Scale", "--default", "1"],
                                 capture_output=True, text=True).stdout or 1)
    mons, vals = x_monitors(), []
    half_up = lambda v: int(v + 0.5)
    for name, gx, gy, ax, ay, aw, ah in kwin_areas():
        mw, mh, mx, my = mons[name]
        vals += [mx + half_up((ax - gx) * scale), my + half_up((ay - gy) * scale), min(mw, half_up(aw * scale)), min(mh, half_up(ah * scale))]
    X = ctypes.CDLL("libX11.so.6"); P, UL = ctypes.c_void_p, ctypes.c_ulong
    X.XOpenDisplay.restype = P; X.XDefaultRootWindow.restype = UL; X.XDefaultRootWindow.argtypes = [P]
    X.XInternAtom.restype = UL; X.XInternAtom.argtypes = [P, ctypes.c_char_p, ctypes.c_int]
    X.XChangeProperty.argtypes = [P, UL, UL, UL, ctypes.c_int, ctypes.c_int, P, ctypes.c_int]; X.XCloseDisplay.argtypes = [P]
    d = X.XOpenDisplay(None)
    if not d: raise RuntimeError("cannot open DISPLAY")
    X.XChangeProperty(d, X.XDefaultRootWindow(d), X.XInternAtom(d, b"_GTK_WORKAREAS_D0", 0), 6, 32, 0, (ctypes.c_long * len(vals))(*vals), len(vals))
    X.XCloseDisplay(d); print(vals)

if __name__ == "__main__":
    try: main()
    except Exception as e: sys.exit(f"kwin-workareas: {e}")
