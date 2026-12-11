-- EMC (https://codeberg.org/F3mboyPhoenix/emc) support, used when that mod is installed.
--
-- The EMC solver only knows crafting and cooking recipes, so the machines' own items (dusts,
-- plates, grindings), which only a machine makes, would get no value. After the solver has
-- run, each of them is priced from the cheapest machine recipe that makes it:
-- (value of the inputs) / (number made). Repeated until stable, since some are made from others.

local M = vaultnet.machines

emc.register_after_solver_fn(function()
	local own = {}
	for _, def in ipairs(M.own_item_list or {}) do
		local name = "vaultnet_machines:" .. def[1]
		if core.registered_items[name] then own[name] = true end
	end
	if not next(own) then return end

	local function value_of(r)
		local total = 0
		for _, inp in ipairs(r.input) do
			local v = inp[1]:sub(1, 6) ~= "group:" and emc.get(inp[1])
			if not v then return nil end
			total = total + v * inp[2]
		end
		return total
	end

	for _ = 1, 8 do
		local changed = false
		for _, rtype in ipairs({"grinder", "compressor", "alloy"}) do
			for _, r in ipairs(M.all_recipes(rtype)) do
				local out = r.output[1]
				local name = out and out:get_name()
				if #r.output == 1 and own[name] then
					local total = value_of(r)
					local v = total and math.max(1, math.floor(total / out:get_count()))
					local cur = emc.get(name)
					if v and (not cur or v < cur) then emc.set(name, v); changed = true end
				end
			end
		end
		if not changed then break end
	end

	-- the group recipes (group:tree -> tree grindings) need a member's value
	local grindings = "vaultnet_machines:tree_grindings"
	if own[grindings] and not emc.get(grindings) then
		local tree = emc.get("default:tree") or emc.get("mcl_core:tree")
		if tree then emc.set(grindings, math.max(1, math.floor(tree / 4))) end
		local sawdust = "vaultnet_machines:sawdust"
		if own[sawdust] and not emc.get(sawdust) and emc.get(grindings) then
			emc.set(sawdust, math.max(1, math.floor(emc.get(grindings) / 4)))
		end
	end
end)
