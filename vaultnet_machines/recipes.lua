-- Recipe registry for the processing machines. A recipe has 1 or 2 inputs (item + count),
-- one or more outputs and a time in seconds. The smelter does not use this: it asks the
-- engine's cooking recipes.
--
--   vaultnet_machines.register_recipe("grinder", {
--       input = {"default:cobble"}, output = {"default:gravel"}, time = 3})
--   types: "grinder", "compressor", "alloy"
--
-- An input can be a group ("group:tree"): any item of that group set on the ghost slot
-- matches. Recipes with plain item names win over group recipes.
--
-- Which recipes are registered is set by `vaultnet_machines_recipes`:
--   auto     (default) Technic installed: its recipes (they replace ours with the same inputs)
--            and items; our own dusts/plates are not registered but aliased to Technic's.
--            Technic not installed: our own items and the recipe list in recipes_data.lua.
--   technic  only Technic's recipes (falls back to `own` when Technic is not installed)
--   own      only ours, even when Technic is installed (no import)

local M = vaultnet.machines
local recipes = {grinder = {}, compressor = {}, alloy = {}}
local group_recipes = {grinder = {}, compressor = {}, alloy = {}}
M.recipes = recipes
M.group_recipes = group_recipes

-- Settings -------------------------------------------------------------------------------

do
	local has_technic = core.get_modpath("technic") ~= nil
	local mode = core.settings:get("vaultnet_machines_recipes")
	if mode == nil or mode == "" then
		-- the older bool setting still turns the import off
		mode = core.settings:get_bool("vaultnet_machines_import_technic", true) and "auto" or "own"
	end
	if mode ~= "auto" and mode ~= "technic" and mode ~= "own" then
		core.log("warning", ("[vaultnet_machines] unknown vaultnet_machines_recipes = %s, using auto"):format(mode))
		mode = "auto"
	end
	if mode == "technic" and not has_technic then
		core.log("warning", "[vaultnet_machines] vaultnet_machines_recipes = technic but Technic is not installed,"
			.. " using own recipes")
		mode = "own"
	end
	M.recipe_mode = mode
	-- our own items (dusts, plates, grindings) and the recipes that use them
	M.own_items = mode == "own" or not has_technic
	-- the base-game recipes of recipes_data.lua (the ones without own items)
	M.builtins = mode ~= "technic"
	M.import_technic = has_technic and mode ~= "own"
end

-- Registry -------------------------------------------------------------------------------

local function is_group(name) return name:sub(1, 6) == "group:" end

-- name and count of "item 5" / "group:tree 4" (ItemStack() does not keep group names)
local function split(s)
	local name = s:match("^%S+") or ""
	if is_group(name) then return name, tonumber(s:match("%s+(%d+)%s*$")) or 1 end
	local stack = ItemStack(s)
	return stack:get_name(), stack:get_count()
end

local function index_of(inputs)
	local names = {}
	for i, inp in ipairs(inputs) do names[i] = inp[1] end
	table.sort(names)
	return table.concat(names, "/")
end

function M.register_recipe(rtype, def)
	local list = recipes[rtype]
	assert(list, "unknown recipe type " .. tostring(rtype))
	local inputs, outputs, grouped = {}, {}, false
	for i, s in ipairs(def.input) do
		local name, count = split(s)
		inputs[i] = {name, count}
		if is_group(name) then grouped = true end
	end
	table.sort(inputs, function(a, b) return a[1] < b[1] end)
	for i, s in ipairs(def.output) do outputs[i] = ItemStack(s) end
	local key = index_of(inputs)
	local rec = {input = inputs, output = outputs, time = def.time or 3, key = key}
	if not grouped then
		list[key] = rec
		return
	end
	local glist = group_recipes[rtype]
	for i, g in ipairs(glist) do
		if g.key == key then glist[i] = rec; return end
	end
	glist[#glist + 1] = rec
end

-- does item `name` fit the recipe input `spec` (an item name or "group:a,b")?
local function fits(spec, name)
	if spec == name then return true end
	if not is_group(spec) then return false end
	for g in spec:sub(7):gmatch("[^,]+") do
		if core.get_item_group(name, g) == 0 then return false end
	end
	return true
end

-- a group recipe bound to the actual items on the ghost slots, or nil
local function bind(g, names)
	local n = #names
	if n ~= #g.input then return nil end
	for _, order in ipairs(n == 2 and {{1, 2}, {2, 1}} or {{1}}) do
		local ok = true
		for i = 1, n do
			if not fits(g.input[i][1], names[order[i]]) then ok = false; break end
		end
		if ok then
			local inputs = {}
			for i = 1, n do
				local spec = g.input[i][1]
				inputs[i] = {names[order[i]], g.input[i][2], group = is_group(spec) and spec or nil}
			end
			return {input = inputs, output = g.output, time = g.time, key = g.key}
		end
	end
end

-- Recipe for the given input item names (any order), or nil.
function M.lookup(rtype, names)
	local sorted = {}
	for i, n in ipairs(names) do sorted[i] = n end
	table.sort(sorted)
	local r = recipes[rtype][table.concat(sorted, "/")]
	if r then return r end
	for _, g in ipairs(group_recipes[rtype]) do
		r = bind(g, names)
		if r then return r end
	end
end

-- Every recipe of a type (plain and group), for tests and listings.
function M.all_recipes(rtype)
	local out = {}
	for _, r in pairs(recipes[rtype]) do out[#out + 1] = r end
	for _, r in ipairs(group_recipes[rtype]) do out[#out + 1] = r end
	return out
end

-- Registration -----------------------------------------------------------------------------

local function exists(name)
	if is_group(name) then return true end
	return core.registered_items[name] ~= nil or core.registered_aliases[name] ~= nil
end

-- Register the entries of recipes_data.lua that apply: the right configuration, their mods
-- installed, and every item real once the names are translated for the running game.
local function register_data()
	local game = vaultnet.game() or "mtg"
	local count, skipped = 0, 0
	for _, e in ipairs(M.recipe_data) do
		local wanted = (e.own and M.own_items) or (not e.own and M.builtins)
		for _, m in ipairs(wanted and e.mods or {}) do
			if not core.get_modpath(m) then wanted = false end
		end
		if wanted then
			local input = M.translate(game, e.input)
			local output = M.translate(game, type(e.output) == "table" and e.output or {e.output})
			local ok = input ~= nil and output ~= nil
			for _, list in ipairs(ok and {input, output} or {}) do
				for _, s in ipairs(list) do
					if not exists(split(s)) then ok = false end
				end
			end
			if ok then
				M.register_recipe(e[1], {input = input, output = output, time = e.time})
				count = count + 1
			else
				skipped = skipped + 1
			end
		end
	end
	core.log("action", ("[vaultnet_machines] %s recipes: registered %d built-in recipes, skipped %d (items missing)")
		:format(M.recipe_mode, count, skipped))
end

-- Technic's grinding, compressing and alloy recipes, once every mod has registered theirs.
-- Registered after ours, so for the same inputs Technic's recipe wins.
local function import_technic()
	if not M.import_technic or not rawget(_G, "technic") or not technic.recipes then return end
	local count = 0
	for ttype, ours in pairs({grinding = "grinder", compressing = "compressor", alloy = "alloy"}) do
		local set = technic.recipes[ttype]
		for _, rec in pairs(set and set.recipes or {}) do
			local out = type(rec.output) == "table" and rec.output or {rec.output}
			if #rec.input >= 1 and #rec.input <= 2 and #out >= 1 then
				local ok = pcall(M.register_recipe, ours, {input = rec.input, output = out, time = rec.time})
				if ok then count = count + 1 end
			end
		end
	end
	core.log("action", ("[vaultnet_machines] imported %d Technic recipes"):format(count))
end

core.register_on_mods_loaded(function()
	register_data()
	import_technic()
end)
