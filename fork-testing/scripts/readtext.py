import re
import sys

xml = sys.stdin.read()
best = ""
for m in re.finditer(r"<node ([^>]*)>", xml):
    d = dict(re.findall(r'([\w-]+)="([^"]*)"', m.group(1)))
    if d.get("package") == "com.android.settings.intelligence" and d.get("resource-id") == "android:id/search_src_text":
        best = d.get("text", "")
print(best)
