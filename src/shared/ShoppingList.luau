--!strict
-- Lista de furat: produse diferite, doar dintre cele care chiar exista pe rafturi.

local Layout = require("./Layout")

local ShoppingList = {}

function ShoppingList.generate(layout: Layout.Layout, size: number, rng: Layout.Rng): { string }
	local seen: { [string]: boolean } = {}
	local available: { string } = {}
	for _, slot in layout.slots do
		if not seen[slot.productId] then
			seen[slot.productId] = true
			table.insert(available, slot.productId)
		end
	end
	local shuffled = Layout.shuffle(available, rng)
	local result = {}
	for index = 1, math.min(size, #shuffled) do
		result[index] = shuffled[index]
	end
	return result
end

-- Ce i-a mai ramas de furat dintr-o lista (numara corect si produsele duble)
function ShoppingList.missing(list: { string }, stash: { string }): { string }
	local counts: { [string]: number } = {}
	for _, id in stash do
		counts[id] = (counts[id] or 0) + 1
	end
	local result = {}
	for _, id in list do
		if (counts[id] or 0) > 0 then
			counts[id] -= 1
		else
			table.insert(result, id)
		end
	end
	return result
end

return ShoppingList
