"""Prints where to tap for the lowest box to type in, if it is in the lower half of the screen (from a uiautomator dump), or nothing. With "any" after the file: wherever it is."""
import re
import sys
import xml.etree.ElementTree as ET

try:
    root = ET.parse(sys.argv[1]).getroot()
except (OSError, ET.ParseError):
    sys.exit(0)
boxes = []
top_part = 0.12 if "any" in sys.argv[2:] else 0.5
bottom = max((int(re.findall(r"-?\d+", n.get("bounds", "[0,0][0,0]"))[3]) for n in root.iter("node")), default=0)
for node in root.iter("node"):
    if node.get("class") != "android.widget.EditText" or node.get("enabled") != "true":
        continue
    x1, y1, x2, y2 = map(int, re.findall(r"-?\d+", node.get("bounds", "[0,0][0,0]")))
    # Not one cut to a sliver, nor one under the phone's own bar.
    middle = (y1 + y2) // 2
    if x2 - x1 > 20 and y2 - y1 > 60 and bottom * top_part < middle < bottom * 0.93:
        boxes.append((y2, (x1 + x2) // 2, (y1 + y2) // 2))
if boxes:
    _, x, y = max(boxes)
    print(x, y)
