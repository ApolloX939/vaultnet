-- Minetest Game recipes.

local S, G = "default:steel_ingot", "default:glass"
local V = function(n) return "vaultnet_components:" .. n end

core.register_craft({
	output = "vaultnet_power:generator",
	recipe = {
		{V"casing", V"coupler", V"casing"},
		{V"coil", "default:furnace", V"coil"},
		{S, V"circuit", S},
	},
})

core.register_craft({
	output = "vaultnet_power:solar",
	recipe = {
		{G, G, G},
		{V"circuit", V"circuit", V"circuit"},
		{V"coil", V"coupler", V"coil"},
	},
})

-- batteries (named by tier and charge level; a new one is empty, level 0)
local C, D = "default:copper_ingot", "default:diamond"
core.register_craft({
	output = "vaultnet_power:battery_small_0",
	recipe = {{S, V"capacitor", S}, {C, V"capacitor", C}, {S, S, S}},
})
core.register_craft({
	output = "vaultnet_power:battery_medium_0",
	recipe = {{V"capacitor", V"circuit", V"capacitor"}, {V"casing", V"capacitor", V"casing"}, {S, S, S}},
})
core.register_craft({
	output = "vaultnet_power:battery_large_0",
	recipe = {{V"capacitor", V"processor", V"capacitor"}, {V"capacitor", V"casing", V"capacitor"}, {V"casing", D, V"casing"}},
})
