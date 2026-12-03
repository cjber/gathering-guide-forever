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

print(("ranking_cost_spec ok: %.0f MB of %d MB, %d of %d zones solved"):format(garbage, GARBAGE_MB, first, total))
