-- luacheck: globals GatheringGuideForever
-- Every character pays for the data files the addon loads at login, whatever it gathers. Keep them small, and keep
-- the skinning spawns (about 3 MB) in the load-on-demand data addon that only a skinning plan loads.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]") or "."
local H = dofile(here .. "/harness.lua")

-- Memory the login data may take, measured as Lua heap growth. About 60 KB today; the skinning spawns alone are 3 MB.
local BUDGET_KB = 256
local DATA_ADDON = "GatheringGuideForever_Skinning"

local function Files(toc)
	local files = {}
	for line in toc:gmatch("[^\r\n]+") do
		if not line:find("^#") and line:find("%.lua$") then
			files[#files + 1] = (line:gsub("\\", "/"))
		end
	end
	return files
end

-- Every file the login TOC loads is compiled at login, even one that returns at once, so its source counts too.
-- About 240 KB today; the skinning spawns alone are 1 MB of source.
local SOURCE_BUDGET_KB = 400
local source = 0
for _, file in ipairs(Files(H.Read("GatheringGuideForever.toc"))) do
	-- The packaged TOC also lists the embedded ForeverCore under Libs/, which ForeverCore budgets for itself.
	if not file:find("^Libs/") then
		local handle = assert(io.open(H.root .. "/" .. file, "rb"))
		source = source + handle:seek("end")
		handle:close()
	end
end
assert(
	source / 1024 <= SOURCE_BUDGET_KB,
	("login TOC loads %.0f KB of source, over the %d KB budget"):format(source / 1024, SOURCE_BUDGET_KB)
)

local ns = H.Namespace()
collectgarbage("collect")
local before = collectgarbage("count")
local loaded = 0
for _, file in ipairs(Files(H.Read("GatheringGuideForever.toc"))) do
	if file:find("^Data/") then
		H.Load(ns, file)
		loaded = loaded + 1
	end
end
collectgarbage("collect")
local used = collectgarbage("count") - before
assert(loaded > 0, "the login TOC loads its data files")
assert(
	used <= BUDGET_KB,
	("login data takes %.0f KB, over the %d KB budget: move it to a load-on-demand addon"):format(used, BUDGET_KB)
)

-- The data addon sits in the checkout, and beside the addon in a package.
local function ReadFile(path)
	local handle = io.open(path, "rb")
	if handle then
		local text = handle:read("*a")
		handle:close()
		return text
	end
end
local childDir = H.root .. "/" .. DATA_ADDON
local child = ReadFile(childDir .. "/" .. DATA_ADDON .. ".toc")
if not child then
	childDir = H.root .. "/../" .. DATA_ADDON
	child = assert(ReadFile(childDir .. "/" .. DATA_ADDON .. ".toc"), "find the skinning data addon")
end
local metadata = {}
for key, value in child:gmatch("##%s*([%w%-]+)%s*:%s*([^\r\n]-)%s*[\r\n]") do
	metadata[key] = value
end
assert(metadata.LoadOnDemand == "1", "the skinning data loads on demand:\n" .. child:sub(1, 400))
assert(metadata.Dependencies == "GatheringGuideForever", "and only with the addon it feeds")

-- What the client does on LoadAddOn: run the data addon's files once, later calls return true without running them.
local loads, childRan = {}, false
local function RunChild()
	childRan = true
	for _, file in ipairs(Files(child)) do
		assert(loadfile(childDir .. "/" .. file))(DATA_ADDON, {})
	end
end
C_AddOns = {
	LoadAddOn = function(name)
		loads[#loads + 1] = name
		if not childRan then
			RunChild()
		end
		return true
	end,
}
H.Load(ns, "Locales/enUS.lua", "Core/Skills.lua", "Core/Skinning.lua")
GatheringGuideForever = { ReceiveData = ns.Skinning.Receive }
assert(#loads == 0 and ns.SkinningSpawns == nil, "loading the addon leaves the skinning data alone")
local zones = ns.Skinning.Zones()
assert(#loads == 1 and loads[1] == DATA_ADDON, "the first skinning call loads the data addon")
assert(#zones > 0 and next(ns.SkinningYields), "the data addon hands over the spawns and yields")
local node = ns.Skinning.Nodes(zones[1])[1]
assert(next(ns.Skinning.Yields(node)) and #loads == 1, "later calls use the loaded data")
ns.Skinning.Receive("DB", {})
assert(ns.DB.skipNoSkillUp, "the receiver takes only the skinning tables")

-- Loaded by something else first, the data still arrives, and skinning never asks for it.
local early = H.Namespace()
H.Load(early, "Core/Skinning.lua")
GatheringGuideForever.ReceiveData = early.Skinning.Receive
loads, childRan = {}, false
RunChild()
assert(#early.Skinning.Zones() > 0 and #loads == 0, "data from an earlier load is used")

-- A missing or disabled data addon leaves skinning with no spawns instead of an error, and is tried again.
local empty = H.Namespace()
local tries = 0
C_AddOns.LoadAddOn = function()
	tries = tries + 1
	return false, "DISABLED"
end
H.Load(empty, "Core/Skinning.lua")
assert(#empty.Skinning.Zones() == 0 and #empty.Skinning.Nodes(1429) == 0, "no data, no skinning zones")
assert(tries == 2 and empty.SkinningSpawns == nil, "a failed load is tried again on the next skinning call")

print(("load_budget_spec ok: login data %.0f KB of %d KB"):format(used, BUDGET_KB))
