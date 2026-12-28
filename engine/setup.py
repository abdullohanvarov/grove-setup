#!/usr/bin/env python3
"""Grove Setup engine.
  setup.py apply [--theme Dune] [--parts look,panel,...]   (all parts when left out)
  setup.py undo          puts back what was there before the first apply
  setup.py info          prints what this computer supports, as JSON
Progress goes to ~/.cache/grove-setup/status.json, which the window reads."""
from concurrent.futures import ThreadPoolExecutor
import argparse, glob, hashlib, json, os, re, shutil, signal, subprocess, sys, time

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA, HOME = HERE + "/data", os.path.expanduser("~")
CFG = os.environ.get("XDG_CONFIG_HOME") or HOME + "/.config"
SHARE = os.environ.get("XDG_DATA_HOME") or HOME + "/.local/share"
CACHE = os.environ.get("XDG_CACHE_HOME") or HOME + "/.cache"
BIN, STATE = HOME + "/.local/bin", CACHE + "/grove-setup"
BACKUP, THEMES = SHARE + "/grove-setup-backup", SHARE + "/desktop-themes"
PARTS = ["look", "panel", "controls", "search", "media", "motion", "keys", "dolphin", "grub", "plymouth", "sddm"]
SYSTEM = ["grub", "plymouth", "sddm"]
NAMES = ["Dune", "Grove", "Frost", "Ember", "Bloom", "Ink"]
CONFIGS = ["plasma-org.kde.plasma.desktop-appletsrc", "plasmashellrc", "plasmarc", "kwinrc", "kdeglobals", "kglobalshortcutsrc",
           "dolphinrc", "kscreenlockerrc", "kdedefaults", "gtk-3.0/settings.ini", "gtk-4.0/settings.ini"]
notes, made = [], []

def run(*a, timeout=60, **k):
    try: return subprocess.run(a, capture_output=True, text=True, timeout=timeout, **k)
    except (OSError, subprocess.TimeoutExpired) as e: return subprocess.CompletedProcess(a, 127, "", str(e))
def note(t):
    if t not in notes: notes.append(t); print("note:", t)
def status(text, at=0, of=1, done=False, error=""):
    os.makedirs(STATE, exist_ok=True); tmp = STATE + "/status.tmp"
    with open(tmp, "w") as f: json.dump({"text": text, "at": at, "of": of, "done": done, "error": error, "notes": notes}, f)
    os.replace(tmp, STATE + "/status.json"); print(f"[{at}/{of}] {text}", flush=True)
def conf(file, *path, **kv):
    for k, v in kv.items():
        a = ["kwriteconfig6", "--file", f"{CFG}/{file}"]
        for g in path: a += ["--group", g]
        run(*a, "--key", k, *(["--type", "bool"] if v in ("true", "false") else []), str(v))
def track(p):
    """Remember a file or folder this app creates, so undo can remove it (or bring the old one back)."""
    log = BACKUP + "/created"
    old = open(log).read().split("\n") if os.path.exists(log) else []
    if p in old: return p
    if os.path.lexists(p):
        dst = BACKUP + "/files" + p
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copytree(p, dst, symlinks=True) if os.path.isdir(p) and not os.path.islink(p) else shutil.copy2(p, dst, follow_symlinks=False)
    with open(log, "a") as f: f.write(p + "\n")
    return p
def put(src, dst):
    track(dst); os.makedirs(os.path.dirname(dst), exist_ok=True)
    if os.path.isdir(src): shutil.copytree(src, dst, symlinks=True, dirs_exist_ok=True)
    else: shutil.copy2(src, dst)
def write(dst, text, mode=0o644):
    track(dst); os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, "w") as f: f.write(text)
    os.chmod(dst, mode)
def tool(name):
    for p in [shutil.which(name)] + glob.glob("/usr/lib/*/libexec/" + name) + glob.glob("/usr/lib*/libexec/" + name) + glob.glob("/usr/lib*/" + name) + ["/usr/libexec/" + name]:
        if p and os.path.exists(p): return p
def plasma():
    m = re.search(r"plasmashell (\d+)\.(\d+)", run("plasmashell", "--version").stdout); return (int(m[1]), int(m[2])) if m else (0, 0)

# ---- the running desktop
def bus(*a): return run("gdbus", "call", "--session", *a, timeout=20)
def shell_up(): return "true" in bus("-d", "org.freedesktop.DBus", "-o", "/org/freedesktop/DBus", "-m", "org.freedesktop.DBus.NameHasOwner", "org.kde.plasmashell").stdout
def by_systemd(): return run("systemctl", "--user", "is-enabled", "plasma-plasmashell.service").returncode == 0 or run("systemctl", "--user", "is-active", "plasma-plasmashell.service").returncode == 0
def stop_shell():
    global SYSTEMD
    SYSTEMD = by_systemd()
    if SYSTEMD: run("systemctl", "--user", "stop", "plasma-plasmashell.service")
    elif shell_up(): run("kquitapp6", "plasmashell")
    for _ in range(50):
        if not shell_up(): return
        time.sleep(.1)
def start_shell():
    if SYSTEMD:
        run("systemctl", "--user", "reset-failed", "plasma-plasmashell.service"); run("systemctl", "--user", "start", "plasma-plasmashell.service")
    else: subprocess.Popen(["plasmashell", "--no-respawn"], start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(150):
        if bus("-d", "org.kde.plasmashell", "-o", "/PlasmaShell", "-m", "org.kde.PlasmaShell.evaluateScript", "print(1)").returncode == 0: return True
        time.sleep(.2)
    return False
def script(js):
    r = bus("-d", "org.kde.plasmashell", "-o", "/PlasmaShell", "-m", "org.kde.PlasmaShell.evaluateScript", js)
    if r.returncode or "Error" in r.stdout: raise RuntimeError("Plasma refused the panel layout: " + (r.stderr or r.stdout)[:300])
    return r.stdout
def key(component, action, *codes, friendly=""):
    a = ["busctl", "--user", "call", "org.kde.kglobalaccel", "/kglobalaccel", "org.kde.KGlobalAccel", "setForeignShortcutKeys", "asa(ai)", "4", component, action, friendly, "", str(len(codes))]
    for c in codes: a += ["4", str(c), "0", "0", "0"]
    return run(*a).returncode == 0
META, SHIFT, CTRL, ALT = 0x10000000, 0x02000000, 0x04000000, 0x08000000
LEFT, UP, RIGHT, DOWN = 0x01000012, 0x01000013, 0x01000014, 0x01000015

def works(widget):
    """Loads a widget invisibly to see whether this Plasma version has everything it needs."""
    if not shutil.which("dbus-run-session"): return True
    # an own message bus, or the open Grove Setup window would show the widget instead
    p = subprocess.Popen(["dbus-run-session", "--", "plasmawindowed", widget], stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True, errors="replace",
                         start_new_session=True, env=dict(os.environ, QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software"))
    try: out = p.communicate(timeout=5)[1]
    except subprocess.TimeoutExpired: os.killpg(p.pid, signal.SIGTERM); out = p.communicate()[1]
    bad = [l for l in out.splitlines() if "error when loading applet" in l and widget in l]
    if bad: print(widget, bad[0])
    return not bad

# ---- parts
def backup():
    if os.path.exists(BACKUP + "/ready"): return
    os.makedirs(BACKUP + "/config", exist_ok=True)
    for c in CONFIGS:
        s, d = f"{CFG}/{c}", f"{BACKUP}/config/{c}"
        os.makedirs(os.path.dirname(d), exist_ok=True)
        if os.path.isdir(s): shutil.copytree(s, d, dirs_exist_ok=True)
        elif os.path.exists(s): shutil.copy2(s, d)
    p = SHARE + "/user-places.xbel"
    if os.path.exists(p): shutil.copy2(p, BACKUP + "/user-places.xbel")
    open(BACKUP + "/ready", "w").close()

def install_themes(theme):
    for t in NAMES: put(f"{DATA}/themes/{t}", f"{THEMES}/{t}")
    icons = SHARE + "/icons"
    for p in ("Papirus", "Papirus-Dark"):
        if not os.path.exists(f"{icons}/{p}") and not os.path.exists(f"/usr/share/icons/{p}"): put(f"{DATA}/icons/{p}", f"{icons}/{p}")
    if not run("fc-list", "Noto Sans:style=Regular").stdout.strip():
        put(DATA + "/fonts", SHARE + "/fonts/grove-noto"); run("fc-cache", "-f", SHARE + "/fonts")
    write(BIN + "/desktop-theme", open(DATA + "/desktop-theme").read(), 0o755)

def use_theme(theme):
    t = f"{THEMES}/{theme}"
    put(t + "/theme", f"{SHARE}/plasma/desktoptheme/{theme}"); put(t + "/icons", f"{SHARE}/icons/{theme}"); put(f"{t}/{theme}.colors", f"{SHARE}/color-schemes/{theme}.colors")
    w = f"{SHARE}/wallpapers/{theme}"
    put(t + "/wallpaper.png", w + "/contents/images/1920x1080.png")
    write(w + "/metadata.json", json.dumps({"KPlugin": {"Id": theme, "Name": theme, "License": "CC0-1.0"}}))
    conf("plasmarc", "Theme", name=theme)
    img = f"file://{w}/contents/images/1920x1080.png"
    conf("kscreenlockerrc", "Greeter", "Wallpaper", "org.kde.image", "General", Image=img, PreviewImage=img)

def dock_override(theme):
    """The dock look is one changed file on top of Plasma's own dock; only used when that file is the version it was made for."""
    stock = "/usr/share/plasma/plasmoids/org.kde.plasma.taskmanager"; f = stock + "/contents/ui/Task.qml"
    if not os.path.exists(f) or hashlib.sha256(open(f, "rb").read()).hexdigest() != open(DATA + "/task-stock.sha256").read().strip():
        note("This Plasma version has a different dock inside, so the dock uses Plasma's own hover and running marks."); return
    d = SHARE + "/plasma/plasmoids/org.kde.plasma.taskmanager"
    put(stock, d); shutil.copy2(f"{THEMES}/{theme}/Task.qml", d + "/contents/ui/Task.qml")

def app(*names):
    for n in names:
        for d in [SHARE + "/applications", "/var/lib/flatpak/exports/share/applications", "/var/lib/snapd/desktop/applications", "/usr/local/share/applications", "/usr/share/applications"]:
            if os.path.exists(f"{d}/{n}.desktop"): return f"applications:{n}.desktop"

def panels(parts, theme):
    all_ = ("spaces", "window", "clock", "balance", "controls", "search", "media")
    with ThreadPoolExecutor(4) as pool: good = dict(zip(all_, pool.map(lambda w: works("org.grove." + w), all_)))
    ok = good.get
    want = {"controls": "Control center", "search": "Search", "media": "Media player"}
    base = [w for w in ("spaces", "window", "clock", "balance") if ok(w)]
    extra = {w for w in want if w in parts and ok(w)}
    for w in want:
        if w in parts and w not in extra: note(f"{want[w]} can't run on this Plasma version, so the standard one is used.")
    order = [("org.grove.spaces", {}) if "spaces" in base else ("org.kde.plasma.pager", {}),
             ("org.grove.window", {}) if "window" in base else None, ("space", {})]
    if "media" in extra and "balance" in base: order.append(("org.grove.balance", {}))
    order += [("gap", {}), ("org.grove.clock", {"key": "Meta+Shift+C"}) if "clock" in base else ("org.kde.plasma.digitalclock", {}), ("gap", {})]
    if "media" in extra: order.append(("org.grove.media", {}))
    order += [("space", {}), ("org.kde.plasma.systemtray", {})]
    order.append(("org.grove.search", {}) if "search" in extra else ("org.kde.plasma.kickoff", {}))
    if "controls" in extra: order.append(("org.grove.controls", {"key": "Meta+X"}))
    launch = [a for a in (app("firefox-esr", "firefox", "org.mozilla.firefox", "firefox_firefox", "google-chrome", "chromium"), app("org.kde.dolphin"),
              app("com.microsoft.VSCode", "code", "code_code"), app("org.kde.kate"), app("org.kde.discover"), app("org.kde.konsole"), app("systemsettings"),
              app("org.telegram.desktop", "telegram-desktop_telegram-desktop"), app("spotify", "com.spotify.Client", "spotify_spotify")) if a]
    # the control center shows these itself; without it the tray keeps them
    tray = ["org.kde.plasma.notifications", "org.kde.plasma.clipboard", "org.kde.plasma.devicenotifier", "org.kde.plasma.keyboardlayout",
            "org.kde.plasma.cameraindicator", "org.kde.plasma.manage-inputmethod", "org.kde.kdeconnect"]
    known = tray + ["org.kde.plasma." + x for x in ("battery", "keyboardindicator", "brightness", "printmanager", "volume", "mediacontroller", "vault", "bluetooth", "networkmanagement")] + ["org.kde.kscreen", "org.kde.kupapplet"]
    js = "const order=%s, launch=%s, tray=%s, known=%s, own=%s;" % tuple(map(json.dumps, ([o for o in order if o], launch, tray, known, "controls" in extra))) + r"""
panels().forEach(p => p.remove());
const top = new Panel; top.location = "top"; top.height = 40; top.floating = false; top.hiding = "none"; top.lengthMode = "fill";
for (const [name, o] of order) {
  const w = top.addWidget(name === "space" || name === "gap" ? "org.kde.plasma.panelspacer" : name);
  if (!w) { print("missing " + name); continue }
  if (name === "gap") { w.currentConfigGroup = ["General"]; w.writeConfig("expanding", false); w.writeConfig("length", 24) }
  if (o.key) w.globalShortcut = o.key;
  if (name === "org.kde.plasma.systemtray" && own) {
    const t = desktopById(w.readConfig("SystrayContainmentId"));
    if (t) { t.currentConfigGroup = ["General"]; t.writeConfig("extraItems", tray); t.writeConfig("knownItems", known); t.writeConfig("hiddenItems", tray); t.reloadConfig() }
  }
}
const dock = new Panel; dock.location = "bottom"; dock.height = 68; dock.floating = true; dock.lengthMode = "fit"; dock.alignment = "center"; dock.hiding = "dodgewindows"; dock.opacity = "opaque";
const tasks = dock.addWidget("org.kde.plasma.icontasks"); tasks.currentConfigGroup = ["General"];
for (const [k, v] of [["launchers", launch], ["iconSpacing", 0], ["maxStripes", 1], ["highlightWindows", false]]) tasks.writeConfig(k, v);
dock.addWidget("org.kde.plasma.trash");
"""
    for l in re.findall(r"missing (\S+)", script(js)): note(f"The widget {l} is not installed on this computer.")
    if desktops() < 3:
        with open(BACKUP + "/desktops", "w") as f: f.write(str(desktops()))
        for i in range(desktops(), 3): bus("-d", VD[0], "-o", VD[1], "-m", VD[2] + ".createDesktop", str(i), f"Desktop {i + 1}")
VD = ("org.kde.KWin", "/VirtualDesktopManager", "org.kde.KWin.VirtualDesktopManager")
def vd(what): return bus("-d", VD[0], "-o", VD[1], "-m", "org.freedesktop.DBus.Properties.Get", VD[2], what).stdout

def desktops():
    m = re.search(r"uint32 (\d+)", vd("count")); return int(m[1]) if m else 9

def wallpaper(theme):
    img = json.dumps(f"file://{SHARE}/wallpapers/{theme}/contents/images/1920x1080.png")
    script(f'desktops().forEach(d => {{ d.wallpaperPlugin = "org.kde.image"; d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"]; d.writeConfig("Image", {img}); d.reloadConfig() }})')

def search_files(theme):
    if run("/usr/bin/python3", "-c", "import dbus, gi").returncode: note("Search finds apps but not files: the packages python3-dbus and python3-gi are missing."); 
    else:
        write(BIN + "/grove-files", open(DATA + "/finder/grove-files").read(), 0o755)
        write(SHARE + "/dbus-1/services/org.grove.files.service", f"[D-BUS Service]\nName=org.grove.files\nExec={BIN}/grove-files\n")
        put(DATA + "/finder/org.grove.files.desktop", SHARE + "/krunner/dbusplugins/org.grove.files.desktop")
        bus("-d", "org.freedesktop.DBus", "-o", "/org/freedesktop/DBus", "-m", "org.freedesktop.DBus.ReloadConfig")
def search_keys():
    # KRunner would answer the same keys, so it is switched off
    if by_systemd():
        track(CFG + "/systemd/user/plasma-krunner.service"); run("systemctl", "--user", "mask", "--now", "plasma-krunner.service")
    key("org.kde.krunner.desktop", "_launch", friendly="KRunner"); key("org.kde.krunner.desktop", "RunClipboard", friendly="KRunner")
    key("plasmashell", "activate application launcher", 16777250, 150994992, 134217760, 150994993, 16777362, friendly="plasmashell")

def kwin(name, on):
    conf("kwinrc", "Plugins", **{name + "Enabled": "true" if on else "false"})
def effect(name, on): bus("-d", "org.kde.KWin", "-o", "/Effects", "-m", "org.kde.kwin.Effects." + ("loadEffect" if on else "unloadEffect"), name)
def reconfigure(): bus("-d", "org.kde.KWin", "-o", "/KWin", "-m", "org.kde.KWin.reconfigure")
ON, OFF = ["fastsquash", "fastmaximize", "groveglide"], ["blur", "contrast", "fadingpopups", "slidingpopups", "maximize", "squash", "windowaperture"]
def motion():
    for e in ON: put(f"{DATA}/kwin/{e}", f"{SHARE}/kwin/effects/{e}"); kwin(e, True)
    for e in OFF: kwin(e, False)
    conf("kwinrc", "Effect-scale", Duration=200, InScale=0.92, OutScale=0.95); conf("kwinrc", "TabBox", HighlightWindows="false")
    conf("kdeglobals", "KDE", AnimationDurationFactor=0.7)
    reconfigure(); [effect(e, False) for e in OFF]; [effect(e, True) for e in ON]
def kscript(m, *a): return bus("-d", "org.kde.KWin", "-o", "/Scripting", "-m", "org.kde.kwin.Scripting." + m, *a).stdout
def keys():
    put(DATA + "/kwin/windowsnap", SHARE + "/kwin/scripts/windowsnap"); kwin("windowsnap", True); kwin("minimizeall", True); conf("kwinrc", "Tiling", padding=4)
    reconfigure(); bus("-d", "org.kde.KWin", "-o", "/Scripting", "-m", "org.kde.kwin.Scripting.start"); time.sleep(.5)
    if "true" not in kscript("isScriptLoaded", "windowsnap"):      # KWin only looks for new scripts when it starts
        kscript("loadScript", SHARE + "/kwin/scripts/windowsnap/contents/code/main.js", "windowsnap"); kscript("start")
    time.sleep(1.5)
    for n in ("Left", "Right", "Bottom"): key("kwin", "Window Quick Tile " + n, friendly="KWin")
    key("kwin", "Window Quick Tile Top", META | SHIFT | UP, friendly="KWin"); key("kwin", "Show Desktop", friendly="KWin")
    for n, c in (("Left", LEFT), ("Right", RIGHT), ("Up", UP), ("Down", DOWN)): key("kwin", "KeyboardSnap" + n, META | c, friendly="KWin")
    key("kwin", "MinimizeAll", META | 0x44, friendly="KWin"); key("kwin", "Show Desktop", META | SHIFT | 0x44, friendly="KWin")

def dolphin():
    if not shutil.which("dolphin"): note("Dolphin is not installed, so its look was skipped."); return
    for g, kv in {"IconsMode": dict(IconSize=80, PreviewSize=96, TextWidthIndex=1, MaximumTextLines=2), "DetailsMode": dict(PreviewSize=22, SidePadding=12),
                  "CompactMode": dict(PreviewSize=22), "General": dict(ShowStatusBar="Small"), "PlacesPanel": dict(IconSize=22)}.items(): conf("dolphinrc", g, **kv)
    conf("dolphinrc", "MainWindow", MenuBar="Disabled"); conf("dolphinrc", "MainWindow", "Toolbar mainToolBar", ToolButtonStyle="IconOnly", IconSize=22)
    q = CFG + "/dolphin-style.qss"; put(DATA + "/dolphin/style.qss", q); put(DATA + "/dolphin/dolphinui.rc", SHARE + "/kxmlgui5/dolphin/dolphinui.rc")
    d = "/usr/share/applications/org.kde.dolphin.desktop"
    if os.path.exists(d): write(SHARE + "/applications/org.kde.dolphin.desktop", re.sub(r"(?m)^Exec=dolphin", f"Exec=dolphin -stylesheet {q}", open(d).read()))
    write(CFG + "/systemd/user/plasma-dolphin.service.d/style.conf", "[Service]\nExecStart=\nExecStart=/usr/bin/dolphin -stylesheet %h/.config/dolphin-style.qss --daemon\n")
    run("systemctl", "--user", "daemon-reload")
    p = SHARE + "/user-places.xbel"
    if not os.path.exists(p):      # Dolphin writes this list on its first start
        x = subprocess.Popen(["dolphin", "--daemon"], env=dict(os.environ, QT_QPA_PLATFORM="offscreen"), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(40):
            if os.path.exists(p): break
            time.sleep(.1)
        time.sleep(.3); x.terminate(); x.wait()
        if os.path.exists(p): track_new(p)
    if os.path.exists(p):
        n = "user-home|user-desktop|folder-documents|folder-downloads?|folder-music|folder-pictures|folder-videos|folder-network|user-trash(?:-full)?|document-open-recent|folder-open-recent"
        t = open(p).read()
        with open(p, "w") as f: f.write(re.sub(rf'(<bookmark:icon name=")({n})(")', r"\1\2-symbolic\3", t))
def track_new(p):
    with open(BACKUP + "/created", "a") as f: f.write(p + "\n")

def info():
    v = plasma()
    print(json.dumps({"plasma": "%d.%d" % v, "ok": v[0] >= 6, "undo": os.path.exists(BACKUP + "/ready"),
        "grub": bool(shutil.which("grub-mkconfig") or shutil.which("grub2-mkconfig") or os.path.exists("/usr/sbin/grub-mkconfig") or os.path.exists("/usr/sbin/grub2-mkconfig")),
        "sddm": os.path.exists("/usr/bin/sddm"), "current": run("kreadconfig6", "--file", "plasmarc", "--group", "Theme", "--key", "name").stdout.strip()}))

def system(action, parts):
    env = dict(os.environ)
    if os.geteuid() == 0: root = []
    elif shutil.which("pkexec"): root = ["pkexec"]
    elif shutil.which("sudo"):
        root = ["sudo"]
        if not sys.stdin or not sys.stdin.isatty():      # started from the window: ask in a window too
            root.append("-A"); env["SUDO_ASKPASS"] = HERE + "/engine/askpass.sh"
    else: note("Neither pkexec nor sudo is installed, so the boot and login parts were skipped."); return False
    try: r = subprocess.run([*root, "/bin/bash", HERE + "/engine/system.sh", action, ",".join(parts)], capture_output=True, text=True, timeout=1200, env=env)
    except subprocess.TimeoutExpired: note("The boot and login parts took too long and were stopped."); return False
    print(r.stdout, r.stderr)
    for l in r.stdout.splitlines():
        if l.startswith("NOTE "): note(l[5:])
    if "STARTED" not in r.stdout: note("The password was not accepted, so the parts that need it were skipped. Apply again to retry them."); return False
    if r.returncode: note("The boot and login parts stopped with an error and were put back: " + (r.stderr.strip().splitlines() or ["unknown"])[-1][:200])
    return r.returncode == 0

def apply(theme, parts):
    if plasma()[0] < 6: raise RuntimeError("This needs KDE Plasma 6. Update KDE first.")
    desk = [p for p in parts if p not in SYSTEM]; sysp = [p for p in parts if p in SYSTEM]
    panel = "panel" in desk
    if not panel:
        for w in ("controls", "search", "media"):
            if w in desk: desk.remove(w); note(f"The {w} widget lives in the top panel, so it needs that part too.")
    steps = len(sysp and [1]) + len([p for p in desk if p in ("look", "motion", "keys", "dolphin")]) + 3; at = 0
    def step(t):
        nonlocal at; status(t, at, steps); at += 1
    if sysp or panel:
        step("Asking for your password" if sysp else "Checking what is installed")
        system("apply", sysp + (["widgets"] if panel else [])) if sysp or missing() else None
    step("Saving your current desktop"); backup()
    if "motion" in desk: step("Setting up animations"); motion()
    if "keys" in desk: step("Setting up window tiling and shortcuts"); keys()
    if "dolphin" in desk: step("Styling Dolphin"); dolphin()
    if desk: step("Copying themes, icons and widgets"); install_themes(theme)
    if "look" in desk or panel:
        stop_shell()
        try:
            for w in glob.glob(f"{DATA}/themes/{theme}/plasmoids/*"): put(w, f"{SHARE}/plasma/plasmoids/{os.path.basename(w)}") if panel else None
            if panel: dock_override(theme)
            if "search" in desk: search_files(theme)
            if "look" in desk:
                step("Switching to " + theme); use_theme(theme)
                for p in (CACHE + "/icon-cache.kcache", CACHE + "/plasmashell/qmlcache"): shutil.rmtree(p, ignore_errors=True) if os.path.isdir(p) else os.path.exists(p) and os.remove(p)
                run("plasma-apply-colorscheme", theme); c = tool("plasma-changeicons")
                run(c, theme) if c else conf("kdeglobals", "Icons", Theme=theme)
            run("kbuildsycoca6")
        finally: up = start_shell()
        if not up: raise RuntimeError("The panel did not come back. Log out and in, then try again.")
        if panel: step("Building the panel and dock"); panels(desk, theme)
        if "look" in desk: wallpaper(theme)
        if "search" in desk: time.sleep(1); search_keys()
    return steps

def missing():
    q = [d + "/org/kde" for d in glob.glob("/usr/lib/*/qt6/qml") + glob.glob("/usr/lib*/qt6/qml")]
    return [m for m in ("plasma/networkmanagement", "plasma/private/volume", "plasma/private/battery", "bluezqt", "milou") if not any(os.path.exists(f"{d}/{m}") for d in q)]

def undo():
    if not os.path.exists(BACKUP + "/ready"): raise RuntimeError("There is nothing to undo.")
    if os.path.exists("/var/backups/grove-setup/parts"): status("Putting the boot and login screens back", 0, 3); system("undo", SYSTEM)
    status("Putting your desktop back", 1, 3)
    if os.path.exists(BACKUP + "/desktops"):
        ids = re.findall(r"'([0-9a-f-]{36})'", vd("desktops")); keep = max(1, int(open(BACKUP + "/desktops").read()))
        for i in ids[keep:]: bus("-d", VD[0], "-o", VD[1], "-m", VD[2] + ".removeDesktop", i)
    kscript("unloadScript", "windowsnap")
    stop_shell()
    try:
        for c in CONFIGS:
            s, d = f"{BACKUP}/config/{c}", f"{CFG}/{c}"
            if os.path.isdir(s): shutil.copytree(s, d, dirs_exist_ok=True)
            elif os.path.exists(s): shutil.copy2(s, d)
            elif os.path.isfile(d): os.remove(d)
        for p in reversed([l for l in open(BACKUP + "/created").read().split("\n") if l.startswith(HOME + "/") or l.startswith((SHARE + "/", CFG + "/"))]):
            if os.path.isdir(p) and not os.path.islink(p): shutil.rmtree(p)
            elif os.path.lexists(p): os.remove(p)
            old = BACKUP + "/files" + p
            if os.path.isdir(old): shutil.copytree(old, p, symlinks=True)
            elif os.path.lexists(old): shutil.copy2(old, p, follow_symlinks=False)
        if os.path.exists(BACKUP + "/user-places.xbel"): shutil.copy2(BACKUP + "/user-places.xbel", SHARE + "/user-places.xbel")
        run("systemctl", "--user", "daemon-reload"); run("kbuildsycoca6"); reconfigure()
        for e in ON: effect(e, False)
        scheme = run("kreadconfig6", "--file", "kdeglobals", "--group", "General", "--key", "ColorScheme", "--default", "BreezeLight").stdout.strip()
        run("plasma-apply-colorscheme", scheme); shutil.copy2(BACKUP + "/config/kdeglobals", CFG + "/kdeglobals") if os.path.exists(BACKUP + "/config/kdeglobals") else None
    finally: start_shell()
    os.rename(BACKUP, BACKUP + "-" + time.strftime("%Y%m%d-%H%M%S")); note("Log out and in once so shortcuts and window effects go back too.")

if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("action", choices=["apply", "undo", "info"]); a.add_argument("--theme", default="Dune", choices=NAMES); a.add_argument("--parts", default=",".join(PARTS)); o = a.parse_args()
    if o.action == "info": info(); sys.exit()
    if os.geteuid() == 0: sys.exit("Run this as your normal user, not as root.")
    try:
        status("Starting"); parts = [p for p in o.parts.split(",") if p in PARTS]
        if o.action == "apply": apply(o.theme, parts)
        else: undo()
        status("All done" if o.action == "apply" else "Your old desktop is back", 1, 1, True)
    except Exception as e:
        status("Stopped", 0, 1, True, str(e)); raise
