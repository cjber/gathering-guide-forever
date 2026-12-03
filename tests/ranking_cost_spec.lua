-- luacheck: globals GatheringGuideForever
-- A ranking runs in the game over frames, so its cost is how long the list takes to show and the garbage the game
-- collects after it. Rank the real skinning spawns, the largest data the addon plans over, and keep both down.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]") or "."
local H = dofile(here .. "/harness.lua")

-- Heap growth one ranking may make. About 18 MB today; a solver that builds tables in its inner loops made 570 MB.
local GARBAGE_MB = 64

local ns = H.Namespace()
ns.Kinds = { { kind = "Skinning", line = 393, label = "Skinning", source = "Skinning" } }
H.Load(
	ns,
	"Locales/enUS.lua",
	"Data/Items.lua",
	"Core/GatherMate.lua",
	"Core/Skills.lua",
	"Journey/Order.lua",
	"Core/Planner.lua",
	"Core/Skinning.lua",
	"Data/SkinningItems.lua"
)
GatheringGuideForever = { ReceiveData = ns.Skinning.Receive }
local DATA_ADDON = "GatheringGuideForever_Skinning"
local directory = H.root .. "/" .. DATA_ADDON
if not io.open(directory .. "/SkinningSpawns.lua", "rb") then
	directory = H.root .. "/../" .. DATA_ADDON
end
for _, file in ipairs({ "SkinningSpawns.lua", "SkinningYields.lua" }) do
	assert(loadfile(directory .. "/" .. file))(DATA_ADDON, {})
end
C_AddOns = {
	LoadAddOn = function()
		return true
	end,
}
ns.DB.respawnMinutes, ns.DB.skinningSeconds = 10, 30
ns.WALK_YARDS_PER_SECOND, ns.SECONDS_PER_NODE = 7, 5
-- A zone's map corners as a fixed world rectangle: the cost depends on node counts, not on where zones lie.
ns.World = {
	Point = function(_, x, y)
		return { map = 0, x = x * 3000, y = y * 2000 }
	end,
}
ns.Navigation = {
	Estimate = function(uiMapID)
		return uiMapID % 600
	end,
}
C_Map = {
	GetMapInfo = function(uiMapID)
		return { name = tostring(uiMapID) }
	end,
}

local solved, begin = 0, ns.Order.Begin
ns.Order.Begin = function(...)
	solved = solved + 1
	return begin(...)
end
local ranks = { Skinning = 67 }
local yields = 0
collectgarbage("collect")
collectgarbage("stop")
local before = collectgarbage("count")
local zones, total = ns.Planner.Best(ranks, true, 5, function()
	yields = yields + 1
end)
local garbage = (collectgarbage("count") - before) / 1024
collectgarbage("restart")
assert(#zones == 5 and total > 20, "rank the skinning zones")
assert(yields > 100, "the ranking yields between slices of work, so the game spreads it over frames")
assert(
	garbage <= GARBAGE_MB,
	("one ranking makes %.0f MB of garbage, over the %d MB budget"):format(garbage, GARBAGE_MB)
)
-- A zone whose rate with no walking at all cannot beat the fifth best never has its loop solved.
assert(solved < total / 2, ("solve only the zones that can make the list: %d of %d"):format(solved, total))

-- The same skills again find every loop solved and every node built.
local first = solved
solved = 0
ns.Planner.Best(ranks, true, 5)
assert(solved == 0, "a second ranking solves no loop again")
assert(ns.Skinning.Nodes(zones[1].uiMapID) == ns.Skinning.Nodes(zones[1].uiMapID), "a zone's nodes are built once")

-- The pruning is exact: every zone's ceiling is at least the rate its plan gives, in every setting that moves either,
-- and the pruned ranking is the one that plans and reaches every zone.
ns.Order.Begin = begin
local function Unpruned(skip)
	local all = {}
	for _, uiMapID in ipairs(ns.Planner.Zones(ranks)) do
		local zone = ns.Planner.Plan(uiMapID, ranks, skip)
		if zone and zone.rate > 0 then
			zone.planned = zone.rate
			all[#all + 1] = ns.Planner.Reach(zone)
		end
	end
	table.sort(all, function(a, b)
		if a.rate ~= b.rate then
			return a.rate > b.rate
		end
		return a.uiMapID < b.uiMapID
	end)
	return all
end
local settings = {
	{ dense = false, respawn = 10, skin = 30 },
	{ dense = true, respawn = 10, skin = 30 },
	{ dense = true, respawn = 0, skin = 30 },
	{ dense = false, respawn = 0, skin = 0 },
	{ dense = true, respawn = 3, skin = 0 },
}
for _, setting in ipairs(settings) do
	ns.DB.denseLoops, ns.DB.respawnMinutes, ns.DB.skinningSeconds = setting.dense, setting.respawn, setting.skin
	for _, skip in ipairs({ true, false }) do
		local all = Unpruned(skip)
		for _, zone in ipairs(all) do
			local ceiling = ns.Planner.Ceiling(zone.uiMapID, ranks, skip)
			assert(
				ceiling >= zone.planned * (1 - 1e-9),
				("zone %d: ceiling %s under rate %s"):format(zone.uiMapID, ceiling, zone.planned)
			)
		end
		local best, count = ns.Planner.Best(ranks, skip, 5)
		assert(count == #all, "every zone that can raise a skill is counted")
		for i = 1, 5 do
			assert(
				best[i].uiMapID == all[i].uiMapID and best[i].rate == all[i].rate,
				"the same top five as planning every zone"
			)
		end
	end
end

print(("ranking_cost_spec ok: %.0f MB of %d MB, %d of %d zones solved"):format(garbage, GARBAGE_MB, first, total))
