"""S21 big-numbers economy rewrite (one-off, kept for the record).
Sets each zone's commonest income to NEW_BASE[zone] (the within-zone x1,2,4,8,20,50,150
ladder is kept), then scales each seed/trainer price by how much richer the player is in
the zone they normally buy it in (BUY_ZONE, from tools/pacing_log.luau before the change).
Run from "Projects/Siege Engine": python tools/s21_economy.py
"""
import re, sys

OLD_BASE = [1, 10, 100, 900, 8000, 80000, 7e5, 5.6e6, 45e6, 360e6, 2.9e9, 23e9, 184e9, 1.5e12, 12e12, 94e12, 755e12, 6e15, 48e15, 386e15]
# one number suffix per zone from Autumn Orchard on: 100B, 100T, 100Qa, 100Qi, 100Sx ...
NEW_BASE = [1, 10, 150, 3e3, 75e3, 2.5e6, 100e6] + [100e9 * 1000 ** k for k in range(13)]
MULT = [1, 2, 4, 8, 20, 50, 150]
# zone each item is normally bought in (seeds 2..15, trainers 2..15)
SEED_ZONE = {"Sprouty Seed": 2, "Golden Seed": 2, "Crystal Seed": 3, "Cosmic Seed": 4, "Ember Seed": 7, "Frostbite Seed": 8,
             "Harvest Seed": 9, "Pearl Seed": 10, "Candy Seed": 12, "Geode Seed": 13, "Thunder Seed": 15, "Moon Seed": 15,
             "Dream Seed": 17, "Genesis Seed": 18}
TRAINER_ZONE = {"Pinecone Toss": 2, "Coconut Toss": 2, "Pumpkin Toss": 3, "Giant Melon Toss": 5, "Pineapple Toss": 6,
                "Jackfruit Toss": 7, "Ice Boulder Toss": 8, "Lava Rock Toss": 9, "Giant Gumball Toss": 10, "Geode Toss": 12,
                "Gear Toss": 13, "Meteor Toss": 14, "Moon Rock Toss": 16, "World Seed Toss": 17}
# name -> extra multiplier, hand-tuned after pacing runs so zones 9-10 stay inside the S17 targets
EXTRA = {"Jackfruit Toss": 0.25, "Ice Boulder Toss": 0.15, "Lava Rock Toss": 0.15, "Giant Gumball Toss": 0.15,
         "Frostbite Seed": 0.35, "Harvest Seed": 0.35, "Pearl Seed": 0.35}
if len(sys.argv) > 1:
    for a in sys.argv[1:]:
        k, v = a.split("=")
        EXTRA[k] = float(v)

def lua_num(x):
    if x < 1e6:
        return str(int(round(x))) if abs(x - round(x)) < 1e-9 else repr(x)
    e = 0
    m = x
    while m >= 1000:
        m /= 1000; e += 3
    m = round(m, 3)
    ms = ("%g" % m)
    return f"{ms}e{e}"

def nice(x):
    # 2 significant figures
    from math import log10, floor
    if x < 100: return round(x)
    p = 10 ** (floor(log10(x)) - 1)
    return round(x / p) * p

p = "src/ReplicatedStorage/Config.lua"
s = open(p, encoding="utf-8").read()

# 1. incomes
start = s.index("Config.Critters = {"); end = s.index("\n}\n", start)
block = s[start:end]
count = {}
def inc_sub(m):
    band = int(m.group(2)); i = count.get(band, 0); count[band] = i + 1
    return m.group(1) + "Income = " + lua_num(NEW_BASE[band - 1] * MULT[i]) + ","
block2 = re.sub(r'(Band = (\d+), Rarity = "\w+", )Income = [0-9.e+]+,', inc_sub, block)
assert all(v == 7 for v in count.values()) and len(count) == 20, count
s = s[:start] + block2 + s[end:]

# 2. prices
def scale_price(name, zone, old):
    f = NEW_BASE[zone - 1] / OLD_BASE[zone - 1] * EXTRA.get(name, 1)
    return nice(old * f)
for table, zones in (("Config.Seeds = {", SEED_ZONE), ("Config.CrankStations = {", TRAINER_ZONE)):
    a = s.index(table); b = s.index("\n}\n", a)
    blk = s[a:b]
    def psub(m):
        name = m.group(1)
        if name not in zones: return m.group(0)
        old = float(m.group(3))
        return m.group(0).replace(f"Price = {m.group(3)},", f"Price = {lua_num(scale_price(name, zones[name], old))},")
    blk = re.sub(r'Name = "([^"]+)",(.*?)Price = ([0-9.e+]+),', psub, blk)
    s = s[:a] + blk + s[b:]
open(p, "w", encoding="utf-8").write(s)
print("done")
