---@type string, GGNamespace
local _, ns = ...
if ns.broken then
	return
end

-- The loop through a set of nodes: nearest neighbour from the lowest identity, then 2-opt and Or-opt moves, each
-- joining a node to one of its nearest neighbours. Rescan the loop and try swapping sections to escape local optima.
-- Distances are straight world yards unless the caller measures them another way, the same both ways round. A tour
-- rotates the resulting loop to start at the node nearest the player.
local Order = {}
ns.Order = Order

-- Loop iterations between two yields. A yield and resume cost far more than an iteration, so a slice is large.
local WORK_PER_STEP = 2048
-- How many of its nearest neighbours a move may join a node to.
local NEIGHBOURS = 20
-- The longest run of nodes an Or-opt move carries elsewhere in the loop.
local SEGMENT = 6
-- A move must shorten the loop by more than this, so rounding never moves it back and forth.
local EPSILON = 1e-6

local IDENTITY = { "uiMapID", "kind", "coord", "nodeID" }
-- Both directions round the loop. The solver's inner loops build no tables: a ranking solves every zone's loop, and
-- garbage made there costs the game as much again to collect.
local STEPS = { 1, -1 }
-- The order a kick joins its four runs in.
local KICK = { 1, 4, 3, 2 }

local function Identity(a, b)
	for _, key in ipairs(IDENTITY) do
		if a[key] ~= b[key] then
			return a[key] < b[key]
		end
	end
	return false
end

-- The straight distance between two places in world yards.
---@param a {wx: number, wy: number}
---@param b {wx: number, wy: number}
---@return number
function Order.Distance(a, b)
	local dx, dy = a.wx - b.wx, a.wy - b.wy
	return math.sqrt(dx * dx + dy * dy)
end
local Distance = Order.Distance
local sqrt = math.sqrt

-- The limit points nearest point a of points 1 to count under distance d, nearest first.
---@param count number
---@param a number
---@param limit number
---@param d fun(a: number, b: number): number
---@param tick fun()?
---@return number[] list
---@return number[] distances
local function Closest(count, a, limit, d, tick)
	local list, far, size = {}, {}, 0
	for b = 1, count do
		if b ~= a then
			local distance, at = d(a, b), size
			if at < limit or distance < far[at] then
				while at > 0 and far[at] > distance do
					at = at - 1
				end
				if size < limit then
					size = size + 1
				end
				for i = size, at + 2, -1 do
					list[i], far[i] = list[i - 1], far[i - 1]
				end
				list[at + 1], far[at + 1] = b, distance
			end
		end
		if tick then
			tick()
		end
	end
	return list, far
end

-- The limit nodes nearest nodes[index] in a straight line, nearest first.
---@param nodes GGNode[]
---@param index number
---@param limit number
---@return GGNode[]
function Order.Neighbours(nodes, index, limit)
	local near = Closest(#nodes, index, limit, function(a, b)
		return Distance(nodes[a], nodes[b])
	end)
	local found = {}
	for i, b in ipairs(near) do
		found[i] = nodes[b]
	end
	return found
end

-- The loop through points 1 to count under distance d, as the points in visiting order. It shortens the loop given as
-- initial, or one built by nearest neighbour.
---@param count number
---@param d fun(a: number, b: number): number
---@param straight boolean
---@param initial number[]?
---@return number[]
local function Loop(count, d, straight, initial)
	local work, nextYield = 0, WORK_PER_STEP
	local function tick()
		work = work + 1
		if work == nextYield then
			nextYield = nextYield + WORK_PER_STEP
			coroutine.yield()
		end
	end
	-- Keep the distances of the chosen neighbours for the move scans. This uses at most NEIGHBOURS per node.
	local near, nearDistance = {}, {}
	for a = 1, count do
		near[a], nearDistance[a] = Closest(count, a, NEIGHBOURS, d, tick)
	end

	local order, pos = initial or { 1 }, {}
	for i, a in ipairs(order) do
		pos[a] = i
	end
	for i = #order + 1, count do
		local pick, best = nil, math.huge
		local from = order[i - 1]
		for b = 1, count do
			if not pos[b] then
				local distance = d(from, b)
				if distance < best then
					pick, best = b, distance
				end
			end
			tick()
		end
		---@cast pick -?
		order[i], pos[pick] = pick, i
	end

	-- The point steps places further round the loop from a, backwards when negative.
	local function along(a, steps)
		return order[(pos[a] - 1 + steps) % count + 1]
	end

	-- Points a move has touched, still to be tried again.
	local queue, queued = {}, {}
	local function wake(...)
		for i = 1, select("#", ...) do
			local a = select(i, ...)
			if not queued[a] then
				queued[a] = true
				queue[#queue + 1] = a
			end
		end
	end

	-- Reverses the loop from first forward to last, or all the rest when that is shorter: the same loop either way.
	local function reverse(first, last)
		local i, j = pos[first], pos[last]
		local length = (j - i) % count + 1
		if length * 2 > count then
			i, j, length = j % count + 1, (i - 2) % count + 1, count - length
		end
		for _ = 1, math.floor(length / 2) do
			local a, b = order[i], order[j]
			order[i], order[j] = b, a
			pos[b], pos[a] = i, j
			i, j = i % count + 1, (j - 2) % count + 1
			tick()
		end
	end

	-- 2-opt: swaps the edge on one side of a, and the same side of a neighbour c, for the edge a to c and the one
	-- between the two points left over.
	local function uncross(a)
		local candidates, distances = near[a], nearDistance[a]
		for _, step in ipairs(STEPS) do
			local b = along(a, step)
			local edge = d(a, b)
			for i = 1, #candidates do
				local c, joined = candidates[i], distances[i]
				if joined >= edge then
					break
				end
				local e = order[(pos[c] - 1 + step) % count + 1]
				if c ~= b and e ~= a and edge + d(c, e) - joined - d(b, e) > EPSILON then
					if step == 1 then
						reverse(b, c)
					else
						reverse(a, e)
					end
					wake(a, b, c, e)
					return true
				end
				tick()
			end
		end
		return false
	end

	-- Relocate a run by shifting the shorter of the two stretches between it and its destination.
	local run = {}
	local function move(first, length, after, head)
		local start = pos[first] - 1
		local forward = (pos[after] - pos[first]) % count - length + 1
		local backward = count - length - forward
		for i = 1, length do
			local offset = head == first and i - 1 or length - i
			run[i] = order[(start + offset) % count + 1]
		end
		local function put(offset, a)
			local index = (start + offset) % count + 1
			order[index], pos[a] = a, index
			tick()
		end
		local destination = forward
		if forward <= backward then
			for i = 0, forward - 1 do
				put(i, order[(start + i + length) % count + 1])
			end
		else
			for i = -1, -backward, -1 do
				put(i + length, order[(start + i) % count + 1])
			end
			destination = -backward
		end
		for i = 1, length do
			put(destination + i - 1, run[i])
		end
	end

	-- Or-opt: carries a short run starting at a to between two other points, either way round.
	local function carry(a)
		local start, p = pos[a], along(a, -1)
		local firstEdge = d(p, a)
		for length = 1, math.min(SEGMENT, count - 3) do
			local last = along(a, length - 1)
			local q = along(last, 1)
			local saved = firstEdge + d(last, q) - d(p, q)
			for turn = 1, 2 do
				local x, y = a, last
				if turn == 2 then
					x, y = last, a
				end
				local candidates, distances = near[x], nearDistance[x]
				for i = 1, #candidates do
					local joined = distances[i]
					if joined >= saved then
						break
					end
					local c = candidates[i]
					local at = pos[c]
					if (at - start) % count >= length then
						-- Straight distances are symmetric. Custom costs may differ in the reverse direction.
						local incoming = straight and joined or d(c, x)
						for _, step in ipairs(STEPS) do
							local e = order[(at - 1 + step) % count + 1]
							if
								(pos[e] - start) % count >= length
								and saved - (incoming + d(y, e) - d(c, e)) > EPSILON
							then
								-- The run goes after u, whose neighbour there takes its far end.
								local u, head = c, x
								if step == -1 then
									u, head = e, y
								end
								move(a, length, u, head)
								wake(p, q, a, last, c, e)
								return true
							end
						end
					end
					tick()
				end
			end
		end
		return false
	end

	-- A queue visit can scan both sides and both run orientations, then move at most count points.
	local scanWork = 2 * NEIGHBOURS * (SEGMENT + 1)
	local visitWork = scanWork + count
	local function improve(limit)
		local index = 1
		while queue[index] and work + visitWork <= limit do
			local a = queue[index]
			index = index + 1
			queued[a] = false
			if not uncross(a) then
				carry(a)
			end
		end
		local finished = queue[index] == nil
		queue, queued = {}, {}
		return finished
	end

	if count <= 3 then
		return order
	end
	for _, a in ipairs(order) do
		wake(a)
	end
	improve(work + scanWork * count + visitWork)
	if count < 8 then
		return order
	end

	local function length()
		local yards = 0
		for i = 1, count - 1 do
			yards = yards + d(order[i], order[i + 1])
			tick()
		end
		yards = yards + d(order[count], order[1])
		tick()
		return yards
	end

	-- Park-Miller generator. The product is exact in Lua's double precision numbers.
	local seed = 1
	local function pick(limit)
		seed = (seed * 48271) % 2147483647
		return seed % limit
	end

	-- Cut four edges and reconnect the four runs in a different order. Only the cut endpoints need waking. The new
	-- order is written into a loop no longer kept, never into best.
	local cuts, spare = {}, nil
	local function kick(best)
		local offset = pick(count)
		for i = 1, 4 do
			local first, last = math.floor((i - 1) * count / 4), math.floor(i * count / 4)
			cuts[i] = first + pick(last - first)
			wake(best[(offset + cuts[i]) % count + 1], best[(offset + cuts[i] + 1) % count + 1])
		end

		order, spare = spare or {}, nil
		local index = 0
		for _, i in ipairs(KICK) do
			local last = cuts[i + 1] or cuts[1] + count
			for j = cuts[i] + 1, last do
				local a = best[(offset + j) % count + 1]
				index = index + 1
				order[index], pos[a] = a, index
				tick()
			end
		end
	end

	local best, bestYards = order, length()
	-- Budget four candidate sweeps. This covers rescans, kicks and relocations and scales with the number of stops.
	local limit = work + 4 * scanWork * count
	-- Neighbours of the touched points can gain new moves without any of their own edges changing.
	local function rescan()
		for _, a in ipairs(order) do
			wake(a)
			tick()
		end
		improve(limit - count)
		best, bestYards = order, length()
	end
	rescan()
	while work + 2 * count + visitWork <= limit do
		kick(best)
		if not improve(limit - count) then
			break
		end
		local yards = length()
		if yards < bestYards - EPSILON then
			spare, best, bestYards = best, order, yards
			if work + 2 * count + visitWork <= limit then
				rescan()
			end
		else
			spare = order
		end
	end
	return best
end

-- Starts a loop job over nodes that carry world coordinates wx and wy. Call Step until it is no longer "working";
-- each call does a bounded slice, so the caller defers the next one a frame. With distance the search uses that cost
-- for every leg; with warm set it starts from the loop the nodes are already in.
---@param nodes GGNode[]
---@param distance (fun(a: GGNode, b: GGNode): number)?
---@param warm boolean?
---@return table job {status, order, yards, Step}
function Order.Begin(nodes, distance, warm)
	local job = { status = "working", order = {}, yards = 0 }
	local co = coroutine.create(function()
		-- Points are numbered by identity, so the loop does not depend on the order the nodes came in.
		local sorted = {}
		for i, node in ipairs(nodes) do
			sorted[i] = node
		end
		table.sort(sorted, Identity)
		local result = {}
		if #sorted > 0 then
			local initial
			if warm then
				local at = {}
				for i, node in ipairs(sorted) do
					at[node] = i
				end
				initial = {}
				for i, node in ipairs(nodes) do
					initial[i] = at[node]
				end
			end
			local cost
			if distance then
				cost = function(a, b)
					return distance(sorted[a], sorted[b])
				end
			else
				local x, y = {}, {}
				for i, node in ipairs(sorted) do
					x[i], y[i] = node.wx, node.wy
				end
				cost = function(a, b)
					local dx, dy = x[a] - x[b], y[a] - y[b]
					return sqrt(dx * dx + dy * dy)
				end
			end
			local order = Loop(#sorted, cost, not distance, initial)
			for i, a in ipairs(order) do
				result[i] = sorted[a]
			end
		end
		return "ready", result
	end)
	function job.Step()
		if job.status ~= "working" then
			return job.status
		end
		local ok, status, result = coroutine.resume(co)
		if not ok then
			job.status = "error"
		elseif coroutine.status(co) == "dead" then
			job.status = status
			job.order = result or {}
			job.yards = Order.Length(job.order)
		end
		return job.status
	end
	return job
end

-- Runs a job to completion in one call, for the planner's small zones and the specs.
---@param nodes GGNode[]
---@return GGNode[] order
---@return number yards
function Order.Solve(nodes)
	local job = Order.Begin(nodes)
	while job.Step() == "working" do
	end
	return job.order, job.yards
end

-- The closed loop's length in world yards.
---@param order GGNode[]
---@return number
function Order.Length(order)
	local total = 0
	for i = 1, #order do
		total = total + Distance(order[i], order[i % #order + 1])
	end
	return total
end

-- The index of the node nearest a world point, or nil for an empty loop. Ties go to the lower identity.
---@param order GGNode[]
---@param point {x: number, y: number}
---@return number?
function Order.Nearest(order, point)
	local best, bestDistance
	for i, node in ipairs(order) do
		local d = Distance(node, { wx = point.x, wy = point.y })
		if not best or d < bestDistance or (d == bestDistance and Identity(node, order[best])) then
			best, bestDistance = i, d
		end
	end
	return best
end

-- The same loop starting at index start.
---@param order GGNode[]
---@param start number
---@return GGNode[]
function Order.Rotate(order, start)
	local rotated = {}
	for i = 0, #order - 1 do
		rotated[#rotated + 1] = order[(start - 1 + i) % #order + 1]
	end
	return rotated
end
