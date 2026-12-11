# vaultnet_wireless

Optional. Wireless relays link networks over any distance, by name.

- Right-click a relay to name it. **Relays with the same name link**: their networks become
  one, and the far end does not need a core (it can be just a relay plus devices).
- `base` is a **public** name: anyone who names a relay `base` joins the link.
- `apollo:base` is a **private** name: only the player `apollo` (or someone with the
  `vaultnet_admin` privilege) can give a relay that name, so nobody else can join by typing it.
  Names are letters, digits and `_ . - :` (48 characters at most, at most one colon).
- Two or more relays of a name are **forceloaded** (transient forceloads, re-applied on every
  start from a name index kept in mod storage) so the link keeps working while nobody is
  near. This uses the server's `max_forceloaded_blocks`; the formspec says when it ran out,
  and the relay tries again every 10 seconds. A relay with no partner in range is not forceloaded.
- **Idle release:** a link's *members* are the players who placed its relays plus the owner and
  access list of the core it reaches. Once none of them has been online for 5 minutes
  (`vaultnet_wireless_idle_release`, 0 = never), the link's forceloads are released and come back
  as soon as a member joins. Nothing is lost: items stay in the drives, and the far end just stops
  while it is unloaded (as if nobody were near). Members and the time one was last seen are kept in
  mod storage, so a server that was down longer than that starts with the link released. A link
  whose members are not known yet (no core seen, relays placed by WorldEdit) keeps forceloading.
- **No power** (with `vaultnet_require_power`): once a relay sees its core without power, or is off
  itself, for a minute (`vaultnet_wireless_unpowered_release`, 0 = never), the link's forceloads are
  released too. Every 5 minutes it is forceloaded for 30 seconds to see whether power came back (a
  solar panel at dawn, a grid behind an adapter), and a relay that sees its core powered again wakes
  it at once. A link whose core end is not loaded gives no reading and keeps forceloading.
- A forceload keeps only the relay's own map block (16x16x16 nodes) loaded. Devices of the far
  network outside that block stop while nobody is near, so keep the far relay close to what it feeds.
- The name lives in the relay's node meta. The index (name -> positions) is only a cache to
  find partners and their blocks; it self-heals from the nodes (LBM + upkeep ABM) and stale
  entries are dropped when a position no longer holds a relay.
- Cable stubs only appear on sides that have a cable (or other device).
- Settings: `vaultnet_wireless_enabled`, `vaultnet_wireless_range` (0 = unlimited),
  `vaultnet_wireless_forceload`, `vaultnet_wireless_idle_release` (seconds, default 300),
  `vaultnet_wireless_unpowered_release` (seconds, default 60).

Textures: `tools/gen_wireless_textures.py vaultnet_wireless` (needs Pillow).
