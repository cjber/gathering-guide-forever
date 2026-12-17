std = "lua51"
max_line_length = 120
exclude_files = {
	"forever-core/**",
	"tools/.cache/**",
	".release/**",
	".types/**",
	"types/**",
	".claude/**",
	"reference/**",
	".bugpatrol/runs/**",
	".speedpatrol/runs/**",
	".sloppatrol/runs/**",
	"tools/screenshot_data/**", -- GatherMate2_Data's own file, vendored unchanged for the screenshot
}
ignore = { "212/_.*" } -- unused arguments prefixed with _
globals = {
	"GatheringGuideForeverDB",
	"GatheringGuideForeverCharDB",
	"SLASH_GATHERINGGUIDEFOREVER1",
	"SLASH_GATHERINGGUIDEFOREVER2",
	"SlashCmdList",
}
files["Locales/"] = { max_line_length = false } -- one phrase per line, however long
-- The screenshot harness stands in for the client and GatherMate2, so it sets their globals.
files["tools/scenes.lua"] = {
	globals = { "debugprofilestop", "CreateVector2D", "C_Map", "GatherMate2", "GatherMateData2MineDB" },
}
files["tests/**"] = { globals = { "C_AddOns", "AdventureGuideForever", "LegacyForever", "UnitPosition", "CreateVector2D", "C_Map", "ShortestPathForever", "C_SkillInfo", "C_Item", "GetServerTime", "C_CurrencyInfo", "Auctionator", "debugprofilestop", "GatherMate2", "C_Timer", "ObjectiveTrackerFrame", "ObjectiveTrackerManager", "CreateFrame", "Mixin", "ForeverCore", "InCombatLockdown", "wipe", "WorldMapFrame", "Lerp", "Saturate", "UnitLevel", "UnitFactionGroup", "C_Texture", "GameTooltip", "OBJECTIVE_DASH_STYLE_HIDE", "OBJECTIVE_DASH_STYLE_HIDE_AND_COLLAPSE", "hooksecurefunc" } }
read_globals = {
	-- Core/API.lua publishes it; the skinning data addon hands its tables to its receiver.
	"GatheringGuideForever",
	"NORMAL_FONT_COLOR",
	"ForeverCore",
	"GatherMate2",
	"ShortestPathForeverDB",
	"ShortestPathForever",
	-- The game's own objective tracker, which UI/Tracker.lua hangs its section on, and the world map's quest log.
	"ObjectiveTrackerFrame",
	"ObjectiveTrackerManager",
	"QuestMapFrame",
	"WorldMapFrame",
	"ToggleWorldMap",
	"Mixin",
	"CreateFromMixins",
	"CreateVector2D",
	"CreateFrame",
	"hooksecurefunc",
	"InCombatLockdown",
	"wipe",
	"Lerp",
	"Saturate",
	"C_AddOns",
	"C_Item",
	"C_Map",
	"C_SkillInfo",
	"C_Texture",
	"C_Timer",
	"canaccessvalue",
	"debugprofilestop",
	"GameFontDisableSmall",
	"GameFontHighlight",
	"GameFontNormal",
	"GameFontNormalSmall",
	"GameTooltip",
	"GetLocale",
	"GetServerTime",
	"UnitFactionGroup",
	"C_CurrencyInfo",
	"UIParent",
	"UnitPosition",
	"UnitLevel",
	"OBJECTIVE_DASH_STYLE_HIDE",
	"OBJECTIVE_DASH_STYLE_HIDE_AND_COLLAPSE",
}
