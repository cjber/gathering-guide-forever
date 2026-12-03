---@type string, GGNamespace
local _, ns = ...
if ns.broken then
	return
end

local Skinning = {}
ns.Skinning = Skinning

-- The spawns and yields are about 3 MB, so they live in a load-on-demand addon that only a skinning plan loads.
local DATA_ADDON = "GatheringGuideForever_Skinning"

-- Loads the spawn data the first time skinning needs it. The data addon hands its tables to the receiver,
-- which exists only while it loads. While the addon is missing or disabled, skinning has no spawns to plan, and
-- the next call tries again, so enabling it works without a reload.
---@return table<number, number[][]>
local function Load()
	if not ns.SkinningSpawns then
		GatheringGuideForever.ReceiveData = function(key, value)
			ns[key] = value
		end
		C_AddOns.LoadAddOn(DATA_ADDON)
		GatheringGuideForever.ReceiveData = nil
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
	local nodes = {}
	for index, row in ipairs(Load()[uiMapID] or {}) do
		local levels = row[4] == row[5] and tostring(row[5]) or ("%d-%d"):format(row[4], row[5])
		nodes[index] = {
			uiMapID = uiMapID,
			kind = "Skinning",
			coord = index,
			nodeID = index,
			x = row[1],
			y = row[2],
			skins = row[3],
			name = ns.L["Level %s"]:format(levels),
			line = 393,
			required = ns.Skills.SkinningRequired(row[5]),
		}
	end
	return nodes
end

---@param node GGNode
---@return table<string, number>
function Skinning.Yields(node)
	local row = Load()[node.uiMapID][node.nodeID]
	local amounts = {}
	-- After the level range, each creature entry is followed by its expected creatures in the cluster.
	for i = 6, #row - 1, 2 do
		for item, perSkin in pairs(ns.SkinningYields[row[i]] or {}) do
			amounts[item] = (amounts[item] or 0) + perSkin * row[i + 1]
		end
	end
	return amounts
end
