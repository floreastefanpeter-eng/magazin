--!strict
-- Hartile. Nume inventate intentionat: marcile reale (Lidl, Kaufland, Cloud9) pot duce la
-- stergerea jocului de pe Roblox.
-- `plan` alege forma magazinului; planurile sunt in Shared/Layout.

export type Plan = "corner" | "market" | "mega"
export type MapSpec = {
	id: string,
	ro: string,
	en: string,
	plan: Plan,
	registers: number,
	npcs: number,
	listSize: number,
	keeperSpeed: number, -- shopkeeper-ul alearga mai repede in magazinele mari
	accent: { number },
	floor: { number },
	wall: { number },
}

local list: { MapSpec } = {
	{
		id = "colt",
		ro = "La Nea Gicu",
		en = "Corner Shop",
		plan = "corner",
		registers = 1,
		npcs = 10,
		listSize = 3,
		keeperSpeed = 12.5,
		accent = { 196, 62, 48 },
		floor = { 255, 244, 222 },
		wall = { 250, 226, 190 },
	},
	{
		id = "super",
		ro = "Sneakies",
		en = "Sneakies",
		plan = "market",
		registers = 3,
		npcs = 21,
		listSize = 4,
		keeperSpeed = 13.5,
		accent = { 38, 142, 92 },
		floor = { 236, 240, 234 },
		wall = { 240, 246, 236 },
	},
	{
		id = "hiper",
		ro = "Cloudies",
		en = "Cloudies",
		plan = "mega",
		registers = 5,
		npcs = 30,
		listSize = 5,
		keeperSpeed = 17,
		accent = { 52, 148, 240 },
		floor = { 232, 242, 252 },
		wall = { 214, 234, 252 },
	},
}

local byId: { [string]: MapSpec } = {}
for _, map in list do
	byId[map.id] = map
end

return { list = list, byId = byId }
