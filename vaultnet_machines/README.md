# vaultnet_machines

Optional. Network-fed processing machines in the style of Technic's: **Smelter**, **Grinder**,
**Compressor** and **Alloy Furnace**.

- Like the autocrafter, a machine does ONE job. Right-click and drop the input item (the Alloy Furnace
  takes two) on its ghost slot(s); the formspec shows what it will make and how long it takes. It takes the
  inputs out of the network, works for the recipe time, and stores the results back (output the network
  cannot take waits in a buffer you can empty by hand). It never touches stock you did not point it at.
- Recipes: the **Smelter** uses the engine's cooking recipes. The others use a registry
  (`vaultnet_machines.register_recipe(type, {input = {...}, output = {...}, time = s})`, types `grinder`,
  `compressor`, `alloy`). An input can be a group (`group:tree`): any item of the group on the ghost slot
  matches, and the formspec says which group it matched.
- The Grinder, Compressor and Alloy Furnace offer the same recipes as Technic's, with the same amounts and
  times (list in `recipes_data.lua`). Which ones are used is set by `vaultnet_machines_recipes`:

  | Setting | Technic installed | Technic not installed |
  |---|---|---|
  | `auto` (default) | Technic's recipes and items; ours are aliases for them | our own items and recipes |
  | `technic` | Technic's recipes only | our own (with a warning) |
  | `own` | our own items and recipes, no import | our own items and recipes |

  Our own items: coal, iron, copper, tin, gold, bronze and stone dust (plus silver and mithril with
  `moreores`, nether dust with `nether`), copper plate, graphite, tree grindings and sawdust. Each dust smelts
  back into its ingot, ingots grind into dust, coal dust, grindings and sawdust burn. Without Technic, the
  Technic names (`technic:copper_dust`, ...) are aliases for ours, and with Technic ours are aliases for
  Technic's, so a world can switch either way without losing items.

  | Grinder | Compressor | Alloy Furnace |
  |---|---|---|
  | cobble > gravel > sand > stone dust | 2 sand > sandstone (all three kinds) | 7 copper + tin > 8 bronze (ingots or dusts, 12 s) |
  | sandstones > 2 sand, desert stone > desert sand | desert sand > desert stone | ice + empty bucket > water bucket |
  | ice > snow block | snow block > ice, 4 snow > snow block | |
  | lumps > 2 dust, ingot > dust, stone > stone dust | 5 copper ingots > copper plate | |
  | any tree > 4 grindings, any planks > 1 grindings | 4 coal dust > graphite | |
  | grindings > 4 sawdust | 4 sawdust > planks, 4 clay lumps > clay | |
  | ores > 2 lumps, diamond and mese ores (VaultNet extra) | everness and nether recipes when installed | |

  Technic-only progression (steels, brass, silicon wafers, rubber, composite plates, uranium) comes only
  from Technic's own recipes. `vaultnet_machines_clear_sand_crafts` removes the vanilla sand/sandstone
  crafts the way Technic does (off by default).
- With `vaultnet_require_power` on a machine draws 1 unit/s idle and 10-14 units/s while working (see
  `vaultnet_power`), so batteries help. It acts with its placer's rights on the core.
- Settings: `vaultnet_machines_enabled`, `vaultnet_machines_speed`, `vaultnet_machines_recipes`,
  `vaultnet_machines_clear_sand_crafts` (`vaultnet_machines_import_technic` off still means `own`).

Textures: `tools/gen_machine_textures.py vaultnet_machines` and `tools/gen_machine_item_textures.py vaultnet_machines`
(needs Pillow).
