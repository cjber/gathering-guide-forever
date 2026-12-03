-- luacheck: read globals scenario
local core = os.getenv("FOREVER_CORE") or "../forever-core"

scenario("fishing zones without recorded nodes", { addons = { { core, "ForeverCore" } } }, function(sim)
	sim:login()
	local G = sim.G
	G.C_SkillInfo.GetSkillLineInfoByID = function(line)
		if line == 356 then
			return { skillLevel = 60, maxSkillLevel = 75 }
		end
	end
	sim:slash("/gathering")
	sim:advance(0.1)
	local panel = assert(G.GatheringGuideForeverPanel)
	local function find(parent, field, text)
		for _, child in ipairs({ parent:GetChildren() }) do
			if child:IsShown() then
				local value = child[field]
				if type(value) == "table" and value.GetText and value:GetText() == text then
					return child
				end
				local found = find(child, field, text)
				if found then
					return found
				end
			end
		end
	end
	assert(find(panel, "Title", "Fishing zones"))
	local map = G.C_Map.GetMapInfo(1424)
	local zone = assert(find(panel, "Title", map and map.name or "1424"))
	assert(zone.Lines[1]:GetText() == "10% catch chance at Fishing 60", zone.Lines[1]:GetText())
	sim:click(zone)
	sim:advance(0.1)
	assert(find(panel, "Title", "Fishing zones"), "a fishing card keeps the overview open")
end)
