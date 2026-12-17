---@type string, GGNamespace
local _, ns = ...
if ns.broken then
	return
end

local KINDS = { Mining = "Mining", Herbalism = "Herb Gathering", Skinning = "Skinning" }

-- The English name of each item by ID, so a caller on any client language can hand over item IDs.
local ItemNames = {}
for name, id in pairs(ns.ItemIDs) do
	ItemNames[id] = name
end

---@param items table<integer|string, integer>
---@return integer|false changed
---@return (string|integer)[]|string unknown
local function Farm(items)
	if InCombatLockdown() then
		return false, "combat"
	end
	if not ns.Char then
		return false, "not-ready"
	end
	if type(items) ~= "table" then
		return false, "items"
	end
	local needs, badNames, badIDs = {}, {}, {}
	for key, need in pairs(items) do
		if type(need) ~= "number" or need <= 0 or need % 1 ~= 0 then
			return false, "items"
		end
		local name
		if type(key) == "string" then
			name = key
		elseif type(key) == "number" and key > 0 and key % 1 == 0 then
			name = ItemNames[key]
		else
			return false, "items"
		end
		if name and ns.ItemIDs[name] then
			if not needs[name] or needs[name] < need then
				needs[name] = need
			end
		elseif type(key) == "string" then
			badNames[#badNames + 1] = key
		else
			badIDs[#badIDs + 1] = key
		end
	end
	local names = {}
	for name in pairs(needs) do
		names[#names + 1] = name
	end
	table.sort(names)
	local changed = 0
	for _, name in ipairs(names) do
		local need = needs[name]
		local entry = ns.Planner.Listed(name)
		if not entry then
			ns.Planner.AddItem(name, need)
			changed = changed + 1
		elseif entry.need < need then
			ns.Planner.SetNeed(name, need)
			changed = changed + 1
		end
	end
	table.sort(badIDs)
	table.sort(badNames)
	local unknown = {}
	for _, id in ipairs(badIDs) do
		unknown[#unknown + 1] = id
	end
	for _, name in ipairs(badNames) do
		unknown[#unknown + 1] = name
	end
	ns.Panel.SetView("list")
	ns.Panel.Open()
	return changed, unknown
end

---@param profession string
---@param targetSkill integer
---@return boolean opened
---@return string? reason
local function Rank(profession, targetSkill)
	if InCombatLockdown() then
		return false, "combat"
	end
	if not ns.Char then
		return false, "not-ready"
	end
	local kind = KINDS[profession]
	if not kind then
		return false, "profession"
	end
	if type(targetSkill) ~= "number" or targetSkill < 1 or targetSkill > ns.Skills.MAX or targetSkill % 1 ~= 0 then
		return false, "targetSkill"
	end
	ns.Panel.SetView("overview", { kind = kind, target = targetSkill })
	ns.Panel.Open()
	return true
end

local API = { version = 1 }
API.Farm = Farm
API.Rank = Rank
---@type GGGlobal
_G.GatheringGuideForever = {
	API = API --[[@as GGHandoffAPI]],
	ReceiveData = ns.Skinning.Receive,
}
