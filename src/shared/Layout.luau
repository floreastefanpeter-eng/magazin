--!strict
-- Planul magazinului, calculat din numerele hartii. Fara API Roblox: doar x/z in studs,
-- cu (0,0) in coltul din fata-stanga. z creste spre spatele magazinului.
-- Tot de aici vin si drumurile NPC-urilor (graf de vizibilitate + drumul cel mai scurt).

local Maps = require("./Maps")
local Products = require("./Products")

export type Point = { x: number, z: number }
export type Rect = { x0: number, z0: number, x1: number, z1: number }
export type Slot = {
	id: number,
	productId: string,
	cold: boolean,
	face: Point, -- mijlocul fetei raftului
	normal: Point, -- incotro se uita raftul
	stand: Point, -- unde sta clientul
	width: number,
}
export type Register = { id: number, counter: Rect, pay: Point }
export type Layout = {
	spec: Maps.MapSpec,
	width: number,
	depth: number,
	shelves: { Rect },
	fridges: { Rect },
	walls: { Rect },
	obstacles: { Rect },
	slots: { Slot },
	registers: { Register },
	endcaps: { Rect }, -- podiumurile de la capatul rafturilor
	attractions: { Rect }, -- coltul de joaca de langa intrare
	aisles: { number },
	blockStarts: { number },
	exit: Point,
	entrance: Point,
	outsideExit: Point,
	outsideEntrance: Point,
	officeDoor: Point,
	office: Rect,
	nodes: { Point },
	links: { { { to: number, cost: number } } },
}
export type Rng = (number?, number?) -> number -- math.random sau unul cu samanta, in teste

local AISLE = 11
local SHELF = 4
local SEGMENT = 8
local CORRIDOR = 11
local SHELVES_START = 31
local STAND = 2.6
local FRIDGE_DEPTH = 3
local DOOR_HALF = 4
local OFFICE_DOOR_HALF = 3
local OFFICE_DEPTH = 14
local CLEARANCE = 1.4
local ENDCAP = 2.6
local ATTRACTION = 5

local Layout = {
	DOOR_HALF = DOOR_HALF,
	OFFICE_DOOR_HALF = OFFICE_DOOR_HALF,
	OUTSIDE_Z = -8,
	-- NPC-urile dispar si apar in afara, nu in fata camerei
	SEGMENT = SEGMENT,
	CORRIDOR = CORRIDOR,
}

local function rect(x0: number, z0: number, x1: number, z1: number): Rect
	return { x0 = x0, z0 = z0, x1 = x1, z1 = z1 }
end

local function segmentHitsRect(a: Point, b: Point, r: Rect, margin: number): boolean
	local dx, dz = b.x - a.x, b.z - a.z
	local tMin, tMax = 0, 1
	for axis = 1, 2 do
		local origin = if axis == 1 then a.x else a.z
		local delta = if axis == 1 then dx else dz
		local low = (if axis == 1 then r.x0 else r.z0) - margin
		local high = (if axis == 1 then r.x1 else r.z1) + margin
		if math.abs(delta) < 1e-9 then
			if origin <= low or origin >= high then
				return false
			end
		else
			local t1, t2 = (low - origin) / delta, (high - origin) / delta
			if t1 > t2 then
				t1, t2 = t2, t1
			end
			tMin = math.max(tMin, t1)
			tMax = math.min(tMax, t2)
			if tMin >= tMax then
				return false
			end
		end
	end
	return true
end

function Layout.isClear(layout: Layout, a: Point, b: Point, margin: number?): boolean
	for _, obstacle in layout.obstacles do
		if segmentHitsRect(a, b, obstacle, margin or CLEARANCE) then
			return false
		end
	end
	return true
end

local function distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end
Layout.distance = distance

function Layout.shuffle<T>(items: { T }, rng: Rng): { T }
	local copy = table.clone(items)
	for i = #copy, 2, -1 do
		local j = math.floor(rng() * i) + 1
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

function Layout.build(spec: Maps.MapSpec, rng: Rng): Layout
	local width = spec.rows * SHELF + (spec.rows + 1) * AISLE
	local depth = SHELVES_START + spec.blocks * (spec.segments * SEGMENT + CORRIDOR)

	local dry: { string }, cold: { string } = {}, {}
	for _, product in Products.list do
		table.insert(if product.cold then cold else dry, product.id)
	end
	dry = Layout.shuffle(dry, rng)
	cold = Layout.shuffle(cold, rng)

	local shelves: { Rect }, fridges: { Rect }, walls: { Rect } = {}, {}, {}
	local slots: { Slot } = {}
	local registers: { Register } = {}
	local aisles: { number }, blockStarts: { number } = {}, {}
	local endcaps: { Rect }, attractions: { Rect } = {}, {}
	local dryIndex, coldIndex = 0, 0

	local function addSlot(isCold: boolean, face: Point, normal: Point, slotWidth: number)
		local productId: string
		if isCold then
			coldIndex += 1
			productId = cold[(coldIndex - 1) % #cold + 1]
		else
			dryIndex += 1
			productId = dry[(dryIndex - 1) % #dry + 1]
		end
		table.insert(slots, {
			id = #slots + 1,
			productId = productId,
			cold = isCold,
			face = face,
			normal = normal,
			stand = { x = face.x + normal.x * STAND, z = face.z + normal.z * STAND },
			width = slotWidth,
		})
	end

	for index = 1, spec.rows + 1 do
		table.insert(aisles, (index - 1) * (AISLE + SHELF) + AISLE / 2)
	end
	for block = 1, spec.blocks do
		local z0 = SHELVES_START + (block - 1) * (spec.segments * SEGMENT + CORRIDOR)
		table.insert(blockStarts, z0)
		for row = 1, spec.rows do
			local x0 = row * AISLE + (row - 1) * SHELF
			table.insert(shelves, rect(x0, z0, x0 + SHELF, z0 + spec.segments * SEGMENT))
			table.insert(endcaps, rect(x0 + 0.7, z0 - ENDCAP - 0.2, x0 + SHELF - 0.7, z0 - 0.2))
			for segment = 1, spec.segments do
				local z = z0 + (segment - 0.5) * SEGMENT
				addSlot(false, { x = x0, z = z }, { x = -1, z = 0 }, SEGMENT)
				addSlot(false, { x = x0 + SHELF, z = z }, { x = 1, z = 0 }, SEGMENT)
			end
		end
	end

	-- Frigiderele pe peretele din spate, cu loc liber la usa biroului
	local middle = width / 2
	local x = 1
	while x + SEGMENT <= width - 1 do
		if x + SEGMENT <= middle - OFFICE_DOOR_HALF - 1 or x >= middle + OFFICE_DOOR_HALF + 1 then
			table.insert(fridges, rect(x, depth - FRIDGE_DEPTH, x + SEGMENT, depth))
			addSlot(true, { x = x + SEGMENT / 2, z = depth - FRIDGE_DEPTH }, { x = 0, z = -1 }, SEGMENT)
			x += SEGMENT
		else
			x = if x < middle then middle + OFFICE_DOOR_HALF + 1 else x + 1
		end
	end

	for index = 1, spec.registers do
		local x0 = 5 + (index - 1) * 9
		table.insert(registers, {
			id = index,
			counter = rect(x0, 12, x0 + 3, 20),
			pay = { x = x0 + 5, z = 16 },
		})
	end

	-- atractiile incap intre ultima casa si intrare; pe harta mica e loc de una singura
	local free0, free1 = 5 + (spec.registers - 1) * 9 + 3 + 8, width - 13
	local fits = math.max(1, math.floor((free1 - free0 + 2) / (ATTRACTION + 2)))
	local gap = (free1 - free0 - fits * ATTRACTION) / (fits + 1)
	for index = 1, fits do
		local x0 = free0 + index * gap + (index - 1) * ATTRACTION
		table.insert(attractions, rect(x0, 2.2, x0 + ATTRACTION, 2.2 + ATTRACTION))
	end

	local exit, entrance = { x = 8, z = 4 }, { x = width - 8, z = 4 }
	walls = {
		rect(-1, -1, exit.x - DOOR_HALF, 0),
		rect(exit.x + DOOR_HALF, -1, entrance.x - DOOR_HALF, 0),
		rect(entrance.x + DOOR_HALF, -1, width + 1, 0),
		rect(-1, 0, 0, depth + 1),
		rect(width, 0, width + 1, depth + 1),
		rect(0, depth, middle - OFFICE_DOOR_HALF, depth + 1),
		rect(middle + OFFICE_DOOR_HALF, depth, width, depth + 1),
	}

	local obstacles: { Rect } = {}
	for _, group in { shelves, fridges, walls, endcaps, attractions } do
		for _, item in group do
			table.insert(obstacles, item)
		end
	end
	for _, register in registers do
		table.insert(obstacles, register.counter)
	end

	local layout: Layout = {
		spec = spec,
		width = width,
		depth = depth,
		shelves = shelves,
		fridges = fridges,
		walls = walls,
		obstacles = obstacles,
		slots = slots,
		registers = registers,
		endcaps = endcaps,
		attractions = attractions,
		aisles = aisles,
		blockStarts = blockStarts,
		exit = exit,
		entrance = entrance,
		outsideExit = { x = exit.x, z = Layout.OUTSIDE_Z },
		outsideEntrance = { x = entrance.x, z = Layout.OUTSIDE_Z },
		officeDoor = { x = middle, z = depth - 4 },
		office = rect(middle - 9, depth + 1, middle + 9, depth + 1 + OFFICE_DEPTH),
		nodes = {},
		links = {},
	}

	-- Noduri: gura fiecarui culoar la fiecare coridor, casele, usile
	local nodes = layout.nodes
	local corridors = { SHELVES_START - CORRIDOR / 2 }
	for _, z0 in blockStarts do
		table.insert(corridors, z0 + spec.segments * SEGMENT + CORRIDOR / 2 - 1.5)
	end
	for _, z in corridors do
		for _, laneX in aisles do
			table.insert(nodes, { x = laneX, z = z })
		end
	end
	for _, register in registers do
		table.insert(nodes, { x = register.pay.x, z = 22 })
		table.insert(nodes, register.pay)
		table.insert(nodes, { x = register.pay.x, z = 8 })
	end
	table.insert(nodes, exit)
	table.insert(nodes, entrance)
	table.insert(nodes, { x = entrance.x, z = 16 })
	table.insert(nodes, layout.outsideExit)
	table.insert(nodes, layout.outsideEntrance)
	table.insert(nodes, layout.officeDoor)
	table.insert(nodes, { x = middle, z = depth + 5 })

	for i, a in nodes do
		layout.links[i] = {}
		for j, b in nodes do
			if i ~= j and Layout.isClear(layout, a, b) then
				table.insert(layout.links[i], { to = j, cost = distance(a, b) })
			end
		end
	end
	return layout
end

-- Punctele vizibile dintr-un loc. Daca cineva a fost impins langa raft, scadem distanta ceruta.
local function visibleNodes(layout: Layout, from: Point): { number }
	for _, margin in { CLEARANCE, 0.4, 0 } do
		local found = {}
		for index, node in layout.nodes do
			if Layout.isClear(layout, from, node, margin) then
				table.insert(found, index)
			end
		end
		if #found > 0 then
			return found
		end
	end
	local best, bestDistance = 1, math.huge
	for index, node in layout.nodes do
		local d = distance(from, node)
		if d < bestDistance then
			best, bestDistance = index, d
		end
	end
	return { best }
end

-- Drumul de la un punct la altul, fara punctul de plecare. Cu rng, fiecare merge putin altfel.
function Layout.route(layout: Layout, from: Point, to: Point, rng: Rng?): { Point }
	if Layout.isClear(layout, from, to) then
		return { to }
	end

	local count = #layout.nodes
	local cost: { number }, previous: { number }, done: { boolean } = {}, {}, {}
	local goal: { [number]: number } = {}
	for index = 1, count do
		cost[index] = math.huge
		previous[index] = 0
		done[index] = false
	end
	for _, index in visibleNodes(layout, from) do
		cost[index] = distance(from, layout.nodes[index])
	end
	for _, index in visibleNodes(layout, to) do
		goal[index] = distance(layout.nodes[index], to)
	end

	local bestEnd, bestTotal = 0, math.huge
	while true do
		local current, currentCost = 0, math.huge
		for index = 1, count do
			if not done[index] and cost[index] < currentCost then
				current, currentCost = index, cost[index]
			end
		end
		if current == 0 or currentCost >= bestTotal then
			break
		end
		done[current] = true
		local tail = goal[current]
		if tail and currentCost + tail < bestTotal then
			bestEnd, bestTotal = current, currentCost + tail
		end
		for _, link in layout.links[current] do
			local nextCost = currentCost + link.cost
			if nextCost < cost[link.to] then
				cost[link.to] = nextCost
				previous[link.to] = current
			end
		end
	end

	local path: { Point } = { to }
	local walk = bestEnd
	while walk ~= 0 do
		table.insert(path, 1, layout.nodes[walk])
		walk = previous[walk]
	end

	if rng then
		local before = from
		for index = 1, #path - 1 do
			local node, after = path[index], path[index + 1]
			local moved = { x = node.x + (rng() - 0.5) * 5, z = node.z + (rng() - 0.5) * 5 }
			if Layout.isClear(layout, before, moved) and Layout.isClear(layout, moved, after) then
				path[index] = moved
			end
			before = path[index]
		end
	end
	return path
end

-- Numarul culoarului de langa un raft (0 = frigiderele din spate)
function Layout.aisleOf(layout: Layout, slot: Slot): number
	if slot.cold then
		return 0
	end
	local best, bestDistance = 0, math.huge
	for index, x in layout.aisles do
		local d = math.abs(x - slot.stand.x)
		if d < bestDistance then
			best, bestDistance = index, d
		end
	end
	return best
end

function Layout.contains(r: Rect, point: Point): boolean
	return point.x >= r.x0 and point.x <= r.x1 and point.z >= r.z0 and point.z <= r.z1
end

return Layout
