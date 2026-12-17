-- Runs the addon's own planner offline for the lead image and prints the result as JSON.
-- luajit tools/scenes.lua <gathermate data> <projections>
-- The data file is GatherMate2_Data's Forever MiningData.lua; the projections file is a Lua table of
-- [uiMapID] = { name, instance, r0, r1, r3, r4 } from the client's UiMapAssignment, which C_Map.GetWorldPosFromMapPos
-- answers from. Every module the planner uses is the addon's own.
local data, projections = ...
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]") or "."
local H = dofile(here .. "/../tests/harness.lua")
local ns = H.Namespace()
ns.L = setmetatable({}, {
	__index = function(_, key)
		return key
	end,
})
ns.core = {
	SafeCall = function(_, fn, ...)
		return pcall(fn, ...)
	end,
}
ns.Defer = function(fn)
	fn()
end
ns.Session = { ListChanged = function() end }
ns.Navigation = {
	Estimate = function()
		return nil
	end,
}
debugprofilestop = os.clock
ns.DB.respawnMinutes = 10
ns.DB.denseLoops = false
ns.DB.walks = false
ns.Kinds = { { kind = "Mining", line = 186, label = "Mining" } }
ns.WALK_YARDS_PER_SECOND, ns.SECONDS_PER_NODE, ns.TOP_ZONES = 7, 5, 2

local places = assert(loadfile(projections))()
CreateVector2D = function(x, y)
	return { x = x, y = y }
end
C_Map = {
	GetMapInfo = function(id)
		return places[id] and { name = places[id][1] }
	end,
	GetWorldPosFromMapPos = function(id, v)
		local p = places[id]
		if not p then
			return nil
		end
		return p[2], { x = p[5] - v.y * (p[5] - p[3]), y = p[6] - v.x * (p[6] - p[4]) }
	end,
}
-- GatherMate2's read API over its real Forever data, the part Core/GatherMate.lua calls.
assert(loadfile(data))()
local mine = GatherMateData2MineDB
GatherMate2 = {
	gmdbs = { Mining = { __gm2_base_storage = mine } },
	GetNodesForZone = function(_, zone, kind)
		return next, mine[zone] or {}, nil
	end,
	DecodeLoc = function(_, coord)
		return math.floor(coord / 1000000) / 10000, (math.floor(coord / 100) % 10000) / 10000
	end,
}
H.Load(
	ns,
	"Data/NodeNames.lua",
	"Data/NodeSkills.lua",
	"Data/NodeYields.lua",
	"Data/SmallNodes.lua",
	"Core/Skills.lua",
	"Core/GatherMate.lua",
	"Core/World.lua",
	"Journey/Order.lua",
	"Core/Planner.lua"
)

local zone = tonumber(os.getenv("ZONE") or "1426")
local ranks = { Mining = tonumber(os.getenv("MINING") or "47") }
local plan = assert(ns.Planner.Plan(zone, ranks, true))
local goals = ns.Planner.Goals(plan, { { kind = "Mining", label = "Mining", rank = ranks.Mining, max = 75 } })

-- The tour starts at the node nearest the player (Journey/Tour.lua), who stands where PLAYER_X and PLAYER_Y say.
local here_x, here_y = tonumber(os.getenv("PLAYER_X") or "0.46"), tonumber(os.getenv("PLAYER_Y") or "0.53")
local player = assert(ns.World.Point(zone, here_x, here_y))
plan.order = ns.Order.Rotate(plan.order, ns.Order.Nearest(plan.order, player))

local function number(n)
	return string.format("%.6f", n)
end
local out = {}
for i, node in ipairs(plan.order) do
	out[i] =
		string.format('{"x":%s,"y":%s,"name":%q,"coord":%d}', number(node.x), number(node.y), node.name, node.coord)
end
local goal = goals[1]
local node_name = ns.NodeNames[201]
local after, at = ns.Skills.NextBand(ranks.Mining, 1)
local later = ns.Planner.NextRanks(plan, ranks)
local next_zones = {}
for i, z in ipairs(ns.Planner.Next(plan, ranks, true)) do
	local names = {}
	for j, node in ipairs(z.types) do
		names[j] = ns.Skills.Colored(node.name, later.Mining, node.required)
	end
	next_zones[i] = string.format('{"name":%q,"rate":%.4f,"names":%q}', z.name, z.rate, table.concat(names, "  "))
end
print(
	string.format(
		'{"node":%q,"count":%d,"seconds":%.1f,"rate":%.4f,"goal":%s,"after":%q,"at":%d,'
			.. '"later":%d,"next":[%s],"order":[%s]}',
		node_name,
		plan.count,
		plan.seconds,
		plan.rate,
		goal and string.format('{"seconds":%.1f,"to":%d}', goal.seconds, goal.skill.max) or "null",
		after or "",
		at or 0,
		later.Mining,
		table.concat(next_zones, ","),
		table.concat(out, ",")
	)
)
