"""Taps the last word box of an open form, types with the app's own letters, and says what happened. Prints only what it typed itself (sample data)."""
import re, subprocess, sys, time
import xml.etree.ElementTree as ET
out, form, pkg = sys.argv[1:4]
def adb(*a): return subprocess.run(["adb", *a], capture_output=True, timeout=60).stdout
def shot(n): open(f"{out}/letters-{form}-{n}.png", "wb").write(adb("exec-out", "screencap", "-p"))
def nodes():
    adb("shell", "uiautomator", "dump", "--windows", "/sdcard/p.xml")
    raw = adb("shell", "cat", "/sdcard/p.xml").decode("utf-8", "replace")
    try: return list(ET.fromstring(raw[raw.index("<?xml"):] if "<?xml" in raw else raw).iter("node"))
    except Exception: return []
def spot(n): return tuple(map(int, re.findall(r"-?\d+", n.get("bounds"))))
def tap(b): adb("shell", "input", "tap", str((b[0] + b[2]) // 2), str((b[1] + b[3]) // 2))
def boxes(ns): return [n for n in ns if n.get("class") == "android.widget.EditText" and n.get("package") == pkg]
def key(ns, name): return next((spot(n) for n in ns if n.get("package") == pkg and n.get("content-desc") == name), None)
def held(ns): return next((n for n in boxes(ns) if n.get("focused") == "true"), None)
def ime(): return b"mInputShown=true" in adb("shell", "dumpsys", "input_method")
keys = None
for turn in range(6):
    for b in reversed(boxes(nodes())):
        s = spot(b)
        if s[3] - s[1] < 40: continue
        tap(s); time.sleep(2); ns = nodes(); keys = key(ns, "Phone keyboard")
        if keys: break
        d = key(ns, "Done")
        if d: tap(d); time.sleep(1)
    if keys: break
    adb("shell", "input", "swipe", "1280", "1100", "1280", "600", "500"); time.sleep(1)
if not keys: shot("none"); print(f"letters {form}: NO LETTERS"); sys.exit()
shot("1-open"); b = spot(held(ns)); top = key(ns, "q")[1]
print(f"letters {form}: open, Google's keyboard shown: {ime()}, box {b[1]}-{b[3]}, letters from {top}, whole box above the letters: {b[3] <= top}")
for k in ("a", "t", "e", "Space", "x", "Delete", "w", "Point"): tap(key(ns, k)); time.sleep(.4)
tap(key(ns, "Numbers and signs")); time.sleep(1); ns = nodes(); shot("2-signs")
for k in ("7", "%"): tap(key(ns, k)); time.sleep(.4)
time.sleep(1); ns = nodes(); print(f"letters {form}: typed {held(ns).get('text')!r}")
tap(key(ns, "Phone keyboard")); time.sleep(3); shot("3-phone"); print(f"letters {form}: phone keyboard asked for, shown: {ime()}")
adb("shell", "input", "keyevent", "4"); time.sleep(1); shot("4-after")
