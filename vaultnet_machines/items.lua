-- The machines' own items: dusts, plates and wood grindings, the same set Technic's grinder and
-- compressor make. Registered only when we use our own recipes (Technic not installed, or
-- vaultnet_machines_recipes = own). With Technic in charge, each of our names is an alias for
-- the Technic item, and without Technic each Technic name is an alias for ours, so a world can
-- switch between the two without losing items.
--
--   cook   the item a dust smelts into (Minetest Game name, translated like the recipes)
--   fuel   burn time in seconds
--   mods   only registered when these mods are installed

local M = vaultnet.machines

local ITEMS = {
	{"coal_dust", "Coal Dust", technic = "technic:coal_dust", fuel = 50},
	{"iron_dust", "Iron Dust", technic = "technic:wrought_iron_dust", cook = "default:steel_ingot"},
	{"copper_dust", "Copper Dust", technic = "technic:copper_dust", cook = "default:copper_ingot"},
	{"tin_dust", "Tin Dust", technic = "technic:tin_dust", cook = "default:tin_ingot"},
	{"gold_dust", "Gold Dust", technic = "technic:gold_dust", cook = "default:gold_ingot"},
	{"bronze_dust", "Bronze Dust", technic = "technic:bronze_dust", cook = "default:bronze_ingot"},
	{"stone_dust", "Stone Dust", technic = "technic:stone_dust", cook = "default:stone"},
	{"silver_dust", "Silver Dust", technic = "technic:silver_dust", cook = "moreores:silver_ingot", mods = {"moreores"}},
	{"mithril_dust", "Mithril Dust", technic = "technic:mithril_dust", cook = "moreores:mithril_ingot", mods = {"moreores"}},
	{"nether_dust", "Nether Dust", technic = "technic:nether_dust", cook = "nether:nether_ingot", mods = {"nether"}},
	{"copper_plate", "Copper Plate", technic = "technic:copper_plate"},
	{"graphite", "Graphite", technic = "technic:graphite"},
	{"tree_grindings", "Tree Grindings", technic = "technic:common_tree_grindings", fuel = 8},
	{"sawdust", "Sawdust", technic = "technic:sawdust", fuel = 6},
}
M.own_item_list = ITEMS

local function mods_ok(def)
	for _, m in ipairs(def.mods or {}) do
		if not core.get_modpath(m) then return false end
	end
	return true
end

-- the game's name for a Minetest Game ingredient, or nil when the game has none
local function game_name(name)
	local t = M.translate(vaultnet.game() or "mtg", {name})
	return t and t[1]
end

-- does the item a dust smelts into exist in this game? (decided at load time, so only by name)
local function ingot_known(def)
	if not def.cook then return true end
	if def.cook:sub(1, 8) ~= "default:" then return true end -- a mod's own item: its mod is checked
	local game = vaultnet.game()
	if game == "mtg" then return true end
	return game_name(def.cook) ~= nil
end

local game = vaultnet.game()
if not M.own_items then
	-- Technic in charge: our names stand for its items
	for _, def in ipairs(ITEMS) do core.register_alias("vaultnet_machines:" .. def[1], def.technic) end
	return
end
if game ~= "mtg" and not M.equivalents[game or ""] then return end -- no own items for this game

local registered = {}
for _, def in ipairs(ITEMS) do
	local name = "vaultnet_machines:" .. def[1]
	if mods_ok(def) and ingot_known(def) then
		core.register_craftitem(name, {
			description = def[2],
			inventory_image = "vaultnet_machines_" .. def[1] .. ".png",
		})
		registered[#registered + 1] = def
		if not core.get_modpath("technic") then core.register_alias(def.technic, name) end
	end
end

-- smelting and fuel, once every item of every mod exists
core.register_on_mods_loaded(function()
	for _, def in ipairs(registered) do
		local name = "vaultnet_machines:" .. def[1]
		local cook = def.cook and game_name(def.cook)
		if cook and core.registered_items[cook] then
			core.register_craft({type = "cooking", output = cook, recipe = name})
		end
		if def.fuel then core.register_craft({type = "fuel", recipe = name, burntime = def.fuel}) end
	end
end)

-- Optional: clear the vanilla crafts that make sand <-> sandstone loops, the way Technic does
-- (the grinder and compressor take over those).
if game == "mtg" and core.settings:get_bool("vaultnet_machines_clear_sand_crafts", false) then
	core.register_on_mods_loaded(function()
		for _, kind in ipairs({"", "desert_", "silver_"}) do
			local sand, stone = "default:" .. kind .. "sand", "default:" .. kind .. "sandstone"
			core.clear_craft({type = "shaped", recipe = {{sand, sand}, {sand, sand}}})
			core.clear_craft({recipe = {{stone}}})
		end
	end)
end
