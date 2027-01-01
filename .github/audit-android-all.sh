#!/usr/bin/env bash
# Opens every page and form of the Android app in sample-data mode, with long names, on one screen size, and saves the top,
# the middle and the end of each. Used to look for words that are squeezed or cut off.
SIZE="$1"; APK="$2"
OUT="$GITHUB_WORKSPACE/shots/$SIZE"; mkdir -p "$OUT"
PKG=com.gugusreptilecare
adb install -r -g "$APK" > /dev/null
for perm in ACCESS_COARSE_LOCATION ACCESS_FINE_LOCATION POST_NOTIFICATIONS CAMERA READ_MEDIA_IMAGES; do adb shell pm grant $PKG android.permission.$perm 2>/dev/null || true; done
adb shell settings put global hide_error_dialogs 1
adb shell settings put system accelerometer_rotation 0
adb shell cmd uimode night no || true
case "$SIZE" in tablet*) adb shell pm disable-user --user 0 com.google.android.apps.nexuslauncher > /dev/null 2>&1 || true;; esac
R=0; DARK=""
case "$SIZE" in
  phone) adb shell wm density 480;;                                    # 360 across
  phonebigtext) adb shell settings put system font_scale 1.3;;
  phoneusual) ;;                                                      # 411 across, most Samsung and Pixel phones
  phonehugetext) adb shell wm density 480; adb shell settings put system font_scale 1.6;; # small phone, very large text
  phonedark) adb shell cmd uimode night yes; DARK="--ez dark true";;
  tabletsmall-wide) adb shell wm density 407; R=0;;                     # about 1000 x 630, an 8.7 inch tablet
  tabletsmall-tall) adb shell wm density 407; R=1;;
  # The owner's own tablet held sideways: 853 x 533, with the Back, Home and Recents buttons. Run it with api 35: Android 15 places a window of its own differently.
  tabletbuttons-wide) adb shell wm size 1280x800; adb shell wm density 240; adb shell cmd overlay enable-exclusive --category com.android.internal.systemui.navbar.threebutton || true; R=0;;
  tablet-wide) R=0;;
  tablet-tall) R=1;;
esac
adb shell settings put system user_rotation $R
adb shell cmd window user-rotation lock $R || true
sleep 3
shot() { adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS > /dev/null 2>&1 || true; adb exec-out screencap -p > "$OUT/$1.png"; }
adb shell am start -S -n $PKG/.MainActivity --ez demo true > /dev/null; sleep 20
shot warm
read -r W H < <(python3 -c "import struct,sys;d=open(sys.argv[1],'rb').read(24);print(*struct.unpack('>II',d[16:24]))" "$OUT/warm.png")
rm -f "$OUT/warm.png"
X=$((W * 65 / 100)); Y1=$((H * 78 / 100)); Y2=$((H * 22 / 100))
PAGES="0: 1: 2: 3: 4: 2:feeding 2:growth 2:climate 2:food 2:morph 2:card 2:photos 2:plans 2:wrapped 2:groups 2:share 2:suggest 2:settings 2:account 2:region 2:trash 2:learn 2:profile 2:vet 2:admin 2:people 2:activity 2:vets 2:reminders 2:appearance 2:history 2:about"
PAGES="$PAGES 2:customers 2:person 2:announce 2:suggestions 2:keeping 2:cleaning 2:keepertype 2:records 2:feedingsettings 2:changelog 2:trade 2:day 2:plan"
PAGES="$PAGES 3:week 3:br-month 3:br-week 3:br-day"
PAGES="$PAGES 1:when-date 1:when-time 2:form-feeding 2:form-weight 2:form-shed 2:form-climate 2:form-treatment 2:form-regurgitation 2:form-transfer 2:form-claim 2:form-deleteaccount 2:form-add 2:form-chore 2:form-care-observation 2:form-care-medication 2:form-care-water_test 2:form-care-deep_clean 2:form-blue-eyes 2:form-add-home 2:card-photo 2:profile-helper 2:vet-treatment 2:verify-email 2:first-kind 2:first-reptile 2:form-add-stage 2:resting"
PAGES="$PAGES 2:group 2:group-activity 2:person 2:person-2 2:photo 2:photo-wide 2:reminders-on 2:transfer-waiting 2:trade-collection 2:trade-mine 2:trade-requests 2:trade-friends 2:trade-person 2:wrapped-2 2:wrapped-3 2:wrapped-4 2:wrapped-5 2:wrapped-last 2:wrapped-all 2:wrapped-all-3 2:wrapped-all-last 2:group-end 2:person-end 2:people-end 2:customers-end 2:reminders-on-end 2:trade-end 2:trade-mine-end 2:trade-requests-end 2:trade-person-end 2:announce-end 2:suggestions-end 2:activity-end 2:trash-end 2:vets-end 2:food-end 2:admin-end 2:account-end 2:profile-end 2:changelog-end 2:cleaning-end 2:keeping-end 2:learn-end 2:card-end 2:growth-end 2:climate-end 2:settings-end 1:notices"
PAGES="$PAGES 1:resting-today 1:birthday 2:climate-young 2:climate-adult 2:growth-shell 2:health-sheds 2:vet-rested 2:health-sheds-end 2:vet-rested-end"
# "+kb": the lowest box to type in on the screen is tapped, to see that the keyboard does not cover it.
PAGES="$PAGES 2:food+kb 2:suggest+kb 2:profile+kb 2:groups+kb 2:account+kb 2:vets+kb 2:trade-friends+kb 2:form-feeding+kb 2:form-care-observation+kb 2:form-add+kb"
[ -n "$ONLY" ] && PAGES="$ONLY"
adb shell settings put secure show_ime_with_hard_keyboard 1
for spec in $PAGES; do
  kb=""; case "$spec" in *+kb) kb=1; spec="${spec%+kb}";; esac
  tab="${spec%%:*}"; open="${spec#*:}"; name="${open:-tab$tab}"
  # "2:signin": the app as a new person opens it: the opening screen, Sign In, its end, and with the keyboard up.
  if [ "$open" = signin ]; then
    adb shell pm clear $PKG > /dev/null; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS 2>/dev/null || true
    adb shell am start -S -n $PKG/.MainActivity > /dev/null; for n in 1 2 3; do shot "opening-$n"; done; sleep 12; shot "signin-1"
    adb shell input swipe $X $Y1 $X $Y2 700; sleep 2; shot "signin-2"
    adb shell uiautomator dump /sdcard/kb.xml > /dev/null 2>&1; adb pull /sdcard/kb.xml "$RUNNER_TEMP/kb.xml" > /dev/null 2>&1
    spot=$(python3 "$GITHUB_WORKSPACE/.github/lowest-box.py" "$RUNNER_TEMP/kb.xml" any); rm -f "$RUNNER_TEMP/kb.xml"
    [ -n "$spot" ] && { adb shell input tap $spot; sleep 4; adb exec-out screencap -p > "$OUT/signin-kb.png"; }
    continue
  fi
  # "2:report": someone's page in Trade Cards, then its Report button: the pop-up, and the pop-up with its note being typed.
  if [ "$open" = report ]; then
    adb shell am start -S -n $PKG/.MainActivity --ez demo true --ez long true $DARK --ei tab 2 --es open trade-person > /dev/null; sleep 20
    for n in 1 2 3 4 5 6 7; do
      adb shell uiautomator dump /sdcard/kb.xml > /dev/null 2>&1
      spot=$(adb shell cat /sdcard/kb.xml | tr '>' '\n' | grep 'text="Report"' | grep -oE '\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]' | head -1 | tr -c '0-9\n' ' ' | awk '{print int(($1+$3)/2),int(($2+$4)/2)}')
      [ -n "$spot" ] && break
      [ $n -lt 4 ] && { sleep 3; continue; }
      adb shell input swipe $X $Y1 $X $Y2 700; sleep 1
    done
    [ -z "$spot" ] && { echo "report: no Report button found"; shot "report-none"; continue; }
    adb shell input tap $spot; sleep 4; adb exec-out screencap -p > "$OUT/report-1.png"
    adb shell uiautomator dump /sdcard/kb.xml > /dev/null 2>&1; adb pull /sdcard/kb.xml "$RUNNER_TEMP/kb.xml" > /dev/null 2>&1
    spot=$(python3 "$GITHUB_WORKSPACE/.github/lowest-box.py" "$RUNNER_TEMP/kb.xml" any); rm -f "$RUNNER_TEMP/kb.xml"
    [ -n "$spot" ] && { adb shell input tap $spot; sleep 4; adb exec-out screencap -p > "$OUT/report-kb.png"; }
    continue
  fi
  # "2:reopen": a page is left open, then the app is only left for a moment (it stays), then closed and opened new with its process kept (My Reptiles).
  if [ "$open" = reopen ]; then
    adb shell am start -S -n $PKG/.MainActivity --ez demo true --ei tab 2 --es open food > /dev/null; sleep 12; shot "reopen-1-before"
    P1=$(adb shell pidof $PKG)
    adb shell am start -a android.settings.SETTINGS > /dev/null; sleep 4; adb shell am start -n $PKG/.MainActivity -a android.intent.action.MAIN -c android.intent.category.LAUNCHER > /dev/null; sleep 4; shot "reopen-2-left-a-moment"
    adb shell am start -a android.settings.SETTINGS > /dev/null; sleep 4
    # The page is closed and the app opened new, with its process kept: what a swipe does on phones that keep the app in memory.
    adb shell am start -n $PKG/.MainActivity -a android.intent.action.MAIN -c android.intent.category.LAUNCHER --activity-clear-task > /dev/null; sleep 6; shot "reopen-3-closed-process-kept"
    P2=$(adb shell pidof $PKG); [ -n "$P1" ] && [ "$P1" = "$P2" ] && echo "reopen: same process, a real test" || echo "reopen: NOT the same process ($P1, $P2), proves nothing"
    continue
  fi
  # "2:testwindow": Admin, then its Test Environment row, which opens the website in a window of its own: its bottom must stay above Back and Home.
  if [ "$open" = testwindow ]; then
    adb shell am start -S -n $PKG/.MainActivity --ez demo true $DARK --ei tab 2 --es open admin > /dev/null; sleep 15
    for n in 1 2 3 4 5; do
      adb shell uiautomator dump /sdcard/kb.xml > /dev/null 2>&1
      spot=$(adb shell cat /sdcard/kb.xml | tr '>' '\n' | grep 'text="Test Environment"' | grep -oE '\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]' | head -1 | tr -c '0-9\n' ' ' | awk '{print int(($1+$3)/2),int(($2+$4)/2)}')
      [ -n "$spot" ] && break
      adb shell input swipe $X $Y1 $X $Y2 700; sleep 1
    done
    [ -z "$spot" ] && { echo "testwindow: no Test Environment row"; continue; }
    adb shell input tap $spot; sleep 12; adb exec-out screencap -p > "$OUT/testwindow.png"; continue
  fi
  # "2:turn": every page and form is turned with the tablet and turned back, with something typed on it: nothing may be lost.
  if [ "$open" = turn ]; then
    python3 "$GITHUB_WORKSPACE/.github/try-turn.py" "$OUT" "$PKG" $TURN || true
    continue
  fi
  # "2:letters": word boxes on the same screen: the app's own low letters along the bottom, and Google's keyboard only when asked for.
  if [ "$open" = letters ]; then
    adb shell wm density 480; sleep 3
    for form in form-feeding form-weight form-note signin; do
      if [ "$form" = signin ]; then adb shell am start -S -n $PKG/.MainActivity > /dev/null; else adb shell am start -S -n $PKG/.MainActivity --ez demo true $DARK --ei tab 2 --es open $form > /dev/null; fi; sleep 10
      python3 "$GITHUB_WORKSPACE/.github/try-letters.py" "$OUT" "$form" "$PKG" || true
    done
    adb shell wm density reset; sleep 2; continue
  fi
  # "2:pad": number boxes on a small tablet held sideways (853 x 533): the app's own number pad beside the box, and no keyboard. Notes keeps the keyboard.
  if [ "$open" = pad ]; then
    adb shell wm density 480; sleep 3
    for form in form-feeding form-weight food form-climate; do
      adb shell am start -S -n $PKG/.MainActivity --ez demo true $DARK --ei tab 2 --es open $form > /dev/null; sleep 10
      python3 "$GITHUB_WORKSPACE/.github/try-pad.py" "$OUT" "$form" "$PKG" || true
    done
    adb shell wm density reset; sleep 2; continue
  fi
  adb shell am start -S -n $PKG/.MainActivity --ez demo true --ez long true $DARK --ei tab "$tab" ${open:+--es open "$open"} > /dev/null
  sleep 9
  if [ -n "$kb" ]; then
    spot=""
    # Scrolls on until a box to type in is in the lower part of the screen, where a keyboard would cover it.
    for n in 1 2 3 4 5 6; do
      adb shell uiautomator dump /sdcard/kb.xml > /dev/null 2>&1; adb pull /sdcard/kb.xml "$RUNNER_TEMP/kb.xml" > /dev/null 2>&1
      spot=$(python3 "$GITHUB_WORKSPACE/.github/lowest-box.py" "$RUNNER_TEMP/kb.xml"); rm -f "$RUNNER_TEMP/kb.xml"; adb shell rm -f /sdcard/kb.xml
      [ -n "$spot" ] && break
      adb shell input swipe $X $((H * 70 / 100)) $X $((H * 45 / 100)) 600; sleep 1
    done
    # A short page has none that low: then the lowest there is, wherever it stands.
    if [ -z "$spot" ]; then
      adb shell uiautomator dump /sdcard/kb.xml > /dev/null 2>&1; adb pull /sdcard/kb.xml "$RUNNER_TEMP/kb.xml" > /dev/null 2>&1
      spot=$(python3 "$GITHUB_WORKSPACE/.github/lowest-box.py" "$RUNNER_TEMP/kb.xml" any); rm -f "$RUNNER_TEMP/kb.xml"; adb shell rm -f /sdcard/kb.xml
    fi
    if [ -z "$spot" ]; then echo "$name: no box to type in"; continue; fi
    adb exec-out screencap -p > "$OUT/$name-kb-before.png"
    adb shell input tap $spot; sleep 4
    # Not shot(): closing system dialogs would close the keyboard too.
    adb exec-out screencap -p > "$OUT/$name-kb.png"
    adb shell dumpsys input_method | grep -q "mInputShown=true" && echo "$name: keyboard open" || echo "$name: keyboard NOT open"
    continue
  fi
  shot "$name-1"
  case "$open" in when-*|*-end|photo|photo-wide) continue;; esac
  for n in 2 3; do
    adb shell input swipe $X $Y1 $X $Y2 700; sleep 2
    shot "$name-$n"
    # Nothing moved: the page ends here.
    if cmp -s "$OUT/$name-$n.png" "$OUT/$name-$((n-1)).png"; then rm -f "$OUT/$name-$n.png"; break; fi
  done
done
adb logcat -d -s Engine:E > "$OUT/engine.log" 2>&1 || true
adb logcat -b crash -d > "$OUT/crash.log" 2>&1 || true
ls "$OUT" | wc -l
