local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]") or "."
local H = dofile(here .. "/harness.lua")
local ns = H.Load(
	H.Namespace(),
	"Locales/enUS.lua",
	"Core/Skills.lua",
	"Journey/Order.lua",
	"Core/MapHold.lua",
	"Core/Navigation.lua"
)
ns.World = {
	player = { x = 0, y = 0 },
	Player = function()
		return ns.World.player
	end,
	PlayerMap = function() end,
}
ns.Kinds = {
	{ kind = "Mining", line = 186, label = "Mining" },
	{ kind = "Herb Gathering", line = 182, label = "Herbalism" },
}
C_SkillInfo = {
	GetSkillLineInfoByID = function()
		return { skillLevel = 60, maxSkillLevel = 75 }
	end,
}
local events = {}
ns.On = function(event, fn)
	events[event] = fn
end
ns.Defer = function(fn)
	fn()
end
local began, ended = 0, 0
ns.Session = {
	Begin = function()
		began = began + 1
	end,
	End = function()
		ended = ended + 1
	end,
	SkillUps = function()
		return 3
	end,
}
local hidden = false
ns.MapFocus = {
	Sync = function()
		hidden = ns.Tour.Active() and ns.DB.onlyGatheringPins == true
	end,
}
GetServerTime = function()
	return 0
end
local walked, walkingSeconds, selected
ns.Planner = {
	Walked = function(_, selection)
		selected = selection
		return walked, walkingSeconds
	end,
}
H.Load(ns, "Journey/Tour.lua")
local Tour = ns.Tour

-- NextBatch wraps from the position and drops nodes that cannot raise their profession's skill when asked to.
local order = {
	{ kind = "Mining", required = 1 },
	{ kind = "Mining", required = 300 },
	{ kind = "Mining", required = 50 },
	{ kind = "Mining", required = 200 },
}
local ranks = { Mining = 60 }
local batch = Tour.NextBatch(order, 3, false, ranks, 10)
assert(table.concat(batch, ",") == "3,4,1,2", "starts at the position and wraps")
batch = Tour.NextBatch(order, 3, true, ranks, 10)
assert(table.concat(batch, ",") == "3,1", "skip leaves out the node above the skill and the one with no chance")
batch = Tour.NextBatch(order, 1, false, ranks, 2)
assert(#batch == 2, "a batch is capped")
local mixed = { { kind = "Mining", required = 50 }, { kind = "Herb Gathering", required = 50 } }
batch = Tour.NextBatch(mixed, 1, true, { Mining = 60, ["Herb Gathering"] = 49 }, 10)
assert(table.concat(batch, ",") == "1", "a herb is judged at the herbalism skill")

-- A stub journey records what the tour asks.
local routes, observer = {}, nil
ShortestPathForever = {
	API = {
		version = 2,
		NavigateRoute = function(_, stops)
			routes[#routes + 1] = stops
			return true
		end,
		ObserveStops = function(_, callback)
			observer = callback
			return function()
				observer = nil
			end
		end,
		JourneyState = function()
			return {}
		end,
		Cancel = function()
			return true
		end,
	},
}

-- Nodes on a line, with the player nearest the third one.
local nodes = {}
for i = 1, 6 do
	nodes[i] = {
		uiMapID = 1,
		kind = "Mining",
		coord = i,
		nodeID = i,
		wx = i * 100,
		wy = 0,
		x = i / 10,
		y = 0.5,
		required = 1,
		name = "Node" .. i,
	}
end
local loop = ns.Order.Solve(nodes)
ns.World.player = { x = 300, y = 0 }
ns.DB.onlyGatheringPins = true
local started, why = Tour.Start({ kind = "Mining", uiMapID = 1, name = "Zone", order = loop })
assert(started, why)
assert(routes[1][1].x == 0.3, "the tour starts at the node nearest the player")
assert(#routes[1] == 6, "every node in one batch")
assert(Tour.Active() and Tour.Progress().visited == 0)
assert(began == 1, "a started tour begins a session")
assert(hidden == true, "the guide's pins are set aside during a tour")
local progress = Tour.Progress()
assert(progress.pos == 1 and progress.total == 6, "the next node's place in the whole loop")

observer("arrived", 1, routes[1][1])
assert(Tour.Progress().visited == 1, "an arrival advances the tour")
assert(Tour.Progress().pos == 2 and Tour.Progress().next == progress.order[2], "the position moves along the loop")
local last = ns.Char.last
assert(last.name == "Zone" and last.pos == 2 and last.total == 6 and last.gained == 3, "kept for the panel")
observer("settled", 6, routes[1][6])
assert(#routes == 1, "a settled plan for the last stop is not an arrival")
for i = 2, 5 do
	observer("arrived", i, routes[1][i])
end
assert(#routes == 1, "the batch is not resent before its last stop")
observer("arrived", 6, routes[1][6])
assert(Tour.Progress().laps == 1, "the last stop closes a lap")
assert(#routes == 2, "the loop repeats after the last arrival")
assert(routes[2][1].x == routes[1][1].x, "and begins again where it began")

-- A start the journey refuses leaves the running tour and its session alone.
local navigate = ShortestPathForever.API.NavigateRoute
ShortestPathForever.API.NavigateRoute = function()
	return false
end
started, why = Tour.Start({ kind = "Mining", uiMapID = 1, name = "Other", order = loop })
assert(not started and why == "refused", why)
assert(Tour.Progress().name == "Zone" and observer and began == 1 and ended == 0, "the old tour and session stay")

-- A batch refused in combat goes again once combat ends.
ShortestPathForever.API.JourneyState = function()
	return { blocked = "combat" }
end
for i = 1, 6 do
	observer("arrived", i, routes[2][i])
end
assert(Tour.Progress().status == "blocked", "the tour waits out combat")
ShortestPathForever.API.NavigateRoute = navigate
ShortestPathForever.API.JourneyState = function()
	return {}
end
events.PLAYER_REGEN_ENABLED()
assert(Tour.Progress().status == "running" and #routes == 3, "the next lap is sent after combat")
events.PLAYER_REGEN_ENABLED()
assert(#routes == 3, "a running tour is not sent again")

Tour.Stop()
assert(hidden == false, "stopping brings the guide's pins back")
assert(not Tour.Active() and observer == nil, "stop ends the tour and unsubscribes")
assert(ended == 1, "stop ends the session")
assert(ns.Char.last.name == "Zone" and ns.Char.last.total == 6, "a stopped tour can be continued")

-- A reload keeps a running tour and its session, from the node it was on.
local kept, continued = {}, nil
ns.Session.Current = function()
	return kept
end
ns.Session.Continue = function(saved)
	continued = saved
end
local function Reload(login)
	events.PLAYER_LOGOUT()
	events.PLAYER_ENTERING_WORLD(login == true, login ~= true)
end
local zone = { kind = "Mining", uiMapID = 1, name = "Zone", order = loop }
assert(Tour.Start(zone))
observer("arrived", 1, routes[#routes][1])
local running, sent = Tour.Progress().order, #routes
Reload()
progress = Tour.Progress()
assert(progress and progress.order == running and progress.pos == 2 and progress.visited == 1, "the tour carries on")
assert(#routes == sent + 1 and routes[#routes][1].x == running[2].x, "its journey starts at the next node")
assert(continued == kept and hidden, "with its session, and the guide's pins aside")
observer("arrived", 1, routes[#routes][1])
assert(Tour.Progress().visited == 2, "and it follows the new journey")
Tour.Stop()
Reload()
assert(not Tour.Active(), "a stopped tour stays stopped")
assert(Tour.Start(zone))
Reload(true)
assert(not Tour.Active(), "logging in does not start the last tour")

-- A reload where no journey can start, as in a dungeon, leaves the tour waiting for the next entry into the world.
assert(Tour.Start(zone))
ShortestPathForever.API.NavigateRoute = function()
	return false
end
Reload()
assert(Tour.Progress().status == "refused", Tour.Progress().status)
ShortestPathForever.API.NavigateRoute = navigate
events.PLAYER_ENTERING_WORLD(false, false)
assert(Tour.Progress().status == "running", "walking out sends the tour again")
Tour.Stop()

-- A walking order that arrives is taken up at the next node reached: the node headed for stays next, and the one just
-- reached comes last. A start uses it from the first.
ns.World.player = { x = 100, y = 0 }
assert(Tour.Start(zone))
local old = Tour.Progress().order
local first, second, third = old[1], old[2], old[3]
observer("settled", 1, routes[#routes][1])
walked = { old[3], second, first, old[5], old[4], old[6] }
assert(Tour.Progress().order == old, "nothing changes between nodes")
sent = #routes
observer("arrived", 1, routes[#routes][1])
progress = Tour.Progress()
assert(progress.order[1] == second and progress.pos == 1, "the node headed for is still next")
assert(progress.order[2] == third and progress.order[6] == first, "turned so the node just reached is last")
assert(#progress.order == 6 and progress.laps == 0 and progress.visited == 1)
assert(#routes == sent + 1 and routes[#routes][1].x == second.x, "the journey is sent the new loop")
assert(routes[#routes][2].x == progress.order[2].x)
local taken = progress.order
observer("arrived", 1, routes[#routes][1])
assert(Tour.Progress().order == taken and Tour.Progress().pos == 2, "it is taken once")
Reload()
assert(Tour.Progress().order == taken, "and kept over a reload")
walked = { third, first, second }
assert(Tour.Start(zone))
assert(#Tour.Progress().order == 3 and Tour.Progress().next == first, "a start takes it from the nearest node")
walked = nil
Tour.Stop()

-- The walking selector can replace the provisional run with an entirely different set of nodes.
do
	local dense = { order = loop }
	local tracked
	ns.Session.Track = function(plan)
		tracked = plan.order
	end
	assert(Tour.Start({ name = "Dense", uiMapID = 1, order = { first, second }, dense = dense, seconds = 300 }))
	assert(selected == dense, "the walking planner receives the full input")
	walked, walkingSeconds = { third }, 340
	observer("arrived", 1, routes[#routes][1])
	assert(Tour.Progress().next == third and Tour.Progress().seconds == 340, "the tour switches nodes and lap time")
	assert(tracked == Tour.Progress().order, "the session tracks drops from the newly selected run")
	walked, walkingSeconds = nil, nil
	Tour.Stop()
end

-- Where Shortest Path Forever takes a loop whole, the tour sends it once and carries on round it.
ShortestPathForever.API.minor = 14
started, why = Tour.Start({ kind = "Mining", uiMapID = 1, name = "Whole", order = loop })
assert(started, why)
local whole = #routes
assert(#routes[whole] == 6, "every node, as a loop")
for i = 1, 6 do
	observer("arrived", i, routes[whole][i])
end
assert(#routes == whole and Tour.Progress().laps == 1, "the loop is not sent again after a lap")
assert(Tour.Progress().pos == 1, "and the next stop is its first")
ShortestPathForever.API.minor = nil

-- From another zone, as Stormwind is from Darkshore, the journey travels to the loop's first stop by boat or flight,
-- since no walk crosses the sea, and walks the loop once there.
do
	local policies = {}
	ShortestPathForever.API.NavigateRoute = function(_, stops, options)
		routes[#routes + 1], policies[#routes + 1] = stops, options.policy
		return true
	end
	ns.World.PlayerMap = function()
		return 1453
	end
	local before = #routes
	assert(Tour.Start({ kind = "Mining", uiMapID = 1, name = "Far", order = loop }))
	assert(#routes == before + 1 and #routes[#routes] == 1, "one stop to travel to")
	assert(policies[#routes] == "normal", "by any travel, not on foot")
	assert(Tour.Progress().visited == 0, "reaching the zone gathers nothing")
	ns.World.PlayerMap = function()
		return 1
	end
	observer("arrived", 1, routes[#routes][1])
	assert(#routes == before + 2 and #routes[#routes] == 6 and policies[#routes] == "walking", "then the walking loop")
	assert(Tour.Progress().visited == 0 and routes[#routes][1].x == routes[before + 1][1].x, "from the stop it reached")
	observer("arrived", 1, routes[#routes][1])
	assert(Tour.Progress().visited == 1, "and the loop's arrivals count")
	Tour.Stop()

	-- Already in the zone, the tour walks its loop at once.
	before = #routes
	assert(Tour.Start({ kind = "Mining", uiMapID = 1, name = "Near", order = loop }))
	assert(#routes == before + 1 and #routes[#routes] == 6 and policies[#routes] == "walking", "no trip in the zone")
	Tour.Stop()

	-- A tour stopped between reaching the zone and the deferred hand-over sends no loop and counts no visit.
	local queued = {}
	ns.Defer = function(fn)
		queued[#queued + 1] = fn
	end
	ns.World.PlayerMap = function()
		return 1453
	end
	assert(Tour.Start({ kind = "Mining", uiMapID = 1, name = "Far", order = loop }))
	before = #routes
	observer("arrived", 1, routes[#routes][1])
	Tour.Stop()
	for _, fn in ipairs(queued) do
		fn()
	end
	assert(#routes == before and not Tour.Active(), "a stopped tour sends nothing after its trip")
	ns.Defer = function(fn)
		fn()
	end
	ns.World.PlayerMap = function() end
	ShortestPathForever.API.NavigateRoute = navigate
end

-- A blocked journey and a missing API refuse the start with a reason.
ShortestPathForever.API.JourneyState = function()
	return { blocked = "combat" }
end
started, why = Tour.Start({ kind = "Mining", uiMapID = 1, name = "Zone", order = loop })
assert(not started and why == "blocked")
ShortestPathForever = nil
started, why = Tour.Start({ kind = "Mining", uiMapID = 1, name = "Zone", order = loop })
assert(not started and why == "navigation")

print("tour_spec ok")
