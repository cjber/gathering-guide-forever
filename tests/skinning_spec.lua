local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]") or "."
local H = dofile(here .. "/harness.lua")
local ns = H.Namespace()
ns.Kinds = { { kind = "Skinning", line = 393, label = "Skinning", source = "Skinning" } }
H.Load(
	ns,
	"Locales/enUS.lua",
	"Data/Items.lua",
	"Core/GatherMate.lua",
	"Core/Skills.lua",
	"Journey/Order.lua",
	"Core/Planner.lua"
)
-- Ranking and search work with only bundled spawn data.
local function Best()
	return ns.Planner.Best({ Skinning = 50 }, true, 1)
end
H.Load(ns, "Core/Skinning.lua", "Data/SkinningItems.lua")
ns.SkinningSpawns = {
	[1] = { { 0.1, 0.5, 9, 14, 15, 1, 6, 2, 3 }, { 0.2, 0.5, 3, 14, 15, 3, 3 }, { 0.3, 0.5, 40, 16, 16, 1, 40 } },
	[2] = { { 0.2, 0.5, 2, 14, 15, 1, 2 } },
}
ns.SkinningYields = { [1] = { ["Light Leather"] = 1 }, [2] = { ["Light Leather"] = 0.5 } }
ns.SkinningNames = { [1] = "Stonetusk Boar", [2] = "Prowler", [3] = "Young Wolf" }
ns.DB.respawnMinutes, ns.DB.skinningSeconds = 5, 30
ns.WALK_YARDS_PER_SECOND, ns.SECONDS_PER_NODE = 7, 5
ns.World = {
	Point = function(_, x, y)
		return { map = 0, x = x * 700, y = y * 700 }
	end,
	Player = function() end,
	PlayerMap = function()
		return 1
	end,
}
ns.Navigation = {
	Estimate = function()
		return 0
	end,
}
C_Map = {
	GetMapInfo = function(map)
		return { name = map == 1 and "Elwynn Forest" or "Westfall" }
	end,
}
C_SkillInfo = {
	GetSkillLineInfoByID = function(line)
		assert(line == 393)
		return { skillLevel = 50, maxSkillLevel = 75 }
	end,
}
C_Item = {
	GetItemCount = function()
		return 0
	end,
}
local ranked, total = Best()
local zone = assert(ranked[1], "rank a Skinning zone without GatherMate2")
assert(total == 2 and zone.uiMapID == 1 and zone.count == 2, "exclude the cluster above the player's skinning skill")
assert(zone.expected == 12 and zone.seconds == 380 and zone.yards == 140, "each creature counts for time and skill")
assert(ns.Planner.TimeToSkill(zone, "Skinning", 50, 51) == 380 / 12, "forecast one chance per creature")
assert(ns.Planner.SearchZones("elwynn", { Skinning = 50 })[1].uiMapID == 1)
assert(ns.Planner.Plan(2, { Skinning = 50 }, true).seconds == 300, "creatures share the existing respawn floor")

local key = ns.Planner.Key({ Skinning = 50 }, true)
ns.DB.skinningSeconds = 60
assert(ns.Planner.Key({ Skinning = 50 }, true) ~= key, "changing kill time invalidates ranking and list plans")
local slow = Best()[1]
assert(slow.seconds == 740, "raising kill time from 30 to 60 adds 12 x 30 seconds")
ns.DB.denseLoops = true
local dense = Best()[1]
assert(dense.count == 1 and dense.expected == 9 and dense.seconds == 540, "dense loops weigh each creature")

local leather = ns.Planner.Items()["Light Leather"]
assert(ns.ItemIDs["Light Leather"] == 2318 and leather.kind == "Skinning" and leather.required == 1)
ns.Char.list = { { item = "Light Leather", need = 10 } }
local farm = ns.Planner.ListZones(1)[1]
assert(
	farm.uiMapID == 1 and farm.count == 1 and farm.found["Light Leather"] == 7.5,
	"each entry counts its own creatures"
)
assert(farm.order[1].skins == 9 and farm.seconds == 540, "nine creatures take nine kill times")
local scanned, nodes = {}, ns.Skinning.Nodes
ns.Skinning.Nodes = function(uiMapID)
	scanned[#scanned + 1] = uiMapID
	return nodes(uiMapID)
end
local atFirstYield
ns.Planner.ListZones(1, function()
	atFirstYield = atFirstYield or #scanned
end)
ns.Skinning.Nodes = nodes
assert(#scanned == 2 and atFirstYield == 1, "the farm list yields after each zone it scans")

-- Use the real tour and adapter, with a recording Shortest Path API.
local stops
ShortestPathForever = {
	API = {
		version = 2,
		minor = 14,
		NavigateRoute = function(owner, route, options)
			assert(owner == "GatheringGuideForever" and options.policy == "walking" and options.loop)
			stops = route
			return true
		end,
		ObserveStops = function()
			return function() end
		end,
		JourneyState = function()
			return {}
		end,
	},
}
ns.MapFocus = { Sync = function() end }
ns.On = function() end
ns.Session = { Begin = function() end, SkillUps = function() end, End = function() end }
GetServerTime = function()
	return 1
end
H.Load(ns, "Core/MapHold.lua", "Core/Navigation.lua", "Journey/Tour.lua")
assert(ns.Tour.Start(zone))
assert(ns.Tour.Progress().seconds == 380, "the tour starts with the plan's lap")
ns.Tour.OnSettingChanged("skinningSeconds")
assert(ns.Tour.Progress().seconds == 740, "a new kill time retimes the running lap")
assert(#stops == 2 and not ns.Tour.Progress().list, "send the cluster loop as a skill-up tour")
for i, stop in ipairs(stops) do
	assert(stop.map == 1 and stop.x == zone.order[i].x and stop.y == 0.5, "walk to each cluster centre")
end
assert(ns.Tour.Start(farm) and #stops == 1 and ns.Tour.Progress().list, "send the leather farm tour too")
ns.Tour.Stop(true)

-- Rows and the tracker name a cluster for the creature it holds most of, and count whole creatures.
local named = ns.Skinning.Nodes(1)
assert(named[1].name == "Stonetusk Boar" and named[2].name == "Young Wolf", "a cluster takes its main creature's name")
ns.SkinningSpawns[3] = { { 0.5, 0.5, 2.1, 14, 15, 1, 1.7, 2, 0.4 }, { 0.6, 0.5, 1.3, 14, 15, 1, 1.3 } }
local types = ns.Planner.NodeTable(ns.Skinning.Nodes(3))
assert(#types == 2, "a table row for each creature")
assert(types[1].name == "Stonetusk Boar" and types[1].count == 3, "expected creatures add up, then round")
assert(types[2].name == "Prowler" and types[2].count == 1, "a creature that may spawn counts as one")
local banded = ns.Planner.NodeTable(ns.Skinning.Nodes(1))
assert(banded[1].name == "Stonetusk Boar" and banded[1].count == 40 and banded[1].required == 60)
assert(banded[2].count == 6 and banded[2].required == 50, "each skinning band of a creature is its own row")

print("skinning_spec ok")
