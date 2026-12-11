# vaultnet_mcl

VaultNet on **Mineclonia** and **VoxeLibre**. Does nothing in other games.

- Registers every VaultNet crafting recipe (the parts' `recipes_mtg.lua`) with the ingredients
  translated by `vaultnet.materials.mcl` in `vaultnet_api/src/materials.lua`: iron for steel, copper for
  copper and bronze, redstone for mese fragments, lapis and lapis blocks for mese crystals and mese blocks,
  diamonds as they are. A recipe that would need an item the game does not have is skipped, and the log
  says how many were registered and skipped.
- Makes VaultNet's nodes diggable with pickaxes (and by hand, slowly): the `pickaxey`/`handy` groups come
  from `vaultnet.groups()`, the hardness (3.5, like a furnace) and metal sounds are set here.
- The machines (`vaultnet_machines`) use the game's own furnace recipes in the Smelter and translate their
  grinder/compressor recipes where the game has the same item (there is no tin, bronze, desert or silver
  sand), see `vaultnet_machines/recipes_data.lua`.

The Technic and Techage power adapters only exist when those mods are installed; they are not
written for these games.
