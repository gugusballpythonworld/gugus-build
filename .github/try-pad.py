"""Taps the first number box of an open form, types with the app's number pad, and says what happened. Prints no page text."""
import re, subprocess, sys, time
import xml.etree.ElementTree as ET
out, form, pkg = sys.argv[1:4]
def adb(*a): return subprocess.run(["adb", *a], capture_output=True, timeout=60).stdout
def shot(n): open(f"{out}/pad-{form}-{n}.png", "wb").write(adb("exec-out", "screencap", "-p"))
def nodes():
    adb("shell", "uiautomator", "dump", "--windows", "/sdcard/p.xml")
    raw = adb("shell", "cat", "/sdcard/p.xml").decode("utf-8", "replace")
    try: return list(ET.fromstring(raw[raw.index("<?xml"):] if "<?xml" in raw else raw).iter("node"))
    except Exception: return []
def spot(n):
    x1, y1, x2, y2 = map(int, re.findall(r"-?\d+", n.get("bounds"))); return (x1, y1, x2, y2)
def tap(b): adb("shell", "input", "tap", str((b[0] + b[2]) // 2), str((b[1] + b[3]) // 2))
def boxes(ns): return [n for n in ns if n.get("class") == "android.widget.EditText" and n.get("package") == pkg]
def key(ns, name): return next((spot(n) for n in ns if n.get("package") == pkg and n.get("content-desc") == name and n.get("class") != "android.widget.EditText"), None)
def typed(ns): return next((n.get("text") for n in boxes(ns) if n.get("focused") == "true"), None)
def ime(): return b"mInputShown=true" in adb("shell", "dumpsys", "input_method")
pad = None
for turn in range(5):
    for b in boxes(nodes()):
        s = spot(b)
        if s[3] - s[1] < 40: continue
        tap(s); time.sleep(2); ns = nodes(); pad = key(ns, "Point")
        if pad: break
        adb("shell", "input", "keyevent", "111"); time.sleep(1)
    if pad: break
    adb("shell", "input", "swipe", "1280", "1100", "1280", "700", "500"); time.sleep(1)
if not pad: shot("none"); print(f"pad {form}: NO PAD"); sys.exit()
shot("1-open"); before = typed(ns); print(f"pad {form}: open, keyboard shown: {ime()}")
for k in ("1", "2", "5", "Delete"): tap(key(ns, k)); time.sleep(.5)
time.sleep(1); shot("2-typed"); ns = nodes(); print(f"pad {form}: before {before!r} after 1 2 5 Delete {typed(ns)!r}, keyboard shown: {ime()}")
d = key(ns, "Done"); tap(d); time.sleep(1); ns = nodes(); shot("3-done"); print(f"pad {form}: pad gone after Done: {key(ns, 'Point') is None}")
