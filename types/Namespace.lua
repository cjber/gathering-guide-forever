---@meta
---@alias GGIconStyle "gathering"|"blizzard"|"gathermate"

---@class GGNode
---@field uiMapID number
---@field kind string
---@field coord number
---@field nodeID number
---@field x number
---@field y number
---@field name string
---@field wx number?
---@field wy number?
---@field world number?
---@field line number?
---@field required number?
---@field skins number? creatures in a skinning cluster

---@alias GGWalkCosts table<number, table<number, number|false>> walking yards between two positions, lower first

---@class GGWalkZone a zone's walking data
---@field nav string the walking data the costs were measured over
---@field pairs GGWalkCosts
---@field order string[]? the walking loop last worked out, as node identities

---@class GGDenseLoop
---@field order GGNode[] the full loop before selecting a run
---@field ranks table<string, number>? skill ranks, or nil for a shopping list
---@field wanted table<string, string|table<string, number>>? item name or fishing yields by node name
---@field missing table<string, number>? items still needed
---@field respawnMinutes number

---@class GGSavedSettings
---@field [string] any
---@field respawnMinutes number
---@field denseLoops boolean
---@field skinningSeconds number

---@class GGWalk a walking order being worked out
---@field signature string
---@field zone GGWalkZone
---@field nodes GGNode[]
---@field order GGNode[] the loop so far
---@field asks {from: GGNode, index: number?, targets: GGNode[]?}[] searches still to send
---@field rounds number

---@class GGRange the lowest to highest skill a profession's nodes on a loop need
---@field lowest number
---@field highest number

---@class GGRanking the best zones at the player's skills
---@field zones table[]
---@field total number how many zones can raise a skill
---@field key string? what a saved ranking was planned for
---@field professions string? the professions a saved ranking was planned for
---@field version string? the addon version that planned a saved ranking

---@class GGNodeType a node name among a zone's nodes
---@field name string
---@field kind string
---@field required number
---@field count number

---@class GGSmallNode a node the starting zones draw smaller
---@field name string
---@field [number] number[] by uiMapID, the x, y pairs it spawns at, in map percent

---@class GGNamespace
---@field [string] any
---@field L table<string, string>
---@field DB GGSavedSettings
---@field core table
---@field Credits table
---@field NodeNames table<number, string>
---@field ItemIDs table<string, number>
---@field NodeSkills table<string, number[]>
---@field NodeYields table<string, number> expected farm-list items per node
---@field FishingLevels table<number, table<number, number>>
---@field FishingPools table<number, {name: string, catches: number, fish: table<string, number>}>
---@field FishItemIDs table<string, number>
---@field SkinningSpawns table<number, number[][]>
---@field SkinningYields table<number, table<string, number>>
---@field SkinningNames table<number, string>
---@field ZoneFactions table<number, string>
---@field SkinningItemSkills table<string, number>
---@field SmallNodes table<number, GGSmallNode> by GatherMate2 node ID

---@class GGPanelGoal
---@field kind string
---@field target integer

---@class GGHandoffAPI
---@field version integer
---@field Farm fun(items: table<integer|string, integer>): integer|false, (string|integer)[]|string
---@field Rank fun(profession: string, targetSkill: integer): boolean, string?

-- The addon's global: the hand-off API, and the receiver the skinning data addon hands its tables to.
---@class GGGlobal
---@field API GGHandoffAPI
---@field ReceiveData fun(key: string, value: table)
