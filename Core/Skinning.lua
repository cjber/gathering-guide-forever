---@type string, GGNamespace
local _, ns = ...
if ns.broken then
	return
end

local Skinning = {}
ns.Skinning = Skinning

function Skinning.Zones()
	local zones = {}
	for map in pairs(ns.SkinningSpawns) do
		zones[#zones + 1] = map
	end
	return zones
end

---@param uiMapID number
---@return GGNode[]
function Skinning.Nodes(uiMapID)
	local nodes = {}
	for index, row in ipairs(ns.SkinningSpawns[uiMapID] or {}) do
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
	local row = ns.SkinningSpawns[node.uiMapID][node.nodeID]
	local amounts = {}
	-- The spawn table lists distinct entries without their individual counts.
	local weight = row[3] / (#row - 5)
	for i = 6, #row do
		for item, perSkin in pairs(ns.SkinningYields[row[i]] or {}) do
			amounts[item] = (amounts[item] or 0) + perSkin * weight
		end
	end
	return amounts
end
