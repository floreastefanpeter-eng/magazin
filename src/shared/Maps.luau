--!strict
-- Hartile. Nume inventate intentionat: Lidl / Kaufland sunt marci reale si jocul poate fi sters.
-- Ca sa faci o harta noua, copiezi o intrare si schimbi numerele; magazinul se construieste singur.

export type MapSpec = {
	id: string,
	ro: string,
	en: string,
	rows: number, -- randuri de rafturi
	segments: number, -- rafturi pe rand, intre doua coridoare
	blocks: number, -- grupuri de rafturi pe adancime
	registers: number,
	npcs: number,
	listSize: number,
	accent: { number },
	floor: { number },
	wall: { number },
}

local list: { MapSpec } = {
	{
		id = "colt",
		ro = "La Nea Gicu",
		en = "Corner Shop",
		rows = 2,
		segments = 3,
		blocks = 1,
		registers = 1,
		npcs = 9,
		listSize = 3,
		accent = { 196, 62, 48 },
		floor = { 255, 244, 222 },
		wall = { 235, 222, 196 },
	},
	{
		id = "super",
		ro = "SuperCoș",
		en = "SuperBasket",
		rows = 4,
		segments = 3,
		blocks = 2,
		registers = 3,
		npcs = 18,
		listSize = 4,
		accent = { 38, 122, 84 },
		floor = { 214, 216, 214 },
		wall = { 240, 242, 238 },
	},
	{
		id = "hiper",
		ro = "HiperGigant",
		en = "HyperGiant",
		rows = 6,
		segments = 4,
		blocks = 2,
		registers = 5,
		npcs = 28,
		listSize = 5,
		accent = { 228, 128, 32 },
		floor = { 200, 204, 212 },
		wall = { 232, 236, 242 },
	},
}

local byId: { [string]: MapSpec } = {}
for _, map in list do
	byId[map.id] = map
end

return { list = list, byId = byId }
