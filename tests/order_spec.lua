local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]") or "."
local H = dofile(here .. "/harness.lua")
local ns = H.Load(H.Namespace(), "Locales/enUS.lua", "Journey/Order.lua")
local Order = ns.Order

local function Grid(n)
	local nodes = {}
	for i = 1, n do
		nodes[i] = { uiMapID = 1, kind = "Mining", coord = i, nodeID = i, wx = (i * 37) % 101, wy = (i * 53) % 97 }
	end
	return nodes
end

-- The loop visits every node exactly once.
local nodes = Grid(40)
local order, yards = Order.Solve(nodes)
assert(#order == 40, "every node is in the loop")
local seen = {}
for _, node in ipairs(order) do
	assert(not seen[node.coord], "no node twice")
	seen[node.coord] = true
end
assert(math.abs(yards - Order.Length(order)) < 1e-6, "the reported length is the closed loop's")

-- The loop is deterministic and independent of the input order.
local reversed = {}
for i = #nodes, 1, -1 do
	reversed[#reversed + 1] = nodes[i]
end
local again = Order.Solve(reversed)
for i = 1, #order do
	assert(order[i].coord == again[i].coord, "same loop for the same nodes")
end

-- The step budget slices the work without changing the answer.
local job = Order.Begin(nodes)
local steps = 0
while job.Step() == "working" do
	steps = steps + 1
end
assert(steps > 0, "a large set takes more than one step")
for i = 1, #order do
	assert(job.order[i].coord == order[i].coord, "sliced work matches one call")
end

-- Four seeded clusters where the nearest-neighbour start and queued moves alone settle at 4502.6077716745 yards.
local seed = 1
local function Random()
	seed = seed * 48271 % 2147483647
	return seed / 2147483647
end
local clusters = {}
for i = 1, 4 do
	clusters[i] = { x = Random() * 1000, y = Random() * 1000 }
end
local clustered, shuffled = {}, {}
for i = 1, 40 do
	local center = clusters[(i - 1) % #clusters + 1]
	local node = {
		uiMapID = 1,
		kind = "Mining",
		coord = i,
		nodeID = i,
		wx = center.x + (Random() * 2 - 1) * 150,
		wy = center.y + (Random() * 2 - 1) * 150,
	}
	clustered[i] = node
	shuffled[(i * 17) % 40 + 1] = node
end
local improved, improvedYards = Order.Solve(clustered)
assert(improvedYards < 4502.6077716745 - 1e-6, "iterated search escapes the plain local optimum")
local repeated = Order.Solve(clustered)
local reordered = Order.Solve(shuffled)
assert(#improved == #clustered, "the kick keeps every stop")
local kickedStops = {}
for i, node in ipairs(improved) do
	assert(not kickedStops[node], "the kick never repeats a stop")
	kickedStops[node] = true
	assert(node == repeated[i] and node == reordered[i], "the kick is deterministic and independent of input order")
end

local function Walking(a, b)
	return Order.Distance(a, b) + math.abs(a.wx - b.wx) * 0.3
end
local function SolveWalking(input, warm)
	local walking = Order.Begin(input, Walking, warm)
	while walking.Step() == "working" do
	end
	assert(walking.status == "ready", "the walking solve finishes")
	local total = 0
	for i, node in ipairs(walking.order) do
		total = total + Walking(node, walking.order[i % #walking.order + 1])
	end
	return walking.order, total
end
local walkingOrder, walkingYards = SolveWalking(clustered)
local _, warmYards = SolveWalking(walkingOrder, true)
assert(warmYards <= walkingYards + 1e-6, "warm search keeps or shortens the loop under the walking cost")

-- This warm start takes 434 yards with the old search. An exhaustive search gives 426 on the same grid.
local grid = {}
local state = 1
for i = 1, 17 do
	state = state * 48271 % 2147483647
	local x = state % 100
	state = state * 48271 % 2147483647
	grid[i] = { uiMapID = 1, kind = "Mining", coord = i, nodeID = i, wx = x, wy = state % 100 }
end
local function GridWalk(a, b)
	return math.abs(a.wx - b.wx) + math.abs(a.wy - b.wy)
end
local gridJob = Order.Begin(grid, GridWalk, true)
while gridJob.Step() == "working" do
end
assert(gridJob.status == "ready" and #gridJob.order == #grid, "the warm grid solve keeps every stop")
local gridYards = 0
for i, a in ipairs(gridJob.order) do
	gridYards = gridYards + GridWalk(a, gridJob.order[i % #grid + 1])
end
assert(gridYards == 426, "the stronger search reaches the 426-yard grid loop, got " .. gridYards)

-- A line of nodes loops out and back.
local line = {}
for i = 1, 5 do
	line[i] = { uiMapID = 1, kind = "Mining", coord = i, nodeID = i, wx = i * 10, wy = 0 }
end
local _, lineYards = Order.Solve(line)
assert(math.abs(lineYards - 80) < 1e-6, "a line of five 10-yard steps closes at 80 yards")

-- Nodes round a circle are walked round it, with no jumps across and no doubling back.
local circle = {}
for i = 1, 60 do
	local angle = ((i * 23) % 60) / 60 * 2 * math.pi
	circle[i] =
		{ uiMapID = 1, kind = "Mining", coord = i, nodeID = i, wx = 500 * math.cos(angle), wy = 500 * math.sin(angle) }
end
local _, circleYards = Order.Solve(circle)
assert(math.abs(circleYards - 60 * 1000 * math.sin(math.pi / 60)) < 1e-6, "the loop is the circle's own outline")

-- Every size of set, two nodes on one spot among them, gives a loop of each node once.
for count = 0, 30 do
	local set = {}
	for i = 1, count do
		set[i] = { uiMapID = 1, kind = "Mining", coord = i, nodeID = i, wx = (i * i * 31) % 17, wy = (i * 29) % 13 }
	end
	local loop = Order.Solve(set)
	local visited = {}
	for _, node in ipairs(loop) do
		assert(not visited[node.coord], "no node twice")
		visited[node.coord] = true
	end
	assert(#loop == count, "no node lost")
end

-- Nearest picks the closest node, and Rotate starts the same loop there.
local nearest = Order.Nearest(order, { x = line[1].wx, y = 0 })
assert(nearest ~= nil)
local best, bestDistance
for i, node in ipairs(order) do
	local d = math.sqrt((node.wx - line[1].wx) ^ 2 + node.wy ^ 2)
	if not best or d < bestDistance then
		best, bestDistance = i, d
	end
end
assert(nearest == best, "Nearest returns the closest node")
local rotated = Order.Rotate(order, nearest)
assert(rotated[1] == order[nearest], "the tour starts at the nearest node")
assert(#rotated == #order, "rotation keeps every node")
for i = 1, #order do
	assert(rotated[i] == order[(nearest - 1 + i - 1) % #order + 1], "and follows the loop order")
end
assert(Order.Nearest({}, { x = 0, y = 0 }) == nil, "an empty loop has no nearest node")

print("order_spec ok")
