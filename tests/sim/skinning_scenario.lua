-- luacheck: read globals scenario
local core = os.getenv("FOREVER_CORE") or "../forever-core"

local data = "GatheringGuideForever_Skinning"

scenario("skinning ranks bundled spawns and starts a tour", {
	addons = { { core, "ForeverCore" }, { data, data } },
}, function(sim)
	sim:login()
	local G = sim.G
	assert(not G.C_AddOns.IsAddOnLoaded(data), "login leaves the skinning data unloaded")
	-- Keep the assertions independent of the host CPU speed. The planner specs exercise its frame budget.
	G.debugprofilestop = function()
		return 0
	end
	G.C_Item.GetItemCount = function()
		return 0
	end
	G.C_SkillInfo.GetSkillLineInfoByID = function(line)
		if line == 393 then
			return { skillLevel = 1, maxSkillLevel = 75 }
		end
	end
	-- The simulator places the shipped Elwynn Forest clusters on the continent.
	sim.world.maps[1429] = { name = "Elwynn Forest", parent = 1415, mapType = 3 }
	sim.world.player.map = 1429
	G.C_Map.GetWorldPosFromMapPos = function(map, pos)
		if map == 1429 then
			local x, y = pos:GetXY()
			return 0, G.CreateVector2D(x * 1000, y * 1000)
		end
	end
	local route
	G.ShortestPathForever = {
		API = {
			version = 2,
			minor = 14,
			NavigateRoute = function(_, stops, options)
				assert(options.policy == "walking" and options.loop)
				route = stops
				return true
			end,
			ObserveStops = function()
				return function() end
			end,
			JourneyState = function()
				return {}
			end,
			Estimate = function()
				return 0
			end,
		},
	}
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
	-- The first open after an update, with planning spread over frames: a ranking an older version saved, whose rows
	-- named clusters by level, never shows.
	G.GatheringGuideForeverCharDB.ranking = {
		key = "zones:0.0.1:old",
		professions = "Skinning",
		total = 1,
		zones = {
			{
				uiMapID = 1429,
				rate = 50,
				travel = 0,
				ranges = { Skinning = { lowest = 1, highest = 1 } },
				types = { { name = "Level 15", kind = "Skinning", required = 1, count = 3 } },
			},
		},
	}
	local clock = 0
	G.debugprofilestop = function()
		clock = clock + 1
		return clock
	end
	sim:slash("/gathering")
	assert(not drawn(G.GatheringGuideForeverPanel, "Level 15"), "an older version's saved rows never show")
	sim:advance(3)
	G.debugprofilestop = function()
		return 0
	end
	local panel = assert(G.GatheringGuideForeverPanel)
	local zone = assert(
		find(panel, function(frame)
			return frame.Lines and frame.Title and frame.Title:GetText() == "Elwynn Forest"
		end),
		"rank a Skinning zone without GatherMate2"
	)
	sim:click(zone)
	sim:advance(3)
	assert(G.C_AddOns.IsAddOnLoaded(data), "the first skinning plan loads the spawn data")
	-- Each stop is named for its creatures, never a bare level.
	assert(route and #route > 1, "the tour walks a loop")
	for _, stop in ipairs(route) do
		assert(stop.title ~= "" and not stop.title:find("Level %d"), stop.title)
	end
	local tracker = assert(G.GatheringGuideForeverObjectiveTracker)
	local function pullLine(frame)
		for _, region in ipairs({ frame:GetRegions() }) do
			if region.GetText and (region:GetText() or ""):find("Pull here: ", 1, true) then
				return true
			end
		end
	end
	assert(pullLine(tracker) or find(tracker, pullLine), "show the pull instruction in the objective tracker")
end)
