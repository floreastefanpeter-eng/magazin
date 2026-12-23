--!strict
-- Modelele 3D ale produselor. UN singur model pentru fiecare produs: acelasi apare pe raft,
-- in cos, pe jos cand il scoate matura si rotindu-se pe lista hotului.
-- Sunt facute din piese (cutii, cilindri, sfere, pene), deci nu cer niciun fisier incarcat.
--
-- Coordonate: x stanga-dreapta, y in sus de la baza (0 = raftul), z adancime.
-- Fata produsului (ce vede clientul) e spre -z. Un produs incape in 1.4 x 1.3 x 1.2 studs.

export type Color = { number }
type Kind = "box" | "tube" | "tubeX" | "tubeZ" | "egg" | "wedge"
export type Piece = {
	kind: Kind,
	at: { number }, -- centrul piesei
	size: { number }, -- la tuburi: { diametru, lungime }
	color: Color,
	turn: { number }?, -- rotatie in grade { x, y, z }
	glass: number?, -- transparenta
	shiny: boolean?,
}

local WHITE: Color = { 255, 255, 255 }
local CREAM: Color = { 255, 243, 214 }
local BLACK: Color = { 32, 32, 38 }
local RED: Color = { 232, 48, 56 }
local GREEN: Color = { 62, 176, 74 }
local YELLOW: Color = { 255, 210, 40 }
local ORANGE: Color = { 255, 138, 30 }
local BLUE: Color = { 38, 120, 230 }
local PINK: Color = { 255, 130, 180 }
local BROWN: Color = { 122, 72, 40 }

local function box(at: { number }, size: { number }, color: Color, turn: { number }?): Piece
	return { kind = "box", at = at, size = size, color = color, turn = turn }
end
local function tube(at: { number }, diameter: number, length: number, color: Color): Piece
	return { kind = "tube", at = at, size = { diameter, length }, color = color }
end
-- disc / cilindru cu capatul spre client
local function disc(at: { number }, diameter: number, length: number, color: Color): Piece
	return { kind = "tubeZ", at = at, size = { diameter, length }, color = color }
end
local function log(at: { number }, diameter: number, length: number, color: Color): Piece
	return { kind = "tubeX", at = at, size = { diameter, length }, color = color }
end
local function egg(at: { number }, size: { number }, color: Color, turn: { number }?): Piece
	return { kind = "egg", at = at, size = size, color = color, turn = turn }
end
local function wedge(at: { number }, size: { number }, color: Color, turn: { number }?): Piece
	return { kind = "wedge", at = at, size = size, color = color, turn = turn }
end
local function glass(piece: Piece, amount: number): Piece
	piece.glass = amount
	return piece
end
local function shiny(piece: Piece): Piece
	piece.shiny = true
	return piece
end

local pieces: { [string]: { Piece } } = {
	paine = {
		egg({ 0, 0.36, 0 }, { 1.4, 0.72, 0.84 }, { 214, 138, 58 }),
		egg({ 0, 0.2, 0 }, { 1.3, 0.4, 0.8 }, { 186, 110, 44 }),
		egg({ -0.36, 0.58, -0.12 }, { 0.12, 0.2, 0.5 }, { 255, 226, 160 }, { 0, 30, 0 }),
		egg({ 0, 0.65, -0.12 }, { 0.13, 0.2, 0.56 }, { 255, 226, 160 }, { 0, 30, 0 }),
		egg({ 0.36, 0.58, -0.12 }, { 0.12, 0.2, 0.5 }, { 255, 226, 160 }, { 0, 30, 0 }),
	},
	ulei = {
		glass(tube({ 0, 0.4, 0 }, 0.62, 0.8, { 255, 206, 40 }), 0.15),
		glass(egg({ 0, 0.8, 0 }, { 0.62, 0.5, 0.62 }, { 255, 206, 40 }), 0.15),
		tube({ 0, 1.06, 0 }, 0.22, 0.16, { 255, 206, 40 }),
		tube({ 0, 1.18, 0 }, 0.28, 0.14, GREEN),
		tube({ 0, 0.4, 0 }, 0.65, 0.42, WHITE),
		disc({ 0, 0.4, -0.33 }, 0.38, 0.05, ORANGE),
		disc({ 0, 0.4, -0.36 }, 0.18, 0.05, BROWN),
	},
	malai = {
		box({ 0, 0.5, 0 }, { 0.92, 0.95, 0.5 }, YELLOW),
		box({ 0, 1.04, 0 }, { 0.92, 0.16, 0.14 }, { 230, 60, 50 }),
		box({ 0, 0.08, 0 }, { 0.96, 0.14, 0.54 }, { 230, 60, 50 }),
		egg({ 0, 0.55, -0.26 }, { 0.3, 0.62, 0.2 }, { 255, 170, 20 }),
		egg({ -0.15, 0.42, -0.27 }, { 0.17, 0.46, 0.16 }, GREEN, { 0, 0, 22 }),
		egg({ 0.15, 0.42, -0.27 }, { 0.17, 0.46, 0.16 }, GREEN, { 0, 0, -22 }),
	},
	zacusca = {
		tube({ 0, 0.4, 0 }, 0.8, 0.8, { 222, 84, 36 }),
		glass(tube({ 0, 0.44, 0 }, 0.86, 0.86, { 235, 245, 255 }), 0.7),
		tube({ 0, 0.94, 0 }, 0.88, 0.18, RED),
		tube({ 0, 1.04, 0 }, 0.7, 0.05, WHITE),
		box({ 0, 0.42, -0.4 }, { 0.52, 0.48, 0.1 }, CREAM),
		egg({ 0, 0.38, -0.46 }, { 0.24, 0.34, 0.1 }, { 112, 44, 140 }),
		box({ 0, 0.57, -0.46 }, { 0.16, 0.07, 0.08 }, GREEN),
	},
	cafea = {
		box({ 0, 0.5, 0 }, { 0.85, 1, 0.5 }, { 88, 46, 26 }),
		box({ 0, 1.05, 0 }, { 0.85, 0.16, 0.12 }, { 232, 184, 70 }),
		box({ 0, 0.86, 0 }, { 0.87, 0.08, 0.52 }, { 232, 184, 70 }),
		tube({ -0.04, 0.42, -0.26 }, 0.42, 0.34, WHITE),
		tube({ -0.04, 0.58, -0.26 }, 0.34, 0.05, { 70, 36, 20 }),
		disc({ 0.22, 0.42, -0.3 }, 0.2, 0.08, WHITE),
	},
	pufuleti = {
		box({ 0, 0.6, 0 }, { 0.92, 0.98, 0.34 }, ORANGE),
		egg({ 0, 0.6, 0 }, { 0.9, 1, 0.62 }, { 255, 150, 44 }),
		box({ 0, 1.13, 0 }, { 0.98, 0.16, 0.14 }, RED),
		box({ 0, 0.08, 0 }, { 0.98, 0.16, 0.14 }, RED),
		egg({ -0.17, 0.56, -0.3 }, { 0.42, 0.2, 0.18 }, { 255, 232, 120 }, { 0, 0, 30 }),
		egg({ 0.17, 0.68, -0.29 }, { 0.42, 0.2, 0.18 }, { 255, 232, 120 }, { 0, 0, -35 }),
		egg({ 0.07, 0.4, -0.29 }, { 0.42, 0.2, 0.18 }, { 255, 232, 120 }, { 0, 0, 10 }),
	},
	ciocolata = {
		box({ 0, 0.36, 0 }, { 0.92, 0.72, 0.24 }, { 128, 52, 190 }),
		box({ 0, 0.75, 0 }, { 0.88, 0.12, 0.2 }, { 225, 228, 235 }),
		box({ 0, 0.98, 0.02 }, { 0.8, 0.44, 0.14 }, { 104, 56, 30 }),
		box({ -0.2, 0.98, -0.07 }, { 0.32, 0.32, 0.08 }, { 134, 76, 42 }),
		box({ 0.2, 0.98, -0.07 }, { 0.32, 0.32, 0.08 }, { 134, 76, 42 }),
		box({ 0, 0.38, -0.13 }, { 0.92, 0.22, 0.04 }, YELLOW),
	},
	napolitane = {
		box({ 0, 0.1, 0 }, { 1.25, 0.2, 0.7 }, { 226, 166, 92 }),
		box({ 0, 0.25, 0 }, { 1.2, 0.12, 0.66 }, { 92, 50, 28 }),
		box({ 0, 0.4, 0 }, { 1.25, 0.2, 0.7 }, { 226, 166, 92 }),
		box({ 0, 0.55, 0 }, { 1.2, 0.12, 0.66 }, PINK),
		box({ 0, 0.7, 0 }, { 1.25, 0.2, 0.7 }, { 226, 166, 92 }),
		box({ 0, 0.42, 0 }, { 0.42, 0.86, 0.76 }, RED),
	},
	suc = {
		box({ 0, 0.5, 0 }, { 0.72, 1, 0.56 }, ORANGE),
		box({ 0, 0.94, 0 }, { 0.74, 0.14, 0.58 }, GREEN),
		{
			kind = "tube",
			at = { 0.16, 1.14, 0.05 },
			size = { 0.09, 0.42 },
			color = WHITE,
			turn = { 0, 0, -14 },
		},
		disc({ 0, 0.44, -0.29 }, 0.5, 0.06, CREAM),
		egg({ 0, 0.44, -0.32 }, { 0.38, 0.38, 0.14 }, { 255, 160, 20 }),
		egg({ 0.1, 0.66, -0.33 }, { 0.2, 0.1, 0.08 }, GREEN, { 0, 0, 25 }),
	},
	apa = {
		glass(tube({ 0, 0.42, 0 }, 0.56, 0.84, { 96, 196, 255 }), 0.3),
		glass(egg({ 0, 0.84, 0 }, { 0.56, 0.44, 0.56 }, { 96, 196, 255 }), 0.3),
		tube({ 0, 1.06, 0 }, 0.2, 0.12, WHITE),
		tube({ 0, 1.17, 0 }, 0.26, 0.14, BLUE),
		tube({ 0, 0.46, 0 }, 0.59, 0.34, BLUE),
		egg({ 0, 0.42, -0.3 }, { 0.17, 0.2, 0.08 }, WHITE),
		wedge({ 0, 0.55, -0.3 }, { 0.05, 0.1, 0.07 }, WHITE),
	},
	conserva = {
		shiny(tube({ 0, 0.42, 0 }, 0.84, 0.84, { 205, 210, 218 })),
		tube({ 0, 0.42, 0 }, 0.87, 0.62, GREEN),
		disc({ 0, 0.42, -0.42 }, 0.46, 0.08, WHITE),
		egg({ -0.1, 0.38, -0.47 }, { 0.2, 0.2, 0.12 }, { 120, 210, 70 }),
		egg({ 0.1, 0.38, -0.47 }, { 0.2, 0.2, 0.12 }, { 120, 210, 70 }),
		egg({ 0, 0.52, -0.47 }, { 0.2, 0.2, 0.12 }, { 120, 210, 70 }),
		shiny(tube({ 0, 0.86, -0.12 }, 0.26, 0.05, { 160, 166, 176 })),
	},
	paste = {
		box({ 0, 0.58, 0.04 }, { 0.82, 1.15, 0.4 }, { 24, 84, 190 }),
		box({ 0, 0.4, -0.14 }, { 0.56, 0.62, 0.08 }, CREAM),
		tube({ -0.18, 0.4, -0.18 }, 0.1, 0.56, YELLOW),
		tube({ -0.06, 0.4, -0.18 }, 0.1, 0.56, { 255, 226, 110 }),
		tube({ 0.06, 0.4, -0.18 }, 0.1, 0.56, YELLOW),
		tube({ 0.18, 0.4, -0.18 }, 0.1, 0.56, { 255, 226, 110 }),
		box({ 0, 0.92, -0.17 }, { 0.6, 0.2, 0.04 }, RED),
	},
	detergent = {
		box({ 0, 0.42, 0 }, { 0.86, 0.84, 0.5 }, { 40, 130, 240 }),
		box({ -0.14, 0.92, 0 }, { 0.5, 0.2, 0.42 }, { 40, 130, 240 }),
		box({ 0.33, 0.9, 0 }, { 0.14, 0.3, 0.22 }, { 40, 130, 240 }),
		tube({ -0.14, 1.12, 0 }, 0.36, 0.22, ORANGE),
		disc({ 0, 0.42, -0.26 }, 0.62, 0.05, YELLOW),
		egg({ -0.1, 0.4, -0.29 }, { 0.28, 0.28, 0.1 }, WHITE),
		egg({ 0.13, 0.5, -0.29 }, { 0.2, 0.2, 0.1 }, WHITE),
	},
	sapun = {
		box({ 0, 0.22, 0 }, { 0.62, 0.42, 0.72 }, PINK),
		tube({ -0.3, 0.22, 0 }, 0.72, 0.42, PINK),
		tube({ 0.3, 0.22, 0 }, 0.72, 0.42, PINK),
		egg({ 0, 0.43, -0.02 }, { 0.8, 0.12, 0.44 }, { 255, 205, 225 }),
		egg({ -0.42, 0.52, 0.12 }, { 0.36, 0.36, 0.36 }, { 214, 242, 255 }),
		egg({ -0.18, 0.62, 0.18 }, { 0.26, 0.26, 0.26 }, { 214, 242, 255 }),
		egg({ 0.44, 0.48, -0.16 }, { 0.26, 0.26, 0.26 }, { 214, 242, 255 }),
	},
	hartie = {
		tube({ -0.32, 0.42, 0 }, 0.62, 0.8, WHITE),
		tube({ 0.32, 0.42, 0 }, 0.62, 0.8, WHITE),
		tube({ -0.32, 0.83, 0 }, 0.24, 0.05, { 186, 140, 96 }),
		tube({ 0.32, 0.83, 0 }, 0.24, 0.05, { 186, 140, 96 }),
		box({ 0, 0.36, -0.04 }, { 1.28, 0.3, 0.62 }, { 120, 205, 255 }),
		egg({ 0, 0.37, -0.36 }, { 0.26, 0.24, 0.08 }, PINK),
	},
	baterii = {
		box({ 0, 0.55, 0.14 }, { 0.92, 1.1, 0.1 }, YELLOW),
		box({ 0, 0.98, 0.07 }, { 0.92, 0.22, 0.08 }, RED),
		tube({ -0.2, 0.38, -0.08 }, 0.34, 0.56, BLACK),
		tube({ 0.2, 0.38, -0.08 }, 0.34, 0.56, BLACK),
		shiny(tube({ -0.2, 0.7, -0.08 }, 0.35, 0.16, { 222, 140, 60 })),
		shiny(tube({ 0.2, 0.7, -0.08 }, 0.35, 0.16, { 222, 140, 60 })),
	},
	lapte = {
		box({ 0, 0.42, 0 }, { 0.68, 0.84, 0.62 }, WHITE),
		wedge({ 0, 0.98, -0.155 }, { 0.68, 0.28, 0.31 }, BLUE),
		wedge({ 0, 0.98, 0.155 }, { 0.68, 0.28, 0.31 }, BLUE, { 0, 180, 0 }),
		box({ 0, 1.17, 0 }, { 0.68, 0.16, 0.08 }, WHITE),
		egg({ -0.18, 0.62, -0.31 }, { 0.26, 0.3, 0.07 }, BLACK, { 0, 0, 20 }),
		egg({ 0.17, 0.3, -0.31 }, { 0.3, 0.24, 0.07 }, BLACK, { 0, 0, -15 }),
		box({ 0, 0.07, 0 }, { 0.7, 0.14, 0.64 }, BLUE),
	},
	cascaval = {
		wedge({ 0, 0.42, 0 }, { 0.8, 0.84, 1.15 }, { 255, 200, 40 }, { 0, -90, 0 }),
		box({ 0, 0.05, 0 }, { 1.18, 0.1, 0.84 }, { 240, 150, 20 }),
		egg({ -0.28, 0.4, -0.4 }, { 0.26, 0.26, 0.08 }, { 236, 160, 20 }),
		egg({ -0.02, 0.24, -0.4 }, { 0.18, 0.18, 0.08 }, { 236, 160, 20 }),
		egg({ -0.42, 0.18, -0.4 }, { 0.15, 0.15, 0.08 }, { 236, 160, 20 }),
		egg({ 0.22, 0.17, -0.4 }, { 0.12, 0.12, 0.08 }, { 236, 160, 20 }),
	},
	salam = {
		log({ 0.05, 0.34, 0 }, 0.62, 1.05, { 176, 34, 44 }),
		log({ -0.5, 0.34, 0 }, 0.56, 0.08, { 255, 150, 150 }),
		egg({ 0.58, 0.34, 0 }, { 0.3, 0.6, 0.6 }, { 176, 34, 44 }),
		box({ 0.1, 0.36, 0 }, { 0.42, 0.5, 0.64 }, CREAM),
		disc({ -0.34, 0.3, -0.38 }, 0.5, 0.1, { 240, 96, 100 }),
		egg({ -0.42, 0.36, -0.44 }, { 0.1, 0.1, 0.05 }, WHITE),
		egg({ -0.27, 0.24, -0.44 }, { 0.12, 0.1, 0.05 }, WHITE),
		egg({ -0.28, 0.4, -0.44 }, { 0.09, 0.09, 0.05 }, WHITE),
	},
	iaurt = {
		tube({ 0, 0.36, 0 }, 0.7, 0.72, WHITE),
		tube({ 0, 0.76, 0 }, 0.86, 0.09, { 110, 200, 255 }),
		box({ 0, 0.8, -0.44 }, { 0.22, 0.04, 0.16 }, { 110, 200, 255 }),
		tube({ 0, 0.12, 0 }, 0.72, 0.16, PINK),
		egg({ 0, 0.42, -0.34 }, { 0.34, 0.4, 0.16 }, RED),
		egg({ 0, 0.6, -0.36 }, { 0.3, 0.1, 0.14 }, GREEN),
	},
	oua = {
		box({ 0, 0.16, 0 }, { 1.3, 0.32, 0.8 }, { 120, 190, 200 }),
		egg({ -0.42, 0.42, -0.18 }, { 0.36, 0.48, 0.36 }, { 255, 226, 190 }),
		egg({ 0, 0.42, -0.18 }, { 0.36, 0.48, 0.36 }, { 236, 178, 128 }),
		egg({ 0.42, 0.42, -0.18 }, { 0.36, 0.48, 0.36 }, { 255, 226, 190 }),
		egg({ -0.42, 0.42, 0.2 }, { 0.36, 0.48, 0.36 }, { 236, 178, 128 }),
		egg({ 0, 0.42, 0.2 }, { 0.36, 0.48, 0.36 }, { 255, 226, 190 }),
		egg({ 0.42, 0.42, 0.2 }, { 0.36, 0.48, 0.36 }, { 236, 178, 128 }),
	},
	inghetata = {
		tube({ 0, 0.26, 0 }, 0.86, 0.52, { 90, 215, 205 }),
		tube({ 0, 0.5, 0 }, 0.92, 0.08, WHITE),
		egg({ -0.2, 0.68, -0.08 }, { 0.48, 0.46, 0.48 }, PINK),
		egg({ 0.22, 0.68, -0.08 }, { 0.48, 0.46, 0.48 }, { 128, 74, 42 }),
		egg({ 0, 0.76, 0.18 }, { 0.48, 0.5, 0.48 }, CREAM),
		egg({ 0, 1.02, 0.04 }, { 0.2, 0.2, 0.2 }, RED),
		{
			kind = "tube",
			at = { 0.3, 0.98, 0.18 },
			size = { 0.12, 0.56 },
			color = { 236, 176, 96 },
			turn = { 0, 0, -20 },
		},
	},
}

local ProductModels = {
	pieces = pieces,
	LEVELS = { 0.4, 1.8, 3.2 }, -- inaltimea politelor
}

local TURN = {
	tube = CFrame.Angles(0, 0, math.rad(90)), -- cilindrul Roblox sta culcat pe X
	tubeX = CFrame.identity,
	tubeZ = CFrame.Angles(0, math.rad(90), 0),
}

local function make(piece: Piece, scale: number): (Part, CFrame)
	local item = Instance.new("Part")
	item.Name = "Piece"
	item.Color = Color3.fromRGB(piece.color[1], piece.color[2], piece.color[3])
	item.Material = if piece.shiny then Enum.Material.Metal else Enum.Material.SmoothPlastic
	item.Transparency = piece.glass or 0
	item.CanCollide = false
	item.CanQuery = false
	item.CanTouch = false
	item.CastShadow = false
	item.Massless = true

	local at, size = piece.at, piece.size
	local offset = CFrame.new(at[1] * scale, at[2] * scale, at[3] * scale)
	local turn = piece.turn
	if turn then
		offset *= CFrame.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3]))
	end
	if piece.kind == "tube" or piece.kind == "tubeX" or piece.kind == "tubeZ" then
		item.Shape = Enum.PartType.Cylinder
		item.Size = Vector3.new(size[2], size[1], size[1]) * scale
		offset *= if piece.kind == "tube"
			then TURN.tube
			elseif piece.kind == "tubeZ" then TURN.tubeZ
			else TURN.tubeX
	else
		item.Size = Vector3.new(size[1], size[2], size[3]) * scale
		if piece.kind == "wedge" then
			item.Shape = Enum.PartType.Wedge
		elseif piece.kind == "egg" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = item
		end
	end
	return item, offset
end

-- Produs fix, asezat cu baza in `base` (rafturi, decor, imaginea din lista)
function ProductModels.place(parent: Instance, productId: string, base: CFrame, scale: number): Model
	local model = Instance.new("Model")
	model.Name = "Product"
	model.WorldPivot = base -- in jurul bazei se roteste
	for _, piece in pieces[productId] do
		local item, offset = make(piece, scale)
		item.Anchored = true
		item.CFrame = base * offset
		item.Parent = model
	end
	model.Parent = parent
	return model
end

-- Umple un raft. `frame` e la podea, in mijlocul fetei raftului, cu -Z spre client.
function ProductModels.fillShelf(
	parent: Instance,
	productId: string,
	frame: CFrame,
	width: number,
	perLevel: number
): { Model }
	local result: { Model } = {}
	for _, level in ProductModels.LEVELS do
		for index = 1, perLevel do
			local x = (index - (perLevel + 1) / 2) * (width - 0.4) / perLevel
			local base = frame * CFrame.new(x, level + 0.12, 0.78)
			table.insert(result, ProductModels.place(parent, productId, base, 1))
		end
	end
	return result
end

-- Produs care se poate prinde de ceva (cos): o piesa invizibila cu tot modelul lipit de ea
function ProductModels.handle(productId: string, scale: number): Part
	local root = Instance.new("Part")
	root.Name = "Product"
	root.Size = Vector3.one * 0.2
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Massless = true
	for _, piece in pieces[productId] do
		local item, offset = make(piece, scale)
		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = item
		weld.C0 = offset
		weld.Parent = item
		item.Parent = root
	end
	return root
end

return ProductModels
