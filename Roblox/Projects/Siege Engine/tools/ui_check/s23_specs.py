"""S23 layout check specs for the roblox-ui checker (verify_ui.py).

The game sizes its UI in fixed pixels (no whole-screen UIScale), so each spec is
written at the smallest phone the checker supports, 640x360, where the checker's
scale is exactly 1 and every number below is what that phone really draws.
Every size comes from the game code and Config (named next to each value).

    python tools/ui_check/s23_specs.py            # writes the JSON specs here
    python <skill>/scripts/verify_ui.py tools/ui_check/*.json
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
W, H = 640, 360

# Config values (src/ReplicatedStorage/Config.lua)
WELCOME_W, WELCOME_H, WELCOME_HEADER = 420, 330, 64   # Config.HudArt.Welcome*
CLOSE = 52                                             # Config.UI.CloseSize
TB = dict(Height=46, Gap=10, WidthScale=0.62, MinWidth=300, MaxWidth=620,
          BoostAbove=36, ExitHintAbove=70, PowerAbove=120)  # Config.TrainingBar
HB = dict(Margin=12, ShortHudBottom=136, StatsRowWidth=436, StatsRowHeight=58,
          StatsRowGap=16, StatsShortRowScale=0.5)      # Config.HotbarArt
ZONE_W, ZONE_H, ZONE_GAP = 260, 36, 6                  # Config.HudArt.Zone*

MONEY_SAMPLES = ["$99.9Qad", "$999Spd"]                # Format.money, longest suffixes
AWAY_SAMPLES = ["Your garden grew for 12h 59m (max)", "Your garden grew for 59 min"]


def label(name, text, size, pos, samples=None, align="center", scale=1.0, stroke=3, colour="onDark", **kw):
    d = {"type": "label", "name": name, "text": text, "size": size, "pos": pos,
         "textColour": colour, "align": align, "textScale": scale, "textStroke": stroke}
    if samples:
        d["samples"] = samples
    d.update(kw)
    return d


def welcome():
    # UiKit.panel: 0.9 x 0.8 of the screen, capped at WelcomeWidth x WelcomeHeight
    pw, ph = min(W * 0.9, WELCOME_W), min(H * 0.8, WELCOME_H)
    top = WELCOME_HEADER + 10
    return {
        "name": "S23WelcomeBack", "theme": "s23_theme.json", "resolution": [W, H], "kind": "modal",
        "children": [{
            "type": "panel", "name": "Card", "colour": "panel", "modal": True,
            "anchor": [0.5, 0.5], "pos": [0.5, 0, 0.5, 0], "size": [0, pw, 0, ph],
            "children": [
                {"type": "frame", "name": "Header", "colour": "green", "size": [1, 0, 0, WELCOME_HEADER], "pos": [0, 0, 0, 0],
                 "overhang": True,  # the header IS the panel's top edge
                 "children": [label("Title", "Welcome back!", [0.5, 0, 0, WELCOME_HEADER - 20], [0, 20, 0, 7], align="left", stroke=4.5)]},
                {"type": "button", "name": "Close", "text": "X", "colour": "red", "size": [0, CLOSE, 0, CLOSE],
                 "pos": [1, -CLOSE + 12, 0, -14], "overhang": True},
                label("AwayText", "<unbound>", [1, -40, 0, 28], [0, 20, 0, top], samples=AWAY_SAMPLES, stroke=2.5),
                {"type": "frame", "name": "AmountRow", "transparent": True, "size": [1, 0, 0, 72], "pos": [0, 0, 0, top + 38],
                 "layout": {"type": "list", "dir": "x", "gap": 10, "align": "center"},
                 "children": [
                     {"type": "frame", "name": "Cash", "colour": "money", "size": [0, 58, 0, 58]},
                     # TextSize 58 in a 66-tall row; AutomaticSize X, so its width is what the panel leaves
                     label("OfflineAmount", "<unbound>", [0, pw - 58 - 10 - 24, 0, 66], [0, 0, 0, 0],
                           samples=MONEY_SAMPLES, colour="money", scale=58 / 66, stroke=4),
                 ]},
                {"type": "button", "name": "Collect", "text": "COLLECT", "colour": "green",
                 "size": [0.62, 0, 0, 76], "pos": [0.19, 0, 1, -90]},
            ]}],
    }


def training():
    # TrainingUi: bottom frame 0.34 wide (230..320 px), 132 tall, 14 px off the bottom
    bw = max(230, min(320, W * 0.34))
    barw = max(min(TB["MinWidth"], W - 32), min(W * TB["WidthScale"], TB["MaxWidth"]))
    return {
        "name": "S23TrainingBar", "theme": "s23_theme.json", "resolution": [W, H], "kind": "hud",
        "children": [
            {"type": "frame", "name": "TrainingBar", "transparent": True, "anchor": [0.5, 1],
             "pos": [0.5, 0, 1, -14], "size": [0, bw, 0, 132],
             "children": [
                 # the three labels stacked above STOP: their group sits above STOP on purpose
                 # (overhang), but inside it they are ordinary siblings the checker compares
                 {"type": "frame", "name": "AboveStop", "transparent": True, "overhang": True,
                  "pos": [0, -20, 0, -TB["PowerAbove"]], "size": [1, 40, 0, TB["PowerAbove"]],
                  "children": [
                      label("PowerCount", "<unbound>", [1, 0, 0, 40], [0, 0, 0, 0], samples=["THROW POWER 999.9K"], colour="money"),
                      label("ExitHint", "Jump to exit", [0, 230, 0, 26], [0.5, -115, 0, TB["PowerAbove"] - TB["ExitHintAbove"]], stroke=2.5),
                      label("BoostTag", "<unbound>", [1, -40, 0, 30], [0, 20, 0, TB["PowerAbove"] - TB["BoostAbove"]], samples=["2x XP  30s"], colour="gold"),
                  ]},
                 {"type": "button", "name": "Stop", "text": "STOP", "colour": "red", "size": [0.66, 0, 0, 72], "pos": [0.17, 0, 0, 0]},
                 {"type": "frame", "name": "LevelBar", "colour": "track", "anchor": [0.5, 0], "pos": [0.5, 0, 0, 72 + TB["Gap"]],
                  "size": [0, barw, 0, TB["Height"]], "overhang": True,  # wider than STOP on purpose
                  "children": [
                      {"type": "frame", "name": "Fill", "colour": "blue", "size": [0.45, 0, 1, -8], "pos": [0, 4, 0, 4]},
                      label("LevelText", "<unbound>", [0.6, -14, 1, -10], [0, 14, 0, 5], samples=["Level 7600"], align="left", overhang=True),
                      label("CountText", "<unbound>", [0.4, -14, 1, -10], [0.6, 0, 0, 5], samples=["99.9M/99.9M"], align="right", overhang=True),
                  ]},
             ]},
        ],
    }


def hud_zone():
    # Hud.layoutStats on a short phone: one row (money + Throw Power), UIScale 0.5,
    # zone strip just above the row. Drawn here already multiplied by that 0.5.
    s = HB["StatsShortRowScale"]
    rw, rh = HB["StatsRowWidth"] * s, HB["StatsRowHeight"] * s
    return {
        "name": "S23HudZoneStrip", "theme": "s23_theme.json", "resolution": [W, H], "kind": "hud",
        "children": [{
            "type": "frame", "name": "Stats", "transparent": True, "anchor": [0, 1],
            "pos": [0, HB["Margin"], 1, -HB["ShortHudBottom"]], "size": [0, rw, 0, rh],
            "children": [
                {"type": "panel", "name": "Money", "colour": "row", "size": [0, 220 * s, 0, 58 * s], "pos": [0, 0, 0, 0]},
                {"type": "panel", "name": "CrankPower", "colour": "row", "size": [0, 200 * s, 0, 48 * s],
                 "pos": [0, (220 + HB["StatsRowGap"]) * s, 0, (58 - 48) * s]},
                label("ZoneText", "<unbound>", [0, ZONE_W * s, 0, ZONE_H * s], [0, 0, 0, -(ZONE_H + ZONE_GAP) * s],
                      samples=["🌋 Zone 20/20", "Zone 20/20"], align="left", overhang=True),
            ]}],
    }


def main():
    import sys
    if len(sys.argv) == 4:  # e.g. 36 38 86 = the old positions
        TB["BoostAbove"], TB["ExitHintAbove"], TB["PowerAbove"] = map(int, sys.argv[1:])
    for spec in (welcome(), training(), hud_zone()):
        (HERE / (spec["name"] + ".json")).write_text(json.dumps(spec, indent=1, ensure_ascii=False), encoding="utf-8")
        print("wrote", spec["name"])


if __name__ == "__main__":
    main()
