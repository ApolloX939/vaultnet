-- VaultNet ships its recipes only for Minetest Game (recipes_mtg.lua, loaded when `default` exists).
-- On Mineclonia and VoxeLibre there is no `default`, so this mod, which loads after every VaultNet
-- sub-mod, asks vaultnet_api to register those same recipes with the ingredients translated to
-- their items. Both games use the same item names; the table is vaultnet.materials.mcl in
-- vaultnet_api/src/materials.lua. A recipe whose items are missing is skipped (and logged).

if vaultnet.game() ~= "mcl" then return end

-- Digging: the games' tools use pickaxey/handy (vaultnet.groups() adds those) and the node's
-- _mcl_hardness, which mcl_autogroup reads once all mods are loaded. Set it here, before then,
-- on every VaultNet node, with metal sounds where a node has none.
local metal = rawget(_G, "mcl_sounds") and mcl_sounds.node_sound_metal_defaults
	and mcl_sounds.node_sound_metal_defaults() or nil
for name, def in pairs(core.registered_nodes) do
	if name:match("^vaultnet_") then
		local over = {}
		if def._mcl_hardness == nil then over._mcl_hardness = 3.5 end
		if def._mcl_blast_resistance == nil then over._mcl_blast_resistance = 6 end
		if def.sounds == nil and metal then over.sounds = metal end
		if next(over) then core.override_item(name, over) end
	end
end

vaultnet.register_recipes("mcl", {
	"vaultnet_components", "vaultnet_core", "vaultnet_cables", "vaultnet_drives", "vaultnet_io",
	"vaultnet_power", "vaultnet_machines", "vaultnet_autocrafter", "vaultnet_wireless",
})
