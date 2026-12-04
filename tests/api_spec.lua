local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]") or "."
local H = dofile(here .. "/harness.lua")
local ns = H.Namespace()
ns.OnLoaded = function() end
local combat, selected = false, 0
InCombatLockdown = function()
	return combat
end
SlashCmdList = {}
WorldMapFrame = {
	IsShown = function()
		return true
	end,
}
C_Timer = {
	After = function(_, callback)
		callback()
	end,
}
ForeverCore = {
	QuestLogTabs = {
		Select = function(key)
			assert(key == "gathering")
			selected = selected + 1
		end,
	},
}
local changes = 0
ns.Session = {
	ListChanged = function()
		changes = changes + 1
	end,
}
H.Load(
	ns,
	"Locales/enUS.lua",
	"Data/Items.lua",
	"Core/Skills.lua",
	"Core/Skinning.lua",
	"Core/Planner.lua",
	"UI/Panel.lua"
)
local toc = H.Read("GatheringGuideForever.toc")
-- Whole lines: the packaged TOC also loads ForeverCore's own Libs\ForeverCore\Core\API.lua.
local panelAt, apiAt = toc:find("\nUI\\Panel.lua", 1, true), toc:find("\nCore\\API.lua", 1, true)
assert(panelAt and apiAt and panelAt < apiAt, "load API after panel")
H.Load(ns, "Core/API.lua")
local api = _G["GatheringGuideForever"].API
assert(api.version == 1)

ns.Char.list = { { item = "Copper Ore", need = 8 }, { item = "Tin Ore", need = 12 } }
local added, unknown = api.Farm({ ["Copper Ore"] = 10, ["Tin Ore"] = 2, ["Silver Ore"] = 3, ["Linen Cloth"] = 4 })
assert(added == 2 and #unknown == 1 and unknown[1] == "Linen Cloth")
assert(#ns.Char.list == 3 and changes == 2)
assert(ns.Planner.Listed("Copper Ore").need == 10)
assert(ns.Planner.Listed("Tin Ore").need == 12)
assert(ns.Planner.Listed("Silver Ore").need == 3)
local _, farm = ns.Panel.State()
assert(farm.name == "list" and selected == 1)

local function Refused(expected, fn, ...)
	local _, before = ns.Panel.State()
	local openings, writes = selected, changes
	local ok, reason = fn(...)
	local _, after = ns.Panel.State()
	assert(ok == false and reason == expected)
	assert(before == after and selected == openings and changes == writes)
end

Refused("items", api.Farm, { ["Copper Ore"] = 20, ["Tin Ore"] = 0 })
Refused("profession", api.Rank, "Herb Gathering", 150)
for _, target in ipairs({ false, "150", 0, 1.5, 301, math.huge, 0 / 0 }) do
	Refused("targetSkill", api.Rank, "Mining", target)
end
assert(api.Rank("Mining", 150))
local _, mining = ns.Panel.State()
assert(mining.name == "overview" and mining.goal.kind == "Mining" and mining.goal.target == 150)
assert(api.Rank("Herbalism", 200))
local _, herbs = ns.Panel.State()
assert(herbs.name == "overview" and herbs.goal.kind == "Herb Gathering" and herbs.goal.target == 200)
assert(api.Rank("Skinning", 225))
local _, skinning = ns.Panel.State()
assert(skinning.name == "overview" and skinning.goal.kind == "Skinning" and skinning.goal.target == 225)
assert(selected == 4)

combat = true
Refused("combat", api.Farm, { ["Copper Ore"] = 18, ["Gold Ore"] = 2 })
Refused("combat", api.Rank, "Mining", 225)
assert(ns.Planner.Listed("Copper Ore").need == 10 and #ns.Char.list == 3)

combat = false
local char = ns.Char
ns.Char = nil
Refused("not-ready", api.Farm, { ["Copper Ore"] = 18 })
Refused("not-ready", api.Rank, "Mining", 225)
ns.Char = char

-- Item IDs work as keys, so a caller on any client language can hand items over.
local copperID, ironID = ns.ItemIDs["Copper Ore"], ns.ItemIDs["Iron Ore"]
assert(type(copperID) == "number" and type(ironID) == "number")
added, unknown = api.Farm({ [copperID] = 15 })
assert(added == 1 and #unknown == 0)
assert(ns.Planner.Listed("Copper Ore").need == 15)
added, unknown = api.Farm({ [ironID] = 4 })
assert(added == 1 and #unknown == 0)
assert(ns.Planner.Listed("Iron Ore").need == 4)

-- A name and its ID in one call are one item: the larger count, counted once.
local writes = changes
added, unknown = api.Farm({ ["Iron Ore"] = 9, [ironID] = 4 })
assert(added == 1 and #unknown == 0 and changes == writes + 1)
assert(ns.Planner.Listed("Iron Ore").need == 9)
local entries = 0
for _, entry in ipairs(ns.Char.list) do
	if entry.item == "Iron Ore" then
		entries = entries + 1
	end
end
assert(entries == 1)
writes = changes
added, unknown = api.Farm({ ["Iron Ore"] = 2, [ironID] = 11 })
assert(added == 1 and #unknown == 0 and changes == writes + 1)
assert(ns.Planner.Listed("Iron Ore").need == 11)

-- Unknown IDs come back as the integers the caller passed, before unknown names.
added, unknown = api.Farm({ [999999] = 4, ["Linen Cloth"] = 1, [888888] = 2, ["Aardvark"] = 3 })
assert(added == 0 and #unknown == 4)
assert(unknown[1] == 888888 and unknown[2] == 999999)
assert(unknown[3] == "Aardvark" and unknown[4] == "Linen Cloth")

-- Any other key type, or a non-positive or fractional number key, is bad input.
for _, key in ipairs({ 0, -copperID, copperID + 0.5, math.huge }) do
	Refused("items", api.Farm, { [key] = 1 })
end
Refused("items", api.Farm, { [true] = 1 })
Refused("items", api.Farm, { [{}] = 1 })
