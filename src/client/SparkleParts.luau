--!strict
-- SparkleParts: the Glow_/Glass_ meshes in each model that are only floating bits
-- (sparkles, spores, embers, snow). SparkleController animates these.
--
-- Measured in Studio on 3 December 2026 from the installed voxel models
-- (scripts/measure_sparkles.luau): each mesh was split into its separate pieces,
-- and a mesh is listed when at least 75% of its pieces float more than 0.2 studs
-- clear of the rest of the model. Eyes, trims and gems touch the body, so they
-- are never listed. Re-measure after rebuilding or re-importing a model.

local SparkleParts: { [string]: { string } } = {
	egg_01 = { "Glow_B6FF8F" },
	egg_02 = { "Glow_BFE6FF" },
	egg_03 = { "Glow_FFE36B" },
	hub_egg_area = { "Glow_D8FFC8" },
	hub_fuse_station = { "Glow_FFE9A0" },
	hub_rebirth_station = { "Glow_F0C8FF", "Glow_FFE36B" },
	hub_teleport_station = { "Glow_BFF6FF" }, -- motes only, by design (hub_teleport.py)
	-- World 2 (measured 6 December 2026 with the stricter rule in
	-- scripts/measure_sparkles.luau). Left out on purpose: hub2_ground (World 1's
	-- floor has none), the rebirth station's Glow_FFFFFF (its orb sits off the axis
	-- and would drift out of the ring), the teleport station's Glow_2EE6FF (a warp
	-- ring in SpinParts), the ground rings of units 25, 32 and 39 and the crystal
	-- ring round unit_40_boss. hub_world_portal keeps its designed motes
	-- (assets/hub/_build/hub2.py).
	hub2_egg_area = { "Glow_FFF3B0" },
	hub2_fuse_station = { "Glow_FFE9A0", "Glow_FFFFFF" },
	hub2_rebirth_station = { "Glow_F0C8FF", "Glow_FFE36B" },
	hub2_teleport_station = { "Glow_BFF6FF", "Glow_FFFFFF" },
	hub_world_portal = { "Glow_C8FFB0", "Glow_E6D6FF" },
	hub_vip_area = { "Glow_FFE9A0", "Glow_FFFFFF" },
	mold_05_black = { "Glow_7CFF4F" },
	mold_08_gray_rot = { "Glass_B5FF8A_45" },
	mold_09_water = { "Glass_BDF4FF_45" },
	mold_10_pink = { "Glow_FF5FA2" },
	mold_17_snow = { "Glow_D9F6FF" },
	mold_18_lava = { "Glow_FF4A00", "Glow_FFB000" },
	spore_c02_fuzz_gold = { "Glow_FFFFFF" },
	spore_c02_fuzz_rainbow = { "Glow_FFFFFF" },
	spore_e13_slimeling_gold = { "Glow_FFFFFF" },
	spore_e13_slimeling_rainbow = { "Glow_FFFFFF" },
	spore_e14_zombie_sprout_gold = { "Glow_FFFFFF" },
	spore_e15_glow_cap = { "Glow_C8FAFF" },
	spore_e15_glow_cap_gold = { "Glow_FFFFFF" },
	spore_e15_glow_cap_rainbow = { "Glow_FFFFFF" },
	spore_l16_frost_bloom = { "Glow_BDF4FF", "Glow_FFFFFF" },
	spore_l16_frost_bloom_gold = { "Glow_FFD23F", "Glow_FFFFFF" },
	spore_l16_frost_bloom_rainbow = { "Glow_FFFFFF" },
	spore_l17_lava_puff = { "Glow_FFB000" },
	spore_l17_lava_puff_gold = { "Glow_FFFFFF" },
	spore_l17_lava_puff_rainbow = { "Glow_FFFFFF" },
	spore_l18_mycelian = { "Glow_BFFFF2" },
	spore_l18_mycelian_gold = { "Glow_FFFFFF" },
	spore_l18_mycelian_rainbow = { "Glow_FFFFFF" },
	spore_m19_moon_dust = { "Glow_FFE36B" },
	spore_m19_moon_dust_gold = { "Glow_FFB300", "Glow_FFFFFF" },
	spore_r09_pond_puff_gold = { "Glow_FFFFFF" },
	spore_r09_pond_puff_rainbow = {
		"Glow_36D6FF",
		"Glow_4DFF6A",
		"Glow_5B6BFF",
		"Glow_FF3B3B",
		"Glow_FF9A1F",
		"Glow_FFE53B",
		"Glow_FFFFFF",
	},
	spore_r10_cheese_bit_gold = { "Glow_FFFFFF" },
	spore_r10_cheese_bit_rainbow = { "Glow_FF9A1F", "Glow_FFE53B" },
	spore_r11_wet_boot_gold = { "Glow_FFFFFF" },
	spore_r11_wet_boot_rainbow = { "Glow_FFFFFF" },
	spore_r12_rusty_gear_gold = { "Glow_FFFFFF" },
	spore_r12_rusty_gear_rainbow = { "Glow_FFFFFF" },
	spore_s21_glitch = { "Glow_B6FF3A" },
	spore_s22_rainbow_puff = { "Glow_FFE36B" },
	spore_s23_void_sporeling = { "Glow_E6D4FF" },
	spore_s23_void_sporeling_gold = { "Glow_FFFFFF" },
	spore_u06_dust_bunny_gold = { "Glow_FFFFFF" },
	spore_u06_dust_bunny_rainbow = {
		"Glow_36D6FF",
		"Glow_4DFF6A",
		"Glow_5B6BFF",
		"Glow_C04DFF",
		"Glow_FF9A1F",
		"Glow_FFE53B",
		"Glow_FFFFFF",
	},
	spore_u07_damp_patch_gold = { "Glow_FFFFFF" },
	spore_u07_damp_patch_rainbow = { "Glow_FF3B3B", "Glow_FF9A1F", "Glow_FFE53B", "Glow_FFFFFF" },
	spore_u08_old_sock_gold = { "Glow_FFFFFF" },
	spore_u08_old_sock_rainbow = { "Glow_FF3B3B", "Glow_FF9A1F", "Glow_FFFFFF" },
	train_02_wet_sponge = { "Glass_E6F7FF_30", "Glow_FFFFFF" },
	train_04_rotten_log = { "Glow_C8FFB0" },
	train_06_toxic_barrel = { "Glow_D8FF4A" },
	train_07_glowing_spore_pod = { "Glow_FFB3F0" },
	train_09_lava_vent = { "Glow_FFB000" },
	train_10_cosmic_spore_reactor = { "Glow_E6D4FF", "Glow_FFE36B", "Glow_FFFFFF" },
	train_vip_spore_altar = { "Glow_FFE9A0", "Glow_FFFFFF" },
	unit_01_medium = { "Glass_E6F7FF_35", "Glow_FFFFFF" },
	unit_01_small = { "Glass_E6F7FF_35", "Glow_FFFFFF" },
	unit_06_boss = { "Glass_E6F7FF_35", "Glow_FFFFFF" },
	unit_06_medium = { "Glass_E6F7FF_35", "Glow_FFFFFF" },
	unit_06_small = { "Glass_E6F7FF_35", "Glow_FFFFFF" },
	unit_09_medium = { "Glass_4DD0E1_65" },
	unit_11_medium = { "Glass_E6F7FF_35", "Glow_FFFFFF" },
	unit_15_small = { "Glass_E6FF8A_25" },
	unit_17_boss = { "Glass_CFF4FF_60", "Glass_E1F5FE_60", "Glow_FFFFFF" },
	unit_17_medium = { "Glass_CFF4FF_60" },
	unit_17_small = { "Glass_CFF4FF_60", "Glow_FFFFFF" },
	unit_18_boss = { "Glow_FFB000" },
	unit_18_medium = { "Glow_FFB000" },
	unit_21_boss = { "Glass_E6DDFF_55" }, -- dust sucked into the nozzle
	unit_24_boss = { "Glass_FFD1DE_35" }, -- big bubble orbs
	zone_02_fridge_portal = { "Glass_DFF6FF_65" },
	zone_03_bathroom_portal = { "Glass_E6F7FF_35" },
	zone_18_volcano_portal = { "Glow_FFB000" },
	zone_31_steam_springs_portal = { "Glass_FFFFFF_50" }, -- steam puffs
	zone_32_filter_forest_portal = { "Glow_FFE0C8" },
	zone_35_ion_storm_plains_portal = { "Glow_BFFFF4" },
}

return SparkleParts
