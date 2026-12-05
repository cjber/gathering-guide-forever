---@type string, GGNamespace
local addonName, ns = ...
if ns.broken then
	return
end

-- Plans loops and rates from gathering stops and the player's skills. A plan is made for `ranks`, the skill in each
-- profession the player has by GatherMate2's kind: one loop per zone through the nodes of all of them, each node's
-- chance read from its own profession's skill. A zone's loop is built once and the skill-up chances are read from it,
-- so a new skill level can reuse the full order before choosing a shorter loop.
local Planner = {}
ns.Planner = Planner

-- Each zone's last two solved loops, by node set, as node IDs: a ranking and the next zones' plan, at two skills, each
-- find theirs solved, while a session of skill-ups keeps no more than two short ID lists a zone and no node tables.
local KEPT_LOOPS = 2
---@type table<number, {key: string, ids: string[], yards: number}[]>
local loops = {}

-- Items the list can hold, each with the nodes it comes from, by name.
---@return table<string, {kind: string, nodes: string[], required: number?}>
function Planner.Items()
	local items = {}
	for item in pairs(ns.ItemIDs) do
		if
			not (ns.FishItemIDs and ns.FishItemIDs[item])
			and not (ns.SkinningItemSkills and ns.SkinningItemSkills[item])
		then
			local nodes = ns.OreNodes[item]
			items[item] =
				{ kind = nodes and "Mining" or "Herb Gathering", nodes = nodes or ns.HerbNodes[item] or { item } }
		end
	end
	for _, pool in pairs(ns.FishingPools or {}) do
		for item in pairs(pool.fish) do
			items[item] = items[item] or { kind = "Fishing", nodes = {}, required = 1 }
			table.insert(items[item].nodes, pool.name)
		end
	end
	for item, required in pairs(ns.SkinningItemSkills or {}) do
		items[item] = { kind = "Skinning", nodes = {}, required = required }
	end
	return items
end

-- The herb or ore behind a name: itself for an item, which a herb node shares, else what a vein or plant gives.
---@param name string
---@return string?
local function Item(name)
	if ns.ItemIDs[name] then
		return name
	end
	for ore, veins in pairs(ns.OreNodes) do
		for _, vein in ipairs(veins) do
			if vein == name then
				return ore
			end
		end
	end
	for herb, plants in pairs(ns.HerbNodes) do
		for _, plant in ipairs(plants) do
			if plant == name then
				return herb
			end
		end
	end
end

-- The game's icon of the item behind a node or item name, nil for a name with no item.
---@param name string
---@return number? icon a file ID
function Planner.ItemIcon(name)
	local item = Item(name)
	return item and C_Item.GetItemIconByID(ns.ItemIDs[item]) or nil
end

-- The art for a node or item: the item's icon file, else the profession's tracking atlas.
---@param name string
---@param kind string
---@return number|string icon a file ID, or an atlas name
function Planner.Icon(name, kind)
	return Planner.ItemIcon(name) or ns.KIND_ATLAS[kind]
end

-- Each kind of node among a zone's nodes: how many there are and the skill it needs, the commonest first.
---@param nodes GGNode[]
---@return GGNodeType[]
function Planner.NodeTable(nodes)
	local byName, list = {}, {}
	local function Add(node, name, count)
		-- One creature can fall in two skinning bands, each its own row.
		local key = node.skins and name .. "\0" .. node.required or name
		local entry = byName[key]
		if not entry then
			entry = { name = name, kind = node.kind, required = node.required, count = 0 }
			byName[key] = entry
			list[#list + 1] = entry
		end
		entry.count = entry.count + count
	end
	for _, node in ipairs(nodes) do
		if node.skins then
			ns.Skinning.EachCreature(node, function(name, expected)
				Add(node, name, expected)
			end)
		else
			Add(node, node.name, 1)
		end
	end
	-- A cluster expects a share of each creature that may spawn there; a row counts whole creatures, at least one.
	for _, entry in ipairs(list) do
		entry.count = math.max(1, math.floor(entry.count + 0.5))
	end
	table.sort(list, function(a, b)
		if a.count ~= b.count then
			return a.count > b.count
		end
		return a.name < b.name
	end)
	return list
end

-- How long a loop takes to give a profession its next point at a rank: a lap's length over the skill-ups a lap is
-- expected to give there. Nil at a rank the loop gives nothing.
---@param zone {order: GGNode[], seconds: number}
---@param kind string
---@return fun(rank: number): number?
local function Pace(zone, kind)
	---@type table<number, number>
	local counts = {}
	for _, node in ipairs(zone.order) do
		if node.kind == kind then
			counts[node.required] = (counts[node.required] or 0) + (node.skins or 1)
		end
	end
	return function(rank)
		local expected = 0
		for required, count in pairs(counts) do
			expected = expected + count * ns.Skills.Chance(rank, required)
		end
		return expected > 0 and zone.seconds / expected or nil
	end
end

-- Seconds on a zone's loop to raise a profession's skill from one rank to another. Nil when there is nothing to raise
-- or the loop cannot give one of the points.
---@param zone {order: GGNode[], seconds: number}
---@param kind string
---@param from number
---@param to number
---@return number?
function Planner.TimeToSkill(zone, kind, from, to)
	if to <= from then
		return nil
	end
	local pace, total = Pace(zone, kind), 0
	for rank = from, to - 1 do
		local seconds = pace(rank)
		if not seconds then
			return nil
		end
		total = total + seconds
	end
	return total
end

-- The rank a profession's skill reaches after some seconds on a zone's loop, at most `to`.
---@param zone {order: GGNode[], seconds: number}
---@param kind string
---@param from number
---@param to number
---@param seconds number
---@return number
function Planner.SkillAfter(zone, kind, from, to, seconds)
	local pace, total, rank = Pace(zone, kind), 0, from
	while rank < to do
		local point = pace(rank)
		if not point or total + point > seconds then
			break
		end
		total, rank = total + point, rank + 1
	end
	return rank
end

-- The skills a zone's loop can raise to their trained maximum, and how long each takes, in the order given.
---@param zone {order: GGNode[], seconds: number}
---@param skills GGSkill[]
---@return {skill: GGSkill, seconds: number}[]
function Planner.Goals(zone, skills)
	local goals = {}
	for _, skill in ipairs(skills) do
		local seconds = Planner.TimeToSkill(zone, skill.kind, skill.rank, skill.max)
		if seconds then
			goals[#goals + 1] = { skill = skill, seconds = seconds }
		end
	end
	return goals
end

-- A duration as the whole minutes shown to the player, never none.
---@param seconds number
---@return number
function Planner.Minutes(seconds)
	return math.max(1, math.floor(seconds / 60 + 0.5))
end

-- Adds world coordinates, dropping nodes the client cannot place.
---@param nodes GGNode[]
---@return GGNode[]
function Planner.Place(nodes)
	local placed = {}
	for _, node in ipairs(nodes) do
		local p = ns.World.Point(node.uiMapID, node.x, node.y)
		if p then
			node.wx, node.wy, node.world = p.x, p.y, p.map
			placed[#placed + 1] = node
		end
	end
	return placed
end

local function LapSeconds(yards, gathering, respawnMinutes)
	return math.max(yards / ns.WALK_YARDS_PER_SECOND + gathering, respawnMinutes * 60)
end

-- Gains per ten minutes for one lap, counting the trip to the zone.
---@param gain number
---@param seconds number the lap, from Planner.Seconds
---@param travel number? seconds to reach the zone, when known
---@return number
function Planner.Rate(gain, seconds, travel)
	return gain / (seconds + (travel or 0)) * 600
end

-- Seconds to reach a loop's first node, or nil when Shortest Path cannot say.
---@param uiMapID number
---@param order GGNode[]
---@return number?
local function Travel(uiMapID, order)
	return ns.Navigation.Estimate(uiMapID, order[1].x, order[1].y)
end

---@param node GGNode
---@return string
local function NodeID(node)
	return ("%s:%s:%s:%s"):format(node.kind, node.uiMapID, node.nodeID, node.coord)
end

---@param nodes GGNode[]
---@return string
local function Signature(nodes)
	local ids = {}
	for i, node in ipairs(nodes) do
		ids[i] = NodeID(node)
	end
	table.sort(ids)
	return table.concat(ids, "|")
end

local function Source(kind)
	return kind.source and ns[kind.source] or ns.GatherMate
end

-- The zones with stops for any of the professions.
---@param ranks table<string, number>
---@param includePools boolean?
---@return number[]
function Planner.Zones(ranks, includePools)
	local zones, seen = {}, {}
	for _, k in ipairs(ns.Kinds) do
		if ranks[k.kind] and (includePools or not k.farmOnly) then
			for _, uiMapID in ipairs(Source(k).Zones(k.kind)) do
				if not seen[uiMapID] then
					seen[uiMapID] = true
					zones[#zones + 1] = uiMapID
				end
			end
		end
	end
	table.sort(zones)
	return zones
end

-- A zone's nodes of every one of the professions.
---@param uiMapID number
---@param ranks table<string, number>
---@param includePools boolean?
---@return GGNode[]
function Planner.Nodes(uiMapID, ranks, includePools)
	local nodes = {}
	for _, k in ipairs(ns.Kinds) do
		if ranks[k.kind] and (includePools or not k.farmOnly) then
			for _, node in ipairs(Source(k).Nodes(uiMapID, k.kind)) do
				nodes[#nodes + 1] = node
			end
		end
	end
	return nodes
end

-- The nodes of a zone the player can gather now. With skipNoSkillUp only those that can still raise their skill.
---@param nodes GGNode[]
---@param ranks table<string, number>
---@param skipNoSkillUp boolean
---@return GGNode[]
function Planner.Eligible(nodes, ranks, skipNoSkillUp)
	local result = {}
	for _, node in ipairs(nodes) do
		local rank = ranks[node.kind]
		if rank and not node.required then
			if not skipNoSkillUp then
				result[#result + 1] = node
			end
		elseif rank and rank >= node.required and (ns.Skills.Chance(rank, node.required) > 0 or not skipNoSkillUp) then
			result[#result + 1] = node
		end
	end
	return result
end

-- The loop through these nodes, from the cache when the same set was solved before.
---@param nodes GGNode[]
---@param yield fun()? called between slices of work, so a pumped caller can spread the solve over frames
---@return GGNode[] order
---@return number yards
function Planner.Loop(nodes, yield)
	local key, uiMapID = Signature(nodes), nodes[1].uiMapID
	local kept = loops[uiMapID] or {}
	loops[uiMapID] = kept
	for i, hit in ipairs(kept) do
		if hit.key == key then
			table.insert(kept, 1, table.remove(kept, i))
			local byID, order = {}, {}
			for _, node in ipairs(nodes) do
				byID[NodeID(node)] = node
			end
			for j, id in ipairs(hit.ids) do
				order[j] = byID[id]
			end
			return order, hit.yards
		end
	end
	local job = ns.Order.Begin(nodes)
	while job.Step() == "working" do
		if yield then
			yield()
		end
	end
	local ids = {}
	for j, node in ipairs(job.order) do
		ids[j] = NodeID(node)
	end
	table.insert(kept, 1, { key = key, ids = ids, yards = job.yards })
	kept[KEPT_LOOPS + 1] = nil
	return job.order, job.yards
end

-- Add the node's expected items and return the share that fills the shopping list.
local function CreditItem(found, item, amount, need)
	local before = found[item] or 0
	local after = before + amount
	found[item] = after
	return math.min(after, need) - math.min(before, need)
end

-- Skinning clusters named for the same creature can have different loot.
local function LootKey(node)
	return node.skins and NodeID(node) or node.name
end

local function CreditItems(found, amounts, missing, node)
	-- Ore and herb tours, including saved tours, store one wanted item per node.
	if type(amounts) == "string" then
		return CreditItem(found, amounts, ns.NodeYields[node] or 1, missing[amounts])
	end
	local credited = 0
	for item, amount in pairs(amounts) do
		credited = credited + CreditItem(found, item, amount, missing[item])
	end
	return credited
end

local function GatherSeconds(node)
	if node.skins then
		return node.skins * ns.DB.skinningSeconds
	end
	local pool = not node.required and ns.FishingPools and ns.FishingPools[node.nodeID]
	return pool and pool.catches * ns.Skills.SECONDS_PER_CAST or ns.SECONDS_PER_NODE
end

-- Walking and gathering time, floored at the respawn time for a full lap.
---@param yards number
---@param order GGNode[]
---@param respawnMinutes number?
---@return number
function Planner.Seconds(yards, order, respawnMinutes)
	local gathering = 0
	for _, node in ipairs(order) do
		gathering = gathering + GatherSeconds(node)
	end
	return LapSeconds(yards, gathering, respawnMinutes or ns.DB.respawnMinutes)
end

local function Expected(node, ranks)
	return (node.skins or 1) * ns.Skills.Chance(ranks[node.kind], node.required)
end

-- With independent respawns, score every contiguous run by its expected gain divided by the floored lap time.
-- Prefix sums keep each candidate constant time, including runs that wrap past the original start.
---@param order GGNode[]
---@param yards number
---@param selection GGDenseLoop
---@param distance fun(a: GGNode, b: GGNode): number
---@param yield fun()?
---@return GGNode[], number
local function Densest(order, yards, selection, distance, yield)
	local size = #order
	local function Node(index)
		return order[(index - 1) % size + 1]
	end
	local path, gain, gathering = { [0] = 0 }, { [0] = 0 }, { [0] = 0 }
	local amounts = {}
	local wanted, missing = selection.wanted, selection.missing
	local available, fullItems = {}, 0
	for i = 1, size do
		local node = order[i]
		path[i] = path[i - 1] + (size > 1 and distance(node, Node(i + 1)) or 0)
		gain[i] = gain[i - 1] + (selection.ranks and Expected(node, selection.ranks) or 0)
		gathering[i] = gathering[i - 1] + GatherSeconds(node)
		if wanted and missing then
			amounts[i] = wanted[LootKey(node)]
			fullItems = fullItems + CreditItems(available, amounts[i], missing, node.name)
		end
	end
	for i = 1, size - 1 do
		path[size + i], gain[size + i] = path[size] + path[i], gain[size] + gain[i]
		gathering[size + i] = gathering[size] + gathering[i]
	end
	local minutes = selection.respawnMinutes
	local best = (missing and fullItems or gain[size]) / LapSeconds(yards, gathering[size], minutes)
	local first, count = 1, size
	for start, node in ipairs(order) do
		local found, itemsInRun = {}, 0
		for length = 1, size - 1 do
			local last = start + length - 1
			local lengthYards = length == 1 and 0 or path[last - 1] - path[start - 1] + distance(Node(last), node)
			local value = gain[last] - gain[start - 1]
			if missing and wanted then
				local index = (last - 1) % size + 1
				itemsInRun = itemsInRun + CreditItems(found, amounts[index], missing, order[index].name)
				value = itemsInRun
			end
			local rate = value / LapSeconds(lengthYards, gathering[last] - gathering[start - 1], minutes)
			if rate > best then
				best, first, count, yards = rate, start, length, lengthYards
			end
		end
		if yield then
			yield()
		end
	end
	if count == size then
		return order, yards
	end
	local run = {}
	for i = 1, count do
		run[i] = Node(first + i - 1)
	end
	return run, yards
end

---@param order GGNode[]
---@param ranks table<string, number>?
---@param wanted table<string, string|table<string, number>>?
---@param missing table<string, number>?
---@return GGDenseLoop?
local function DenseLoop(order, ranks, wanted, missing)
	if ns.DB.denseLoops then
		return {
			order = order,
			ranks = ranks,
			wanted = wanted,
			missing = missing,
			respawnMinutes = ns.DB.respawnMinutes,
		}
	end
end

-- The walking order. A loop planned in straight lines detours round hills and walls, so the zone being toured is
-- ordered again by the walk Shortest Path Forever measures: first from each node to its nearest neighbours, then each
-- leg the loop turns out to use, until every leg of it is measured. Costs are kept by position until the walking data
-- changes, so a node found later costs only its own searches.

-- How many of its straight-line neighbours each node is first measured to. Over saved databases of 183 to 983 nodes,
-- twelve gave loops up to 8% shorter than eight, for up to half as much search again.
local WALK_NEIGHBOURS = 12
-- How many times the loop is solved again for legs not yet measured, a bound on the searches one zone can ask for.
local WALK_ROUNDS = 20
-- Added to the straight distance where there is no walk. Every node has two legs however the loop runs, so a node off
-- the walking map still takes its straight-line place.
local NO_WALK = 100000

---@type GGWalk?
local walking

-- Costs are one for both ways round, kept under the lower position first: the solver turns stretches of the loop
-- about, which needs a leg to cost the same either way. A drop can make the way back longer (13 of 183 legs measured
-- apart by over 50 yards).
---@param pairs_ GGWalkCosts
---@param a GGNode
---@param b GGNode
---@return (number|false)?
local function Cost(pairs_, a, b)
	local low, high = math.min(a.coord, b.coord), math.max(a.coord, b.coord)
	local row = pairs_[low]
	if row then
		return row[high]
	end
end

---@param pairs_ GGWalkCosts
---@param a GGNode
---@param b GGNode
---@param cost number|false
local function Keep(pairs_, a, b, cost)
	local low, high = math.min(a.coord, b.coord), math.max(a.coord, b.coord)
	pairs_[low] = pairs_[low] or {}
	pairs_[low][high] = cost and math.floor(cost + 0.5)
end

-- The positions some walk reaches (the rest are off the walking map), and how many times the straight line the walks
-- between these nodes run, which is the estimate for a leg not measured yet.
---@param pairs_ GGWalkCosts
---@param nodes GGNode[]
---@return table<number, boolean> reached
---@return number winding
local function Measured(pairs_, nodes)
	local at = {}
	for _, node in ipairs(nodes) do
		at[node.coord] = node
	end
	local reached, walk, straight = {}, 0, 0
	for low, row in pairs(pairs_) do
		for high, cost in pairs(row) do
			if cost then
				reached[low], reached[high] = true, true
				if at[low] and at[high] then
					walk, straight = walk + cost, straight + ns.Order.Distance(at[low], at[high])
				end
			end
		end
	end
	return reached, straight > 0 and walk / straight or 1
end

local function WalkingDistance(costs, reached, winding)
	return function(a, b)
		if reached[a.coord] and reached[b.coord] then
			local cost = Cost(costs, a, b)
			if cost then
				return cost
			elseif cost == nil then
				return ns.Order.Distance(a, b) * winding
			end
		end
		return ns.Order.Distance(a, b) + NO_WALK
	end
end

local Advance

-- Solves the loop over the costs so far, then asks for its unmeasured legs or keeps it.
---@param job GGWalk
local function Resolve(job)
	local costs = job.zone.pairs
	Planner.Async(job, function(yield)
		local reached, winding = Measured(costs, job.order)
		local solve = ns.Order.Begin(job.order, WalkingDistance(costs, reached, winding), true)
		while solve.Step() == "working" do
			yield()
		end
		assert(solve.status == "ready", "the walking loop failed")
		return { order = solve.order, reached = reached }
	end, function(solved)
		if walking ~= job then
			return
		end
		job.order, job.rounds = solved.order, job.rounds + 1
		for i, a in ipairs(job.order) do
			local b = job.order[i % #job.order + 1]
			if Cost(costs, a, b) == nil and solved.reached[a.coord] and solved.reached[b.coord] then
				table.insert(job.asks, { from = a, targets = { b } })
			end
		end
		if #job.asks > 0 and job.rounds < WALK_ROUNDS then
			Advance(job)
			return
		end
		local ids = {}
		for i, node in ipairs(job.order) do
			ids[i] = NodeID(node)
		end
		job.zone.order = ids
		walking = nil
	end, function()
		if walking == job then
			walking = nil
		end
	end)
end

-- Sends the job's next search, or solves once none are left. A search Shortest Path Forever refuses or fails ends the
-- job; the next call for its loop takes it up from the costs kept, asking the same again: a refusal passes (combat,
-- loading), and a failed search is Shortest Path Forever's error to fix.
---@param job GGWalk
function Advance(job)
	if walking ~= job then
		return
	end
	local ask = table.remove(job.asks)
	if not ask then
		Resolve(job)
		return
	end
	local targets = {}
	local near = ask.targets or ns.Order.Neighbours(job.nodes, ask.index, WALK_NEIGHBOURS)
	for _, node in ipairs(near) do
		if Cost(job.zone.pairs, ask.from, node) == nil then
			targets[#targets + 1] = node
		end
	end
	if #targets == 0 then
		ns.Defer(function()
			Advance(job)
		end)
		return
	end
	local started = ns.Navigation.Walks(ask.from, targets, function(costs, reason)
		if walking ~= job then
			return
		end
		if reason == "error" or reason == "nodata" then
			walking = nil
			return
		end
		for i, node in ipairs(targets) do
			Keep(job.zone.pairs, ask.from, node, costs[i] or false)
		end
		ns.Defer(function()
			Advance(job)
		end)
	end)
	if not started then
		walking = nil
	end
end

-- Cache the selected run only in memory, for this plan and this full walking order.
local walkingRuns = setmetatable({}, { __mode = "k" })

-- The loop through a tour's nodes in walking order, once it has been worked out. Until then nil, and it is worked out
-- in the background, one zone at a time, the one last asked for.
---@param order GGNode[] one zone's loop
---@param selection GGDenseLoop?
---@return GGNode[]?, number? seconds, number? yards
function Planner.Walked(order, selection)
	order = selection and selection.order or order
	local nav = ns.Navigation.NavVersion()
	if not nav then
		return nil
	end
	local uiMapID = order[1].uiMapID
	local zone = ns.DB.walks[uiMapID]
	if not zone or zone.nav ~= nav then
		zone = { nav = nav, pairs = {} }
		ns.DB.walks[uiMapID] = zone
	end
	if zone.order and #zone.order == #order then
		local byID, walked = {}, {}
		for _, node in ipairs(order) do
			byID[NodeID(node)] = node
		end
		for _, id in ipairs(zone.order) do
			walked[#walked + 1] = byID[id]
		end
		if #walked == #order then
			if not selection then
				return walked
			end
			local run = walkingRuns[selection]
			if not run or run.source ~= zone.order then
				run = { source = zone.order }
				walkingRuns[selection] = run
				Planner.Async(run, function(yield)
					local reached, winding = Measured(zone.pairs, walked)
					local distance = WalkingDistance(zone.pairs, reached, winding)
					local yards = 0
					if #walked > 1 then
						for i, node in ipairs(walked) do
							yards = yards + distance(node, walked[i % #walked + 1])
						end
					end
					local selected, length = Densest(walked, yards, selection, distance, yield)
					return {
						order = selected,
						yards = length,
						seconds = Planner.Seconds(length, selected, selection.respawnMinutes),
					}
				end, function(result)
					run.order, run.yards, run.seconds = result.order, result.yards, result.seconds
				end, function()
					if walkingRuns[selection] == run then
						walkingRuns[selection] = nil
					end
				end)
			end
			return run.order, run.seconds, run.yards
		end
	end
	local signature = Signature(order)
	if walking and walking.signature == signature and walking.zone == zone then
		return nil
	end
	local job = { signature = signature, zone = zone, nodes = order, order = order, asks = {}, rounds = 0 }
	for i = #order, 1, -1 do
		job.asks[#job.asks + 1] = { from = order[i], index = i }
	end
	walking = job
	Advance(job)
	return nil
end

---@param uiMapID number
---@return string
function Planner.ZoneName(uiMapID)
	local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(uiMapID)
	return info and info.name or tostring(uiMapID)
end

-- One zone's loop at the player's skills, before the trip there: its duration, the expected skill-ups per lap and the
-- skill range of each profession's nodes on it. The rate is the one from where the player already stands (rate, no
-- travel); Planner.Reach adds the trip.
---@param uiMapID number
---@param ranks table<string, number>
---@param skipNoSkillUp boolean
---@param yield fun()?
---@return table?
function Planner.Plan(uiMapID, ranks, skipNoSkillUp, yield)
	local all = Planner.Place(Planner.Nodes(uiMapID, ranks))
	local nodes = Planner.Eligible(all, ranks, skipNoSkillUp)
	if #nodes == 0 then
		return nil
	end
	local order, yards = Planner.Loop(nodes, yield)
	local dense = DenseLoop(order, ranks)
	if dense then
		order, yards = Densest(order, yards, dense, ns.Order.Distance, yield)
	end
	local seconds = Planner.Seconds(yards, order, dense and dense.respawnMinutes)
	local expected = 0
	---@type table<string, GGRange>
	local ranges = {}
	for _, node in ipairs(order) do
		expected = expected + Expected(node, ranks)
		local range = ranges[node.kind] or { lowest = node.required, highest = node.required }
		range.lowest = math.min(range.lowest, node.required)
		range.highest = math.max(range.highest, node.required)
		ranges[node.kind] = range
	end
	return {
		uiMapID = uiMapID,
		name = Planner.ZoneName(uiMapID),
		types = Planner.NodeTable(all),
		dense = dense,
		order = order,
		count = #order,
		yards = yards,
		seconds = seconds,
		expected = expected,
		rate = Planner.Rate(expected, seconds, 0),
		ranges = ranges,
	}
end

-- Counts the trip from where the player stands to the zone's loop into its rate.
---@param zone table
---@return table zone
function Planner.Reach(zone)
	zone.travel = Travel(zone.uiMapID, zone.order)
	zone.rate = Planner.Rate(zone.expected, zone.seconds, zone.travel)
	return zone
end

---@param uiMapID number
---@param ranks table<string, number>
---@param skipNoSkillUp boolean
---@param yield fun()?
---@return table?
function Planner.Zone(uiMapID, ranks, skipNoSkillUp, yield)
	local zone = Planner.Plan(uiMapID, ranks, skipNoSkillUp, yield)
	return zone and Planner.Reach(zone)
end

-- Prim's algorithm on straight-line distances. Cutting a closed loop gives a spanning tree, and skipping
-- unmeasured stops by taking straight shortcuts cannot make the loop longer.
---@param nodes GGNode[]
---@param yield fun()?
---@return number
local function TreeYards(nodes, yield)
	local yards, nearest = 0, {}
	for i = 1, #nodes do
		nearest[i] = math.huge
	end
	local current = 1
	for _ = 2, #nodes do
		local x, y = nodes[current].wx, nodes[current].wy
		---@cast x -?
		---@cast y -?
		nearest[current] = nil
		local nextNode, shortest = current, math.huge
		for i = 1, #nodes do
			local best = nearest[i]
			if best then
				local wx, wy = nodes[i].wx, nodes[i].wy
				---@cast wx -?
				---@cast wy -?
				local dx, dy = x - wx, y - wy
				local squared = dx * dx + dy * dy
				if squared < best then
					best = squared
					nearest[i] = best
				end
				if best < shortest then
					nextNode, shortest = i, best
				end
			end
		end
		yards = yards + math.sqrt(shortest)
		current = nextNode
		if yield then
			yield()
		end
	end
	return yards
end

-- Bound the rate before travel without solving the loop. A full loop must cover its placed mining and herb nodes.
-- A dense loop can be any run. Its rate is bounded both by the best stop's gathering rate and by the total
-- gain per respawn.
---@param uiMapID number
---@param ranks table<string, number>
---@param skipNoSkillUp boolean
---@param yield fun()?
---@return number
function Planner.Ceiling(uiMapID, ranks, skipNoSkillUp, yield)
	local gain, gathering, best = 0, 0, 0
	local measured = {}
	local dense = ns.DB.denseLoops
	local function Add(expected, seconds)
		gain, gathering = gain + expected, gathering + seconds
		if dense and expected > 0 then
			best = math.max(best, seconds > 0 and Planner.Rate(expected, seconds) or math.huge)
		end
	end
	-- Count skinning clusters directly from spawn rows. All stops share one map, so if it cannot be placed,
	-- the ceiling can still be positive and Plan will return nil.
	for _, k in ipairs(ns.Kinds) do
		local rank, source = ranks[k.kind], Source(k)
		if rank and not k.farmOnly and source.EachStop then
			source.EachStop(uiMapID, function(required, ups, seconds)
				local chance = ns.Skills.Chance(rank, required)
				if rank >= required and (chance > 0 or not skipNoSkillUp) then
					Add(ups * chance, seconds)
				end
			end)
		elseif rank and not k.farmOnly then
			local nodes = Planner.Eligible(source.Nodes(uiMapID, k.kind), ranks, skipNoSkillUp)
			for _, node in ipairs(dense and nodes or Planner.Place(nodes)) do
				Add(Expected(node, ranks), GatherSeconds(node))
				if not dense and not node.skins then
					measured[#measured + 1] = node
				end
			end
		end
	end
	if gain == 0 then
		return 0
	end
	if dense then
		local floor = ns.DB.respawnMinutes * 60
		return math.min(best, floor > 0 and Planner.Rate(gain, floor) or math.huge)
	end
	local seconds = LapSeconds(TreeYards(measured, yield), gathering, ns.DB.respawnMinutes)
	return seconds > 0 and Planner.Rate(gain, seconds) or math.huge
end

---@param a table
---@param b table
---@return boolean
local function Better(a, b)
	if a.rate ~= b.rate then
		return a.rate > b.rate
	end
	return a.uiMapID < b.uiMapID
end

-- The best zones at these skills, by skill-ups per ten minutes including the trip there, best first, and how many
-- zones can raise a skill at all. Walking and a trip only lower a rate, so zones are taken in order of their ceiling
-- and the search stops once the next ceiling cannot beat the limit-th best: the answer is exact, and most zones never
-- have their loop solved or ask Shortest Path for a route. Without a limit every zone is planned and reached.
---@param ranks table<string, number>
---@param skipNoSkillUp boolean
---@param limit number?
---@param yield fun()?
---@return table[] zones
---@return number total
function Planner.Best(ranks, skipNoSkillUp, limit, yield)
	local candidates = {}
	for _, uiMapID in ipairs(Planner.Zones(ranks)) do
		local ceiling = Planner.Ceiling(uiMapID, ranks, skipNoSkillUp, yield)
		if ceiling > 0 then
			candidates[#candidates + 1] = { uiMapID = uiMapID, rate = ceiling }
		end
		if yield then
			yield()
		end
	end
	table.sort(candidates, Better)
	local zones = {}
	-- Whether a zone at this rate can no longer make the list. The ceiling adds its gains in another order than the
	-- plan, so it may come out a rounding error below the plan's rate; the margin keeps such a zone in.
	local function Beaten(rate)
		return limit and #zones >= limit and rate < zones[limit].rate * (1 - 1e-9)
	end
	for _, candidate in ipairs(candidates) do
		if Beaten(candidate.rate) then
			break
		end
		local zone = Planner.Plan(candidate.uiMapID, ranks, skipNoSkillUp, yield)
		if zone and zone.rate > 0 and not Beaten(zone.rate) then
			zones[#zones + 1] = Planner.Reach(zone)
			table.sort(zones, Better)
			while limit and #zones > limit do
				zones[#zones] = nil
			end
		end
		if yield then
			yield()
		end
	end
	return zones, #candidates
end

-- Rank by the highest fishable level in each zone, including its subzones, with the other faction's territory last.
function Planner.FishingZones(rank, limit, yield, query)
	local zones, faction = {}, UnitFactionGroup("player")
	for uiMapID, levels in pairs(ns.FishingLevels) do
		local best, low, high = -math.huge, math.huge, -math.huge
		for _, level in pairs(levels) do
			if level <= rank then
				best = math.max(best, level)
			end
			low, high = math.min(low, level), math.max(high, level)
		end
		if best > -math.huge then
			local name = Planner.ZoneName(uiMapID)
			if not query or name:lower():find(query, 1, true) then
				-- The skills the zone's waters span: from its lowest level, where casts start to land, to where every
				-- cast in its highest lands, or the skill cap short of that. Starting waters have negative bases in
				-- classic-db: any skill fishes there.
				zones[#zones + 1] = {
					uiMapID = uiMapID,
					name = name,
					best = best,
					hostile = (ns.ZoneFactions[uiMapID] or faction) ~= faction,
					lowest = math.max(1, low),
					highest = math.min(ns.Skills.MAX, ns.Skills.FishingSure(high)),
					catch = ns.Skills.FishingCatch(rank, best),
				}
			end
		end
	end
	table.sort(zones, function(a, b)
		if a.hostile ~= b.hostile then
			return b.hostile
		end
		-- The shown range floors starting waters at 1; their own bases still tell them apart.
		if a.best ~= b.best then
			return a.best > b.best
		end
		return a.uiMapID < b.uiMapID
	end)
	local total = #zones
	local here = ns.World.PlayerMap()
	for i = total, (limit or total) + 1, -1 do
		zones[i] = nil
	end
	for _, zone in ipairs(zones) do
		-- The map centre is a trip reference. The player chooses where to fish.
		zone.travel = zone.uiMapID == here and 0 or ns.Navigation.Estimate(zone.uiMapID, 0.5, 0.5)
		if yield then
			yield()
		end
	end
	return zones, total
end

-- The skills the zones after this one are planned at: each at the one where this loop's highest node of its profession
-- stops giving skill-ups, at most the last that can still rise, or the player's own once past that or when the loop has
-- none of its nodes.
---@param zone {ranges: table<string, GGRange>}
---@param ranks table<string, number>
---@return table<string, number>
function Planner.NextRanks(zone, ranks)
	local later = {}
	for kind, rank in pairs(ranks) do
		local range = zone.ranges[kind]
		later[kind] = range and math.max(rank, math.min(range.highest + 100, ns.Skills.MAX - 1)) or rank
	end
	return later
end

-- The zones after this one the player will move on to as the skills rise, best first at Planner.NextRanks.
---@param zone table
---@param ranks table<string, number>
---@param skipNoSkillUp boolean
---@param yield fun()?
---@return table[]
function Planner.Next(zone, ranks, skipNoSkillUp, yield)
	local list = {}
	-- One more than is shown, since this zone itself can be among the best.
	for _, z in ipairs((Planner.Best(Planner.NextRanks(zone, ranks), skipNoSkillUp, ns.TOP_ZONES + 1, yield))) do
		if z.uiMapID ~= zone.uiMapID and #list < ns.TOP_ZONES then
			list[#list + 1] = z
		end
	end
	return list
end

-- The zones with nodes for the professions whose name holds the typed text, by name.
---@param text string
---@param ranks table<string, number>
---@return {uiMapID: number, name: string}[]
function Planner.SearchZones(text, ranks)
	local found = {}
	text = text:lower()
	for _, uiMapID in ipairs(Planner.Zones(ranks)) do
		local name = Planner.ZoneName(uiMapID)
		if name:lower():find(text, 1, true) then
			found[#found + 1] = { uiMapID = uiMapID, name = name }
		end
	end
	table.sort(found, function(a, b)
		return a.name < b.name
	end)
	return found
end

-- The shopping list's rows: each item with how many the player holds and still needs.
---@return {item: string, have: number, need: number}[]
function Planner.ListRows()
	local rows = {}
	for _, entry in ipairs(ns.Char.list) do
		rows[#rows + 1] = {
			item = entry.item,
			need = entry.need,
			have = C_Item.GetItemCount(ns.ItemIDs[entry.item]) or 0,
		}
	end
	return rows
end

---@param item string
---@return {item: string, need: number}?
function Planner.Listed(item)
	for _, entry in ipairs(ns.Char.list) do
		if entry.item == item then
			return entry
		end
	end
end

---@param item string an item not yet on the list
---@param need number
function Planner.AddItem(item, need)
	table.insert(ns.Char.list, { item = item, need = need })
	ns.Session.ListChanged()
end

---@param item string
---@param need number
function Planner.SetNeed(item, need)
	local entry = Planner.Listed(item)
	if entry then
		entry.need = need
		ns.Session.ListChanged()
	end
end

---@param item string
function Planner.RemoveItem(item)
	for i, entry in ipairs(ns.Char.list) do
		if entry.item == item then
			table.remove(ns.Char.list, i)
			ns.Session.ListChanged()
			return
		end
	end
end

-- Best places to farm everything still needed on the list, by wanted nodes per ten minutes, best first. The list is
-- finite: a zone is credited with at most the items still missing that its own nodes give, and
-- only that many nodes are walked, so the trip there is weighed against them and not spread over a lap the player will
-- not finish. A first pass meets only fresh nodes, so the respawn floor applies to a full lap alone. A zone that gives
-- everything missing carries the whole list's seconds, trip included; the others name the items they come short of.
---@param limit number
---@param yield fun()?
---@return table[]
function Planner.ListZones(limit, yield)
	local items = Planner.Items()
	local rows = Planner.ListRows()
	local wanted, kinds, missing = {}, {}, {}
	for _, row in ipairs(rows) do
		local def = items[row.item]
		if def and row.have < row.need then
			missing[row.item] = row.need - row.have
			kinds[def.kind] = true
			if not def.required then
				for _, node in ipairs(def.nodes) do
					wanted[node] = row.item
				end
			end
		end
	end
	if kinds.Fishing then
		for _, pool in pairs(ns.FishingPools) do
			for item, amount in pairs(pool.fish) do
				if missing[item] then
					wanted[pool.name] = wanted[pool.name] or {}
					wanted[pool.name][item] = amount
				end
			end
		end
	end
	-- One loop per map over the wanted nodes and recorded pools the player can gather.
	local ranks = {}
	for kind, rank in pairs(ns.Skills.Ranks()) do
		if kinds[kind] then
			ranks[kind] = rank
		end
	end
	local byMap, maps = {}, {}
	for _, uiMapID in ipairs(Planner.Zones(ranks, true)) do
		for _, node in ipairs(Planner.Eligible(Planner.Place(Planner.Nodes(uiMapID, ranks, true)), ranks, false)) do
			local key = LootKey(node)
			if node.skins then
				local amounts = ns.Skinning.Yields(node)
				for item in pairs(amounts) do
					if not missing[item] then
						amounts[item] = nil
					end
				end
				if next(amounts) then
					wanted[key] = amounts
				end
			end
			if wanted[key] then
				if not byMap[uiMapID] then
					byMap[uiMapID] = {}
					maps[#maps + 1] = uiMapID
				end
				table.insert(byMap[uiMapID], node)
			end
		end
		if yield then
			yield()
		end
	end
	local zones = {}
	for _, uiMapID in ipairs(maps) do
		local order, yards = Planner.Loop(byMap[uiMapID], yield)
		local dense = DenseLoop(order, nil, wanted, missing)
		if dense then
			order, yards = Densest(order, yards, dense, ns.Order.Distance, yield)
		end
		local travel = Travel(uiMapID, order)
		if yield then
			yield()
		end
		local found, walked, credited, gathering, useful = {}, 0, 0, 0, 0
		for _, node in ipairs(order) do
			local duration = GatherSeconds(node)
			gathering = gathering + duration
			local added = CreditItems(found, wanted[LootKey(node)], missing, node.name)
			if added > 0 then
				walked = walked + 1
				credited = credited + added
				useful = useful + duration
			end
		end
		local seconds = LapSeconds(yards, gathering, ns.DB.respawnMinutes)
		local lacking = {}
		for _, row in ipairs(rows) do
			if missing[row.item] and (found[row.item] or 0) < missing[row.item] then
				lacking[#lacking + 1] = row.item
			end
		end
		local passing = (walked < #order or #lacking == 0)
				and yards * walked / #order / ns.WALK_YARDS_PER_SECOND + useful
			or seconds
		zones[#zones + 1] = {
			list = true,
			dense = dense,
			uiMapID = uiMapID,
			name = Planner.ZoneName(uiMapID),
			order = order,
			count = #order,
			yards = yards,
			seconds = seconds,
			travel = travel,
			rate = Planner.Rate(credited, passing, travel),
			found = found,
			lacking = lacking,
			whole = #lacking == 0 and travel and passing + travel or nil,
		}
	end
	table.sort(zones, function(a, b)
		if a.rate ~= b.rate then
			return a.rate > b.rate
		end
		return a.uiMapID < b.uiMapID
	end)
	while #zones > limit do
		zones[#zones] = nil
	end
	return zones
end

-- Planned numbers, filled in over frames and kept until the skill or a setting changes. The second value is true once
-- the plan raised an error, so the view says so instead of planning for ever.
local results, failures = {}, {}
-- A key holds the skills, settings and map it was planned at, so a skill-up leaves the old plans unread. Each new
-- ranking key starts a generation, and a frame later, once every shown view has asked again, a result no view asked
-- for in it is let go with its zones and loops.
---@type table<string, number>
local used, generation = {}, 0

---@param key string
---@param value any
local function Store(key, value)
	used[key] = generation
	results[key] = value
end

local function NextGeneration()
	generation = generation + 1
	local this = generation
	ns.Defer(function()
		for key, at in pairs(used) do
			if at < this then
				results[key], used[key] = nil, nil
			end
		end
	end)
end

-- Who asked for a result still being planned: the panel and the tracker can want the same one.
---@type table<string, table<fun(), boolean>>
local waiting = {}

---@param key string
local function Planned(key)
	local callbacks = waiting[key]
	waiting[key] = nil
	for done in pairs(callbacks or {}) do
		done()
	end
end

---@param key string
---@param work fun(yield: fun()): any
---@param done fun()
---@return any
---@return boolean? failed
function Planner.Result(key, work, done)
	if results[key] ~= nil then
		used[key] = generation
		return results[key]
	end
	if failures[key] then
		return nil, true
	end
	waiting[key] = waiting[key] or {}
	waiting[key][done] = true
	Planner.Async(key, work, function(value)
		Store(key, value)
		Planned(key)
	end, function()
		failures[key] = true
		Planned(key)
	end)
	return results[key]
end

function Planner.ClearResults()
	results, failures, used = {}, {}, {}
end

-- What a plan depends on besides its zone: each profession's skill and node data, the setting and the map the player
-- stands in. The map, not the spot on it, so walking about a zone does not plan every zone again.
---@param ranks table<string, number>
---@param skip boolean
---@param includePools boolean?
---@return string
function Planner.Key(ranks, skip, includePools)
	local parts = {}
	for _, k in ipairs(ns.Kinds) do
		local rank = ranks[k.kind]
		if rank and (includePools or not k.farmOnly) then
			local source = Source(k)
			local fingerprint = source.Fingerprint and source.Fingerprint(k.kind) or ""
			parts[#parts + 1] = ("%s=%d=%s"):format(k.kind, rank, fingerprint)
		end
	end
	parts[#parts + 1] = tostring(skip)
	parts[#parts + 1] = tostring(ns.DB.respawnMinutes)
	if ranks.Skinning then
		parts[#parts + 1] = tostring(ns.DB.skinningSeconds)
	end
	parts[#parts + 1] = tostring(ns.DB.denseLoops == true)
	parts[#parts + 1] = tostring(ns.World.PlayerMap())
	return table.concat(parts, ":")
end

-- The character's best zones are saved, so a new login shows them at once. A saved ranking is current when its key
-- (addon version and Planner.Key, because the trip to a zone depends on where the player stands) matches; otherwise it
-- is shown while a new one is planned, if the same addon version planned it for the same professions. Another
-- version's ranking never stands in: its rows were written by that version, such as node names from older data.
local SUMMARY = { "uiMapID", "ranges", "travel", "rate", "types" }

---@param ranks table<string, number>
---@return string
local function Professions(ranks)
	local kinds = {}
	for _, k in ipairs(ns.Kinds) do
		if ranks[k.kind] and not k.farmOnly then
			kinds[#kinds + 1] = k.kind
		end
	end
	return table.concat(kinds, ":")
end

---@param ranking GGRanking
---@param key string
---@param professions string
---@param version string?
---@return GGRanking
local function Freeze(ranking, key, professions, version)
	local zones = {}
	for i, zone in ipairs(ranking.zones) do
		zones[i] = {}
		for _, field in ipairs(SUMMARY) do
			zones[i][field] = zone[field]
		end
	end
	return { key = key, version = version, professions = professions, zones = zones, total = ranking.total }
end

---@param saved GGRanking
---@return GGRanking
local function Thaw(saved)
	local zones = {}
	for i, zone in ipairs(saved.zones) do
		zones[i] = {}
		for key, value in pairs(zone) do
			zones[i][key] = value
		end
		zones[i].name = Planner.ZoneName(zone.uiMapID)
	end
	return { zones = zones, total = saved.total }
end

-- The key last asked for, the only one whose ranking is saved: an older plan can finish after a newer one.
---@type string?
local asked

-- The best zones at these skills, from memory or the saved variables when they are current, else planned over frames.
-- While that runs the last saved ranking stands in. With all set it is every zone, each with its trip, planned only
-- when asked for and kept in memory.
---@param ranks table<string, number>
---@param skip boolean
---@param refresh fun()
---@param all boolean?
---@return GGRanking?
---@return boolean? failed
function Planner.Ranking(ranks, skip, refresh, all)
	local version = C_AddOns.GetAddOnMetadata(addonName, "Version")
	local key = ("zones:%s:%s"):format(version, Planner.Key(ranks, skip))
	local function Rank(yield)
		local zones, total = Planner.Best(ranks, skip, not all and ns.TOP_ZONES or nil, yield)
		return { zones = zones, total = total }
	end
	if all then
		return Planner.Result("all:" .. key, Rank, refresh)
	end
	if key ~= asked then
		NextGeneration()
	end
	asked = key
	local professions = Professions(ranks)
	---@type GGRanking?
	local saved = ns.Char.ranking
	if saved and (saved.professions ~= professions or saved.version ~= version) then
		saved = nil
	end
	if results[key] == nil and saved and saved.key == key then
		Store(key, Thaw(saved))
	end
	local ranking, failed = Planner.Result(key, function(yield)
		local planned = Rank(yield)
		if key == asked then
			ns.Char.ranking = Freeze(planned, key, professions, version)
		end
		return planned
	end, refresh)
	if not ranking and saved then
		return Thaw(saved), failed
	end
	return ranking, failed
end

-- Planner.Next over frames, kept until the skills it is planned at, the setting, the node data or the player's map
-- changes.
---@param zone table a Planner zone
---@param ranks table<string, number>
---@param skip boolean
---@param refresh fun()
---@return table[]?
---@return boolean? failed
function Planner.NextZones(zone, ranks, skip, refresh)
	local key = ("next:%d:%s"):format(zone.uiMapID, Planner.Key(Planner.NextRanks(zone, ranks), skip))
	return Planner.Result(key, function(yield)
		return Planner.Next(zone, ranks, skip, yield)
	end, refresh)
end

-- The best zone at these skills, the trip there counted, found over frames and kept like NextZones. Nil while it is
-- being planned, when planning fails and when no zone gives a skill-up.
---@param ranks table<string, number>
---@param skip boolean
---@param refresh fun()
---@return table?
function Planner.BestAt(ranks, skip, refresh)
	local zones = Planner.Result("best:" .. Planner.Key(ranks, skip), function(yield)
		return (Planner.Best(ranks, skip, 1, yield))
	end, refresh)
	return zones and zones[1]
end

-- Runs work(yield) as a coroutine across frames, a few milliseconds at a time, then calls done with its results, or
-- failed when the work raises. Work already running for the same key is not started twice.
---@type table<string, boolean>
local running = {}
---@type string?
local lastError

-- The message of the last plan that failed, for the report window.
---@return string?
function Planner.LastError()
	return lastError
end

---@param key any one job runs at a time for each
---@param work fun(yield: fun()): any
---@param done fun(result: any)
---@param failed fun()
function Planner.Async(key, work, done, failed)
	if running[key] then
		return
	end
	running[key] = true
	local started
	local function budget()
		started = debugprofilestop()
	end
	local co = coroutine.create(function()
		return work(function()
			if debugprofilestop() - started > 6 then
				coroutine.yield()
			end
		end)
	end)
	local function pump()
		budget()
		local ok, result = coroutine.resume(co)
		if not ok then
			running[key] = nil
			lastError = debug.traceback(co, tostring(result))
			ns.core.SafeCall("planner", error, lastError, 0)
			failed()
		elseif coroutine.status(co) == "dead" then
			running[key] = nil
			done(result)
		else
			ns.Defer(pump)
		end
	end
	pump()
end
