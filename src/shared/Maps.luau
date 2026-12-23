--!strict
-- Hartile. Nume inventate intentionat: marcile reale (Lidl, Kaufland, Cloud9) pot duce la
-- stergerea jocului de pe Roblox.
-- `plan` alege forma magazinului; planurile sunt in Shared/Layout.

export type Plan = "corner" | "market" | "mega"
export type Style = "fun" | "real" | "plain" -- vezi server/Systems/Looks
export type MapSpec = {
	id: string,
	ro: string,
	en: string,
	plan: Plan,
	style: Style,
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
		style = "plain",
		registers = 1,
		npcs = 10,
		listSize = 3,
		keeperSpeed = 12.5,
		accent = { 52, 92, 74 },
		floor = { 214, 206, 190 },
		wall = { 236, 231, 218 },
	},
	{
		id = "super",
		ro = "Sneakies",
		en = "Sneakies",
		plan = "market",
		style = "fun",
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
		style = "real",
		registers = 5,
		npcs = 30,
		listSize = 5,
		keeperSpeed = 17,
		accent = { 30, 84, 150 },
		floor = { 200, 203, 206 },
		wall = { 236, 237, 236 },
	},
}

local byId: { [string]: MapSpec } = {}
for _, map in list do
	byId[map.id] = map
end

return { list = list, byId = byId }
