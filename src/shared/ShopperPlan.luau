--!strict
-- Ce are de gand un NPC sau un hot-bot. Doar decizia; mersul e in server/Systems/Brains.

local Layout = require("./Layout")

export type Step =
	{ kind: "browse", slot: Layout.Slot, look: number, take: boolean, putBack: boolean }
	| { kind: "fidget" }
	| { kind: "stash" }
	| { kind: "change" } -- cabina de proba
	| { kind: "pay" }
	| { kind: "leave" }

local ShopperPlan = {}

local function browse(slot: Layout.Slot, take: boolean, putBack: boolean, rng: Layout.Rng): Step
	return { kind = "browse" :: "browse", slot = slot, look = 1 + rng() * 3, take = take, putBack = putBack }
end

function ShopperPlan.customer(layout: Layout.Layout, rng: Layout.Rng): { Step }
	local steps: { Step } = {}
	local stops = 3 + math.floor(rng() * 5)
	local slots = Layout.shuffle(layout.slots, rng)
	for index = 1, math.min(stops, #slots) do
		local roll = rng()
		-- cei mai multi iau, unii doar se uita, cativa se razgandesc
		table.insert(steps, browse(slots[index], roll < 0.68, roll > 0.92, rng))
		if rng() < 0.22 then
			-- se scotocesc prin buzunare: acelasi gest ca la furat
			table.insert(steps, { kind = "fidget" :: "fidget" })
		end
	end
	if #layout.cabins > 0 and rng() < 0.3 then
		table.insert(steps, math.floor(rng() * #steps) + 1, { kind = "change" :: "change" })
	end
	table.insert(steps, { kind = "pay" :: "pay" })
	table.insert(steps, { kind = "leave" :: "leave" })
	return steps
end

function ShopperPlan.thief(layout: Layout.Layout, wanted: { string }, rng: Layout.Rng): { Step }
	local steps: { Step } = {}
	for _, productId in wanted do
		-- se plimba ca un client obisnuit intre doua furturi
		for _ = 1, 1 + math.floor(rng() * 3) do
			local decoy = layout.slots[math.floor(rng() * #layout.slots) + 1]
			table.insert(steps, browse(decoy, false, false, rng))
		end
		local options = {}
		for _, slot in layout.slots do
			if slot.productId == productId then
				table.insert(options, slot)
			end
		end
		if #options > 0 then
			table.insert(steps, browse(options[math.floor(rng() * #options) + 1], true, false, rng))
			table.insert(steps, { kind = "stash" :: "stash" })
		end
	end
	if #layout.cabins > 0 and rng() < 0.45 then
		table.insert(steps, { kind = "change" :: "change" })
	end
	if rng() < 0.35 then
		table.insert(steps, { kind = "pay" :: "pay" })
	end
	table.insert(steps, { kind = "leave" :: "leave" })
	return steps
end

return ShopperPlan
