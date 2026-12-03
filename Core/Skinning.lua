---@type string, GGNamespace
local _, ns = ...
if ns.broken then
	return
end

local Skinning = {}
ns.Skinning = Skinning

-- The spawns and yields are about 3 MB, so they live in a load-on-demand addon that only a skinning plan loads.
local DATA_ADDON = "GatheringGuideForever_Skinning"

-- The data addon's files hand their tables to this receiver, published on the addon's global by Core/API.lua, so
-- the data arrives whoever loads the addon. It takes only the skinning tables.
---@param key string
---@param value table
function Skinning.Receive(key, value)
	if key == "SkinningSpawns" or key == "SkinningYields" or key == "SkinningNames" then
		ns[key] = value
	end
end

-- Loads the spawn data the first time skinning needs it. While the addon is missing or disabled, skinning has no
-- spawns to plan, and the next call tries again, so enabling it works without a reload.
---@return table<number, number[][]>
local function Load()
	if not ns.SkinningSpawns then
		C_AddOns.LoadAddOn(DATA_ADDON)
	end
	return ns.SkinningSpawns or {}
end

function Skinning.Zones()
	local zones = {}
	for map in pairs(Load()) do
		zones[#zones + 1] = map
	end
	return zones
end

---@param uiMapID number
---@return GGNode[]
function Skinning.Nodes(uiMapID)
	local spawns = Load()
	local nodes, names = {}, ns.SkinningNames
	for index, row in ipairs(spawns[uiMapID] or {}) do
		-- A cluster is named for the creature it holds most of, the lower entry on a tie.
		local top = 6
		for i = 8, #row - 1, 2 do
			if row[i + 1] > row[top + 1] then
				top = i
			end
		end
		nodes[index] = {
			uiMapID = uiMapID,
			kind = "Skinning",
			coord = index,
			nodeID = index,
			x = row[1],
			y = row[2],
			skins = row[3],
			name = names[row[top]],
			line = 393,
			required = ns.Skills.SkinningRequired(row[5]),
		}
	end
	return nodes
end

-- Calls back with each spawn cluster's skill requirement, its skill-ups if every skin raises the skill, and its seconds
-- of skinning, building no node tables: the planner takes every zone's best possible rate at once.
---@param uiMapID number
---@param visit fun(required: number, gain: number, seconds: number)
function Skinning.EachStop(uiMapID, visit)
	for _, row in ipairs(Load()[uiMapID] or {}) do
		local skins = row[3]
		visit(ns.Skills.SkinningRequired(row[5]), skins, skins * ns.DB.skinningSeconds)
	end
end

-- Calls back with each creature in a node's cluster: its name and how many of it the cluster is expected to hold.
---@param node GGNode
---@param callback fun(name: string, expected: number)
function Skinning.EachCreature(node, callback)
	local row = Load()[node.uiMapID][node.nodeID]
	for i = 6, #row - 1, 2 do
		callback(ns.SkinningNames[row[i]], row[i + 1])
	end
end

---@param node GGNode
---@return table<string, number>
function Skinning.Yields(node)
	local row = Load()[node.uiMapID][node.nodeID]
	local amounts, yields = {}, ns.SkinningYields or {}
	-- After the level range, each creature entry is followed by its expected creatures in the cluster.
	for i = 6, #row - 1, 2 do
		for item, perSkin in pairs(yields[row[i]] or {}) do
			amounts[item] = (amounts[item] or 0) + perSkin * row[i + 1]
		end
	end
	return amounts
end
