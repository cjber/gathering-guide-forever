---@type string, GGNamespace
local _, ns = ...

-- The nodes each gatherable item comes from, for the farming list. A herb is the item of the node of the same name
-- (and of the plants in HerbNodes); an ore is the yield of the veins and deposits below. Wowhead lists Copper Ore,
-- Peacebloom and Silverleaf as the drops of the smaller nodes (objects 562111, 656160 and 656161), read 30 November
-- 2026.
ns.OreNodes = {
	["Copper Ore"] = { "Copper Vein", "Poor Copper Vein" },
	["Tin Ore"] = { "Tin Vein" },
	["Incendicite Ore"] = { "Incendicite Mineral Vein" },
	["Lesser Bloodstone Ore"] = { "Lesser Bloodstone Deposit" },
	["Silver Ore"] = { "Silver Vein", "Ooze Covered Silver Vein" },
	["Iron Ore"] = { "Iron Deposit" },
	["Gold Ore"] = { "Gold Vein", "Ooze Covered Gold Vein" },
	["Indurium Ore"] = { "Indurium Mineral Vein" },
	["Mithril Ore"] = { "Mithril Deposit", "Ooze Covered Mithril Deposit" },
	["Truesilver Ore"] = { "Truesilver Deposit", "Ooze Covered Truesilver Deposit" },
	["Dark Iron Ore"] = { "Dark Iron Deposit" },
	["Thorium Ore"] = {
		"Small Thorium Vein",
		"Ooze Covered Thorium Vein",
		"Rich Thorium Vein",
		"Ooze Covered Rich Thorium Vein",
	},
	["Heavy Thorium Ore"] = { "Heavy Thorium Vein" },
}

-- The nodes of the herbs whose item more than one node gives, besides the node of the same name: the starting zones'
-- smaller plants.
ns.HerbNodes = {
	["Peacebloom"] = { "Peacebloom", "Wilted Peacebloom" },
	["Silverleaf"] = { "Silverleaf", "Stunted Silverleaf" },
}

-- The item ID of every herb and ore the farming list holds, by English name. Bag counts, prices and icons go by ID,
-- which works in every client language and for items the client has not seen. From wago.tools ItemSparse, build
-- 1.60.1.71091; Demonsage and Heavy Thorium Ore from build 1.60.1.71139;
-- Marefoil from Wowhead's Forever item page 248823, read 30 November 2026.
ns.ItemIDs = {
	["Arthas' Tears"] = 8836,
	["Black Lotus"] = 13468,
	["Blindweed"] = 8839,
	["Briarthorn"] = 2450,
	["Bruiseweed"] = 2453,
	["Copper Ore"] = 2770,
	["Dark Iron Ore"] = 11370,
	["Demonsage"] = 248821,
	["Dreamfoil"] = 13463,
	["Earthroot"] = 2449,
	["Fadeleaf"] = 3818,
	["Firebloom"] = 4625,
	["Ghost Mushroom"] = 8845,
	["Gold Ore"] = 2776,
	["Golden Sansam"] = 13464,
	["Goldthorn"] = 3821,
	["Grave Moss"] = 3369,
	["Gromsblood"] = 8846,
	["Heavy Thorium Ore"] = 248815,
	["Icecap"] = 13467,
	["Incendicite Ore"] = 3340,
	["Indurium Ore"] = 5833,
	["Iron Ore"] = 2772,
	["Khadgar's Whisker"] = 3358,
	["Kingsblood"] = 3356,
	["Lesser Bloodstone Ore"] = 4278,
	["Liferoot"] = 3357,
	["Mageroyal"] = 785,
	["Marefoil"] = 248823,
	["Mithril Ore"] = 3858,
	["Mountain Silversage"] = 13465,
	["Peacebloom"] = 2447,
	["Plaguebloom"] = 13466,
	["Purple Lotus"] = 8831,
	["Silver Ore"] = 2775,
	["Silverleaf"] = 765,
	["Stranglekelp"] = 3820,
	["Sungrass"] = 8838,
	["Thorium Ore"] = 10620,
	["Tin Ore"] = 2771,
	["Truesilver Ore"] = 7911,
	["Wild Steelbloom"] = 3355,
	["Wintersbite"] = 3819,
}

-- Fish with a recorded pool source, generated from Classic loot and Forever item data.
for name, id in pairs(ns.FishItemIDs or {}) do
	ns.ItemIDs[name] = id
end
