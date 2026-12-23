--!strict
-- Tinutele gata facute. NPC-urile si jucatorii trag din ACEEASI lista.

export type Color = { number }
export type Outfit = {
	id: string,
	skin: Color,
	top: Color,
	sleeves: "short" | "long",
	bottom: Color,
	shorts: boolean?,
	shoes: Color,
	hair: ("short" | "long" | "bun" | "none"),
	hairColor: Color,
	hat: ("cap" | "beanie" | "scarf" | "straw")?,
	hatColor: Color?,
	extras: { "glasses" | "moustache" | "beard" | "vest" | "backpack" | "apron" | "tie" }?,
	extraColor: Color?,
}

local LIGHT: Color = { 240, 205, 175 }
local WARM: Color = { 222, 178, 140 }
local TAN: Color = { 188, 138, 100 }
local BROWN: Color = { 130, 88, 62 }
local DARK: Color = { 92, 62, 46 }

local list: { Outfit } = {
	{ id = "bunica", skin = LIGHT, top = { 120, 70, 95 }, sleeves = "long", bottom = { 60, 55, 70 }, shoes = { 40, 35, 35 }, hair = "none", hairColor = { 220, 220, 220 }, hat = "scarf", hatColor = { 190, 60, 70 } },
	{ id = "nea_costel", skin = WARM, top = { 235, 235, 225 }, sleeves = "short", bottom = { 70, 80, 60 }, shoes = { 70, 50, 35 }, hair = "none", hairColor = { 90, 80, 70 }, hat = "cap", hatColor = { 40, 70, 130 }, extras = { "moustache" } },
	{ id = "student", skin = WARM, top = { 70, 110, 170 }, sleeves = "long", bottom = { 45, 55, 85 }, shoes = { 240, 240, 240 }, hair = "short", hairColor = { 60, 40, 30 }, extras = { "backpack", "glasses" }, extraColor = { 200, 90, 40 } },
	{ id = "corporatist", skin = LIGHT, top = { 235, 240, 250 }, sleeves = "long", bottom = { 40, 42, 50 }, shoes = { 30, 25, 25 }, hair = "short", hairColor = { 35, 30, 28 }, extras = { "tie" }, extraColor = { 160, 35, 45 } },
	{ id = "sportiv", skin = TAN, top = { 215, 50, 50 }, sleeves = "short", bottom = { 30, 30, 35 }, shorts = true, shoes = { 250, 250, 250 }, hair = "short", hairColor = { 25, 20, 20 } },
	{ id = "mama", skin = WARM, top = { 225, 190, 90 }, sleeves = "long", bottom = { 75, 95, 140 }, shoes = { 120, 80, 60 }, hair = "bun", hairColor = { 110, 65, 35 } },
	{ id = "rockerita", skin = LIGHT, top = { 30, 30, 32 }, sleeves = "long", bottom = { 35, 35, 45 }, shoes = { 20, 20, 20 }, hair = "long", hairColor = { 140, 40, 60 } },
	{ id = "muncitor", skin = TAN, top = { 90, 100, 110 }, sleeves = "long", bottom = { 60, 70, 95 }, shoes = { 110, 80, 45 }, hair = "short", hairColor = { 50, 40, 35 }, extras = { "vest" }, extraColor = { 250, 140, 30 } },
	{ id = "turist", skin = LIGHT, top = { 80, 170, 160 }, sleeves = "short", bottom = { 200, 180, 140 }, shorts = true, shoes = { 150, 110, 70 }, hair = "none", hairColor = { 200, 160, 90 }, hat = "straw", hatColor = { 230, 205, 140 }, extras = { "glasses" } },
	{ id = "bunic", skin = LIGHT, top = { 110, 95, 70 }, sleeves = "long", bottom = { 80, 75, 70 }, shoes = { 50, 40, 35 }, hair = "none", hairColor = { 225, 225, 225 }, hat = "cap", hatColor = { 90, 80, 65 }, extras = { "beard" } },
	{ id = "tocilar", skin = DARK, top = { 110, 160, 90 }, sleeves = "long", bottom = { 120, 105, 80 }, shoes = { 60, 45, 35 }, hair = "short", hairColor = { 20, 18, 18 }, extras = { "glasses" } },
	{ id = "iarna", skin = WARM, top = { 60, 90, 80 }, sleeves = "long", bottom = { 55, 55, 65 }, shoes = { 90, 60, 40 }, hair = "none", hairColor = { 80, 50, 35 }, hat = "beanie", hatColor = { 220, 220, 225 }, extras = { "beard" } },
	{ id = "bucatar", skin = BROWN, top = { 240, 240, 240 }, sleeves = "short", bottom = { 50, 50, 60 }, shoes = { 30, 30, 30 }, hair = "bun", hairColor = { 25, 20, 20 }, extras = { "apron" }, extraColor = { 70, 120, 90 } },
	{ id = "violet", skin = DARK, top = { 140, 90, 180 }, sleeves = "long", bottom = { 50, 45, 65 }, shoes = { 235, 235, 240 }, hair = "long", hairColor = { 25, 20, 25 } },
	{ id = "hanorac", skin = TAN, top = { 130, 135, 145 }, sleeves = "long", bottom = { 40, 45, 60 }, shoes = { 225, 70, 60 }, hair = "none", hairColor = { 40, 30, 25 }, hat = "beanie", hatColor = { 45, 45, 50 } },
	{ id = "gradinar", skin = BROWN, top = { 170, 110, 70 }, sleeves = "short", bottom = { 65, 85, 115 }, shoes = { 70, 60, 45 }, hair = "short", hairColor = { 40, 30, 28 }, hat = "straw", hatColor = { 210, 180, 110 } },
}

export type Uniform = { id: string, ro: string, en: string, price: number, outfit: Outfit }

local function uniform(id: string, ro: string, en: string, price: number, top: Color, extra: Color): Uniform
	return {
		id = id,
		ro = ro,
		en = en,
		price = price,
		outfit = {
			id = id,
			skin = WARM,
			top = top,
			sleeves = "short",
			bottom = { 45, 48, 58 },
			shoes = { 25, 25, 28 },
			hair = "none",
			hairColor = { 60, 45, 35 },
			hat = "cap",
			hatColor = extra,
			extras = { "apron" },
			extraColor = extra,
		},
	}
end

-- Uniformele shopkeeper-ului, cumparate cu lei din joc. Doar aspect, zero avantaj.
local uniforms: { Uniform } = {
	uniform("clasic", "Clasic", "Classic", 0, { 235, 235, 235 }, { 190, 45, 45 }),
	uniform("albastru", "Tura de noapte", "Night shift", 150, { 60, 80, 120 }, { 25, 35, 65 }),
	uniform("verde", "Raionul de legume", "Produce aisle", 250, { 215, 235, 205 }, { 50, 130, 65 }),
	uniform("neon", "Reflectorizant", "High-vis", 400, { 45, 45, 50 }, { 210, 245, 40 }),
	uniform("roz", "Cofetărie", "Pastry", 600, { 255, 235, 240 }, { 240, 120, 170 }),
	uniform("auriu", "Patronul", "The boss", 1500, { 30, 28, 30 }, { 230, 180, 50 }),
}

local uniformById: { [string]: Uniform } = {}
for _, item in uniforms do
	uniformById[item.id] = item
end

return { list = list, uniforms = uniforms, uniformById = uniformById }
