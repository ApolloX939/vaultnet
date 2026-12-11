-- The machines' own recipe list, in the spirit of Technic's grinder, compressor and alloy
-- furnace (technic/machines/register/{grinder,compressor,alloy}_recipes.lua and grindings.lua),
-- with the same amounts and times.
--
-- Entries are written with Minetest Game names and translated for the running game by
-- M.translate (Mineclonia / VoxeLibre: only true equivalents, see EQUIV below). An entry is only
-- registered when every item exists (recipes.lua checks), so entries for missing ores or mods
-- simply drop out.
--
--   {type, input = {...}, output = "..." or {...}, time = s,
--    own = true       uses our own items (dusts, plates, grindings): only when those are registered
--    mods = {...}}    only when these mods are installed
--
-- With Technic installed (recipe mode auto) the `own` entries are left out and Technic's own
-- recipes are imported on top of the rest, replacing the ones with the same inputs.

local M = vaultnet.machines
local V = function(n) return "vaultnet_machines:" .. n end

-- Name translation -------------------------------------------------------------------------

-- Mineclonia and VoxeLibre (same item names in both). Only items that really are the same
-- thing: a recipe with an item that has no equivalent (tin, bronze, desert sand, ...) is
-- skipped rather than turned into something else.
local EQUIV = {}
EQUIV.mcl = {
	["default:stone"] = "mcl_core:stone",
	["default:cobble"] = "mcl_core:cobble",
	["default:gravel"] = "mcl_core:gravel",
	["default:sand"] = "mcl_core:sand",
	["default:sandstone"] = "mcl_core:sandstone",
	["default:clay_lump"] = "mcl_core:clay_lump",
	["default:clay"] = "mcl_core:clay",
	["default:ice"] = "mcl_core:ice",
	["default:snow"] = "mcl_core:snow",
	["default:snowblock"] = "mcl_core:snowblock",
	["default:coal_lump"] = "mcl_core:coal_lump",
	["default:iron_lump"] = "mcl_raw_ores:raw_iron",
	["default:gold_lump"] = "mcl_raw_ores:raw_gold",
	["default:copper_lump"] = "mcl_copper:raw_copper",
	["default:steel_ingot"] = "mcl_core:iron_ingot",
	["default:gold_ingot"] = "mcl_core:gold_ingot",
	["default:copper_ingot"] = "mcl_copper:copper_ingot",
	["default:diamond"] = "mcl_core:diamond",
	["default:stone_with_coal"] = "mcl_core:stone_with_coal",
	["default:stone_with_iron"] = "mcl_core:stone_with_iron",
	["default:stone_with_gold"] = "mcl_core:stone_with_gold",
	["default:stone_with_diamond"] = "mcl_core:stone_with_diamond",
	["default:wood"] = "mcl_core:wood",
	["bucket:bucket_empty"] = "mcl_buckets:bucket_empty",
	["bucket:bucket_water"] = "mcl_buckets:bucket_water",
}
M.equivalents = EQUIV

local function translate_one(map, s)
	local name, rest = s:match("^(%S+)(.*)$")
	if not name then return s end
	if name:sub(1, 6) == "group:" or name:sub(1, 18) == "vaultnet_machines:" then return s end
	if not map then return s end -- Minetest Game: names as written
	local to = map[name]
	return to and (to .. rest) or nil
end

-- the list with every name translated for `game`, or nil if one has no equivalent there
function M.translate(game, list)
	if game ~= "mtg" and not EQUIV[game] then return nil end -- no machine recipes for this game
	local map = game ~= "mtg" and EQUIV[game] or nil
	local out = {}
	for i, s in ipairs(list) do
		out[i] = translate_one(map, s)
		if not out[i] then return nil end
	end
	return out
end

-- Recipes ----------------------------------------------------------------------------------

M.recipe_data = {
	-- Grinding, base game only
	{"grinder", input = {"default:cobble"}, output = "default:gravel"},
	{"grinder", input = {"default:gravel"}, output = "default:sand"},
	{"grinder", input = {"default:sandstone"}, output = "default:sand 2"},
	{"grinder", input = {"default:desert_sandstone"}, output = "default:desert_sand 2"},
	{"grinder", input = {"default:silver_sandstone"}, output = "default:silver_sand 2"},
	{"grinder", input = {"default:desert_stone"}, output = "default:desert_sand"},
	{"grinder", input = {"default:ice"}, output = "default:snowblock"},
	-- VaultNet extra (Technic has none): ores straight to 2 lumps, gems
	{"grinder", input = {"default:stone_with_coal"}, output = "default:coal_lump 2", time = 5},
	{"grinder", input = {"default:stone_with_iron"}, output = "default:iron_lump 2", time = 5},
	{"grinder", input = {"default:stone_with_copper"}, output = "default:copper_lump 2", time = 5},
	{"grinder", input = {"default:stone_with_tin"}, output = "default:tin_lump 2", time = 5},
	{"grinder", input = {"default:stone_with_gold"}, output = "default:gold_lump 2", time = 5},
	{"grinder", input = {"default:stone_with_diamond"}, output = "default:diamond 2", time = 8},
	{"grinder", input = {"default:stone_with_mese"}, output = "default:mese_crystal 4", time = 8},

	-- Grinding into our own dusts
	{"grinder", own = true, input = {"default:coal_lump"}, output = V"coal_dust 2"},
	{"grinder", own = true, input = {"default:iron_lump"}, output = V"iron_dust 2"},
	{"grinder", own = true, input = {"default:copper_lump"}, output = V"copper_dust 2"},
	{"grinder", own = true, input = {"default:tin_lump"}, output = V"tin_dust 2"},
	{"grinder", own = true, input = {"default:gold_lump"}, output = V"gold_dust 2"},
	{"grinder", own = true, input = {"default:stone"}, output = V"stone_dust"},
	{"grinder", own = true, input = {"default:sand"}, output = V"stone_dust"},
	{"grinder", own = true, input = {"default:desert_sand"}, output = V"stone_dust"},
	{"grinder", own = true, input = {"default:silver_sand"}, output = V"stone_dust"},
	-- ingots back to dust
	{"grinder", own = true, input = {"default:steel_ingot"}, output = V"iron_dust"},
	{"grinder", own = true, input = {"default:copper_ingot"}, output = V"copper_dust"},
	{"grinder", own = true, input = {"default:tin_ingot"}, output = V"tin_dust"},
	{"grinder", own = true, input = {"default:gold_ingot"}, output = V"gold_dust"},
	{"grinder", own = true, input = {"default:bronze_ingot"}, output = V"bronze_dust"},
	-- wood
	{"grinder", own = true, input = {"group:tree"}, output = V"tree_grindings 4"},
	{"grinder", own = true, input = {"group:wood"}, output = V"tree_grindings"},
	{"grinder", own = true, input = {V"tree_grindings"}, output = V"sawdust 4"},

	-- Grinding, other mods
	{"grinder", mods = {"farming"}, input = {"farming:seed_wheat"}, output = "farming:flour"},
	{"grinder", mods = {"everness"}, input = {"everness:coral_deep_ocean_sandstone_block"}, output = "everness:coral_deep_ocean_sand 2"},
	{"grinder", mods = {"everness"}, input = {"everness:coral_sandstone"}, output = "everness:coral_sand 2"},
	{"grinder", mods = {"everness"}, input = {"everness:coral_white_sandstone"}, output = "everness:coral_white_sand 2"},
	{"grinder", mods = {"everness"}, input = {"everness:crystal_forest_deep_ocean_sandstone_block"}, output = "everness:crystal_forest_deep_ocean_sand 2"},
	{"grinder", mods = {"everness"}, input = {"everness:crystal_sandstone"}, output = "everness:crystal_sand 2"},
	{"grinder", mods = {"everness"}, input = {"everness:cursed_lands_deep_ocean_sandstone_block"}, output = "everness:cursed_lands_deep_ocean_sand 2"},
	{"grinder", mods = {"everness"}, input = {"everness:cursed_sandstone_block"}, output = "everness:cursed_sand 2"},
	{"grinder", mods = {"everness"}, input = {"everness:mineral_sandstone"}, output = "everness:mineral_sand 2"},
	{"grinder", own = true, mods = {"moreores"}, input = {"moreores:silver_lump"}, output = V"silver_dust 2"},
	{"grinder", own = true, mods = {"moreores"}, input = {"moreores:mithril_lump"}, output = V"mithril_dust 2"},
	{"grinder", own = true, mods = {"moreores"}, input = {"moreores:silver_ingot"}, output = V"silver_dust"},
	{"grinder", own = true, mods = {"moreores"}, input = {"moreores:mithril_ingot"}, output = V"mithril_dust"},
	{"grinder", own = true, mods = {"nether"}, input = {"nether:nether_lump"}, output = V"nether_dust 2"},

	-- Compressing
	{"compressor", input = {"default:sand 2"}, output = "default:sandstone", time = 4},
	{"compressor", input = {"default:desert_sand 2"}, output = "default:desert_sandstone", time = 4},
	{"compressor", input = {"default:silver_sand 2"}, output = "default:silver_sandstone", time = 4},
	{"compressor", input = {"default:snowblock"}, output = "default:ice", time = 4},
	{"compressor", input = {"default:desert_sand"}, output = "default:desert_stone", time = 4},
	-- VaultNet extra
	{"compressor", input = {"default:clay_lump 4"}, output = "default:clay", time = 4},
	{"compressor", input = {"default:snow 4"}, output = "default:snowblock", time = 4},
	-- own items
	{"compressor", own = true, input = {"default:copper_ingot 5"}, output = V"copper_plate", time = 4},
	{"compressor", own = true, input = {V"coal_dust 4"}, output = V"graphite", time = 4},
	{"compressor", own = true, input = {V"sawdust 4"}, output = "default:wood", time = 4},
	-- other mods
	{"compressor", mods = {"everness"}, input = {"everness:coral_deep_ocean_sand 2"}, output = "everness:coral_deep_ocean_sandstone_block", time = 4},
	{"compressor", mods = {"everness"}, input = {"everness:coral_sand 2"}, output = "everness:coral_sandstone", time = 4},
	{"compressor", mods = {"everness"}, input = {"everness:coral_white_sand 2"}, output = "everness:coral_white_sandstone", time = 4},
	{"compressor", mods = {"everness"}, input = {"everness:crystal_forest_deep_ocean_sand 2"}, output = "everness:crystal_forest_deep_ocean_sandstone_block", time = 4},
	{"compressor", mods = {"everness"}, input = {"everness:crystal_sand 2"}, output = "everness:crystal_sandstone", time = 4},
	{"compressor", mods = {"everness"}, input = {"everness:cursed_lands_deep_ocean_sand 2"}, output = "everness:cursed_lands_deep_ocean_sandstone_block", time = 4},
	{"compressor", mods = {"everness"}, input = {"everness:cursed_sand 2"}, output = "everness:cursed_sandstone_block", time = 4},
	{"compressor", mods = {"everness"}, input = {"everness:mineral_sand 2"}, output = "everness:mineral_sandstone", time = 4},
	{"compressor", mods = {"nether"}, input = {"nether:brick 9"}, output = "nether:brick_compressed", time = 4},
	{"compressor", mods = {"nether"}, input = {"nether:brick_compressed 9"}, output = "nether:nether_lump", time = 4},
	{"compressor", mods = {"nether"}, input = {"nether:rack"}, output = "nether:brick", time = 4},
	{"compressor", mods = {"nether"}, input = {"nether:rack_deep"}, output = "nether:brick_deep", time = 4},

	-- Alloying
	{"alloy", input = {"default:copper_ingot 7", "default:tin_ingot"}, output = "default:bronze_ingot 8", time = 12},
	{"alloy", own = true, input = {V"copper_dust 7", V"tin_dust"}, output = V"bronze_dust 8", time = 12},
	{"alloy", input = {"default:ice", "bucket:bucket_empty"}, output = "bucket:bucket_water", time = 1},
}
