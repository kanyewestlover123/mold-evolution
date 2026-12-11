"""Export balance/balance.xlsx and design/asset_manifest.csv to Luau config.

    python scripts/export_balance.py

Writes (never edit these by hand, re-run this script instead):
    src/shared/Config/Balance.luau   numbers from the sheet
    src/shared/Config/Manifest.luau  asset IDs from the manifest

Uses only the Python standard library. Reads the values Excel cached for each
formula cell, so save the workbook in Excel (which recalculates) before
exporting. A formula cell with no cached value is an error, never a zero.

Columns are found by their header text, so reordering columns in the sheet is
safe. Renaming a header or a Params row label is an error until this script
is updated, which is deliberate: a silent miss would ship a wrong number.

Contract counts from CLAUDE.md are checked: 20 zones per world (zones are
numbered globally, World 2 is zones 21-40, read from the Zones tab's World
column), 20 molds (10 per world), 23 spores, 10 training objects plus 1 VIP
object, 3 eggs, 12 playtime gifts.
"""

import csv
import re
import sys
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SHEET = ROOT / "balance" / "balance.xlsx"
MANIFEST = ROOT / "design" / "asset_manifest.csv"
OUT_DIR = ROOT / "src" / "shared" / "Config"

NS = {
    "m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main",
    "r": "http://schemas.openxmlformats.org/officeDocument/2006/relationships",
}

# Params tab: row label -> Luau key. Every label must be present.
PARAMS = {
    "Base small unit health (zone 1)": "baseSmallHealth",
    "Health growth per zone": "healthGrowthPerZone",
    "Health growth per zone (World 2)": "healthGrowthPerZoneW2",
    "Medium unit health multiplier": "mediumHealthMult",
    "Boss health multiplier": "bossHealthMult",
    "Small units per zone": "smallPerZone",
    "Medium units per zone": "mediumPerZone",
    "Bosses per zone": "bossPerZone",
    "Target clear time at Recommended IS (s)": "targetClearSeconds",
    "Coins per clear (zone 1)": "coinsZone1",
    "Coin growth per zone": "coinGrowthPerZone",
    "XP per small unit = this x zone #": "xpPerSmallPerZone",
    "XP medium multiplier": "xpMediumMult",
    "XP boss multiplier": "xpBossMult",
    "Small unit hit (% of bar)": "smallHitShare",
    "Medium hit multiplier": "mediumHitMult",
    "Boss hit multiplier": "bossHitMult",
    "XP to Level 100 (rebirth 0)": "xpToMaxLevel",
    "XP growth per rebirth": "xpGrowthPerRebirth",
    "VIP IS multiplier": "vipMultiplier",
    "VIP mold discount": "vipMoldDiscount",
    "Gold power multiplier": "goldPowerMult",
    "Rainbow power multiplier": "rainbowPowerMult",
    "Base gain per training rep": "baseGainPerRep",
    "Reps per second (assumed)": "repsPerSecond",
    "Playtime gifts reset after (hours)": "rewardResetHours",
}

ZONES_PER_WORLD = 20
MOLDS_PER_WORLD = 10

REWARD_COUNT = 12
MAX_REWARD_SPORES = 3  # the hatch reveal shows at most 3 spores

RARITIES = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret"]


class ExportError(Exception):
    pass


def col_index(ref: str) -> int:
    letters = re.match(r"[A-Z]+", ref).group(0)
    n = 0
    for ch in letters:
        n = n * 26 + (ord(ch) - 64)
    return n - 1


def read_workbook(path: Path) -> dict[str, list[list[object]]]:
    """Return {sheet name: rows}, each row a list of cell values (None if empty)."""
    z = zipfile.ZipFile(path)
    shared: list[str] = []
    if "xl/sharedStrings.xml" in z.namelist():
        for si in ET.fromstring(z.read("xl/sharedStrings.xml")).findall("m:si", NS):
            shared.append("".join(t.text or "" for t in si.iter(f"{{{NS['m']}}}t")))
    wb = ET.fromstring(z.read("xl/workbook.xml"))
    rels = ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))
    targets = {r.get("Id"): r.get("Target") for r in rels}
    sheets: dict[str, list[list[object]]] = {}
    for s in wb.find("m:sheets", NS):
        name = s.get("name")
        target = targets[s.get(f"{{{NS['r']}}}id")].lstrip("/")
        if not target.startswith("xl/"):
            target = "xl/" + target
        rows: list[list[object]] = []
        for row in ET.fromstring(z.read(target)).iter(f"{{{NS['m']}}}row"):
            # Excel leaves out rows that are fully empty; keep them as gaps.
            while len(rows) < int(row.get("r", len(rows) + 1)) - 1:
                rows.append([])
            values: list[object] = []
            for c in row.findall("m:c", NS):
                ref = c.get("r")
                idx = col_index(ref)
                while len(values) < idx:
                    values.append(None)
                v = c.find("m:v", NS)
                f = c.find("m:f", NS)
                t = c.get("t")
                if t == "inlineStr":
                    val: object = "".join(x.text or "" for x in c.iter(f"{{{NS['m']}}}t"))
                elif v is None or v.text is None:
                    if f is not None:
                        raise ExportError(
                            f"{name}!{ref} is a formula with no cached value. "
                            "Open balance.xlsx in Excel and save it, then re-export."
                        )
                    val = None
                elif t == "s":
                    val = shared[int(v.text)]
                elif t in ("str", "e"):
                    val = v.text
                elif t == "b":
                    val = v.text == "1"
                else:
                    num = float(v.text)
                    val = int(num) if num.is_integer() else num
                values.append(val)
            rows.append(values)
        sheets[name] = rows
    return sheets


def table(sheets, sheet: str, first_col_stop=None) -> list[dict[str, object]]:
    """Rows of a tab as dicts keyed by header, stopping at the first empty first cell."""
    if sheet not in sheets:
        raise ExportError(f"tab '{sheet}' is missing from balance.xlsx")
    rows = sheets[sheet]
    header = [str(h).strip() if h is not None else "" for h in rows[0]]
    out = []
    for r in rows[1:]:
        if not r or r[0] in (None, "") or (first_col_stop and r[0] == first_col_stop):
            break
        out.append({header[i]: (r[i] if i < len(r) else None) for i in range(len(header))})
    return out


def need(row: dict, key: str, where: str):
    if key not in row:
        raise ExportError(f"{where}: column '{key}' not found (header renamed?)")
    v = row[key]
    if v is None:
        raise ExportError(f"{where}: '{key}' is empty")
    return v


def num(row: dict, key: str, where: str) -> float:
    v = need(row, key, where)
    if not isinstance(v, (int, float)) or isinstance(v, bool):
        raise ExportError(f"{where}: '{key}' should be a number, got {v!r}")
    return v


def lua(v, indent=0) -> str:
    pad = "\t" * indent
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        if isinstance(v, float) and v.is_integer():
            v = int(v)
        # %.15g drops float noise such as 0.07000000000000001 from Excel.
        return repr(v) if isinstance(v, int) else "%.15g" % v
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"') + '"'
    if isinstance(v, list):
        if not v:
            return "{}"
        inner = ",\n".join(pad + "\t" + lua(x, indent + 1) for x in v)
        return "{\n" + inner + ",\n" + pad + "}"
    if isinstance(v, dict):
        if not v:
            return "{}"
        parts = []
        for k, x in v.items():
            key = k if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", k) else "[" + lua(k) + "]"
            parts.append(f"{pad}\t{key} = {lua(x, indent + 1)}")
        return "{\n" + ",\n".join(parts) + ",\n" + pad + "}"
    raise ExportError(f"cannot write {v!r} to Luau")


def read_manifest() -> list[dict[str, str]]:
    with MANIFEST.open(newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def build(sheets, manifest):
    # Params
    params: dict[str, float] = {}
    seen = set()
    for r in sheets["Params"][1:]:
        if not r or r[0] is None:
            continue
        label = str(r[0]).strip()
        if label in PARAMS:
            v = r[1] if len(r) > 1 else None
            if not isinstance(v, (int, float)):
                raise ExportError(f"Params '{label}' should be a number, got {v!r}")
            params[PARAMS[label]] = v
            seen.add(label)
    missing = set(PARAMS) - seen
    if missing:
        raise ExportError(f"Params rows missing: {sorted(missing)}")

    by_type: dict[str, list[dict[str, str]]] = {}
    for row in manifest:
        by_type.setdefault(row["type"], []).append(row)

    def ids(t: str) -> list[str]:
        return [r["id"] for r in by_type.get(t, [])]

    # Zones
    zone_ids = ids("zone_arena")
    zones = []
    for i, r in enumerate(table(sheets, "Zones")):
        w = f"Zones row {i + 2}"
        n = int(num(r, "#", w))
        if n != i + 1:
            raise ExportError(f"{w}: zone numbers must run 1, 2, 3... (got {n})")
        zid = zone_ids[i] if i < len(zone_ids) else None
        if zid is None or not zid.startswith(f"zone_{n:02d}_"):
            raise ExportError(f"{w}: no manifest zone_arena row for zone {n}")
        zones.append(
            {
                "index": n,
                "world": int(num(r, "World", w)),
                "id": zid,
                "portalId": zid + "_portal",
                "name": need(r, "Zone", w),
                "disinfectant": need(r, "Disinfectant", w),
                "attackPattern": need(r, "Attack pattern", w),
                "smallHealth": num(r, "Small HP", w),
                "mediumHealth": num(r, "Medium HP", w),
                "bossHealth": num(r, "Boss HP", w),
                "totalHealth": num(r, "Total HP", w),
                "recommendedIS": num(r, "Recommended IS", w),
                "coinsPerClear": num(r, "Coins per clear", w),
                "xpPerClear": num(r, "XP per clear", w),
                "smallHit": num(r, "Small hit % of bar", w),
                "mediumHit": num(r, "Medium hit %", w),
                "bossHit": num(r, "Boss hit %", w),
                "unitIds": {
                    "small": f"unit_{n:02d}_small",
                    "medium": f"unit_{n:02d}_medium",
                    "boss": f"unit_{n:02d}_boss",
                },
                "attackFxId": f"fx_{n:02d}_attack",
            }
        )

    # Molds
    mold_ids = ids("mold")
    molds = []
    for i, r in enumerate(table(sheets, "Molds")):
        w = f"Molds row {i + 2}"
        n = int(num(r, "#", w))
        mid = mold_ids[i] if i < len(mold_ids) else None
        if mid is None or not mid.startswith(f"mold_{n:02d}_"):
            raise ExportError(f"{w}: no manifest mold row for mold {n}")
        molds.append(
            {
                "index": n,
                "id": mid,
                "name": need(r, "Mold", w),
                "multiplier": num(r, "Multiplier", w),
                "price": num(r, "Price (coins)", w),
            }
        )

    # Eggs: rarity block, then egg price block under its own header row
    egg_rows = sheets["Eggs"]
    header = [str(h).strip() if h else "" for h in egg_rows[0]]
    rarities = []
    odds: dict[int, dict[str, float]] = {1: {}, 2: {}, 3: {}}
    for r in egg_rows[1:]:
        if not r or r[0] not in RARITIES:
            continue
        row = {header[i]: (r[i] if i < len(r) else None) for i in range(len(header))}
        w = f"Eggs '{r[0]}'"
        rarities.append(
            {
                "name": r[0],
                "power": num(row, "Spore power (each)", w),
                "count": int(num(row, "Spores in rarity", w)),
            }
        )
        for e in (1, 2, 3):
            p = num(row, f"Egg {e} odds", w)
            if p > 0:
                odds[e][r[0]] = p
    if [x["name"] for x in rarities] != RARITIES:
        raise ExportError(f"Eggs: rarities must be {RARITIES} in order")

    egg_ids = ids("egg")
    eggs = []
    price_header_row = next(
        (i for i, r in enumerate(egg_rows) if r and r[0] == "Egg"), None
    )
    if price_header_row is None:
        raise ExportError("Eggs: price block with header 'Egg' not found")
    ph = [str(h).strip() if h else "" for h in egg_rows[price_header_row]]
    for r in egg_rows[price_header_row + 1 :]:
        if not r or not isinstance(r[0], str) or not r[0].startswith("Egg "):
            break
        row = {ph[i]: (r[i] if i < len(r) else None) for i in range(len(ph))}
        e = int(r[0].split()[1])
        total = sum(odds[e].values())
        if abs(total - 1) > 1e-9:
            raise ExportError(f"Eggs: Egg {e} odds add up to {total}, not 1")
        eggs.append(
            {
                "index": e,
                "id": egg_ids[e - 1],
                "price": num(row, "Price (coins)", f"Eggs '{r[0]}'"),
                "odds": odds[e],
            }
        )

    # Spores from the manifest, rarity from the name "(Rarity)"
    spores = []
    for i, row in enumerate(by_type.get("spore", [])):
        m = re.fullmatch(r"(.+) \((\w+)\)", row["name"])
        if not m or m.group(2) not in RARITIES:
            raise ExportError(f"manifest spore {row['id']}: name must end in '(Rarity)'")
        spores.append(
            {
                "index": i + 1,
                "id": row["id"],
                "name": m.group(1),
                "rarity": m.group(2),
                "goldId": row["id"] + "_gold",
                "rainbowId": row["id"] + "_rainbow",
            }
        )
    for rar in rarities:
        have = sum(1 for s in spores if s["rarity"] == rar["name"])
        if have != rar["count"]:
            raise ExportError(
                f"{rar['name']}: Eggs tab says {rar['count']} spores, manifest has {have}"
            )

    # Training
    train_ids = ids("training_object")
    training = []
    vip = None
    for i, r in enumerate(table(sheets, "Training")):
        w = f"Training row {i + 2}"
        tier = need(r, "Tier", w)
        entry = {
            "name": need(r, "Object", w),
            "rebirthsNeeded": num(r, "Rebirths needed", w),
            "perRep": num(r, "Strength per rep", w),
        }
        if tier == "VIP":
            entry["id"] = "train_vip_spore_altar"
            entry["vipOnly"] = True
            vip = entry
        else:
            t = int(tier)
            tid = train_ids[t - 1] if t - 1 < len(train_ids) else None
            if tid is None or not tid.startswith(f"train_{t:02d}_"):
                raise ExportError(f"{w}: no manifest training_object row for tier {t}")
            entry["tier"] = t
            entry["id"] = tid
            entry["vipOnly"] = False
            training.append(entry)
    if vip is None:
        raise ExportError("Training: VIP row missing")

    # Playtime gifts: minutes rise from gift to gift; each kind uses its own columns.
    rewards = []
    for i, r in enumerate(table(sheets, "Rewards")):
        w = f"Rewards row {i + 2}"
        if int(num(r, "Gift", w)) != i + 1:
            raise ExportError(f"{w}: gifts must run 1, 2, 3...")
        kind = need(r, "Kind", w)
        entry = {
            "index": i + 1,
            "minutes": num(r, "Minutes played", w),
            "kind": kind,
            "amount": num(r, "Amount", w),
        }
        if rewards and entry["minutes"] <= rewards[-1]["minutes"]:
            raise ExportError(f"{w}: minutes must rise from gift to gift")
        if kind == "egg":
            entry["egg"] = int(num(r, "Egg", w))
            if not 1 <= entry["egg"] <= len(eggs):
                raise ExportError(f"{w}: there is no Egg {entry['egg']}")
        elif kind == "spore":
            entry["rarity"] = need(r, "Rarity", w)
            entry["variant"] = need(r, "Variant", w)
            if entry["rarity"] not in RARITIES:
                raise ExportError(f"{w}: unknown rarity {entry['rarity']!r}")
            if entry["variant"] not in ("normal", "gold", "rainbow"):
                raise ExportError(f"{w}: variant must be normal, gold or rainbow")
        elif kind == "boost":
            entry["boost"] = need(r, "Boost", w)
            entry["boostMinutes"] = num(r, "Boost minutes", w)
            if entry["boost"] not in ("training", "coins", "xp"):
                raise ExportError(f"{w}: boost must be training, coins or xp")
            if entry["amount"] <= 1 or entry["boostMinutes"] <= 0:
                raise ExportError(f"{w}: a boost needs an amount over 1 and some minutes")
        elif kind != "coins":
            raise ExportError(f"{w}: kind must be coins, boost, egg or spore (got {kind!r})")
        if kind in ("egg", "spore") and entry["amount"] not in range(1, MAX_REWARD_SPORES + 1):
            raise ExportError(f"{w}: amount must be 1 to {MAX_REWARD_SPORES} for {kind}")
        rewards.append(entry)

    # Contracts: 20 zones per world, worlds numbered 1, 2... in zone order.
    worlds = sorted({z["world"] for z in zones})
    if worlds != list(range(1, len(worlds) + 1)):
        raise ExportError(f"Zones: World column must run 1, 2... (got {worlds})")
    for wi in worlds:
        rows_w = [z["index"] for z in zones if z["world"] == wi]
        first = (wi - 1) * ZONES_PER_WORLD + 1
        if rows_w != list(range(first, first + ZONES_PER_WORLD)):
            raise ExportError(
                f"contract broken: world {wi} must be zones {first}-{first + ZONES_PER_WORLD - 1}"
            )
    if len(molds) != MOLDS_PER_WORLD * max(2, len(worlds)):
        raise ExportError(f"contract broken: {MOLDS_PER_WORLD} molds per world expected")
    checks = [
        ("molds", len(molds), 20),
        ("spores", len(spores), 23),
        ("training objects", len(training), 10),
        ("eggs", len(eggs), 3),
        ("playtime gifts", len(rewards), REWARD_COUNT),
    ]
    for what, got, want in checks:
        if got != want:
            raise ExportError(f"contract broken: {want} {what} expected, found {got}")

    balance = {
        "params": params,
        "zones": zones,
        "molds": molds,
        "rarities": rarities,
        "eggs": eggs,
        "spores": spores,
        "training": training,
        "vipTraining": vip,
        "rewards": rewards,
    }
    assets = [
        {"id": r["id"], "type": r["type"], "name": r["name"], "status": r["status"]}
        for r in manifest
    ]
    return balance, assets


HEADER = """--!strict
-- GENERATED by scripts/export_balance.py from {src}.
-- Do not edit by hand: change the source, then run
--     python scripts/export_balance.py
-- All numbers are placeholders until Lord marks them final in the sheet.

"""


def main() -> int:
    try:
        sheets = read_workbook(SHEET)
        balance, assets = build(sheets, read_manifest())
    except (ExportError, KeyError) as e:
        print(f"export failed: {e}", file=sys.stderr)
        return 1
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    (OUT_DIR / "Balance.luau").write_text(
        HEADER.format(src="balance/balance.xlsx") + "return " + lua(balance) + "\n",
        encoding="utf-8",
        newline="\n",
    )
    (OUT_DIR / "Manifest.luau").write_text(
        HEADER.format(src="design/asset_manifest.csv") + "return " + lua(assets) + "\n",
        encoding="utf-8",
        newline="\n",
    )
    print(
        f"exported {len(balance['zones'])} zones, {len(balance['molds'])} molds, "
        f"{len(balance['spores'])} spores, {len(balance['training'])}+1 training objects, "
        f"{len(balance['eggs'])} eggs, {len(balance['rewards'])} playtime gifts, {len(assets)} manifest IDs"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
