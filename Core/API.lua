---@type string, GGNamespace
local _, ns = ...
if ns.broken then
	return
end

local KINDS = { Mining = "Mining", Herbalism = "Herb Gathering", Skinning = "Skinning" }

---@param items table<string, integer>
---@return integer|false changed
---@return string[]|string unknown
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
	local names = {}
	for name, need in pairs(items) do
		if type(name) ~= "string" or type(need) ~= "number" or need <= 0 or need % 1 ~= 0 then
			return false, "items"
		end
		names[#names + 1] = name
	end
	table.sort(names)
	local changed, unknown = 0, {}
	for _, name in ipairs(names) do
		local need = items[name]
		if not ns.ItemIDs[name] then
			unknown[#unknown + 1] = name
		else
			local entry = ns.Planner.Listed(name)
			if not entry then
				ns.Planner.AddItem(name, need)
				changed = changed + 1
			elseif entry.need < need then
				ns.Planner.SetNeed(name, need)
				changed = changed + 1
			end
		end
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

---@type GGHandoffAPI
local API = { version = 1, Farm = Farm, Rank = Rank }
---@type GGGlobal
_G.GatheringGuideForever = { API = API, ReceiveData = ns.Skinning.Receive }
