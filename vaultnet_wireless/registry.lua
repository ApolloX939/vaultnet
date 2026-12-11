-- Relay registry: relay name -> positions. The name lives in each relay's node
-- meta (that is the real data); this index only lets us find the other relays of a
-- name, including ones in unloaded areas, and know which blocks to forceload. It is
-- cached in mod storage so links can be restored at startup, and stale entries are
-- pruned when a position no longer holds a relay.
--
-- Presence: a name's *members* are the players who placed its relays plus the owner and
-- everyone on the access list of the core its link reaches (both kept in mod storage, so
-- they are known while the far end is unloaded). When none of them has been online for
-- vaultnet_wireless_idle_release seconds, the name goes to sleep: its forceloads are
-- released (items stay in the drives, the link just stops while unloaded). A member
-- joining wakes it. The time a member was last seen is real time and survives restarts.
-- A name with no known members keeps forceloading, as before.
--
-- Power: a link whose core reports no power (or whose relay is off) for POWER_GRACE seconds
-- also releases its forceloads, since nothing on it works. While it is off it is forceloaded
-- again for PROBE_FOR seconds every PROBE_EVERY seconds, so power that comes back at the far
-- end (solar at dawn, a grid behind an adapter) is noticed; a relay that sees its core powered
-- again wakes it at once. Off is not saved: after a restart the link starts forceloaded.

local R = {}
vaultnet.wireless = R

local storage = core.get_mod_storage()
local FORCELOAD = core.settings:get_bool("vaultnet_wireless_forceload", true)
local RANGE = tonumber(core.settings:get("vaultnet_wireless_range")) or 0
local IDLE_RELEASE = tonumber(core.settings:get("vaultnet_wireless_idle_release")) or 300
local CHECK_EVERY = 10   -- seconds between presence checks
local SAVE_EVERY = 60    -- seconds between saves of the last-seen times while members play
local POWER_GRACE = tonumber(core.settings:get("vaultnet_wireless_unpowered_release")) or 60
local PROBE_EVERY = 300  -- while released for power: seconds between checks of the far end
local PROBE_FOR = 30     -- ... and how long each check forceloads it

local groups = {}   -- name -> {[hash] = pos}
local name_of = {}  -- hash -> name
local forced = {}   -- hash -> true while we hold a forceload for it
local failed = {}   -- hash -> true when the forceload budget was exhausted

-- presence (persisted under "relay_presence")
local owners = {}   -- hash -> name of the player who placed that relay
local core_members = {} -- name -> {player = true}: owner + access list of the linked core
local last_seen = {} -- name -> os.time() a member was last seen online
local asleep = {}   -- name -> true while released because no member is online (not saved)
local off_since = {} -- name -> R.clock() when a relay first saw the link without power
local off_last = {}  -- name -> R.clock() a relay last saw it without power
local off = {}      -- name -> true while released because the link has no power
local probe_until = {} -- name -> R.clock() until which an off link is forceloaded to look again
local probe_next = {}  -- name -> R.clock() of the next look

local function hash(pos) return vaultnet.pos_hash(pos) end

local function save()
	local data = {}
	for name, members in pairs(groups) do
		local list = {}
		for _, p in pairs(members) do list[#list + 1] = {x = p.x, y = p.y, z = p.z} end
		data[name] = list
	end
	storage:set_string("relays", core.serialize(data))
end

local function load()
	local s = storage:get_string("relays")
	local data = s ~= "" and core.deserialize(s) or {}
	for name, list in pairs(data) do
		groups[name] = {}
		for _, p in ipairs(list) do
			groups[name][hash(p)] = vaultnet.copy_pos(p)
			name_of[hash(p)] = name
		end
	end
end

local function save_presence()
	local cm = {}
	for name, set in pairs(core_members) do
		local list = {}
		for p in pairs(set) do list[#list + 1] = p end
		table.sort(list)
		cm[name] = list
	end
	storage:set_string("relay_presence", core.serialize({
		owners = owners, core = cm, seen = last_seen,
	}))
end

local function load_presence()
	local s = storage:get_string("relay_presence")
	local data = s ~= "" and core.deserialize(s) or {}
	for h, owner in pairs(data.owners or {}) do
		if name_of[h] and owner ~= "" then owners[h] = owner end
	end
	for name, list in pairs(data.core or {}) do
		if groups[name] then
			core_members[name] = {}
			for _, p in ipairs(list) do core_members[name][p] = true end
		end
	end
	for name, t in pairs(data.seen or {}) do
		if groups[name] then last_seen[name] = t end
	end
end

load()
load_presence()

function R.name_at(pos) return name_of[hash(pos)] end

function R.members(name)
	local out = {}
	for _, p in pairs(groups[name] or {}) do out[#out + 1] = p end
	return out
end

-- Other relays this one links to: same name, within range.
function R.partners(pos)
	local name = name_of[hash(pos)]
	local out = {}
	if not name then return out, name end
	local me = hash(pos)
	for h, p in pairs(groups[name] or {}) do
		if h ~= me and (RANGE == 0 or vector.distance(pos, p) <= RANGE) then
			out[#out + 1] = p
		end
	end
	return out, name
end

function R.is_forceloaded(pos) return forced[hash(pos)] == true end
function R.forceload_failed(pos) return failed[hash(pos)] == true end

function R.is_asleep(name) return asleep[name] == true end
function R.is_off(name) return off[name] == true end

-- Players whose presence keeps the name awake (sorted).
function R.players(name)
	local set = {}
	for h in pairs(groups[name] or {}) do
		if owners[h] then set[owners[h]] = true end
	end
	for p in pairs(core_members[name] or {}) do set[p] = true end
	local out = {}
	for p in pairs(set) do out[#out + 1] = p end
	table.sort(out)
	return out
end

-- Remember who placed the relay at pos (from its node meta).
function R.set_owner(pos, owner)
	local h = hash(pos)
	if not name_of[h] then return end
	if owner == "" then owner = nil end
	if owners[h] ~= owner then
		owners[h] = owner
		save_presence()
	end
end

-- Remember the players of the core the name's link reaches: `list` = array of names.
function R.set_core_members(name, list)
	if not groups[name] then return end
	local set, changed = {}, false
	for _, p in ipairs(list) do
		if p ~= "" then set[p] = true end
	end
	local old = core_members[name] or {}
	for p in pairs(set) do if not old[p] then changed = true end end
	for p in pairs(old) do if not set[p] then changed = true end end
	if changed then
		core_members[name] = set
		save_presence()
	end
end

-- Forceload every relay of a name that links to another one (2 or more relays, within
-- range), unless the name is asleep; release the others.
function R.refresh(name)
	local members = R.members(name)
	local awake = FORCELOAD and not asleep[name] and (not off[name] or probe_until[name] ~= nil)
	for _, p in ipairs(members) do
		local h = hash(p)
		local want = awake and #members >= 2 and #R.partners(p) > 0
		if want and not forced[h] then
			if core.forceload_block(p, true) then
				forced[h], failed[h] = true, nil
			else
				failed[h] = true
			end
		elseif not want and (forced[h] or failed[h]) then
			if forced[h] then core.forceload_free_block(p, true) end
			forced[h], failed[h] = nil, nil
		end
	end
end

-- Tell every network the group touches that its topology changed.
local function notify(name)
	for _, p in ipairs(R.members(name)) do vaultnet.notify_changed(p) end
end

function R.add(name, pos, owner)
	local h = hash(pos)
	local old = name_of[h]
	if old == name then
		if owner then R.set_owner(pos, owner) end
		return
	end
	if old then R.remove(pos) end
	groups[name] = groups[name] or {}
	groups[name][h] = vaultnet.copy_pos(pos)
	name_of[h] = name
	save()
	if owner then R.set_owner(pos, owner) end
	R.refresh(name)
	notify(name)
end

function R.remove(pos)
	local h = hash(pos)
	local name = name_of[h]
	if not name then return end
	if forced[h] then core.forceload_free_block(pos, true) end
	forced[h], failed[h] = nil, nil
	groups[name][h] = nil
	name_of[h] = nil
	owners[h] = nil
	if next(groups[name]) == nil then
		groups[name] = nil
		core_members[name], last_seen[name], asleep[name] = nil, nil, nil
		off_since[name], off[name], probe_until[name], probe_next[name] = nil, nil, nil, nil
		off_last[name] = nil
	end
	save()
	save_presence()
	if groups[name] then
		R.refresh(name)     -- a lone relay is released
		notify(name)
	end
	vaultnet.notify_changed(pos)
end


-- Presence ---------------------------------------------------------------------------

-- Clock and online list (tests replace these).
R.clock = os.time

-- A relay of `name` saw whether the link has power (true / false). Seeing power wakes a
-- link released for lack of it at once; no power releases it after POWER_GRACE seconds.
function R.set_powered(name, powered)
	if not groups[name] then return end
	if powered then
		off_since[name] = nil
		if off[name] then
			off[name], probe_until[name], probe_next[name] = nil, nil, nil
			core.log("action", ("[vaultnet_wireless] relay '%s' has power again"):format(name))
			R.refresh(name)
		end
	else
		off_since[name] = off_since[name] or R.clock()
		off_last[name] = R.clock()
	end
end

function R.online_set()
	local set = {}
	for _, player in ipairs(core.get_connected_players()) do
		set[player:get_player_name()] = true
	end
	return set
end

-- Optional: fn(pos) -> true when the loaded node at pos is not a relay any more (set by
-- init.lua), so entries whose relay vanished while unloaded stop holding a forceload.
R.is_stale = nil

local dirty_since = nil

-- Put names to sleep / wake them, retry forceloads the budget refused, drop stale entries.
function R.check_presence()
	local now = R.clock()
	local online = R.online_set()
	local changed = false
	if R.is_stale then
		local stale = {}
		for h in pairs(name_of) do
			local pos = core.get_position_from_hash(h)
			if R.is_stale(pos) then stale[#stale + 1] = pos end
		end
		for _, pos in ipairs(stale) do R.remove(pos) end
	end
	for name in pairs(groups) do
		local players = R.players(name)
		local someone = false
		for _, p in ipairs(players) do
			if online[p] then someone = true break end
		end
		if IDLE_RELEASE <= 0 or #players == 0 then
			-- feature off, or nobody known yet: keep the old always-forceloaded behaviour
			if asleep[name] then asleep[name] = nil; changed = true end
		elseif someone then
			if last_seen[name] ~= now then
				last_seen[name] = now
				dirty_since = dirty_since or now
			end
			if asleep[name] then
				asleep[name] = nil
				changed = true
				core.log("action", ("[vaultnet_wireless] relay '%s' woke up (a member is online)"):format(name))
			end
		else
			if not last_seen[name] then
				last_seen[name] = now   -- start counting from the first time we know the members
				changed = true
			end
			if not asleep[name] and now - last_seen[name] >= IDLE_RELEASE then
				asleep[name] = true
				changed = true
				core.log("action", ("[vaultnet_wireless] relay '%s' released its forceloads: "
					.. "no member online for %d s"):format(name, IDLE_RELEASE))
			end
		end
		if POWER_GRACE > 0 then
			if not off[name] and off_since[name] and now - off_last[name] > 3 * CHECK_EVERY then
				off_since[name] = nil      -- nobody has looked lately: not enough to release
			elseif not off[name] and off_since[name] and now - off_since[name] >= POWER_GRACE then
				off[name] = true
				probe_next[name] = now + PROBE_EVERY
				core.log("action", ("[vaultnet_wireless] relay '%s' released its forceloads: "
					.. "no power for %d s"):format(name, POWER_GRACE))
			elseif off[name] and probe_until[name] and now >= probe_until[name] then
				probe_until[name] = nil   -- still off after the look (power would have woken it)
				probe_next[name] = now + PROBE_EVERY
			elseif off[name] and not probe_until[name] and not asleep[name] and now >= probe_next[name] then
				probe_until[name] = now + PROBE_FOR
				off_since[name] = nil      -- only what the relays see during the look counts
			end
		elseif off[name] then
			off[name], probe_until[name], probe_next[name], off_since[name] = nil, nil, nil, nil
		end
		R.refresh(name)   -- also retries blocks the forceload budget refused earlier
	end
	if changed or (dirty_since and now - dirty_since >= SAVE_EVERY) then
		save_presence()
		dirty_since = nil
	end
end

local timer = 0
core.register_globalstep(function(dtime)
	timer = timer + dtime
	if timer < CHECK_EVERY then return end
	timer = 0
	R.check_presence()
end)

-- A member joining wakes their names at once (not on the next check).
core.register_on_joinplayer(function()
	core.after(0, R.check_presence)
end)

-- Members still online at shutdown count as seen now.
core.register_on_shutdown(function()
	local now, online = R.clock(), R.online_set()
	for name in pairs(groups) do
		for _, p in ipairs(R.players(name)) do
			if online[p] then last_seen[name] = now break end
		end
	end
	save_presence()
end)

-- After startup: forceload the groups that were linked when the server stopped, except
-- those whose members have been away longer than the idle time (downtime counts).
core.after(1, function()
	local now = R.clock()
	for name in pairs(groups) do
		if IDLE_RELEASE > 0 and #R.players(name) > 0 and last_seen[name]
				and now - last_seen[name] >= IDLE_RELEASE then
			asleep[name] = true
		end
		R.refresh(name)
	end
end)

-- Names ---------------------------------------------------------------------------

-- "base" is public (any relay with that name links). "apollo:base" is private: only
-- apollo can set it, so nobody else can join it by typing the same text.
function R.parse(name)
	local owner, rest = name:match("^([^:]+):(.+)$")
	if owner then return owner, rest end
	return nil, name
end

-- ok, name_or_error
function R.check_name(name, setter)
	name = name:match("^%s*(.-)%s*$")
	if name == "" then return true, "" end
	if #name > 48 or not name:match("^[%w_%.%-:]+$") then
		return false, "Use letters, digits and _ . - : only (48 characters at most)."
	end
	local owner, rest = R.parse(name)
	if name:find(":", 1, true) and (not owner or rest:find(":", 1, true)) then
		return false, "A private name is player:name (one colon)."
	end
	if owner and owner ~= setter and not core.check_player_privs(setter, {vaultnet_admin = true}) then
		return false, "Only " .. owner .. " can use a name that starts with " .. owner .. ":"
	end
	return true, name
end
