# manifest_set.py - mark finished art in design/asset_manifest.csv (Selim's rows only).
#   python assets/_kit/manifest_set.py <status> <ref_template> <id_prefix_or_regex> [...]
# ref_template uses {id}, e.g. "assets/spore/{id}.glb". Owner is set to Selim.
import csv
import io
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PATH = os.path.join(ROOT, "design", "asset_manifest.csv")
status, ref = sys.argv[1], sys.argv[2]
pats = [re.compile(p) for p in sys.argv[3:]]
raw = open(PATH, "rb").read()
nl = "\r\n" if b"\r\n" in raw else "\n"
rows = list(csv.reader(io.StringIO(raw.decode("utf-8"))))
head = rows[0]
n = 0
for r in rows[1:]:
    if r and any(p.search(r[0]) for p in pats):
        r[head.index("status")] = status
        r[head.index("real_asset_ref")] = ref.format(id=r[0])
        r[head.index("owner")] = "Selim"
        n += 1
buf = io.StringIO()
w = csv.writer(buf, lineterminator=nl)
w.writerows(rows)
open(PATH, "wb").write(buf.getvalue().encode("utf-8"))
print("updated", n, "rows")
