"""Turns a tablet while each page or form is open, with something typed where there is a box, and turns it back.
What was on the screen must be there again. Sample data only. usage: try-turn.py <out folder> <package> [pages]"""
import re, subprocess, sys, time
out, pkg = sys.argv[1], sys.argv[2]
def sh(*a, t=40):
    try: return subprocess.run(["adb", "shell", *a], capture_output=True, text=True, timeout=t, encoding="utf-8", errors="replace").stdout
    except subprocess.TimeoutExpired: return ""
def shot(n):
    with open(f"{out}/{n}.png", "wb") as f: subprocess.run(["adb", "exec-out", "screencap", "-p"], stdout=f, timeout=40)
def nodes():
    for _ in range(3):
        sh("uiautomator", "dump", "/sdcard/t.xml"); x = sh("cat", "/sdcard/t.xml")
        if "<node" in x: break
        time.sleep(2)
    r = []
    for m in re.finditer(r"<node ([^>]*)>", x):
        a = dict(re.findall(r'([\w-]+)="([^"]*)"', m[1]))
        if a.get("package") != pkg: continue
        b = list(map(int, re.findall(r"\d+", a.get("bounds", "")))) or [0] * 4
        r.append((a.get("text", ""), a.get("class", ""), b))
    return r
def turn(r): sh("settings", "put", "system", "user_rotation", str(r)); sh("cmd", "window", "user-rotation", "lock", str(r)); time.sleep(5)
def words(n): return {t for t, c, b in n if t.strip() and not re.search(r"\d:\d\d|ago|Version", t)}
def boxes(n): return [(t, b) for t, c, b in n if "EditText" in c]
FORMS = "form-feeding form-weight form-shed form-climate form-treatment form-regurgitation form-transfer form-claim form-add form-chore form-care-observation form-care-medication form-care-water_test form-care-deep_clean form-blue-eyes form-add-home form-add-stage report first-reptile".split()
PAGES = "feeding growth climate food morph card photos plans wrapped groups share suggest settings account region trash learn profile vet admin people activity vets reminders appearance history about customers person announce suggestions keeping cleaning records feedingsettings changelog trade trade-mine trade-person day plan group photo resting".split()
want = sys.argv[3].split() if len(sys.argv) > 3 else FORMS + PAGES
bad = 0
for start, other in ((0, 1), (1, 0)):
    side = "wide" if start == 0 else "tall"
    for p in want:
        if start == 1 and p in PAGES and not p.startswith('photo'): continue
        turn(start)
        args = ["am", "start", "-S", "-n", f"{pkg}/.MainActivity", "--ez", "demo", "true", "--ei", "tab", "2", "--es", "open", "trade-person" if p == "report" else p]
        sh(*args); time.sleep(12)
        if p == "report":
            for _ in range(6):
                n = [b for t, c, b in nodes() if t == "Report"]
                if n: sh("input", "tap", str((n[0][0] + n[0][2]) // 2), str((n[0][1] + n[0][3]) // 2)); time.sleep(3); break
                sh("input", "swipe", "500", "600", "500", "250", "600"); time.sleep(1)
            n = [b for t, c, b in nodes() if t in ("Rude or mean", "Spam", "Something else", "Other")]
            if n: sh("input", "tap", str((n[0][0] + n[0][2]) // 2), str((n[0][1] + n[0][3]) // 2)); time.sleep(1)
        if p in FORMS:
            # A date box first: two digits taken off leaves a date that is only half typed.
            for t, b in boxes(nodes()):
                if re.fullmatch(r"\d\d/\d\d/\d{4}", t) or not t or "optional" in t.lower():
                    sh("input", "tap", str(b[0] + 40), str((b[1] + b[3]) // 2)); time.sleep(2)
                    if "/" in t: sh("input", "keyevent", "KEYCODE_MOVE_END"); sh("input", "keyevent", "67", "67")
                    else: sh("input", "text", "7")
                    time.sleep(1)
                    if "mInputShown=true" in sh("dumpsys", "input_method"): sh("input", "keyevent", "111"); time.sleep(1)
                    break
        a = nodes(); shot(f"turn-{side}-{p}-1")
        turn(other); b = nodes(); shot(f"turn-{side}-{p}-2")
        turn(start); c = nodes(); shot(f"turn-{side}-{p}-3")
        gone = ""
        if p.startswith("photo") and p != "photos":
            # Turned with the photo open, then the photo closed: the page under it must be there, and survive turning again.
            turn(other); d = [b for t, k, b in nodes() if t == "Done"]
            if d: sh("input", "tap", str((d[0][0] + d[0][2]) // 2), str((d[0][1] + d[0][3]) // 2)); time.sleep(4)
            under = words(nodes()); shot(f"turn-{side}-{p}-4"); turn(start); again = words(nodes()); shot(f"turn-{side}-{p}-5")
            if not d or not under or not again: gone = "the page under the photo is gone"
        wa, wb, wc = words(a), words(b), words(c)
        lost = sorted(wa - wc)
        ba, bc = [t for t, _ in boxes(a)], [t for t, _ in boxes(c)]
        says = [gone] if gone else []
        if not wb: says.append("EMPTY when turned")
        if len(lost) > max(2, len(wa) * .25): says.append(f"{len(lost)} of {len(wa)} words gone after turning back")
        if p in FORMS and ba != bc: says.append(f"boxes changed {ba} -> {bc}")
        if p in FORMS and not ba: says.append("(no box to type in)")
        if [s for s in says if not s.startswith("(")]: bad += 1
        print(f"{side} {p}: {'; '.join(says) or 'same'}", flush=True)
print("turn problems:", bad)
