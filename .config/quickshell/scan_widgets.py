#!/usr/bin/env python3
import json, pathlib, re
qs = pathlib.Path.home() / ".config/quickshell"
res = []
for kind, folder in [("builtin", qs / "widgets_builtin"), ("custom", qs / "widgets")]:
    for f in sorted(folder.glob("*.qml")):
        t = f.read_text(errors="ignore")
        tm = re.search(r'widgetTitle:\s*"([^"]+)"', t)
        dm = re.search(r'widgetDesc:\s*"([^"]+)"', t)
        wm = re.search(r'defaultW:\s*(\d+)', t)
        hm = re.search(r'defaultH:\s*(\d+)', t)
        res.append({"id": kind+"_"+f.stem, "kind": kind, "title": tm.group(1) if tm else f.stem, "desc": dm.group(1) if dm else f.name, "source": str(f), "defaultW": int(wm.group(1)) if wm else 260, "defaultH": int(hm.group(1)) if hm else 130})
print(json.dumps(res, ensure_ascii=False))
