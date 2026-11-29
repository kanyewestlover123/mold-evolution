# molds_all.py - the build order. build.py imports MOLDS from here.
from designs import mold_01_bread
from molds_a import mold_02_blue, mold_03_green, mold_04_red, mold_05_black, mold_06_gray_fuzz
from molds_b import mold_07_orange, mold_08_gray_rot, mold_09_water, mold_10_pink, mold_11_purple, mold_12_yellow
from molds_c import (
    mold_13_cheese_rind,
    mold_14_slime,
    mold_15_zombie,
    mold_16_mycelium,
    mold_17_snow,
    mold_18_lava,
    mold_19_moon,
    mold_20_king_cosmic,
)

MOLDS = [
    ("mold_01_bread", mold_01_bread),
    ("mold_02_blue", mold_02_blue),
    ("mold_03_green", mold_03_green),
    ("mold_04_red", mold_04_red),
    ("mold_05_black", mold_05_black),
    ("mold_06_gray_fuzz", mold_06_gray_fuzz),
    ("mold_07_orange", mold_07_orange),
    ("mold_08_gray_rot", mold_08_gray_rot),
    ("mold_09_water", mold_09_water),
    ("mold_10_pink", mold_10_pink),
    ("mold_11_purple", mold_11_purple),
    ("mold_12_yellow", mold_12_yellow),
    ("mold_13_cheese_rind", mold_13_cheese_rind),
    ("mold_14_slime", mold_14_slime),
    ("mold_15_zombie", mold_15_zombie),
    ("mold_16_mycelium", mold_16_mycelium),
    ("mold_17_snow", mold_17_snow),
    ("mold_18_lava", mold_18_lava),
    ("mold_19_moon", mold_19_moon),
    ("mold_20_king_cosmic", mold_20_king_cosmic),
]
