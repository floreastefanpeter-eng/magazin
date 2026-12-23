--!strict
-- Planul magazinului, calculat din numerele hartii. Fara API Roblox: doar x/z in studs,
-- cu (0,0) in coltul din fata-stanga. z creste spre spatele magazinului.
-- Tot de aici vin si drumurile NPC-urilor (graf de vizibilitate + drumul cel mai scurt).

local Maps = require("./Maps")
local Products = require("./Products")

export type Point = { x: number, z: number }
export type Rect = { x0: number, z0: number, x1: number, z1: number }
-- Zona pe care o aude shopkeeper-ul: "Aisle 2", "Toys", "Storage"...
export type Zone = { id: string, number: number? }
export type Display = "shelf" | "fridge" | "table"
export type Slot = {
	id: number,
	productId: string,
	display: Display,
	zone: Zone,
	face: Point, -- mijlocul fetei raftului
	normal: Point, -- incotro se uita raftul
	stand: Point, -- unde sta clientul
	width: number,
}
-- normal exista doar la rafturile lipite de perete
export type Shelf = { rect: Rect, display: Display, tint: number, normal: Point? }
export type Register = { id: number, counter: Rect, pay: Point }
export type Cabin = { id: number, rect: Rect, inside: Point, front: Point }
export type Sign = { at: Point, zone: Zone, tint: number }
export type Runner = { rect: Rect, tint: number }
export type PropKind =
	"arcade"
	| "crate"
	| "oven"
	| "raccoon"
	| "mannequin"
	| "ballbin"
	| "demo"
	| "service"
	| "pallet"
	| "carts"
	| "beach"
	| "freezer"
	| "newsstand"
	| "impulse"
	| "pyramid"
	| "selfcheck"
	| "snackbar"
	| "snack"
	| "flowers"
	| "forklift"
	| "photobooth"
	| "playhouse"
	| "bikes"
	| "rack"
	| "shoebench"
	| "tvs"
	| "drop"
	| "carousel"
	| "icecart"
	| "duckpond"
	| "photoboard"
	| "hopscotch"
	| "planter"
	| "candy"
	| "hero"
	| "veg"
	| "bargain"
	| "cardrack"
	| "waiting"
	| "vending"
	| "atm"
	| "backshelf"
	| "bottles"
export type Prop = { kind: PropKind, rect: Rect, solid: boolean, item: string? }
export type Layout = {
	spec: Maps.MapSpec,
	width: number,
	depth: number,
	shelves: { Shelf },
	fridges: { Rect },
	walls: { Rect },
	partitions: { Rect }, -- peretii dinauntru: depozitul, cabinele
	obstacles: { Rect },
	slots: { Slot },
	registers: { Register },
	cabins: { Cabin },
	endcaps: { Rect }, -- podiumurile de la capatul rafturilor
	attractions: { Rect }, -- coltul de joaca de langa intrare
	props: { Prop },
	signs: { Sign },
	runners: { Runner },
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
local SHELVES_START = 31 -- pana aici, toate magazinele au la fel: usi, case, coltul de joaca
local STAND = 2.6
local WALL_SHELF = 2.5
local FRIDGE_DEPTH = 3
local DOOR_HALF = 4
local OFFICE_DOOR_HALF = 3
local OFFICE_DEPTH = 14
local CLEARANCE = 1.4
local ENDCAP = 2.6
local ATTRACTION = 5
local MAX_ATTRACTIONS = 5

local Layout = {
	DOOR_HALF = DOOR_HALF,
	OFFICE_DOOR_HALF = OFFICE_DOOR_HALF,
	OUTSIDE_Z = -8, -- NPC-urile dispar si apar in afara, nu in fata camerei
	SEGMENT = SEGMENT,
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

-- Ce umple un plan. Planul pune rafturi si puncte de trecere; restul e comun.
type Draft = {
	width: number,
	depth: number,
	shelves: { Shelf },
	fridges: { Rect },
	partitions: { Rect },
	cabins: { Cabin },
	endcaps: { Rect },
	props: { Prop },
	signs: { Sign },
	runners: { Runner },
	nodes: { Point },
	addSlot: (section: Products.Section, display: Display, zone: Zone, face: Point, normal: Point) -> (),
}

-- Raft cu doua fete, pe adancime (clientii stau la stanga si la dreapta lui)
local function shelfZ(
	draft: Draft,
	x: number,
	z: number,
	segments: number,
	section: Products.Section,
	tint: number,
	left: Zone,
	right: Zone
)
	table.insert(draft.shelves, {
		rect = rect(x, z, x + SHELF, z + segments * SEGMENT),
		display = "shelf" :: Display,
		tint = tint,
	})
	for segment = 1, segments do
		local middle = z + (segment - 0.5) * SEGMENT
		draft.addSlot(section, "shelf", left, { x = x, z = middle }, { x = -1, z = 0 })
		draft.addSlot(section, "shelf", right, { x = x + SHELF, z = middle }, { x = 1, z = 0 })
	end
end

-- Raft cu doua fete, de-a latul magazinului
local function shelfX(
	draft: Draft,
	x: number,
	z: number,
	segments: number,
	section: Products.Section,
	tint: number,
	zone: Zone
)
	table.insert(draft.shelves, {
		rect = rect(x, z, x + segments * SEGMENT, z + SHELF),
		display = "shelf" :: Display,
		tint = tint,
	})
	for segment = 1, segments do
		local middle = x + (segment - 0.5) * SEGMENT
		draft.addSlot(section, "shelf", zone, { x = middle, z = z }, { x = 0, z = -1 })
		draft.addSlot(section, "shelf", zone, { x = middle, z = z + SHELF }, { x = 0, z = 1 })
	end
end

-- Raft lipit de peretele din stanga (side = 1) sau din dreapta (side = -1)
local function wallShelf(
	draft: Draft,
	side: number,
	z: number,
	segments: number,
	section: Products.Section,
	tint: number,
	zone: Zone
)
	local x0 = if side > 0 then 0 else draft.width - WALL_SHELF
	table.insert(draft.shelves, {
		rect = rect(x0, z, x0 + WALL_SHELF, z + segments * SEGMENT),
		display = "shelf" :: Display,
		tint = tint,
		normal = { x = side, z = 0 },
	})
	for segment = 1, segments do
		local face = { x = if side > 0 then WALL_SHELF else x0, z = z + (segment - 0.5) * SEGMENT }
		draft.addSlot(section, "shelf", zone, face, { x = side, z = 0 })
	end
end

-- Masa joasa, ca la piata, cu produse pe ambele laturi
local function standTable(
	draft: Draft,
	x: number,
	z: number,
	section: Products.Section,
	tint: number,
	zone: Zone
)
	table.insert(draft.shelves, {
		rect = rect(x, z, x + 4.5, z + SEGMENT),
		display = "table" :: Display,
		tint = tint,
	})
	draft.addSlot(section, "table", zone, { x = x, z = z + SEGMENT / 2 }, { x = -1, z = 0 })
	draft.addSlot(section, "table", zone, { x = x + 4.5, z = z + SEGMENT / 2 }, { x = 1, z = 0 })
end

local function endcap(draft: Draft, x: number, z: number)
	table.insert(draft.endcaps, rect(x + 0.7, z - ENDCAP - 0.2, x + SHELF - 0.7, z - 0.2))
end

local function prop(draft: Draft, kind: PropKind, area: Rect, solid: boolean, item: string?)
	table.insert(draft.props, { kind = kind, rect = area, solid = solid, item = item })
end

-- Puncte de trecere la fiecare intersectie; cele care pica in rafturi sunt scoase mai tarziu
local function crossings(draft: Draft, xs: { number }, zs: { number })
	for _, x in xs do
		for _, z in zs do
			table.insert(draft.nodes, { x = x, z = z })
		end
	end
end

-- Frigidere pe peretele din spate, cu loc liber la usa biroului
local function backFridges(draft: Draft, from: number)
	local middle = draft.width / 2
	local x = from
	while x + SEGMENT <= draft.width - 1 do
		local beforeDoor = x + SEGMENT <= middle - OFFICE_DOOR_HALF - 1
		local afterDoor = x >= middle + OFFICE_DOOR_HALF + 1
		if beforeDoor or afterDoor then
			local z = draft.depth - FRIDGE_DEPTH
			table.insert(draft.fridges, rect(x, z, x + SEGMENT, draft.depth))
			draft.addSlot(
				"cold",
				"fridge",
				{ id = "fridge" },
				{ x = x + SEGMENT / 2, z = z },
				{ x = 0, z = -1 }
			)
			x += SEGMENT
		else
			x = if x < middle then middle + OFFICE_DOOR_HALF + 1 else x + 1
		end
	end
end

-- Culoarele clasice, unul langa altul
local function groceryRows(draft: Draft, rows: number, segments: number, blocks: number)
	local lanes: { number } = {}
	for index = 1, rows + 1 do
		table.insert(lanes, (index - 1) * (AISLE + SHELF) + AISLE / 2)
	end
	local corridors = { SHELVES_START - CORRIDOR / 2 }
	for block = 1, blocks do
		local z = SHELVES_START + (block - 1) * (segments * SEGMENT + CORRIDOR)
		local finish = z + segments * SEGMENT
		for row = 1, rows do
			local x = row * AISLE + (row - 1) * SHELF
			shelfZ(
				draft,
				x,
				z,
				segments,
				"dry",
				row,
				{ id = "aisle", number = row },
				{ id = "aisle", number = row + 1 }
			)
			endcap(draft, x, z)
		end
		for index, x in lanes do
			table.insert(
				draft.signs,
				{ at = { x = x, z = z + 1 }, zone = { id = "aisle", number = index }, tint = index }
			)
			table.insert(draft.runners, { rect = rect(x - 4, z, x + 4, finish), tint = index })
		end
		table.insert(corridors, finish + CORRIDOR / 2 - 1.5)
	end
	crossings(draft, lanes, corridors)
end

local PLANS: { [Maps.Plan]: { width: number, depth: number, fill: (draft: Draft) -> () } } = {
	-- Magazin de cartier: rafturi puse care cum, colturi oarbe si un depozit in spate
	corner = {
		width = 46,
		depth = 74,
		fill = function(draft)
			local first: Zone, second: Zone, third: Zone =
				{ id = "aisle", number = 1 }, { id = "aisle", number = 2 }, { id = "aisle", number = 3 }
			local storage: Zone = { id = "storage" }
			wallShelf(draft, 1, 31, 3, "dry", 1, first)
			shelfX(draft, 9, 33, 2, "dry", 2, second)
			shelfX(draft, 10, 46, 2, "dry", 4, second)
			shelfZ(draft, 31, 32, 2, "dry", 5, second, third)
			shelfZ(draft, 31, 54, 1, "bakery", 7, second, third)
			wallShelf(draft, -1, 31, 3, "dry", 3, third)
			wallShelf(draft, 1, 62, 1, "dry", 6, storage)
			endcap(draft, 31, 32)
			backFridges(draft, 27)

			-- depozitul: fara camera de supraveghere, cu lazi inalte dupa care te poti ascunde
			table.insert(draft.partitions, rect(0, 59.5, 6, 60.5))
			table.insert(draft.partitions, rect(11.5, 59.5, 18, 60.5))
			table.insert(draft.partitions, rect(17, 60.5, 18, 74))
			prop(draft, "freezer", rect(16.5, 0.8, 23, 3.6), true)
			prop(draft, "newsstand", rect(26, 0.5, 30, 2.2), true)
			-- mijlocul magazinului, intre casa si intrare
			prop(draft, "backshelf", rect(0, 9.5, 1.4, 19.5), true)
			prop(draft, "drop", rect(14.5, 9.5, 18, 13), true, "apa")
			prop(draft, "drop", rect(33, 9, 36, 12), true, "hartie")
			prop(draft, "bottles", rect(0.1, 23.4, 2.3, 27.4), true)
			prop(draft, "bottles", rect(43.7, 20.4, 45.9, 24.4), true)
			prop(draft, "veg", rect(22, 8.5, 31, 11.7), true)
			prop(draft, "bargain", rect(15, 17, 20.5, 20.6), true)
			prop(draft, "cardrack", rect(24.6, 16.4, 26.6, 18.4), true)
			prop(draft, "waiting", rect(30.5, 16.5, 34.8, 19), true)
			prop(draft, "vending", rect(43.4, 8.5, 46, 12.5), true)
			prop(draft, "atm", rect(44, 15.5, 46, 18), true)
			prop(draft, "bottles", rect(18.1, 62, 20.4, 66), true)
			prop(draft, "crate", rect(12.5, 61.5, 16, 65), true)
			prop(draft, "crate", rect(12, 69.5, 16, 73), true)

			table.insert(draft.signs, { at = { x = 6, z = 31 }, zone = first, tint = 1 })
			table.insert(draft.signs, { at = { x = 18, z = 41.5 }, zone = second, tint = 4 })
			table.insert(draft.signs, { at = { x = 39.2, z = 31 }, zone = third, tint = 5 })
			table.insert(draft.signs, { at = { x = 8.7, z = 58.8 }, zone = storage, tint = 6 })
			table.insert(draft.runners, { rect = rect(3, 38.5, 30, 45), tint = 4 })
			table.insert(draft.runners, { rect = rect(35.5, 31, 43, 63), tint = 5 })
			crossings(draft, { 5.75, 17, 28.3, 39.2 }, { 25.5, 29.6, 41.5, 52, 55.5, 66, 68 })
			crossings(draft, { 8.75 }, { 55.5, 60, 64, 67.4 })
		end,
	},

	-- Supermarketul clasic, plus o piata de fructe si o brutarie in dreapta
	market = {
		width = 95,
		depth = 101,
		fill = function(draft)
			local produce: Zone, bakery: Zone = { id = "produce" }, { id = "bakery" }
			groceryRows(draft, 4, 3, 2)
			wallShelf(draft, 1, 31, 3, "dry", 1, { id = "aisle", number = 1 })
			wallShelf(draft, 1, 66, 3, "dry", 3, { id = "aisle", number = 1 })
			-- balciul din fata
			prop(draft, "hopscotch", rect(31, 9.5, 34.4, 21.5), false)
			prop(draft, "carousel", rect(38, 11.4, 47, 20.4), true)
			prop(draft, "icecart", rect(51.5, 11.4, 56.5, 14.4), true)
			prop(draft, "photoboard", rect(51.5, 18.6, 56.5, 20), true)
			prop(draft, "duckpond", rect(60.5, 11, 66.9, 17.4), true)
			prop(draft, "pyramid", rect(71.2, 11.2, 75.6, 15.6), true)
			prop(draft, "hero", rect(79.6, 11.4, 83, 14.8), true, "tort")
			prop(draft, "planter", rect(75.4, 20.4, 78.6, 23.6), true)
			-- insulele de pe culoarul mare
			prop(draft, "planter", rect(66, 32, 69.2, 35.2), true)
			prop(draft, "candy", rect(66, 47, 69.2, 50.2), true)
			prop(draft, "hero", rect(66, 61.6, 69.2, 64.8), true, "pepene")
			prop(draft, "planter", rect(66, 73, 69.2, 76.2), true)
			prop(draft, "candy", rect(66, 86, 69.2, 89.2), true)
			for index, z in { 33, 45, 57 } do
				standTable(draft, 75, z, "produce", index * 2, produce)
				standTable(draft, 86, z, "produce", index * 2 + 1, produce)
			end
			standTable(draft, 75.5, 73, "bakery", 2, bakery)
			standTable(draft, 75.5, 84, "bakery", 7, bakery)
			wallShelf(draft, -1, 70, 2, "bakery", 2, bakery)
			prop(draft, "oven", rect(91.5, 87, 95, 93), true)
			prop(draft, "raccoon", rect(66, 24.4, 69, 27.4), true)
			backFridges(draft, 1)
			table.insert(draft.signs, { at = { x = 82.7, z = 32 }, zone = produce, tint = 4 })
			table.insert(draft.signs, { at = { x = 85.5, z = 71 }, zone = bakery, tint = 2 })
			table.insert(draft.runners, { rect = rect(72.5, 31, 94.5, 66.5), tint = 4 })
			table.insert(draft.runners, { rect = rect(72.5, 69, 91.5, 94), tint = 2 })
			crossings(draft, { 64.3, 67.5, 70.9, 82.75, 92.8, 86.5 }, { 22, 29.5, 43, 55, 68, 82.5, 95 })
		end,
	},

	-- Hipermarket: alimente in stanga, raioane mari in dreapta, cabine de proba
	mega = {
		width = 125,
		depth = 117,
		fill = function(draft)
			local toys: Zone, tech: Zone, clothes: Zone = { id = "toys" }, { id = "tech" }, { id = "clothes" }
			groceryRows(draft, 4, 4, 2)
			wallShelf(draft, 1, 31, 4, "dry", 1, { id = "aisle", number = 1 })
			wallShelf(draft, 1, 74, 4, "dry", 1, { id = "aisle", number = 1 })

			-- zona din fata
			prop(draft, "selfcheck", rect(52.6, 9.6, 55, 12), true, "left")
			prop(draft, "selfcheck", rect(52.6, 17, 55, 19.4), true, "left")
			prop(draft, "selfcheck", rect(60.4, 9.6, 62.8, 12), true, "right")
			prop(draft, "selfcheck", rect(60.4, 17, 62.8, 19.4), true, "right")
			prop(draft, "drop", rect(67.6, 11.4, 71.4, 15.2), true, "hartie")
			prop(draft, "drop", rect(67.6, 18.6, 71.4, 22.4), true, "suc")
			prop(draft, "snackbar", rect(78, 11.6, 88, 13.8), true)
			prop(draft, "snack", rect(77.5, 17.4, 82.3, 22.2), true)
			prop(draft, "snack", rect(85, 17.4, 89.8, 22.2), true)
			prop(draft, "pyramid", rect(93.6, 8.6, 98, 13), true)
			prop(draft, "forklift", rect(94.4, 17, 97.6, 22.6), true)
			prop(draft, "flowers", rect(102.4, 9, 110.4, 12), true)
			prop(draft, "photobooth", rect(103.4, 17, 108.4, 21.6), true)
			-- paletii de pe culoarul mare
			for index, z in { 33, 46, 59, 72, 86, 100 } do
				local goods = { "pufuleti", "detergent", "conserva", "minge", "cafea", "apa" }
				prop(draft, "drop", rect(69.2, z, 72.8, z + 3.6), true, goods[index])
			end
			prop(draft, "playhouse", rect(108, 32, 114.6, 36.4), true)
			prop(draft, "bikes", rect(107.8, 49, 115.8, 52.4), true)
			prop(draft, "tvs", rect(100, 73, 112, 75), true)
			prop(draft, "rack", rect(99.8, 89.6, 103.8, 93.6), true)
			prop(draft, "rack", rect(99.8, 97.4, 103.8, 101.4), true)
			prop(draft, "rack", rect(108, 90.2, 112, 94), true)
			prop(draft, "shoebench", rect(108, 84.6, 112.4, 87.4), true)
			prop(draft, "shoebench", rect(108, 97.4, 112.4, 100.2), true)

			shelfX(draft, 78, 34, 3, "toys", 7, toys)
			shelfX(draft, 78, 47, 3, "toys", 3, toys)
			wallShelf(draft, -1, 32, 3, "toys", 2, toys)
			prop(draft, "ballbin", rect(109.5, 39.5, 114.5, 44.5), true)

			shelfX(draft, 78, 60, 2, "tech", 6, tech)
			shelfX(draft, 78, 72, 2, "tech", 5, tech)
			wallShelf(draft, -1, 60, 2, "tech", 6, tech)
			prop(draft, "demo", rect(101, 64, 111, 67.5), true)

			for index, x in { 78, 89 } do
				standTable(draft, x, 85, "clothes", index * 2, clothes)
				standTable(draft, x, 98, "clothes", index * 2 + 1, clothes)
			end
			prop(draft, "service", rect(52, 1, 68, 4), true)
			prop(draft, "pallet", rect(72, 2.4, 76.5, 6.9), true)
			prop(draft, "beach", rect(79.5, 1.6, 89.5, 7.6), true)
			prop(draft, "carts", rect(92.5, 0.8, 104.5, 3.6), true)
			prop(draft, "mannequin", rect(101, 86, 103, 88), true)
			prop(draft, "mannequin", rect(101, 102, 103, 104), true)

			for index = 1, 3 do
				local z = 84 + (index - 1) * 7
				table.insert(draft.partitions, rect(118.5, z - 0.2, 125, z + 0.2))
				table.insert(draft.cabins, {
					id = index,
					rect = rect(118.5, z + 0.2, 125, z + 6.8),
					inside = { x = 122.2, z = z + 3.5 },
					front = { x = 114.5, z = z + 3.5 },
				})
			end
			table.insert(draft.partitions, rect(118.5, 104.8, 125, 105.2))
			backFridges(draft, 1)

			table.insert(draft.signs, { at = { x = 90, z = 32.5 }, zone = toys, tint = 7 })
			table.insert(draft.signs, { at = { x = 90, z = 58.5 }, zone = tech, tint = 6 })
			table.insert(draft.signs, { at = { x = 88, z = 83 }, zone = clothes, tint = 3 })
			table.insert(draft.runners, { rect = rect(73, 31, 124, 56.5), tint = 7 })
			table.insert(draft.runners, { rect = rect(73, 58, 124, 79), tint = 6 })
			table.insert(draft.runners, { rect = rect(73, 82, 118, 108.5), tint = 3 })
			crossings(
				draft,
				{ 67.5, 74.5, 85.7, 98, 106, 118 },
				{ 25.5, 30, 42.5, 55.5, 68, 81, 95.5, 109.5 }
			)
			for _, cabin in draft.cabins do
				table.insert(draft.nodes, cabin.front)
				table.insert(draft.nodes, cabin.inside)
			end
		end,
	},
}

function Layout.build(spec: Maps.MapSpec, rng: Rng): Layout
	local plan = PLANS[spec.plan]
	local width, depth = plan.width, plan.depth

	-- fiecare raion isi amesteca produsele la inceputul rundei
	local pools: { [string]: { string } } = {}
	for _, product in Products.list do
		local pool = pools[product.section] or {}
		pools[product.section] = pool
		table.insert(pool, product.id)
	end
	local used: { [string]: number } = {}
	for section, pool in pools do
		pools[section] = Layout.shuffle(pool, rng)
		used[section] = 0
	end

	local slots: { Slot } = {}
	local draft: Draft = {
		width = width,
		depth = depth,
		shelves = {},
		fridges = {},
		partitions = {},
		cabins = {},
		endcaps = {},
		props = {},
		signs = {},
		runners = {},
		nodes = {},
		addSlot = function(section, display, zone, face, normal)
			used[section] += 1
			local pool = pools[section]
			table.insert(slots, {
				id = #slots + 1,
				productId = pool[(used[section] - 1) % #pool + 1],
				display = display,
				zone = zone,
				face = face,
				normal = normal,
				stand = { x = face.x + normal.x * STAND, z = face.z + normal.z * STAND },
				width = SEGMENT,
			})
		end,
	}
	plan.fill(draft)

	local registers: { Register } = {}
	for index = 1, spec.registers do
		local x0 = 5 + (index - 1) * 9
		table.insert(registers, {
			id = index,
			counter = rect(x0, 12, x0 + 3, 20),
			pay = { x = x0 + 5, z = 16 },
		})
	end

	-- dulciurile de la casa; in Corner Shop acolo sta placuta pisicii
	if spec.style ~= "plain" then
		for _, register in registers do
			local r = register.counter
			prop(draft, "impulse", rect(r.x0 + 0.2, r.z1 + 0.1, r.x1 - 0.2, r.z1 + 1.5), true)
		end
	end

	-- atractiile incap intre ultima casa si intrare
	local attractions: { Rect } = {}
	local free0, free1 = 5 + (spec.registers - 1) * 9 + 3 + 8, width - 13
	local fits = math.clamp(math.floor((free1 - free0 + 2) / (ATTRACTION + 2)), 1, MAX_ATTRACTIONS)
	local gap = (free1 - free0 - fits * ATTRACTION) / (fits + 1)
	-- colt de joaca are doar magazinul vesel
	for index = 1, if spec.style == "fun" then fits else 0 do
		local x0 = free0 + index * gap + (index - 1) * ATTRACTION
		table.insert(attractions, rect(x0, 2.2, x0 + ATTRACTION, 2.2 + ATTRACTION))
	end

	local middle = width / 2
	local exit, entrance = { x = 8, z = 4 }, { x = width - 8, z = 4 }
	local walls = {
		rect(-1, -1, exit.x - DOOR_HALF, 0),
		rect(exit.x + DOOR_HALF, -1, entrance.x - DOOR_HALF, 0),
		rect(entrance.x + DOOR_HALF, -1, width + 1, 0),
		rect(-1, 0, 0, depth + 1),
		rect(width, 0, width + 1, depth + 1),
		rect(0, depth, middle - OFFICE_DOOR_HALF, depth + 1),
		rect(middle + OFFICE_DOOR_HALF, depth, width, depth + 1),
	}

	local obstacles: { Rect } = {}
	for _, group in { draft.fridges, walls, draft.partitions, draft.endcaps, attractions } do
		for _, item in group do
			table.insert(obstacles, item)
		end
	end
	for _, shelf in draft.shelves do
		table.insert(obstacles, shelf.rect)
	end
	for _, register in registers do
		table.insert(obstacles, register.counter)
	end
	for _, item in draft.props do
		if item.solid then
			table.insert(obstacles, item.rect)
		end
	end

	local layout: Layout = {
		spec = spec,
		width = width,
		depth = depth,
		shelves = draft.shelves,
		fridges = draft.fridges,
		walls = walls,
		partitions = draft.partitions,
		obstacles = obstacles,
		slots = slots,
		registers = registers,
		cabins = draft.cabins,
		endcaps = draft.endcaps,
		attractions = attractions,
		props = draft.props,
		signs = draft.signs,
		runners = draft.runners,
		exit = exit,
		entrance = entrance,
		outsideExit = { x = exit.x, z = Layout.OUTSIDE_Z },
		outsideEntrance = { x = entrance.x, z = Layout.OUTSIDE_Z },
		officeDoor = { x = middle, z = depth - 4 },
		office = rect(middle - 9, depth + 1, middle + 9, depth + 1 + OFFICE_DEPTH),
		nodes = {},
		links = {},
	}

	local wanted = draft.nodes
	for _, register in registers do
		table.insert(wanted, { x = register.pay.x, z = 22 })
		table.insert(wanted, register.pay)
		table.insert(wanted, { x = register.pay.x, z = 8 })
	end
	for _, point in
		{
			exit,
			entrance,
			{ x = entrance.x, z = 16 },
			{ x = entrance.x, z = 25.5 },
			layout.outsideExit,
			layout.outsideEntrance,
			layout.officeDoor,
			{ x = middle, z = depth + 5 },
		}
	do
		table.insert(wanted, point)
	end
	-- un punct bun are loc de trecere in jur (altfel e in raft sau prea lipit de el)
	local nodes = layout.nodes
	for _, point in wanted do
		if Layout.isClear(layout, point, point) then
			table.insert(nodes, point)
		end
	end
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

-- E bucata asta din peretele drept ocupata de cabine?
function Layout.byCabins(layout: Layout, z: number, margin: number): boolean
	for _, cabin in layout.cabins do
		if z > cabin.rect.z0 - margin and z < cabin.rect.z1 + margin then
			return true
		end
	end
	return false
end

function Layout.contains(r: Rect, point: Point): boolean
	return point.x >= r.x0 and point.x <= r.x1 and point.z >= r.z0 and point.z <= r.z1
end

return Layout
