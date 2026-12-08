local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]") or "."
local H = dofile(here .. "/harness.lua")
local ns = H.Namespace()
local events = {}
ns.On = function(event, fn)
	events[event] = events[event] or {}
	events[event][#events[event] + 1] = fn
end
local function Fire(event, ...)
	for _, fn in ipairs(events[event] or {}) do
		fn(...)
	end
end
ns.OnLoaded = function() end
ns.core = {
	SafeCall = function(_, fn, ...)
		fn(...)
	end,
}
ns.SetGuidePinsHidden = function() end
ns.Navigation = { SetPinsHidden = function() end }
local touring = false
ns.Tour = {
	Active = function()
		return touring
	end,
	OnSettingChanged = function() end,
}
CreateFrame = function()
	return {
		Hide = function() end,
		Show = function() end,
		SetScript = function() end,
	}
end
InCombatLockdown = function()
	return false
end
wipe = function(t)
	for key in pairs(t) do
		t[key] = nil
	end
end
H.Load(ns, "Locales/enUS.lua", "Core/GatherMate.lua", "Core/Settings.lua", "Core/MapFocus.lua")
ns.DB = { onlyGatheringPins = true }

-- GatherMate2's profile switches: the world map and the minimap each have their own.
local refreshes, profileName = 0, "Default"
local profile = { showWorldMap = true, showMinimap = true, show = {} }
GatherMate2 = {
	GetNodesForZone = function() end,
	db = {
		profile = profile,
		GetCurrentProfile = function()
			return profileName
		end,
	},
	SendMessage = function(_, message)
		assert(message == "GatherMate2ConfigChanged", "GatherMate2's own config message is the refresh")
		refreshes = refreshes + 1
	end,
}
local Settings, Focus = ns.SettingsModule, ns.MapFocus

-- Regression (#130): logging in with onlyGatheringPins on, panel closed and no active tour keeps GatherMate2's
-- world map nodes visible.
Fire("PLAYER_LOGIN")
assert(
	profile.showWorldMap == true and refreshes == 0 and ns.DB.gm2WorldMap == nil,
	"login without the Gathering page or a tour leaves GatherMate2's world map icons alone"
)
assert(profile.showMinimap == true, "the minimap keeps the player's setting")

-- Opening the Gathering page hides GatherMate2's world map icons; closing it restores them.
Focus.SetPanelShown(true)
assert(
	profile.showWorldMap == false and refreshes == 1,
	"opening the Gathering page hides GatherMate2's world map icons"
)
assert(profile.showMinimap == true, "the minimap keeps the player's setting")
assert(ns.DB.gm2WorldMap.Default == true, "the player's value is saved first")

Focus.Sync()
assert(
	refreshes == 1 and ns.DB.gm2WorldMap.Default == true,
	"hiding twice neither refreshes again nor saves the hidden value"
)

Focus.SetPanelShown(false)
assert(
	profile.showWorldMap == true and ns.DB.gm2WorldMap == nil and refreshes == 2,
	"closing the Gathering page restores GatherMate2's world map icons"
)

-- Starting and stopping a tour hides and restores them, and closing the page during a tour keeps them hidden until
-- the tour stops.
touring = true
Focus.Sync()
assert(profile.showWorldMap == false and refreshes == 3, "starting a tour hides GatherMate2's world map icons")
Focus.SetPanelShown(true)
Focus.SetPanelShown(false)
assert(profile.showWorldMap == false, "closing the page while a tour runs keeps them hidden")
touring = false
Focus.Sync()
assert(
	profile.showWorldMap == true and ns.DB.gm2WorldMap == nil and refreshes == 4,
	"stopping the tour restores GatherMate2's world map icons"
)

-- Toggling the setting while active restores and hides immediately; turning it on while inactive leaves them visible.
Focus.SetPanelShown(true)
assert(profile.showWorldMap == false)
Settings.Set("onlyGatheringPins", false)
assert(
	profile.showWorldMap == true and ns.DB.gm2WorldMap == nil,
	"turning the setting off while active restores the icons"
)
Settings.Set("onlyGatheringPins", true)
assert(profile.showWorldMap == false, "turning it back on while active hides them again")
Focus.SetPanelShown(false)
Settings.Set("onlyGatheringPins", false)
Settings.Set("onlyGatheringPins", true)
assert(profile.showWorldMap == true and ns.DB.gm2WorldMap == nil, "turning it on while inactive leaves them visible")

-- Logout restores the player's value even if the panel is open or a tour is running; the next login keeps it visible.
Focus.SetPanelShown(true)
assert(profile.showWorldMap == false)
Fire("PLAYER_LOGOUT")
assert(profile.showWorldMap == true and ns.DB.gm2WorldMap == nil, "logout restores the value")
Focus.SetPanelShown(false)
Fire("PLAYER_LOGIN")
assert(profile.showWorldMap == true, "login after logout leaves the icons visible when inactive")

-- A crash: the switch was left off and the saved original survives in our SavedVariables.
profile.showWorldMap = false
ns.DB.gm2WorldMap = { Default = true }
Fire("PLAYER_LOGIN")
assert(
	profile.showWorldMap == true and ns.DB.gm2WorldMap == nil,
	"login restores the saved original left behind by a crash"
)

-- A player who keeps the icons off themselves stays off.
profile.showWorldMap = false
ns.DB.gm2WorldMap = nil
Focus.SetPanelShown(true)
Focus.SetPanelShown(false)
assert(profile.showWorldMap == false, "a value the player chose is the value restored")

-- Switching profiles while hidden: each profile gets its own original back, and an untouched one is left alone.
local other = { showWorldMap = true, show = {} }
GatherMate2.db.profiles = { Default = profile, Other = other }
profile.showWorldMap = true
Focus.SetPanelShown(true)
profileName = "Other"
GatherMate2.db.profile = other
Focus.Sync()
assert(profile.showWorldMap == false and other.showWorldMap == false, "both profiles were hidden")
Focus.SetPanelShown(false)
assert(profile.showWorldMap == true and other.showWorldMap == true, "each profile gets its own value back")
assert(ns.DB.gm2WorldMap == nil, "nothing left saved")
profileName = "Default"
GatherMate2.db.profile = profile

-- Without GatherMate2 nothing happens.
GatherMate2 = nil
ns.DB.gm2WorldMap = nil
Focus.SetPanelShown(true)
Focus.SetPanelShown(false)
assert(ns.DB.gm2WorldMap == nil, "no GatherMate2, nothing saved")

-- Shaped like GatherMate2's Display: its profile upvalue is nil until OnEnable, a redraw before that raises inside
-- GatherMate2 (Display.lua:748/364), and it listens to the config message only while enabled.
do
	local listener, db, errors = nil, nil, 0
	local real = { showWorldMap = true, show = {} }
	local gm = {
		db = {
			profile = real,
			GetCurrentProfile = function()
				return "Default"
			end,
		},
		SendMessage = function(_, message)
			if message == "GatherMate2ConfigChanged" and listener then
				db = real
				if not db.showWorldMap then
					return
				end
				if db.show == nil then
					errors = errors + 1
				end
			end
		end,
	}
	GatherMate2 = gm
	ns.DB = { onlyGatheringPins = true }
	Focus.SetPanelShown(true)
	assert(real.showWorldMap == false and errors == 0, "a hide before Display is enabled only writes the switch")
	listener = true -- Display:OnEnable
	db = real
	assert(db.showWorldMap == false, "Display reads the hidden switch when it enables")
	Focus.SetPanelShown(false)
	assert(real.showWorldMap == true and errors == 0, "a restore after enable redraws through the message")
end

-- A profile in an older format has no show table: GatherMate2's redraw would raise on it, so we only write the switch.
do
	local sent = 0
	local old = { showWorldMap = true }
	GatherMate2 = {
		db = {
			profile = old,
			GetCurrentProfile = function()
				return "Default"
			end,
		},
		SendMessage = function()
			sent = sent + 1
		end,
	}
	ns.DB = { onlyGatheringPins = true }
	Focus.SetPanelShown(true)
	assert(old.showWorldMap == false and sent == 0, "a profile without show is hidden without a redraw")
	Focus.SetPanelShown(false)
	assert(old.showWorldMap == true and sent == 0, "and restored without one")
	old.show = {}
	Focus.SetPanelShown(true)
	assert(sent == 1, "a complete profile is redrawn")
	Focus.SetPanelShown(false)
end

-- GatherMate2 draws its pins from nodeTextures, which its Display holds on to, so the table is changed in place: each
-- herb and ore the icon style has a picture for wears it, everything else keeps GatherMate2's, and GatherMate2's own
-- style puts every original back.
do
	H.Load(ns, "Data/NodeNames.lua", "Data/NodeArt.lua", "Data/SmallNodes.lua")
	ns.Kinds = { { kind = "Mining" }, { kind = "Herb Gathering" } }
	local mining = { [201] = "gm-copper", [225] = "gm-obsidian", [99999] = "gm-unknown" }
	local fishing = { [101] = "gm-pool" }
	ns.Loop = { Draw = function() end }
	ns.Planner = {
		ItemIcon = function(name)
			return name == "Copper Vein" and 2770 or nil
		end,
	}
	local textures = { Mining = mining, ["Herb Gathering"] = { [401] = "gm-peacebloom" }, Fishing = fishing }
	-- GatherMate2's Display resets a pin's colour each time it places it.
	local display = {
		addMiniPin = function(_, pin)
			pin.texture:SetVertexColor(1, 1, 1, 1)
		end,
	}
	hooksecurefunc = function(object, name, post)
		local original = object[name]
		object[name] = function(...)
			original(...)
			post(...)
		end
	end
	local function Alpha(nodeType, nodeID, isCircle)
		local alpha, left
		display:addMiniPin({
			nodeType = nodeType,
			nodeID = nodeID,
			isCircle = isCircle,
			texture = {
				SetVertexColor = function(_, _, _, _, value)
					alpha = value
				end,
				SetTexCoord = function(_, value)
					left = value
				end,
			},
		})
		return alpha, left
	end
	local sent = 0
	GatherMate2 = {
		GetModule = function(_, name)
			assert(name == "Display")
			return display
		end,
		nodeTextures = textures,
		db = {
			profile = { show = {} },
			GetCurrentProfile = function()
				return "Default"
			end,
		},
		SendMessage = function()
			sent = sent + 1
		end,
	}
	ns.DB = { iconStyle = "gathering", onlyGatheringPins = false }
	Settings.SyncGatherMate()
	Settings.SyncGatherMate()
	assert(textures.Mining == mining and GatherMate2.nodeTextures == textures, "GatherMate2's tables are kept")
	assert(mining[201] == ns.NodeArt["Copper Vein"], "a vein wears our picture")
	assert(textures["Herb Gathering"][401] == ns.NodeArt["Peacebloom"], "and so does a herb")
	assert(mining[99999] == "gm-unknown" and fishing[101] == "gm-pool", "other pins keep GatherMate2's")
	assert(sent == 1, "swapping redraws once")
	local alpha, left = Alpha("Mining", 201)
	assert(alpha < 1 and left == nil, "our minimap pin is see-through and shown whole")
	local poor = ns.SmallNodes[201][1426]
	local function Picture(x, y)
		local path
		display:addMiniPin({
			nodeType = "Mining",
			nodeID = 201,
			zone = 1426,
			coords = x * 1000 + y,
			x = x / 100,
			y = y / 100,
			texture = {
				SetVertexColor = function() end,
				SetTexCoord = function() end,
				SetTexture = function(_, value)
					path = value
				end,
			},
		})
		return path
	end
	assert(Picture(poor[1], poor[2]) == ns.NodeArt["Poor Copper Vein"], "a smaller vein's minimap pin wears its art")
	assert(Picture(1, 1) == nil, "a vein elsewhere keeps the ordinary art")
	assert(Alpha("Mining", 201, true) == 1, "the hollow ring keeps GatherMate2's colour")
	assert(Alpha("Mining", 99999) == 1 and Alpha("Fishing", 101) == 1, "other pins are left alone")
	Settings.SetIconStyle("blizzard")
	assert(mining[201] == 2770, "a vein wears the icon of its ore")
	assert(mining[225] == "gm-obsidian", "a node with no item keeps GatherMate2's")
	assert(textures["Herb Gathering"][401] == "gm-peacebloom", "no picture of the last style stays")
	alpha, left = Alpha("Mining", 201)
	assert(alpha < 1 and left > 0, "the item icon is see-through and loses its border")
	assert(Picture(poor[1], poor[2]) == nil, "the item icon is the same for both sizes")
	assert(sent == 2, "and redrawn")
	Settings.SetIconStyle("gathermate")
	alpha, left = Alpha("Mining", 201)
	assert(alpha == 1 and left == nil, "GatherMate2's own style neither fades nor trims")
	assert(mining[201] == "gm-copper" and mining[225] == "gm-obsidian", "originals are back")
	assert(sent == 3, "and redrawn")
end

-- GatherMate2 names its nodes in the client's language, so a node is identified by its ID: a German client's zone has
-- the same nodes as an English one's.
H.Load(ns, "Data/NodeNames.lua", "Data/NodeSkills.lua", "Data/Items.lua", "Data/SmallNodes.lua", "Core/Skills.lua")
GatherMate2 = {
	GetNodesForZone = function()
		return next, { [1] = 201, [2] = 99999 }
	end,
	DecodeLoc = function()
		return 0.5, 0.5
	end,
	GetNameForNode = function()
		return "Kupfervorkommen"
	end,
}
local nodes = ns.GatherMate.Nodes(1426, "Mining")
assert(#nodes == 1, "a node with no known skill is left out, the rest stay")
assert(nodes[1].name == "Copper Vein" and nodes[1].required == 1 and nodes[1].line == 186, nodes[1].name)

-- A record where a smaller node spawns is that node, under the ordinary name everything else counts it by; within
-- reach of the spawn only, and never in a zone that has none.
ns.SmallNodes[201][9999] = { 40, 60 }
local coord = 100 -- each record its own, as in GatherMate2: an answer is kept by coord
local function At(uiMapID, x, y)
	coord = coord + 1
	local at = coord
	GatherMate2.GetNodesForZone = function()
		return next, { [at] = 201 }
	end
	GatherMate2.DecodeLoc = function()
		return x / 100, y / 100
	end
	return ns.GatherMate.Nodes(uiMapID, "Mining")[1]
end
local function Variant(node)
	return ns.GatherMate.Variant(node.uiMapID, node.nodeID, node.coord, node.x, node.y)
end
local small = At(9999, 40.1, 60.1)
assert(
	Variant(small) == "Poor Copper Vein" and small.name == "Poor Copper Vein",
	"a record a grid step from a small spawn"
)
assert(small.required == 1 and small.line == 186, "is planned with its own row")
assert(
	ns.Skills.Chance(50, small.required) > 0 and ns.Skills.Chance(150, small.required) == 0,
	"its skill-ups end as any node's"
)
GatherMate2.GetNodesForZone = function()
	return next, { [1] = 4402 }
end
assert(ns.GatherMate.Nodes(1413, "Herb Gathering")[1].required == 300, "Marefoil is planned at its Herbalism 300")
assert(Variant(At(9999, 40.2, 60)) == nil, "a record two grid steps off is ordinary")
assert(Variant(At(1415, 40, 60)) == nil, "a zone with no smaller veins")
ns.SmallNodes[201][9999] = nil
for nodeID, entry in pairs(ns.SmallNodes) do
	assert(ns.NodeNames[nodeID], entry.name .. " is under a node ID the addon knows")
	for uiMapID, spawns in pairs(entry) do
		assert(uiMapID == "name" or (#spawns > 0 and #spawns % 2 == 0), entry.name .. " has x, y pairs")
	end
end

-- Every node can be placed on a skill, and everything the farming list holds has an item ID and findable nodes.
local findable = {}
for _, name in pairs(ns.NodeNames) do
	local skill = assert(ns.NodeSkills[name], name .. " has no skill")
	findable[name] = true
	assert(skill[1] ~= 182 or ns.ItemIDs[name], name .. " has no item ID")
end
for _, entry in pairs(ns.SmallNodes) do
	findable[entry.name] = true
end
for item, list in pairs(ns.HerbNodes) do
	assert(ns.ItemIDs[item], item .. " has no item ID")
	for _, name in ipairs(list) do
		assert(findable[name], name .. " is not a node")
	end
end
for item, list in pairs(ns.OreNodes) do
	assert(ns.ItemIDs[item], item .. " has no item ID")
	for _, name in ipairs(list) do
		assert(findable[name], name .. " is not a GatherMate2 node")
	end
end
for item in pairs(ns.ItemIDs) do
	assert(ns.OreNodes[item] or ns.HerbNodes[item] or findable[item], item .. " has no node")
end

-- Fish pools use the player's Fishing storage, including extra storage maps.
do
	local fishing =
		{ __gm2_base_storage = {}, __gm2_storage_map = { Extra = { [1434] = { [100] = 107, [200] = 114 } } } }
	ns.SmallNodes = {}
	ns.FishingPools = { [107] = { name = "Oily Blackmouth School" } }
	GatherMate2 = {
		gmdbs = { Fishing = fishing },
		GetNodesForZone = function(_, map, kind)
			assert(kind == "Fishing")
			return pairs(fishing.__gm2_storage_map.Extra[map])
		end,
		DecodeLoc = function(_, encoded)
			return encoded / 1000, 0.5
		end,
	}
	assert(table.concat(ns.GatherMate.Zones("Fishing"), ",") == "1434")
	local pools = ns.GatherMate.Nodes(1434, "Fishing")
	assert(#pools == 1 and pools[1].name == "Oily Blackmouth School" and pools[1].kind == "Fishing")
	assert(pools[1].coord == 100 and pools[1].x == 0.1 and pools[1].y == 0.5 and pools[1].line == 356)
end

print("gathermate_spec ok")
