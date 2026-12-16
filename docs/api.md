# Addon API

Other addons call Gathering Guide Forever through `GatheringGuideForever.API`. From a click handler, check for
`GatheringGuideForever and GatheringGuideForever.API` first. The API's integer `version` is `1`.

- `API.Farm(items)` takes a table of English item names or item IDs to positive whole counts, such as
  `{ ["Copper Ore"] = 20 }` or `{ [2770] = 20 }`. It opens the character's farm list, adds known items and
  raises existing counts when needed. It returns the number of entries added or raised and the unknown keys
  as the caller passed them, sorted: item IDs first in ascending order, then names alphabetically.
- `API.Rank(profession, targetSkill)` takes `"Mining"`, `"Herbalism"` or `"Skinning"` and a whole skill goal
  from 1 to 300. It opens that profession's zone ranking at the player's current skill and shows the goal and available
  time estimates. It returns `true` on success.

Both calls return `false, "combat"` during combat or `false, "not-ready"` before character data is ready.
Invalid arguments return `false` and the argument name (`"items"`, `"profession"` or `"targetSkill"`).
