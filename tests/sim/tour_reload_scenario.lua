-- luacheck: read globals scenario ADDON
-- The Quickstart flow: open the Gathering page, pick a zone, and its tour starts by itself and shows in the objective
-- tracker; a reload carries the running tour on from the node it was on; Stop tour ends it and removes its section.
-- Walked with the gamepad interface off and on.
local core = os.getenv("FOREVER_CORE") or "../forever-core"

-- Twelve copper veins in Elwynn Forest, which a Mining skill of 20 can all still raise.
local MAP = 1429

local function setup(sim)
	local G = sim.G
	sim.world.maps[1415] = { name = "Eastern Kingdoms", parent = 947, mapType = 2 }
	sim.world.maps[MAP] = { name = "Elwynn Forest", parent = 1415, mapType = 3 }
	sim.world.player.instance = 0
	sim.world.player.map = MAP
	local nodes = { [MAP] = {} }
	for i = 1, 12 do
		nodes[MAP][(2000 + i * 300) * 10000 + 3000 + (i % 3) * 700] = 201
	end
	G.GatherMate2 = {
		GetNodesForZone = function(_, uiMapID, kind)
			return pairs(kind == "Mining" and nodes[uiMapID] or {})
		end,
		DecodeLoc = function(_, coord)
			return math.floor(coord / 10000) / 10000, coord % 10000 / 10000
		end,
		gmdbs = { Mining = { __gm2_base_storage = nodes }, ["Herb Gathering"] = { __gm2_base_storage = {} } },
	}
	G.C_SkillInfo.GetSkillLineInfoByID = function(line)
		if line == 186 then
			return { skillLevel = 20, maxSkillLevel = 75 }
		end
		return { skillLevel = 0, maxSkillLevel = 0 }
	end
	G.C_Map.GetWorldPosFromMapPos = function(_, pos)
		local x, y = pos:GetXY()
		return 0, G.CreateVector2D(x * 1000, y * 1000)
	end
	local observers = {}
	G.ShortestPathForever = {
		API = {
			version = 2,
			NavigateRoute = function()
				return true
			end,
			ObserveStops = function(_, callback)
				observers[#observers + 1] = callback
				return function() end
			end,
			JourneyState = function()
				return {}
			end,
			Estimate = function()
				return 120
			end,
			Cancel = function()
				return true
			end,
		},
	}
	return observers
end

local function find(parent, match)
	for _, child in ipairs({ parent:GetChildren() }) do
		if child:IsShown() then
			if match(child) then
				return child
			end
			local found = find(child, match)
			if found then
				return found
			end
		end
	end
end

local function drawn(frame, text)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region.GetText and (region:GetText() or ""):find(text, 1, true) then
			return true
		end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsShown() and drawn(child, text) then
			return true
		end
	end
	return false
end

for _, gamepad in ipairs({ false, true }) do
	scenario(
		"opening a zone starts its tour, a reload carries it on and Stop tour ends it, gamepad "
			.. (gamepad and "on" or "off"),
		{ addons = { { core, "ForeverCore" } } },
		function(sim)
			sim:login()
			sim:setGamepad(gamepad)
			local observers = setup(sim)
			local G = sim.G

			sim:slash("/gathering")
			sim:advance(3)
			local panel = assert(G.GatheringGuideForeverPanel, "the Gathering page opens")
			local zone = assert(
				find(panel, function(frame)
					return frame.Title and frame.Title:GetText() == "Elwynn Forest"
				end),
				"the zone ranks for the player's Mining"
			)
			sim:click(zone)
			sim:advance(5)
			local tracker = assert(G.GatheringGuideForeverObjectiveTracker, "the tour's tracker section")
			assert(drawn(tracker, "node 1 of 12"), "picking a zone starts its tour at the first node")
			assert(drawn(tracker, " yd"), "and the tracker says how far the next node is")

			sim:input(function()
				observers[1]("arrived", 1)
			end)
			sim:advance(1)
			assert(drawn(tracker, "node 2 of 12"), "the tour moves on when a node is reached")

			-- A reload: the tour is saved on logout and the entry that ends a reload runs it again.
			sim:event("PLAYER_LOGOUT")
			assert(G.GatheringGuideForeverCharDB.running, "leaving the world saves the running tour")
			sim:event("PLAYER_ENTERING_WORLD", false, true)
			sim:advance(5)
			assert(drawn(tracker, "node 2 of 12"), "a reload keeps the tour running from the node it was on")

			sim:slash("/gathering")
			sim:advance(3)
			local stop = assert(
				find(G.GatheringGuideForeverPanel, function(frame)
					return frame.GetText and frame:GetText() == "Stop tour"
				end),
				"Stop tour on the page"
			)
			sim:click(stop)
			sim:advance(3)
			assert(not tracker:IsShown() or not drawn(tracker, "node 2 of 12"), "Stop tour removes the tracker section")
			sim:expectNoErrors(ADDON)
		end
	)
end
