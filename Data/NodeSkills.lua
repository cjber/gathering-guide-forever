-- Gathering node skill requirements: [node name] = { skill line, required skill }. Skill line 182 is Herbalism and
-- 186 is Mining. Copied from SkillUp Forever's generated Data/Sources.lua.
-- Source: CMaNGOS classic-db 22b51464f1625f6ef6275771de1f5466c6f5d19e (GPL-3.0) gameobject_template; gathering locks:
-- wago.tools Lock, wow_classic_beta 1.60.1.70959.
-- Demonsage, Heavy Thorium Vein and Marefoil are new in WoW: Forever and not in that database. Their requirements are
-- the ones Wowhead's Forever tooltips give for objects 566786, 566779 and 566788 (Marefoil: "Requires Herbalism (300)",
-- nether.wowhead.com/forever/tooltip/object/566788, read 30 November 2026).
-- The starting zones' smaller nodes have their own rows: Wowhead's Forever tooltips for objects 562111, 656161 and
-- 656160 give "Requires Mining (1)" and "Requires Herbalism (1)", read 30 November 2026. No source gives them a
-- skill-up range of their own, so they follow the same rule as every node (Core/Skills.lua) from their own requirement.
---@type string, GGNamespace
local _, ns = ...

ns.NodeSkills = {
	["Arthas' Tears"] = { 182, 220 },
	["Black Lotus"] = { 182, 300 },
	["Blindweed"] = { 182, 235 },
	["Briarthorn"] = { 182, 70 },
	["Bruiseweed"] = { 182, 100 },
	["Copper Vein"] = { 186, 1 },
	["Dark Iron Deposit"] = { 186, 230 },
	["Demonsage"] = { 182, 300 },
	["Dreamfoil"] = { 182, 270 },
	["Earthroot"] = { 182, 15 },
	["Fadeleaf"] = { 182, 160 },
	["Firebloom"] = { 182, 205 },
	["Ghost Mushroom"] = { 182, 245 },
	["Gold Vein"] = { 186, 155 },
	["Golden Sansam"] = { 182, 260 },
	["Goldthorn"] = { 182, 170 },
	["Grave Moss"] = { 182, 120 },
	["Gromsblood"] = { 182, 250 },
	["Hakkari Thorium Vein"] = { 186, 275 },
	["Heavy Thorium Vein"] = { 186, 300 },
	["Icecap"] = { 182, 290 },
	["Incendicite Mineral Vein"] = { 186, 65 },
	["Indurium Mineral Vein"] = { 186, 150 },
	["Iron Deposit"] = { 186, 125 },
	["Khadgar's Whisker"] = { 182, 185 },
	["Kingsblood"] = { 182, 125 },
	["Large Obsidian Chunk"] = { 186, 305 },
	["Lesser Bloodstone Deposit"] = { 186, 75 },
	["Liferoot"] = { 182, 150 },
	["Mageroyal"] = { 182, 50 },
	["Marefoil"] = { 182, 300 },
	["Mithril Deposit"] = { 186, 175 },
	["Mountain Silversage"] = { 182, 280 },
	["Ooze Covered Gold Vein"] = { 186, 155 },
	["Ooze Covered Iron Deposit"] = { 186, 125 },
	["Ooze Covered Mithril Deposit"] = { 186, 175 },
	["Ooze Covered Rich Thorium Vein"] = { 186, 275 },
	["Ooze Covered Silver Vein"] = { 186, 75 },
	["Ooze Covered Thorium Vein"] = { 186, 245 },
	["Ooze Covered Truesilver Deposit"] = { 186, 230 },
	["Peacebloom"] = { 182, 1 },
	["Plaguebloom"] = { 182, 285 },
	["Poor Copper Vein"] = { 186, 1 },
	["Purple Lotus"] = { 182, 210 },
	["Rich Thorium Vein"] = { 186, 275 },
	["Silver Vein"] = { 186, 75 },
	["Silverleaf"] = { 182, 1 },
	["Small Obsidian Chunk"] = { 186, 305 },
	["Small Thorium Vein"] = { 186, 245 },
	["Stranglekelp"] = { 182, 85 },
	["Stunted Silverleaf"] = { 182, 1 },
	["Sungrass"] = { 182, 230 },
	["Tin Vein"] = { 186, 65 },
	["Truesilver Deposit"] = { 186, 230 },
	["Wild Steelbloom"] = { 182, 115 },
	["Wilted Peacebloom"] = { 182, 1 },
	["Wintersbite"] = { 182, 195 },
}
