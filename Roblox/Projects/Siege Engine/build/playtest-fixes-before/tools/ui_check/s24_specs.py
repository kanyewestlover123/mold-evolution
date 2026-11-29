"""S24 layout check spec for the roblox-ui checker (verify_ui.py): the weather countdown banner.

Same rules as s23_specs.py: written at the smallest phone the checker supports (640x360,
scale 1), every size taken from WeatherClient.client.lua and Config. The banner is text
only (no box), so the check that matters is text_fit: the longest real line must still be
readable after TextScaled shrinks it.

    python tools/ui_check/s24_specs.py
    python <skill>/scripts/verify_ui.py tools/ui_check/S24WeatherBanner.json
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
W, H = 640, 360

STATUS_TOP, STATUS_H, SHORT_MARGIN, SHORT_H = 8, 30, 260, 500  # Config.PopupArt.Status*, ShortStatusMargin, ShortHeight
BANNER_W, BANNER_MARGIN = 660, 12                             # Config.WeatherArt.BannerWidth / BannerMargin

# WeatherClient title: emoji + NAME [+ " by " .. buyer] + "  m:ss" [+ " | Rain next"]
# (a buyer's name is at most 20 characters; events last Config.Weather.Seconds = 3:00)
SAMPLES = [
    "\U0001F338 BLOOM FESTIVAL  2:59",
    "\U0001F36C CANDY RAIN  2:59",
    "✨ AURORA DAY  2:59",
    "\U0001F305 GOLDEN HOUR  2:59",
    "\U0001F338 BLOOM FESTIVAL by ABCDEFGHIJKLMNOPQRST  2:59 | Rain next",
]


def banner():
    width = W - SHORT_MARGIN if H < SHORT_H else min(W - BANNER_MARGIN * 2, BANNER_W)
    return {
        "name": "S24WeatherBanner", "theme": "s23_theme.json", "resolution": [W, H], "kind": "hud",
        "children": [
            {"type": "frame", "name": "EventBanner", "transparent": True, "anchor": [0.5, 0],
             "pos": [0.5, 0, 0, STATUS_TOP], "size": [0, width, 0, STATUS_H],
             "children": [
                 {"type": "label", "name": "EventText", "text": "<unbound>", "samples": SAMPLES,
                  "size": [1, -20, 1, -8], "pos": [0, 10, 0, 4], "textColour": "onDark",
                  "align": "center", "textScale": 1.0, "textStroke": 2.5},
             ]},
        ],
    }


def main():
    spec = banner()
    (HERE / (spec["name"] + ".json")).write_text(json.dumps(spec, indent=1, ensure_ascii=False), encoding="utf-8")
    print("wrote", spec["name"])


if __name__ == "__main__":
    main()
