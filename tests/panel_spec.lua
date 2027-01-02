local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]") or "."
local H = dofile(here .. "/harness.lua")
local ns = H.Namespace()
ns.OnLoaded = function() end
ns.KIND_ATLAS = { Mining = "pickaxe", ["Herb Gathering"] = "leaf" }
ns.Kinds = {
	{ kind = "Mining", line = 186, label = "Mining" },
	{ kind = "Herb Gathering", line = 182, label = "Herbalism" },
}
ns.KindByName = { Mining = ns.Kinds[1], ["Herb Gathering"] = ns.Kinds[2] }
ns.Markup = function(icon)
	return "<" .. icon .. ">"
end
SlashCmdList = {}
C_Item = {
	-- Both lookups by item ID: a name finds only items the client has cached.
	GetItemCount = function(id)
		assert(type(id) == "number", "counted by item ID")
		return 0
	end,
	GetItemIconByID = function(id)
		return id * 10
	end,
}
H.Load(ns, "Locales/enUS.lua", "Data/NodeSkills.lua", "Data/Items.lua", "Core/Skills.lua", "Core/Planner.lua")
-- The player's rank and trained maximum by skill line; a profession not learned has none.
local skills = { [186] = { 38, 75 } }
ns.Skills.Rank = function(line)
	local skill = skills[line] or { 0, 0 }
	return skill[1], skill[2]
end
ns.GatherMate = {
	Fingerprint = function()
		return "0:0"
	end,
	-- GatherMate2 holds nodes, so a page with no zone says why rather than how to import them.
	Zones = function()
		return { 1426 }
	end,
}
ns.World = {
	PlayerMap = function()
		return 1426
	end,
	Levels = function(uiMapID)
		return uiMapID == 1424 and "20-30" or nil
	end,
}
-- Planning runs across frames in game; here the list's zones stay pending.
ns.Planner.Result = function() end
-- The world map and the shared opener, recording the maps the panel turns to.
local turned, gamepad = {}, false
WorldMapFrame = {
	GetMapID = function()
		return 1426
	end,
}
ForeverCore = {
	OpenMap = function(uiMapID)
		turned[#turned + 1] = uiMapID
		return true
	end,
}
ns.core = {
	MapCanvas = {
		Gamepad = function()
			return gamepad
		end,
	},
}
H.Load(ns, "UI/Panel.lua")
ns.Char.list = { { item = "Copper Ore", need = 20 }, { item = "Silver Ore", need = 5 } }

local rows = {}
for _, spec in ipairs(ns.Panel.ListSpecs(function() end)) do
	if spec.type == "item" then
		rows[#rows + 1] = spec
	end
end
assert(#rows == 2, "a row per list item")
assert(rows[1].text == "Copper Ore" and not rows[1].color and rows[1].icon == 27700, "gatherable, with its own icon")
assert(rows[2].text == "Silver Ore (needs 75)" and rows[2].color == "red", "above the player's skill")
assert(rows[2].icon == 27750, "an item the client has not cached still has its icon")

-- Every number on the pages comes from the plan, the saved tour or the bags.
skills[186] = { 146, 150 }
ns.DB.skipNoSkillUp = false
ns.TOP_ZONES = 1
ns.GatherMate.Available = function()
	return true
end
ns.Navigation = {
	Available = function()
		return true
	end,
}
UnitLevel = function()
	return 24
end
local function Loop(nodes)
	local order = {}
	for _, node in ipairs(nodes) do
		order[#order + 1] = { name = node[1], required = node[2], kind = node[3] or "Mining" }
	end
	return order
end
local function Zone(uiMapID, name, order, ranges)
	return {
		uiMapID = uiMapID,
		name = name,
		types = ns.Planner.NodeTable(order),
		order = order,
		count = #order,
		seconds = 600,
		travel = 240,
		rate = 5,
		ranges = ranges,
	}
end
local mined = Loop({
	{ "Iron Deposit", 125 },
	{ "Gold Vein", 100 },
	{ "Tin Vein", 65 },
	{ "Mithril Deposit", 175 },
	{ "Copper Vein", 1 },
})
local zone = Zone(1417, "Arathi Highlands", mined, { Mining = { lowest = 1, highest = 175 } })
local further = Zone(1424, "Hillsbrad Foothills", mined, { Mining = { lowest = 65, highest = 65 } })
local asked = 0
ns.Planner.Ranking = function(_, _, _, all)
	if all then
		asked = asked + 1
		return { zones = { zone, further }, total = 2 }
	end
	return { zones = { zone }, total = 2 }
end
local function Find(specs, kind, title)
	for _, spec in ipairs(specs) do
		if spec.type == kind and (not title or spec.title == title or spec.name == title) then
			return spec
		end
	end
	error("no " .. kind .. " " .. tostring(title))
end
local function Has(specs, kind, title)
	return (pcall(Find, specs, kind, title))
end
local function Nothing() end

ns.Char.last =
	{ kind = "Mining", uiMapID = 1417, name = "Arathi Highlands", list = false, pos = 9, total = 30, gained = 11 }
local overview = ns.Panel.OverviewSpecs(Nothing)
assert(Find(overview, "heading").sub == "Level 24 · Mining 146", Find(overview, "heading").sub)
local tour = Find(overview, "card", "Arathi Highlands tour")
assert(tour.lines[1] == "Node 9 of 30 · 11 skill-ups so far", tour.lines[1])
assert(tour.corner == "9 of 30" and tour.bar.have == 9 and tour.bar.need == 30)
local shopping = Find(overview, "card", "Farm for a list")
assert(shopping.lines[1] == "Copper Ore 0 of 20, and 1 more", shopping.lines[1])
assert(shopping.corner == "0 of 25" and shopping.bar.need == 25)
local ranked = Find(overview, "card", "Arathi Highlands")
assert(#ranked.right == 1 and ranked.right[1] == "<pickaxe>1-175" and ranked.corner == "4 min", ranked.right[1])
assert(ranked.lines[1] == "5.0 skill-ups per 10 min", ranked.lines[1])
assert(ranked.icon == ns.ItemIDs["Iron Ore"] * 10, "the card wears the hardest node the player can gather")
assert(Find(overview, "header", "Best zones for you").count == "2", "the header counts every zone")

-- The rest of the zones, and the trips to them, wait for a click.
local more = Find(overview, "more")
assert(more.text == "1 more: click to show" and more.sign == "+" and asked == 0, more.text)
assert(not Has(overview, "card", "Hillsbrad Foothills"))
more.onClick()
local all = ns.Panel.OverviewSpecs(Nothing)
assert(asked == 1 and Find(all, "card", "Hillsbrad Foothills").right[1] == "<pickaxe>65")
more = Find(all, "more")
assert(more.text == "Show fewer zones" and more.sign == "-", more.text)
more.onClick()
assert(not Has(ns.Panel.OverviewSpecs(Nothing), "card", "Hillsbrad Foothills"))

-- A goal uses the player's actual rank and can estimate a saved card once its zone plan is ready.
do
	local ranking, result = ns.Planner.Ranking, ns.Planner.Result
	local summary, planned = {}, false
	for key, value in pairs(zone) do
		if key ~= "order" then
			summary[key] = value
		end
	end
	ns.Planner.Ranking = function(ranks)
		assert(ranks.Mining == 146 and ranks["Herb Gathering"] == nil)
		return { zones = { summary }, total = 1 }
	end
	ns.Planner.Result = function(key)
		assert(key:find("zone:1417:", 1, true))
		return planned and zone or nil
	end
	skills[182] = { 138, 150 }
	ns.Panel.SetView("overview", { kind = "Mining", target = 150 })
	local goal = ns.Panel.OverviewSpecs(Nothing)
	assert(Find(goal, "heading").sub == "Mining goal: 150")
	assert(Find(goal, "card", "Arathi Highlands").lines[1] == "5.0 skill-ups per 10 min")
	planned = true
	goal = ns.Panel.OverviewSpecs(Nothing)
	assert(Find(goal, "card", "Arathi Highlands").lines[1] == "Mining to 150 in about 20 min")
	ns.Panel.SetView("overview")
	ns.Planner.Ranking, ns.Planner.Result = ranking, result
	skills[182] = nil
end

-- A creature in two skinning bands is named once on a card, in the colour of the hardest band the player can work,
-- else of the easiest.
do
	local ranking = ns.Planner.Ranking
	local function Row(name, required)
		return { name = name, kind = "Mining", required = required, count = 1 }
	end
	local types = {
		Row("Zhevra Runner", 100),
		Row("Plainstrider", 200),
		Row("Raptor", 200),
		Row("Plainstrider", 100),
		Row("Zhevra Runner", 140),
		Row("Raptor", 180),
	}
	ns.Planner.Ranking = function()
		return { zones = { { uiMapID = 1413, name = "The Barrens", types = types, ranges = {}, rate = 1 } }, total = 1 }
	end
	local names = Find(ns.Panel.OverviewSpecs(Nothing), "card", "The Barrens").lines[2]
	local function Coloured(name, required)
		return ns.Skills.Colored(name, 146, required)
	end
	local expected = table.concat({
		Coloured("Zhevra Runner", 140),
		Coloured("Plainstrider", 100),
		Coloured("Raptor", 180),
	}, "  ")
	assert(names == expected, names)
	ns.Planner.Ranking = ranking
end

-- A tour saved without its position is offered with no bar and no made-up numbers.
ns.Char.last = { kind = "Mining", uiMapID = 1417, name = "Arathi Highlands" }
tour = Find(ns.Panel.OverviewSpecs(Nothing), "card", "Arathi Highlands tour")
assert(tour.lines[1] == "Start again from the node nearest you" and not tour.bar and not tour.corner)

-- Typing on the overview lists the matching zones in its place, with the level range where the client has one.
local searched
ns.Planner.SearchZones = function(text)
	searched = text
	return text == "hill" and { { uiMapID = 1424, name = "Hillsbrad Foothills" } } or {}
end
local _, view = ns.Panel.State()
view.query = "hill"
local results = ns.Panel.OverviewSpecs(Nothing)
local match = Find(results, "zone", "Hillsbrad Foothills")
assert(searched == "hill" and match.levels == "20-30" and #results == 2, "only the heading and the match")
view.query = "zzz"
results = ns.Panel.OverviewSpecs(Nothing)
assert(Find(results, "text").text == "No zone with nodes for your skills matches.")
view.query = "hill"
match.onClick()
local opened
ns.Planner.Result = function(key)
	opened = key
	return zone
end
local later
ns.Planner.NextZones = function(of, ranks)
	later = ns.Planner.NextRanks(of, ranks)
	return { further }
end
assert(Find(ns.Panel.ZoneSpecs(Nothing), "card", "Arathi Highlands") and opened:find("zone:1424:", 1, true))
ns.Panel.ZoneSpecs(Nothing)
assert(#turned == 1 and turned[1] == 1424, "a picked zone turns the map to it once")
gamepad = true
match.onClick()
ns.Panel.ZoneSpecs(Nothing)
assert(#turned == 1, "the gamepad interface turns its own map")
gamepad = false

ranked.onClick()
local page = ns.Panel.ZoneSpecs(Nothing)
assert(opened:find("zone:1417:", 1, true), opened)
local top = Find(page, "card", "Arathi Highlands")
assert(top.lines[2] == "Mining to 150 in about 20 min", top.lines[2])
assert(top.lines[3] == "5 nodes · 10 min loop" and top.right[1] == "4 min", top.lines[3])
assert(top.bar.have == 146 and top.bar.need == 150, "the zone card bars the tour's goal")
local notes = {}
for _, spec in ipairs(page) do
	if spec.type == "node" then
		notes[#notes + 1] = spec.trailing .. " " .. tostring(spec.note) .. (spec.dim and " dim" or "")
	end
end
table.sort(notes)
assert(
	table.concat(notes, "; ") == "1 nil; 100 green at 150; 125 yellow at 150; 175 not yet dim; 65 1 in 4",
	table.concat(notes, "; ")
)
local onward = page[#page]
assert(onward.type == "place" and onward.value == "5.0" and onward.levels == "20-30" and later.Mining == 275)
assert(Find(page, "header", "Next zones").trailing == "per 10 min at 275")
-- At the trained maximum there is no time to give, only where to go next with the skill.
skills[186] = { 150, 150 }
top = Find(ns.Panel.ZoneSpecs(Nothing), "card", "Arathi Highlands")
assert(top.lines[2] == "Train Mining to raise it past 150", top.lines[2])
assert(top.lines[3] == "5 nodes · 10 min loop" and not top.lines[4], top.lines[3])
assert(not top.bar, "a skill at its trained maximum has no goal to bar")
-- At the highest skill there is nothing left to train.
skills[186] = { 300, 300 }
top = Find(ns.Panel.ZoneSpecs(Nothing), "card", "Arathi Highlands")
assert(top.lines[2] == "5 nodes · 10 min loop" and not top.lines[3], top.lines[2])

-- Two professions make one plan: both ranges on a card, one node table and one time for both skills.
skills = { [186] = { 142, 150 }, [182] = { 138, 150 } }
local herbs = { { "Kingsblood", 125, "Herb Gathering" }, { "Wild Steelbloom", 115, "Herb Gathering" } }
for _, node in ipairs(Loop(herbs)) do
	mined[#mined + 1] = node
end
zone = Zone(1417, "Arathi Highlands", mined, {
	Mining = { lowest = 1, highest = 175 },
	["Herb Gathering"] = { lowest = 115, highest = 125 },
})
Find(ns.Panel.ZoneSpecs(Nothing), "heading").onBack()
overview = ns.Panel.OverviewSpecs(Nothing)
assert(Find(overview, "heading").sub == "Level 24 · Mining 142 · Herbalism 138", Find(overview, "heading").sub)
ranked = Find(overview, "card", "Arathi Highlands")
assert(ranked.right[1] == "<pickaxe>1-175" and ranked.right[2] == "<leaf>115-125", ranked.right[2])
ranked.onClick()
page = ns.Panel.ZoneSpecs(Nothing)
top = Find(page, "card", "Arathi Highlands")
local function Minutes(kind, from, to)
	return ns.Planner.Minutes(ns.Planner.TimeToSkill(zone, kind, from, to))
end
local both = math.max(Minutes("Mining", 142, 150), Minutes("Herb Gathering", 138, 150))
assert(top.lines[2] == ("Both skills to 150 in about %d min"):format(both), top.lines[2])
assert(top.lines[3] == "7 nodes · 10 min loop" and not top.lines[4], top.lines[3])
assert(top.bar.have == 138 and top.bar.need == 150, "one line for both bars the skill further behind")
assert(Find(page, "node", "|cffff8040Kingsblood|r").trailing == "125", "herbs share the table, at the herbalism skill")
assert(Find(page, "header", "Next zones").trailing == "per 10 min at 275 and 225")
-- Trained maximums that differ are two times, and a skill at its maximum drops out.
skills[182] = { 138, 200 }
top = Find(ns.Panel.ZoneSpecs(Nothing), "card", "Arathi Highlands")
assert(top.lines[2] == ("Mining to 150 in about %d min"):format(Minutes("Mining", 142, 150)), top.lines[2])
assert(top.lines[3] == ("Herbalism to 200 in about %d min"):format(Minutes("Herb Gathering", 138, 200)), top.lines[3])
assert(top.lines[4] == "7 nodes · 10 min loop", top.lines[4])
assert(top.bar.have == 142 and top.bar.need == 150, "the bar follows the first line's skill")
skills[186] = { 150, 150 }
top = Find(ns.Panel.ZoneSpecs(Nothing), "card", "Arathi Highlands")
assert(top.lines[2]:find("^Herbalism to 200 ") and top.lines[3] == "Train Mining to raise it past 150", top.lines[2])
assert(top.lines[4] == "7 nodes · 10 min loop", top.lines[4])

-- Opening a zone starts its tour once, when no tour or other journey is under way.
local started, touring, busy = {}, false, false
ns.Tour = {
	Active = function()
		return touring
	end,
	Start = function(plan)
		started[#started + 1] = plan.name
		return not busy, "blocked"
	end,
	Reason = function(why)
		return "reason " .. why
	end,
}
ns.Navigation.State = function()
	return { busy = busy }
end
local function Open()
	Find(ns.Panel.OverviewSpecs(Nothing), "card", "Arathi Highlands").onClick()
end
local function Back()
	Find(ns.Panel.ZoneSpecs(Nothing), "heading").onBack()
end
Open()
assert(not ns.Panel.AutoStart(zone) and #started == 1, "opening a zone starts its tour")
ns.Panel.AutoStart(zone)
assert(#started == 1, "a redraw of the page, as after Stop tour, starts nothing")
touring = true
Open()
ns.Panel.AutoStart(zone)
touring = false
ns.Panel.AutoStart(zone)
assert(#started == 1, "a running tour is not replaced, then or later")
busy = true
Open()
ns.Panel.AutoStart(zone)
assert(#started == 1, "another journey is not replaced")
busy = false
Open()
Back()
ns.Panel.AutoStart(zone)
assert(#started == 1, "leaving the page drops the pending start")
ns.Tour.Start = function()
	return false, "blocked"
end
Open()
assert(ns.Panel.AutoStart(zone) == "reason blocked", "a refused start says why")

-- An item already on the list is not offered again.
assert(ns.Planner.Listed("Copper Ore") and #ns.Panel.Matches("copper ore") == 0, "a listed item is not offered")
assert(ns.Panel.Matches("tin ore")[1] == "Tin Ore", "an unlisted item is offered")

-- A typed item with nothing to offer says why, and clearing the box takes the line away.
do
	-- The pages opened since replaced the view the search above typed into.
	local _, typed = ns.Panel.State()
	local list = ns.Char.list
	local none = "No item matches. The list takes ore, herbs, leather and pool fish."
	local listed = "That is already on your list."
	local function Says(query, text)
		typed.query = query
		for _, spec in ipairs(ns.Panel.ListSpecs(Nothing)) do
			if spec.type == "text" and spec.text == text then
				return true
			end
		end
		return false
	end
	assert(Says("qqzz", none), "a query with no match says so")
	assert(not Says("", none) and not Says(nil, none), "no query, no message")
	assert(not Says("tin ore", none) and not Says("tin ore", listed), "an offered item needs no message")
	assert(Says("copper ore", listed) and not Says("copper ore", none), "a listed item says it is listed")
	ns.Char.list = {}
	assert(Says("qqzz", none) and not Says("qqzz", "Search for an item to add it."), "an empty list too")
	ns.Char.list, typed.query = list, nil
end

-- The list's zone card says how long all of it takes, or what the zone comes short of.
shopping.onClick()
local listed = {
	{ uiMapID = 1, name = "Short", found = { ["Copper Ore"] = 40 }, lacking = { "Silver Ore" }, travel = 120 },
	{ uiMapID = 2, name = "Full", found = { ["Copper Ore"] = 30, ["Silver Ore"] = 5.96 }, lacking = {}, whole = 900 },
}
ns.Planner.Result = function()
	return listed
end
local itemCount = C_Item.GetItemCount
local carried = { [ns.ItemIDs["Copper Ore"]] = 30, [ns.ItemIDs["Silver Ore"]] = 2 }
C_Item.GetItemCount = function(id)
	return carried[id] or 0
end
local list = ns.Panel.ListSpecs(Nothing)
local best = Find(list, "card", "Short")
assert(best.lines[1] == "Short of Silver Ore here" and best.lines[2] == "Copper Ore 40", best.lines[1])
assert(best.bar.have == 22 and best.bar.need == 25, "the list's zone card bars all of the list")
local other = Find(list, "place", "Full")
assert(other.value == "15 min" and not other.corner, "no trip time is made up")
other.onClick()
best = Find(ns.Panel.ListSpecs(Nothing), "card", "Full")
assert(best.lines[1] == "Whole list in about 15 min", best.lines[1])
assert(best.lines[2] == "Copper Ore 30 · Silver Ore 6", best.lines[2])
assert(best.bar.have == 22 and best.bar.need == 25, "the chosen zone carries the same bar")
C_Item.GetItemCount = itemCount

-- Use the same context-menu callback the cog uses.
do
	local changed, refreshes = {}, 0
	ns.Tour.OnSettingChanged = function(key)
		changed[#changed + 1] = key
	end
	ns.On = function() end
	H.Load(ns, "Core/Settings.lua")
	ns.Panel.Refresh = function()
		refreshes = refreshes + 1
	end
	local boxes, menus = {}, {}
	local root = {
		CreateTitle = function() end,
		CreateCheckbox = function(_, label, selected, choose)
			boxes[label] = { selected = selected, choose = choose }
			return { AddInitializer = function() end, SetTooltip = function() end }
		end,
		CreateButton = function(_, label)
			local choices = {}
			menus[label] = choices
			return {
				SetTooltip = function() end,
				CreateRadio = function(_, _, selected, choose, value)
					choices[#choices + 1] = { selected = selected, choose = choose, value = value }
				end,
			}
		end,
	}
	ForeverCore.ContextMenu = function(_, build)
		build(nil, root)
	end
	ns.DB.respawnMinutes, ns.DB.denseLoops = 10, false
	local ranks = { Mining = 146 }
	local before = ns.Planner.Key(ranks, true)
	ns.Panel.OpenSettings({})
	local times = menus["Node respawn time"]
	assert(#times == 5, "five respawn choices")
	for i, value in ipairs({ 5, 10, 15, 20, 30 }) do
		assert(times[i].value == value and times[i].selected(value) == (value == 10))
	end
	times[5].choose(times[5].value)
	local after = ns.Planner.Key(ranks, true)
	assert(ns.DB.respawnMinutes == 30 and before ~= after, "a new lap floor replans")
	local shorter = boxes["Shorter loops when each node respawns on its own"]
	assert(not shorter.selected(), "shorter loops start off")
	shorter.choose()
	assert(shorter.selected() and after ~= ns.Planner.Key(ranks, true), "toggling shorter loops replans")
	local skinning = menus["Time to kill and skin one creature"]
	ns.DB.skinningSeconds = 30
	assert(skinning[2].selected(30))
	skinning[4].choose(60)
	assert(ns.DB.skinningSeconds == 60 and skinning[4].selected(60))
	assert(refreshes == 3 and table.concat(changed, ",") == "respawnMinutes,denseLoops,skinningSeconds")
end

-- Fishing is visible without GatherMate2 and its zone cards cannot start or open a tour.
do
	H.Load(ns, "Data/FishingLevels.lua")
	ns.Kinds[3] = { kind = "Fishing", line = 356, label = "Fishing", farmOnly = true }
	ns.KIND_ATLAS.Fishing = 136245
	skills[186], skills[356] = nil, { 60, 75 }
	ns.GatherMate.Available = function()
		return false
	end
	ns.Navigation.Estimate = function()
		return 240
	end
	ns.Planner.Result = function(_, work)
		return work(function() end)
	end
	ns.FishingLevels = { [1426] = { [0] = 55, [1] = 130 } }
	UnitFactionGroup = function()
		return "Alliance"
	end
	ns.Panel.SetView("overview")
	local specs = ns.Panel.OverviewSpecs(Nothing)
	assert(Find(specs, "header", "Fishing zones").trailing == "40.0 skill-ups per 10 min")
	local card = Find(specs, "card", ns.Planner.ZoneName(1426))
	assert(
		card.lines[1] == "10% catch chance at Fishing 60" and card.lines[2] == "Fishing skill 55-225",
		table.concat(card.lines, " / ")
	)
	assert(card.corner == "Here" and not card.onClick and not Has(specs, "header", "Best zones for you"))
end

-- A goal for an unlearned profession names that profession, while the unguided overview keeps the generic prompt.
do
	local gm, prevSkills, gmAvail = ns.GatherMate.Available, skills, true
	local skinning = { kind = "Skinning", line = 393, label = "Skinning", source = "Skinning" }
	ns.Kinds[4], ns.KindByName.Fishing, ns.KindByName.Skinning = skinning, ns.Kinds[3], skinning
	ns.KIND_ATLAS.Skinning = "skinning"
	ns.GatherMate.Available = function()
		return gmAvail
	end
	local function HasText(specs, expected)
		for _, spec in ipairs(specs) do
			if spec.type == "text" and spec.text == expected then
				return true
			end
		end
		return false
	end
	skills = { [393] = { 100, 150 }, [356] = { 60, 75 } }
	ns.Panel.SetView("overview", { kind = "Mining", target = 150 })
	assert(HasText(ns.Panel.OverviewSpecs(Nothing), "Learn Mining to see zones for your skill."))
	skills = {}
	ns.Panel.SetView("overview")
	assert(
		HasText(
			ns.Panel.OverviewSpecs(Nothing),
			"Learn Mining, Herbalism, Skinning or Fishing to see zones for your skill."
		)
	)
	gmAvail = false
	for _, entry in ipairs({
		{ "Mining", "Mining" },
		{ "Herb Gathering", "Herbalism" },
		{ "Skinning", "Skinning" },
		{ "Fishing", "Fishing" },
	}) do
		ns.Panel.SetView("overview", { kind = entry[1], target = 75 })
		assert(HasText(ns.Panel.OverviewSpecs(Nothing), ("Learn %s to see zones for your skill."):format(entry[2])))
	end
	ns.Panel.SetView("overview")
	skills, ns.GatherMate.Available = prevSkills, gm
	ns.Kinds[4], ns.KindByName.Fishing, ns.KindByName.Skinning, ns.KIND_ATLAS.Skinning = nil, nil, nil, nil
end

print("panel_spec ok")
