local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]") or "."
local H = dofile(here .. "/harness.lua")
local ns = H.Namespace()
ns.Kinds = { { kind = "Mining", line = 186, label = "Mining" } }
H.Load(ns, "Core/Skills.lua", "Journey/Order.lua", "Core/Planner.lua")

ns.DB.respawnMinutes = 10
ns.WALK_YARDS_PER_SECOND, ns.SECONDS_PER_NODE, ns.TOP_ZONES = 7, 5, 2
local missingPositions = false
ns.World = {
	Point = function(zone, x, y)
		if missingPositions and zone == 4 and x > 0.1 then
			return nil
		end
		-- A few compact starting zones compete with larger, spread-out zones.
		local width = zone <= 3 and 1000 or 6000
		return { map = 0, x = x * width, y = y * width }
	end,
}
ns.Navigation = {
	Estimate = function(zone)
		return 60 + zone
	end,
}

local maps, deposits = {}, {}
local seed = 1
local function Position()
	seed = (seed * 48271) % 2147483647
	return seed / 2147483647
end
local counts = { 329, 296, 294, 262, 208, 203, 192, 188, 181, 171, 153, 132, 130, 122, 108, 97, 80, 73, 58, 47, 43 }
for zone, count in ipairs(counts) do
	maps[zone], deposits[zone] = zone, {}
	for i = 1, count do
		deposits[zone][i] = {
			uiMapID = zone,
			kind = "Mining",
			name = "Vein",
			nodeID = 1,
			coord = i,
			x = Position(),
			y = Position(),
			required = i % 2 == 0 and 80 or 1,
		}
	end
end
ns.GatherMate = {
	Zones = function()
		return maps
	end,
	Nodes = function(zone)
		return deposits[zone]
	end,
}

local solved, begin = 0, ns.Order.Begin
ns.Order.Begin = function(...)
	solved = solved + 1
	return begin(...)
end
local slices, nextFrame = 0, nil
debugprofilestop = function()
	return os.clock() * 1000
end
ns.Defer = function(fn)
	nextFrame = fn
end
ns.core = {
	SafeCall = function(_, fn, ...)
		fn(...)
	end,
}
local function Pump(work)
	local result
	slices = slices + 1
	ns.Planner.Async({}, work, function(value)
		result = value
	end, function()
		error("ranking failed")
	end)
	while nextFrame do
		local frame = nextFrame
		nextFrame = nil
		slices = slices + 1
		frame()
	end
	return assert(result)
end

local ranks = { Mining = 39 }
local started = os.clock()
local best = Pump(function(yield)
	return ns.Planner.Best(ranks, true, ns.TOP_ZONES, yield)
end)
local bestSolves = solved
solved = 0
local later = Pump(function(yield)
	return ns.Planner.Next(best[1], ranks, true, yield)
end)
local nextSolves = solved
local seconds = os.clock() - started
print(("Cold Best and Next: %.2f CPU seconds, %d slices"):format(seconds, slices))
assert(seconds < 1.8, "the cold rankings finish within the CPU budget")
assert(
	bestSolves <= 4 and nextSolves <= 4,
	("cold rankings solved %d Best and %d Next loops, expected at most 4 each"):format(bestSolves, nextSolves)
)

for _, dense in ipairs({ false, true }) do
	ns.DB.denseLoops = dense
	local ranked = ns.Planner.Best(ranks, true, ns.TOP_ZONES)
	local all = ns.Planner.Best(ranks, true)
	assert(#ranked == ns.TOP_ZONES and #all == #counts)
	for i, zone in ipairs(ranked) do
		assert(zone.uiMapID == all[i].uiMapID and zone.rate == all[i].rate, "Best matches the unpruned ranking")
	end

	local future = ns.Planner.NextRanks(ranked[1], ranks)
	local unpruned = ns.Planner.Best(future, true)
	local nextRanked = dense and ns.Planner.Next(ranked[1], ranks, true) or later
	assert(#nextRanked == ns.TOP_ZONES)
	local i = 1
	for _, zone in ipairs(nextRanked) do
		if unpruned[i].uiMapID == ranked[1].uiMapID then
			i = i + 1
		end
		assert(
			zone.uiMapID == unpruned[i].uiMapID and zone.rate == unpruned[i].rate,
			"Next matches the unpruned ranking"
		)
		i = i + 1
	end
end

-- Some eligible deposits may have no world position. Their gathering time cannot lower the ceiling.
missingPositions = true
ns.DB.denseLoops, ns.DB.respawnMinutes = false, 0
local zone = ns.Planner.Plan(4, ranks, false)
assert(zone.count > 1 and zone.count < #deposits[4] / 2)
assert(ns.Planner.Ceiling(4, ranks, false) >= zone.rate * (1 - 1e-9), "the ceiling covers a partially placed zone")

print(("mining_ranking_spec ok: %d Best and %d Next loops solved"):format(bestSolves, nextSolves))
