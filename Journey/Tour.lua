---@type string, GGNamespace
local _, ns = ...
if ns.broken then
	return
end
local L = ns.L

-- A tour: the loop through a zone's nodes, started at the one nearest the player and handed to Shortest Path Forever in
-- one closed loop where Shortest Path Forever takes it (API minor 14), else in batches of up to 64 stops. The tour
-- advances when the journey reports a stop arrived; a batch is followed by the next after its last stop, so the loop
-- repeats until the player stops it.
-- Batching follows Shortest Path Forever's Journey/FarmingCursor.lua (GPL-3.0).
local Tour = {}
ns.Tour = Tour

---@type table?
local state
---@type fun()?
local unobserve
local listeners = {}

-- The tour last toured and how far it got, for the panel's Continue card.
local function Remember()
	local tour = assert(state)
	ns.Char.last = {
		kind = tour.kind,
		uiMapID = tour.uiMapID,
		name = tour.name,
		list = tour.list,
		pos = tour.pos,
		total = #tour.order,
		gained = (ns.Session.SkillUps(GetServerTime())),
	}
end

local function Notify()
	if state then
		Remember()
	end
	for _, fn in ipairs(listeners) do
		ns.core.SafeCall("tour listener", fn)
	end
	if ns.Loop then
		ns.Loop.Draw()
	end
end

---@param fn fun()
function Tour.Listen(fn)
	listeners[#listeners + 1] = fn
end

-- The order indices of the next batch, walking the loop from pos, at most one lap and max stops. A node that can no
-- longer raise its profession's skill is passed over when skip is set.
---@param order GGNode[]
---@param pos number
---@param skip boolean
---@param ranks table<string, number>
---@param max number
---@return number[]
function Tour.NextBatch(order, pos, skip, ranks, max)
	local batch = {}
	for step = 0, #order - 1 do
		local index = (pos - 1 + step) % #order + 1
		local node = order[index]
		if not skip or ns.Skills.Chance(ranks[node.kind] or 0, node.required) > 0 then
			batch[#batch + 1] = index
			if #batch >= max then
				break
			end
		end
	end
	return batch
end

-- The order indices the journey is given from pos.
---@param pos number
---@param max number
---@return number[]
local function Batch(pos, max)
	local tour = assert(state)
	-- A shopping-list tour gathers every wanted node, whatever it does for the skill.
	local skip = assert(ns.DB).skipNoSkillUp and not tour.list
	return Tour.NextBatch(tour.order, pos, skip, ns.Skills.Ranks(), max)
end

-- Sends the next batch to the journey. Returns whether it started.
local function Submit()
	local tour, db = assert(state), assert(ns.DB)
	local loop = ns.Navigation.CanLoop()
	local batch = Batch(tour.pos, loop and ns.Navigation.MAX_LOOP_STOPS or ns.Navigation.MAX_STOPS)
	if #batch == 0 then
		tour.status = "nothing"
		return false
	end
	local stops = {}
	for i, index in ipairs(batch) do
		local node = tour.order[index]
		stops[i] = { map = node.uiMapID, x = node.x, y = node.y, title = node.name }
	end
	-- From outside the zone, the journey first travels to the loop's first stop by any means, then walks the loop.
	local here = ns.World.PlayerMap()
	tour.travel = not tour.reached and here ~= nil and here ~= tour.uiMapID or nil
	local ok, why
	if tour.travel then
		batch, loop = { batch[1] }, false
		ok, why = ns.Navigation.Travel(stops[1])
	else
		ok, why = ns.Navigation.Route(stops, db.onlyGatheringPins, loop)
	end
	if not ok then
		tour.status = ns.Navigation.State().blocked and "blocked" or why or "refused"
		return false
	end
	tour.batch, tour.loop = batch, loop
	tour.pos = batch[1]
	tour.status = "running"
	return true
end

-- The first profession in ns.Kinds order a loop has nodes of: the art of its Continue card.
---@param order GGNode[]
---@return string
local function FirstKind(order)
	local present = {}
	for _, node in ipairs(order) do
		present[node.kind] = true
	end
	for _, k in ipairs(ns.Kinds) do
		if present[k.kind] then
			return k.kind
		end
	end
	error("a loop without a gathering profession")
end

-- Takes up the walking order, once there is one, from the node the tour was about to head for, going round the way
-- that comes back to the node just reached latest.
---@param reached GGNode
---@return boolean taken
local function Reorder(reached)
	local tour = assert(state)
	if tour.walked then
		return false
	end
	local walked, seconds, yards = ns.Planner.Walked(tour.order, tour.dense)
	if not walked then
		return false
	end
	local upcoming = tour.order[tour.pos]
	local at = {}
	for i, node in ipairs(walked) do
		at[node] = i
	end
	local start = at[upcoming] or ns.Order.Nearest(walked, { x = reached.wx, y = reached.wy }) or 1
	local order = ns.Order.Rotate(walked, start)
	if at[reached] and (at[reached] - start) % #order < #order / 2 then
		local back = { order[1] }
		for i = #order, 2, -1 do
			back[#back + 1] = order[i]
		end
		order = back
	end
	tour.order, tour.pos, tour.walked, tour.batch = order, 1, true, nil
	if seconds then
		tour.seconds, tour.yards = seconds, yards
		tour.kind = FirstKind(order)
		ns.Session.Track({ order = order, list = tour.list })
	end
	return true
end

local function Observed(phase, index)
	if not state or not state.batch then
		return
	end
	local orderIndex = state.batch[index]
	if not orderIndex then
		return
	end
	if phase ~= "arrived" then
		return
	end
	if state.travel then
		-- In the zone at the loop's first stop: walk the loop from there.
		local tour = state
		tour.reached = true
		ns.Defer(function()
			if state == tour then
				Submit()
				Notify()
			end
		end)
		return
	end
	state.visited = state.visited + 1
	local after = orderIndex % #state.order + 1
	-- A loop handed over whole carries on from its last stop to its first.
	local upcoming = state.batch[index + 1] or (state.loop and state.batch[1]) or Batch(after, 1)[1] or after
	-- The loop's next stop sits no further on than this one only after the walk came round.
	if upcoming <= orderIndex then
		state.laps = state.laps + 1
	end
	state.pos = upcoming
	if not Reorder(state.order[orderIndex]) and (index < #state.batch or state.loop) then
		Notify()
		return
	end
	-- The batch is walked out, or the loop has a new order: send the next once the journey's callback has returned.
	local tour = state
	ns.Defer(function()
		if state == tour then
			Submit()
			Notify()
		end
	end)
end

-- Starts a tour over a planned zone. Returns whether it started and why not: "navigation" when Shortest Path Forever
-- lacks the API, "blocked" when combat or a corpse holds guidance, "empty" when nothing is left to gather.
---@param plan table a Planner zone: uiMapID, name, order
---@return boolean ok
---@return string? reason
function Tour.Start(plan)
	if not ns.Navigation.Available() then
		return false, "navigation"
	end
	local nav = ns.Navigation.State()
	if nav.blocked then
		return false, "blocked"
	end
	if #plan.order == 0 then
		return false, "empty"
	end
	local walked, seconds, yards = ns.Planner.Walked(plan.order, plan.dense)
	local order = walked or plan.order
	local player = ns.World.Player()
	if player then
		local nearest = ns.Order.Nearest(order, player)
		if nearest then
			order = ns.Order.Rotate(order, nearest)
		end
	end
	local previous = state
	state = {
		kind = FirstKind(order),
		name = plan.name,
		list = plan.list == true,
		uiMapID = plan.uiMapID,
		seconds = seconds or plan.seconds,
		yards = yards or plan.yards,
		dense = plan.dense,
		order = order,
		pos = 1,
		visited = 0,
		laps = 0,
		walked = walked ~= nil,
		status = "starting",
	}
	if not Submit() then
		local why = state.status
		state = previous
		return false, why
	end
	-- The new journey replaced the old one; only now does the old tour let go of its observer and its session.
	if unobserve then
		unobserve()
	end
	unobserve = ns.Navigation.Observe(Observed)
	ns.Session.Begin({ order = order, list = plan.list }, GetServerTime())
	ns.MapFocus.Sync()
	Notify()
	return true
end

-- Ends the tour, its journey and its session.
---@param quiet boolean?
function Tour.Stop(quiet)
	if unobserve then
		unobserve()
		unobserve = nil
	end
	if state then
		Remember()
		ns.Navigation.Cancel()
		state = nil
	end
	ns.Session.End()
	ns.MapFocus.Sync()
	if not quiet then
		Notify()
	end
end

---@return boolean
function Tour.Active()
	return state ~= nil
end

-- The running tour for the tracker and panel, or nil.
---@return table?
function Tour.Progress()
	if not state then
		return nil
	end
	return {
		list = state.list,
		name = state.name,
		uiMapID = state.uiMapID,
		seconds = state.seconds,
		visited = state.visited,
		total = #state.order,
		laps = state.laps,
		status = state.status,
		next = state.order[state.pos],
		order = state.order,
		pos = state.pos,
	}
end

---@return string
function Tour.Describe()
	if not state then
		return "idle"
	end
	return ("%s, node %d of %d, status %s"):format(state.name, state.pos, #state.order, state.status)
end

-- A changed setting that affects the batch in flight sends it again from the current stop.
---@param key string
function Tour.OnSettingChanged(key)
	if state and (key == "skipNoSkillUp" or key == "onlyGatheringPins") then
		if Submit() then
			Notify()
		end
	elseif state and state.yards and (key == "respawnMinutes" or key == "skinningSeconds") then
		-- The lap keeps its stops; only its time changes.
		state.seconds = ns.Planner.Seconds(state.yards, state.order)
		Notify()
	elseif
		key == "loopOnMap"
		or key == "showTracker"
		or key == "respawnMinutes"
		or key == "skinningSeconds"
		or key == "denseLoops"
	then
		Notify()
	end
end

-- Reasons a tour could not start, in the player's words.
---@param reason string?
---@return string
function Tour.Reason(reason)
	local text = {
		navigation = L["Shortest Path Forever needs an update to guide a tour."],
		blocked = L["Guidance is paused in combat or while dead."],
		empty = L["There is nothing to gather here at your skill."],
		nothing = L["No node here can raise your skill."],
	}
	return text[reason or ""] or L["The journey could not start."]
end

-- A player who dies or enters combat keeps the tour; the journey itself pauses. A batch sent while it is paused is
-- refused, so it goes again once combat ends or the player is alive.
local function Retry()
	ns.Defer(function()
		if state and state.status ~= "running" then
			Submit()
			Notify()
		end
	end)
end
ns.On("PLAYER_REGEN_ENABLED", Retry)
ns.On("PLAYER_ALIVE", Retry)
ns.On("PLAYER_UNGHOST", Retry)

-- Runs the tour a reload interrupted, from the node it was on. A journey held by combat or a corpse leaves it waiting,
-- as it does a running tour.
---@param saved {tour: table, session: GGSession}
local function Resume(saved)
	if not ns.Navigation.Available() then
		return
	end
	state = saved.tour
	if not state.walked then
		-- Carries the walking order on where the reload left it.
		ns.Planner.Walked(state.order, state.dense)
	end
	ns.Session.Continue(saved.session)
	Submit()
	unobserve = ns.Navigation.Observe(Observed)
	ns.MapFocus.Sync()
	Notify()
end

-- A reload keeps a running tour: leaving the world saves it with its session, and the entry that ends a reload runs it
-- again. Logging in forgets it. Any other entry into the world sends a waiting tour again: a reload in a dungeon has no
-- position to start from until the player walks out.
ns.On("PLAYER_LOGOUT", function()
	ns.Char.running = state and { tour = state, session = ns.Session.Current() } or nil
	Tour.Stop(true)
end)
ns.On("PLAYER_ENTERING_WORLD", function(_, reload)
	local saved = ns.Char.running
	ns.Char.running = nil
	if reload and saved then
		ns.Defer(function()
			Resume(saved)
		end)
	else
		Retry()
	end
end)
