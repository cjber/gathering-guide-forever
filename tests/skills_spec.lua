local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]") or "."
local H = dofile(here .. "/harness.lua")
local ns = H.Load(H.Namespace(), "Locales/enUS.lua", "Core/Skills.lua")
local Skills = ns.Skills

local function Expect(rank, required, chance, color)
	local c, name = Skills.Chance(rank, required)
	assert(c == chance and name == color, ("rank %d vs %d: got %s %s"):format(rank, required, c, name))
end

Expect(1, 25, 0, "red")
Expect(25, 25, 1, "orange")
Expect(49, 25, 1, "orange")
Expect(50, 25, 0.75, "yellow")
Expect(74, 25, 0.75, "yellow")
Expect(75, 25, 0.25, "green")
Expect(124, 25, 0.25, "green")
Expect(125, 25, 0, "grey")
-- A skill at its highest gains nothing, and the node keeps its colour.
Expect(299, 230, 0.25, "green")
Expect(300, 230, 0, "green")
Expect(300, 300, 0, "orange")

-- The next change in a node's colour: none while out of reach or once grey.
local function Next(rank, required, color, at)
	local c, n = Skills.NextBand(rank, required)
	assert(c == color and n == at, ("rank %d vs %d: got %s at %s"):format(rank, required, tostring(c), tostring(n)))
end

Next(24, 25, nil, nil)
Next(25, 25, "yellow", 50)
Next(49, 25, "yellow", 50)
Next(50, 25, "green", 75)
Next(75, 25, "grey", 125)
Next(125, 25, nil, nil)
-- No change is announced past the highest skill.
Next(260, 250, "yellow", 275)
Next(290, 280, nil, nil)
assert(Skills.Colored("Iron", 25, 25) == "|cffff8040Iron|r", Skills.Colored("Iron", 25, 25))
assert(Skills.Colored("Iron", 1, 25) == "|cffff2626Iron|r", Skills.Colored("Iron", 1, 25))

-- The catch threshold and skill steps are independent of one another.
assert(Skills.FishingCatch(54, 55) == 0 and Skills.FishingCatch(55, 55) == 0.05)
assert(Skills.FishingCatch(149, 55) == 0.99 and Skills.FishingCatch(150, 55) == 1)
assert(Skills.FishingCatch(1, -70) == 0.76)
assert(Skills.FishingSteps(74) == 1 and Skills.FishingSteps(75) == 1)
assert(Skills.FishingSteps(87) == 1 and Skills.FishingSteps(88) == 2)
assert(Skills.FishingSteps(300) == 6 and Skills.FishingSteps(301) == 9)
assert(Skills.FishingGain(74, 75) == 1 and Skills.FishingGain(75, 75) == 0)
assert(math.abs(Skills.FishingGain(88, 150) - 2 / 3) < 1e-9)

-- The transition levels and the shared colour rule for a creature's requirement.
for level, required in pairs({ [1] = 1, [10] = 1, [11] = 10, [19] = 90, [20] = 100, [21] = 105, [60] = 300 }) do
	assert(Skills.SkinningRequired(level) == required, ("skinning requirement at level %d"):format(level))
end
Expect(130, Skills.SkinningRequired(21), 0.75, "yellow")

print("skills_spec ok")
