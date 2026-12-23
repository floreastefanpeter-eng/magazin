--!strict
-- Obiectele care umplu locurile goale de pe podea: case self-service, gustari, carusel, automat...
-- Locul fiecaruia e in Shared/Layout (props); aici e doar cum arata.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Maps = require(ReplicatedStorage.Shared.Maps)
local ProductModels = require(ReplicatedStorage.Shared.ProductModels)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Build = require(script.Parent.Build)
local Jokes = require(script.Parent.Jokes)
local Looks = require(script.Parent.Looks)

local Fillers = {}

local board, onWall = Looks.board, Looks.onWall
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(34, 36, 42)
local STEEL = Color3.fromRGB(176, 182, 190)
local DARK = Color3.fromRGB(62, 66, 74)
local WOOD = Color3.fromRGB(198, 156, 106)
local BLUE = Color3.fromRGB(30, 84, 150)
local PAPER = Color3.fromRGB(255, 246, 190)
local FRONT = -Vector3.zAxis -- spre usile magazinului

local function text(key: string): string
	return Strings.get(Config.Language, key)
end

type Kit = {
	box: (
		x: number,
		y: number,
		z: number,
		size: Vector3,
		color: Color3,
		material: Enum.Material?
	) -> Part,
	tube: (x: number, y: number, z: number, diameter: number, height: number, color: Color3) -> Part,
	ball: (x: number, y: number, z: number, size: Vector3, color: Color3) -> Part,
	wheel: (x: number, y: number, z: number, diameter: number, thick: number, color: Color3) -> Part,
	item: (id: string, x: number, y: number, z: number, scale: number, turn: number?) -> Model,
}

-- Piese moi asezate fata de `frame`; peretele care te opreste e un singur corp invizibil (body)
function Fillers.kit(parent: Instance, name: string, frame: CFrame): Kit
	return {
		box = function(x, y, z, size, color, material)
			local piece = Build.part(parent, name, size, Vector3.zero, color, material)
			piece.CFrame = frame * CFrame.new(x, y, z)
			Build.soft(piece)
			return piece
		end,
		tube = function(x, y, z, diameter, height, color)
			local piece = Build.tube(parent, name, Vector3.zero, diameter, height, color)
			piece.CFrame = frame * CFrame.new(x, y + height / 2, z) * CFrame.Angles(0, 0, math.rad(90))
			Build.soft(piece)
			return piece
		end,
		ball = function(x, y, z, size, color)
			return Build.egg(parent, name, frame * CFrame.new(x, y, z), size, color)
		end,
		-- roata, cu axul pe X
		wheel = function(x, y, z, diameter, thick, color)
			local piece =
				Build.part(parent, name, Vector3.new(thick, diameter, diameter), Vector3.zero, color, nil)
			piece.Shape = Enum.PartType.Cylinder
			piece.CFrame = frame * CFrame.new(x, y, z)
			Build.soft(piece)
			return piece
		end,
		item = function(id, x, y, z, scale, turn)
			return ProductModels.place(
				parent,
				id,
				frame * CFrame.new(x, y, z) * CFrame.Angles(0, turn or 0, 0),
				scale
			)
		end,
	}
end

local function body(parent: Instance, r: Layout.Rect, height: number)
	local core = Build.block(parent, "FillerBody", r, 0, height, WHITE, nil)
	core.Transparency = 1
	core.CastShadow = false
end

-- Panou citit din fata si din spate
local function twoSided(parent: Instance, frame: CFrame, size: Vector2, words: string, color: Color3): Part
	local plate = board(parent, frame, size.X, size.Y, words, color)
	Build.sign(plate, Enum.NormalId.Back, words, color, Looks.ink(color))
	return plate
end

type Info = {
	parent: Instance,
	r: Layout.Rect,
	at: Vector3, -- centrul, la podea
	size: Vector3, -- cat ocupa pe podea (Y nu conteaza)
	item: string,
	fun: boolean,
}

local KINDS: { [string]: (info: Info) -> () } = {
	-- raftul cu dulciuri de la capatul fiecarei case
	impulse = function(info)
		local kit = Fillers.kit(info.parent, "Impulse", CFrame.new(info.at))
		local color = if info.fun then Build.rainbow(math.floor(info.at.X)) else STEEL
		kit.box(0, 0.9, 0, Vector3.new(info.size.X, 1.8, info.size.Z), color)
		kit.box(0, 1.9, -0.45, Vector3.new(info.size.X, 1.9, 0.3), color)
		for index, id in { "ciocolata", "napolitane", "baterii" } do
			kit.item(id, (index - 2) * 0.75, 1.82, 0.2, 0.55, math.pi)
		end
		body(info.parent, info.r, 2.4)
	end,

	-- piramida de conserve. Toata lumea vrea sa o traga pe cea de jos.
	pyramid = function(info)
		local kit = Fillers.kit(info.parent, "Can", CFrame.new(info.at))
		for layer = 0, 3 do
			local side = 4 - layer
			for index = 0, side * side - 1 do
				local x, z = index % side - (side - 1) / 2, index // side - (side - 1) / 2
				-- cele ascunse in mijloc nu se vad, deci nu le mai facem
				if math.max(math.abs(x), math.abs(z)) > (side - 1) / 2 - 0.1 then
					local tin = if info.fun
						then Build.rainbow(index + layer * 3)
						elseif (index + layer) % 2 == 0 then Color3.fromRGB(150, 60, 52)
						else Color3.fromRGB(176, 78, 66)
					kit.tube(x * 1.08, layer * 1.15, z * 1.08, 1.02, 1.05, tin)
					kit.tube(x * 1.08, layer * 1.15 + 1.05, z * 1.08, 0.86, 0.08, STEEL)
				end
			end
		end
		Jokes.note(
			info.parent,
			onWall(info.at.X, 1.5, info.r.z0 - 0.06, FRONT),
			Vector2.new(2.8, 1.5),
			"joke_pyramid",
			PAPER
		)
		body(info.parent, info.r, 4)
	end,

	selfcheck = function(info)
		local side = if info.item == "right" then -1 else 1
		local kit = Fillers.kit(
			info.parent,
			"SelfCheckout",
			CFrame.new(info.at) * CFrame.Angles(0, side * -math.pi / 2, 0)
		)
		kit.box(0, 1.5, 0.2, Vector3.new(2.3, 3, 1.9), Color3.fromRGB(226, 228, 230))
		kit.box(0, 3.05, 0, Vector3.new(2.4, 0.15, 2.3), DARK)
		kit.box(0, 4, 0.5, Vector3.new(1.9, 1.5, 0.25), DARK)
		kit.tube(0.95, 3.1, 0.8, 0.14, 3.2, STEEL)
		local lamp = kit.tube(
			0.95,
			6.3,
			0.8,
			0.4,
			0.5,
			if info.at.Z < 14 then Color3.fromRGB(230, 60, 50) else Color3.fromRGB(90, 200, 110)
		)
		lamp.Material = Enum.Material.Neon
		local words =
			text(if info.at.Z < 14 then "joke_self_1" elseif side > 0 then "joke_self_2" else "joke_self_3")
		board(
			info.parent,
			CFrame.new(info.at) * CFrame.Angles(0, side * -math.pi / 2, 0) * CFrame.new(0, 4, 0.3),
			1.7,
			1.3,
			words,
			BLUE
		)
		body(info.parent, info.r, 3.2)
	end,

	snackbar = function(info)
		local kit = Fillers.kit(info.parent, "SnackBar", CFrame.new(info.at))
		kit.box(0, 1.5, 0, Vector3.new(info.size.X, 3, info.size.Z), Color3.fromRGB(226, 228, 230))
		kit.box(0, 3.1, 0, Vector3.new(info.size.X + 0.2, 0.2, info.size.Z + 0.2), DARK)
		for index, id in { "gogoasa", "covrig", "croissant", "briosa", "gogoasa" } do
			kit.item(id, (index - 3) * 1.7, 3.2, 0, 0.8)
		end
		local glass = kit.box(
			0,
			4,
			0,
			Vector3.new(info.size.X - 0.6, 1.6, 1.4),
			Color3.fromRGB(200, 225, 235),
			Enum.Material.Glass
		)
		glass.Transparency = 0.7
		for _, x in { -info.size.X / 2 + 0.2, info.size.X / 2 - 0.2 } do
			kit.tube(x, 3.2, 0, 0.18, 5.2, STEEL)
		end
		twoSided(
			info.parent,
			CFrame.new(info.at + Vector3.new(0, 8.3, 0)),
			Vector2.new(info.size.X, 1.9),
			text("sign_snack"),
			BLUE
		)
		board(info.parent, onWall(info.at.X, 1.6, info.r.z1 + 0.05, -FRONT), 6, 1.3, text("joke_soup"), INK)
		body(info.parent, info.r, 4.6)
	end,

	snack = function(info)
		local kit = Fillers.kit(info.parent, "SnackTable", CFrame.new(info.at))
		kit.tube(0, 0, 0, 1.4, 0.2, DARK)
		kit.tube(0, 0.2, 0, 0.35, 2.2, DARK)
		kit.tube(0, 2.4, 0, 2.6, 0.18, Color3.fromRGB(236, 234, 228))
		for index = 0, 3 do
			local angle = index * math.pi / 2 + math.pi / 4
			local x, z = math.cos(angle) * 2, math.sin(angle) * 2
			kit.tube(x, 0, z, 0.2, 1.4, STEEL)
			kit.tube(x, 1.4, z, 1.1, 0.22, BLUE)
		end
		kit.box(0, 2.62, 0, Vector3.new(1.3, 0.08, 0.9), Color3.fromRGB(150, 60, 52))
		kit.item("gogoasa", -0.25, 2.66, 0, 0.6)
		kit.tube(0.8, 2.58, 0.5, 0.36, 0.6, WHITE)
		body(info.parent, info.r, 2.4)
	end,

	flowers = function(info)
		local kit = Fillers.kit(info.parent, "Flowers", CFrame.new(info.at))
		local half = info.size.X / 2
		kit.box(0, 0.5, -0.75, Vector3.new(info.size.X, 1, 1.4), WOOD, Enum.Material.Wood)
		kit.box(0, 1, 0.75, Vector3.new(info.size.X, 2, 1.4), WOOD, Enum.Material.Wood)
		local petals = {
			Color3.fromRGB(206, 92, 104),
			Color3.fromRGB(236, 196, 96),
			Color3.fromRGB(240, 238, 230),
			Color3.fromRGB(160, 112, 178),
		}
		for row = 0, 1 do
			for column = 0, 3 do
				local x = -half + (column + 0.5) * info.size.X / 4
				local y, z = 1 + row, -0.75 + row * 1.5
				kit.tube(x, y, z, 1, 0.9, STEEL)
				kit.ball(x, y + 1.2, z, Vector3.new(1.3, 1, 1.2), Color3.fromRGB(74, 128, 70))
				for bloom = 0, 3 do
					local angle = bloom * math.pi / 2 + column
					kit.ball(
						x + math.cos(angle) * 0.4,
						y + 1.75 + (bloom % 2) * 0.15,
						z + math.sin(angle) * 0.35,
						Vector3.one * 0.55,
						petals[(row + column) % #petals + 1]
					)
				end
			end
		end
		Jokes.note(
			info.parent,
			onWall(info.at.X, 0.55, info.r.z0 - 0.05, FRONT),
			Vector2.new(4.6, 0.9),
			"joke_flowers",
			PAPER
		)
		body(info.parent, info.r, 2.6)
	end,

	forklift = function(info)
		local kit = Fillers.kit(info.parent, "Forklift", CFrame.new(info.at))
		local yellow = Color3.fromRGB(226, 172, 52)
		kit.box(0, 1.5, 1.1, Vector3.new(2.6, 1.5, 2.9), yellow)
		kit.box(0, 2.6, 2, Vector3.new(2.4, 0.9, 0.9), DARK)
		kit.box(0, 2.4, 0.9, Vector3.new(1.3, 0.3, 1.2), INK)
		for _, x in { -1.1, 1.1 } do
			for _, z in { -0.2, 2.2 } do
				kit.box(x, 3.9, z, Vector3.new(0.18, 3.4, 0.18), DARK)
				kit.wheel(x * 1.05, 0.6, z, 1.2, 0.5, INK)
			end
			kit.box(x * 0.6, 2.7, -0.75, Vector3.new(0.22, 5.2, 0.25), STEEL, Enum.Material.Metal)
			kit.box(x * 0.6, 0.55, -1.75, Vector3.new(0.35, 0.14, 1.9), STEEL, Enum.Material.Metal)
		end
		kit.box(0, 5.65, 1, Vector3.new(2.5, 0.16, 2.7), DARK)
		kit.box(
			0,
			1.6,
			-1.75,
			Vector3.new(2.6, 2, 1.8),
			Color3.fromRGB(196, 158, 112),
			Enum.Material.Cardboard
		)
		Jokes.note(
			info.parent,
			onWall(info.at.X, 1.7, info.at.Z - 2.68, FRONT),
			Vector2.new(2.2, 1.2),
			"joke_forklift"
		)
		body(info.parent, info.r, 4)
	end,

	photobooth = function(info)
		local kit = Fillers.kit(info.parent, "PhotoBooth", CFrame.new(info.at))
		local x, z = info.size.X / 2, info.size.Z / 2
		local shell = Color3.fromRGB(214, 218, 222)
		kit.box(0, 3.5, z - 0.15, Vector3.new(info.size.X, 7, 0.3), shell)
		kit.box(-x + 0.8, 3.5, 0, Vector3.new(1.6, 7, info.size.Z), shell)
		kit.box(x - 0.15, 3.5, 0, Vector3.new(0.3, 7, info.size.Z), shell)
		kit.box(0, 7.2, 0, Vector3.new(info.size.X + 0.2, 0.5, info.size.Z + 0.2), BLUE)
		kit.box(
			0.95,
			4.4,
			-z + 0.35,
			Vector3.new(2.4, 4.6, 0.15),
			Color3.fromRGB(120, 48, 56),
			Enum.Material.Fabric
		)
		kit.tube(0.9, 0, 0.2, 1.2, 1.5, DARK)
		board(info.parent, onWall(info.at.X, 7.9, info.r.z0 + 0.2, FRONT), 4.8, 1.1, text("sign_photo"), BLUE)
		Jokes.note(
			info.parent,
			onWall(info.r.x0 + 0.8, 4.4, info.r.z0 - 0.05, FRONT),
			Vector2.new(1.4, 1.8),
			"joke_mugshot",
			PAPER
		)
		body(info.parent, info.r, 7)
	end,

	-- casuta de plastic din raionul de jucarii
	playhouse = function(info)
		local kit = Fillers.kit(info.parent, "Playhouse", CFrame.new(info.at))
		local w, d = info.size.X - 0.8, info.size.Z - 0.6
		kit.box(0, 1.9, 0, Vector3.new(w, 3.8, d), Color3.fromRGB(232, 222, 196))
		for _, side in { -1, 1 } do
			local roof = kit.box(
				0,
				4.7,
				side * d * 0.27,
				Vector3.new(w + 0.8, 0.3, d * 0.75),
				Color3.fromRGB(150, 70, 62)
			)
			roof.CFrame *= CFrame.Angles(math.rad(side * 38), 0, 0)
			kit.box(0, 1.4, side * (d / 2 + 0.03), Vector3.new(1.5, 2.8, 0.1), Color3.fromRGB(84, 122, 96))
			for _, x in { -w * 0.32, w * 0.32 } do
				kit.box(
					x,
					2.2,
					side * (d / 2 + 0.03),
					Vector3.new(1.2, 1.2, 0.1),
					Color3.fromRGB(160, 196, 214)
				)
			end
		end
		Jokes.note(
			info.parent,
			onWall(info.at.X, 3.35, info.r.z0 + 0.1, FRONT),
			Vector2.new(3.6, 0.9),
			"joke_house",
			PAPER
		)
		body(info.parent, info.r, 4)
	end,

	bikes = function(info)
		local colors = { Color3.fromRGB(150, 60, 56), BLUE, Color3.fromRGB(70, 116, 84) }
		for index, color in colors do
			local at = Vector3.new(info.r.x0 + (index - 0.5) * info.size.X / 3, 0, info.at.Z)
			local kit = Fillers.kit(info.parent, "Bike", CFrame.new(at) * CFrame.Angles(0, math.rad(12), 0))
			for _, z in { -0.95, 0.95 } do
				kit.wheel(0, 0.75, z, 1.5, 0.16, INK)
				kit.wheel(0, 0.75, z, 1.05, 0.18, Color3.fromRGB(210, 212, 214))
			end
			local bar = kit.box(0, 1.35, 0, Vector3.new(0.18, 0.18, 1.7), color)
			bar.CFrame *= CFrame.Angles(math.rad(14), 0, 0)
			kit.box(0, 1.55, 0.45, Vector3.new(0.16, 1.1, 0.16), color)
			kit.box(0, 1.6, -0.85, Vector3.new(0.16, 1.6, 0.16), color)
			kit.box(0, 2.15, 0.5, Vector3.new(0.4, 0.18, 0.7), INK)
			kit.box(0, 2.4, -0.85, Vector3.new(1.3, 0.14, 0.14), DARK)
		end
		body(info.parent, info.r, 2.6)
	end,

	-- haine pe umeras, in cerc
	rack = function(info)
		local kit = Fillers.kit(info.parent, "ClothesRack", CFrame.new(info.at))
		local cloth = {
			Color3.fromRGB(72, 92, 124),
			Color3.fromRGB(206, 200, 188),
			Color3.fromRGB(128, 72, 74),
			Color3.fromRGB(96, 116, 96),
			Color3.fromRGB(58, 60, 68),
		}
		kit.tube(0, 0, 0, 1.6, 0.15, STEEL)
		kit.tube(0, 0, 0, 0.2, 4.6, STEEL)
		kit.tube(0, 4.25, 0, 2.6, 0.12, STEEL)
		for index = 0, 11 do
			local turn = CFrame.new(info.at) * CFrame.Angles(0, index * math.pi / 6, 0)
			local shirt = kit.box(
				0,
				0,
				0,
				Vector3.new(0.22, 2.3, 1.15),
				cloth[index % #cloth + 1],
				Enum.Material.Fabric
			)
			shirt.CFrame = turn * CFrame.new(0, 3, -1.25)
		end
		body(info.parent, info.r, 4.2)
	end,

	-- banca de probat pantofi, cu oglinda care te lauda
	shoebench = function(info)
		local kit = Fillers.kit(info.parent, "ShoeBench", CFrame.new(info.at))
		kit.box(-0.7, 0.65, 0, Vector3.new(2.6, 1.3, 2.4), DARK)
		kit.box(-0.7, 1.4, 0, Vector3.new(2.7, 0.3, 2.5), Color3.fromRGB(150, 122, 92), Enum.Material.Fabric)
		kit.box(1.8, 2.6, 0, Vector3.new(0.3, 5.2, 2.6), WOOD, Enum.Material.Wood)
		local mirror = kit.box(
			1.62,
			2.7,
			0,
			Vector3.new(0.08, 4.6, 2.2),
			Color3.fromRGB(206, 224, 232),
			Enum.Material.Glass
		)
		mirror.Reflectance = 0.4
		kit.item("adidasi", 0.9, 0, -0.8, 0.8, -math.pi / 2)
		kit.item("adidasi", -0.6, 1.55, 0.5, 0.8, 0.4)
		Jokes.note(
			info.parent,
			onWall(info.at.X + 1.55, 4.3, info.at.Z, -Vector3.xAxis),
			Vector2.new(1.9, 0.8),
			"joke_mirror"
		)
		body(info.parent, info.r, 2.6)
	end,

	tvs = function(info)
		local kit = Fillers.kit(info.parent, "TvStand", CFrame.new(info.at))
		kit.box(0, 0.9, 0, Vector3.new(info.size.X, 1.8, info.size.Z), DARK)
		local count = 3
		for index = 1, count do
			local x = (index - (count + 1) / 2) * info.size.X / count
			kit.box(x, 3.2, 0, Vector3.new(3.7, 2.5, 0.4), INK)
			kit.box(x, 1.95, 0, Vector3.new(1.2, 0.3, 0.9), INK)
			local screen = twoSided(
				info.parent,
				CFrame.new(info.at + Vector3.new(x, 3.2, 0)),
				Vector2.new(3.4, 2.2),
				text("joke_tv_" .. index),
				if index == 2 then Color3.fromRGB(36, 70, 140) else Color3.fromRGB(24, 30, 40)
			)
			screen.Size = Vector3.new(3.4, 2.2, 0.46)
		end
		body(info.parent, info.r, 4.4)
	end,

	carousel = function(info)
		local at, parent = info.at, info.parent
		local fixed = Fillers.kit(parent, "Carousel", CFrame.new(at))
		fixed.tube(0, 0, 0, 9, 0.5, Build.rainbow(7))
		fixed.tube(0, 0.5, 0, 8.4, 0.15, WHITE)
		local ride = Instance.new("Model")
		ride.Name = "Ride"
		ride.WorldPivot = CFrame.new(at)
		ride.Parent = parent
		local kit = Fillers.kit(ride, "Carousel", CFrame.new(at))
		kit.tube(0, 0.6, 0, 1.4, 6.4, Build.rainbow(3))
		for index, size in { 9, 7, 4.8, 2.4 } do
			kit.tube(0, 6.4 + index * 0.55, 0, size, 0.56, if index % 2 == 0 then WHITE else Build.rainbow(1))
		end
		kit.ball(0, 9.5, 0, Vector3.one, Build.rainbow(3))
		for index, id in { "ursulet", "ratusca", "ursulet", "ratusca", "ursulet", "ratusca" } do
			local angle = index * math.pi / 3
			local x, z = math.cos(angle) * 3.1, math.sin(angle) * 3.1
			kit.tube(x, 0.6, z, 0.16, 6.2, Build.rainbow(index))
			kit.item(id, x, 1.5 + (index % 2) * 0.5, z, 1.7, -angle)
			kit.ball(
				math.cos(angle) * 4.4,
				6.8,
				math.sin(angle) * 4.4,
				Vector3.one * 0.5,
				Build.rainbow(index + 2)
			)
		end
		CollectionService:AddTag(ride, "Spin")
		body(parent, info.r, 3.4)
	end,

	icecart = function(info)
		local kit = Fillers.kit(info.parent, "IceCreamCart", CFrame.new(info.at))
		local pink = Build.rainbow(7)
		kit.box(0, 1.9, 0, Vector3.new(info.size.X - 0.6, 2, 2.3), pink)
		kit.box(0, 3, 0, Vector3.new(info.size.X - 0.3, 0.25, 2.6), WHITE)
		for _, z in { -1.2, 1.2 } do
			kit.tube(-1.2, 0, z, 0.3, 1, WHITE)
			local wheel = kit.wheel(1, 0.8, z, 1.6, 0.25, Build.rainbow(3))
			wheel.CFrame *= CFrame.Angles(0, math.rad(90), 0)
		end
		for index = -1, 1 do
			kit.item("inghetata", index * 1.15, 3.12, 0, 0.9)
		end
		kit.tube(1.8, 3, 0, 0.18, 5, WHITE)
		for index, size in { 5.4, 3.9, 2.2 } do
			kit.tube(0.6, 7.4 + index * 0.35, 0, size, 0.36, if index % 2 == 0 then WHITE else pink)
		end
		board(
			info.parent,
			onWall(info.at.X, 1.9, info.at.Z - 1.2, FRONT),
			3.4,
			1.2,
			text("sign_icecream"),
			pink
		)
		body(info.parent, info.r, 3.4)
	end,

	duckpond = function(info)
		local kit = Fillers.kit(info.parent, "DuckPond", CFrame.new(info.at))
		local size = math.min(info.size.X, info.size.Z)
		kit.tube(0, 0, 0, size, 1.1, Build.rainbow(3))
		kit.tube(0, 0.03, 0, size - 0.8, 1.1, Build.rainbow(5))
		for index = 0, 4 do
			local angle = index * math.pi * 0.4
			local reach = if index == 0 then 0 else size * 0.27
			local duck =
				kit.item("ratusca", math.cos(angle) * reach, 1, math.sin(angle) * reach, 1.2, angle * 2)
			CollectionService:AddTag(duck, "Bob")
		end
		Jokes.note(
			info.parent,
			onWall(info.at.X, 0.6, info.r.z0 - 0.02, FRONT),
			Vector2.new(3.4, 0.9),
			"joke_ducks"
		)
		body(info.parent, info.r, 1.2)
	end,

	-- panou cu gaura pentru fata: te pozezi ca raton
	photoboard = function(info)
		local kit = Fillers.kit(info.parent, "PhotoBoard", CFrame.new(info.at))
		local grey = Color3.fromRGB(150, 154, 170)
		kit.box(0, 3.3, 0, Vector3.new(info.size.X, 6.6, 0.4), Build.rainbow(5))
		for _, x in { -1.8, 1.8 } do
			kit.box(x, 0.3, 0, Vector3.new(0.4, 0.6, info.size.Z), WOOD, Enum.Material.Wood)
		end
		kit.ball(0, 2.1, -0.2, Vector3.new(2.8, 3.4, 0.4), grey)
		kit.ball(0, 2, -0.32, Vector3.new(1.8, 2.4, 0.3), Color3.fromRGB(226, 228, 236))
		kit.ball(0, 4.5, -0.2, Vector3.new(2.7, 2.4, 0.4), grey)
		kit.ball(0, 4.45, -0.34, Vector3.new(1.5, 1.6, 0.3), INK)
		for _, side in { -1, 1 } do
			kit.ball(side * 0.95, 5.55, -0.2, Vector3.new(0.8, 0.9, 0.35), grey)
			kit.ball(side * 1.5, 2.6, -0.22, Vector3.new(0.7, 1.7, 0.35), grey)
		end
		board(
			info.parent,
			onWall(info.at.X, 7.3, info.at.Z, FRONT),
			info.size.X,
			1.2,
			text("joke_raccoon"),
			Build.rainbow(7)
		)
		body(info.parent, info.r, 6.6)
	end,

	-- sotron: doar desen pe podea
	hopscotch = function(info)
		local step = info.size.Z / 6
		for index = 1, 8 do
			local row = ({ 1, 2, 2, 3, 4, 4, 5, 6 })[index]
			local side = ({ 0, -1, 1, 0, -1, 1, 0, 0 })[index]
			local color = Build.rainbow(index)
			local tile = Build.part(
				info.parent,
				"Hopscotch",
				Vector3.new(step - 0.15, 0.08, step - 0.15),
				Vector3.new(info.at.X + side * step / 2, 0.05, info.r.z0 + (row - 0.5) * step),
				color,
				nil
			)
			Build.soft(tile)
			Build.sign(tile, Enum.NormalId.Top, tostring(index), color, WHITE, 40)
		end
	end,

	planter = function(info)
		local kit = Fillers.kit(info.parent, "Planter", CFrame.new(info.at))
		kit.box(0, 0.8, 0, Vector3.new(info.size.X, 1.6, info.size.Z), Build.rainbow(math.floor(info.at.Z)))
		kit.box(
			0,
			1.62,
			0,
			Vector3.new(info.size.X - 0.4, 0.06, info.size.Z - 0.4),
			Color3.fromRGB(96, 66, 46)
		)
		for index = 0, 4 do
			local angle = index * math.pi * 0.4
			local x, z = math.cos(angle) * 0.85, math.sin(angle) * 0.85
			local tall = 1 + (index % 3) * 0.45
			kit.tube(x, 1.6, z, 0.16, tall, Color3.fromRGB(70, 160, 76))
			kit.ball(x, 1.6 + tall, z, Vector3.new(1.05, 0.35, 1.05), Build.rainbow(index + 1))
			kit.ball(x, 1.75 + tall, z, Vector3.new(0.42, 0.35, 0.42), Color3.fromRGB(255, 226, 90))
		end
		Build.smile(info.parent, onWall(info.at.X, 0.85, info.r.z0 - 0.04, FRONT), 1.4)
		body(info.parent, info.r, 2)
	end,

	-- butoaie cu bomboane
	candy = function(info)
		for index = 0, 2 do
			local angle = index * math.pi * 2 / 3 + 0.5
			local at = info.at + Vector3.new(math.cos(angle) * 0.85, 0, math.sin(angle) * 0.85)
			local kit = Fillers.kit(info.parent, "Candy", CFrame.new(at))
			local color = Build.rainbow(index * 2 + math.floor(info.at.Z))
			kit.tube(0, 0, 0, 1.55, 1.9, color)
			kit.tube(0, 1.5, 0, 1.65, 0.2, WHITE)
			for sweet = 0, 5 do
				local turn = sweet * math.pi / 3
				local reach = if sweet == 0 then 0 else 0.45
				kit.ball(
					math.cos(turn) * reach,
					if sweet == 0 then 2.3 else 2,
					math.sin(turn) * reach,
					Vector3.one * 0.55,
					Build.rainbow(sweet + index)
				)
			end
		end
		body(info.parent, info.r, 2.2)
	end,

	-- lazi cu fructe si legume, asezate oblic
	veg = function(info)
		local columns = 3
		local step = info.size.X / columns
		local kit = Fillers.kit(info.parent, "VegStand", CFrame.new(info.at))
		kit.box(
			0,
			0.6,
			0,
			Vector3.new(info.size.X, 1.2, info.size.Z),
			Color3.fromRGB(150, 112, 72),
			Enum.Material.Wood
		)
		for index, id in { "mere", "banane", "rosii" } do
			local x = (index - 2) * step
			kit.box(x, 1.6, 0, Vector3.new(step - 0.2, 0.8, info.size.Z - 0.2), WOOD, Enum.Material.Wood)
			for corner = 0, 3 do
				kit.item(id, x + (corner % 2 - 0.5) * 1.3, 2, (corner // 2 - 0.5) * 1.4, 0.8)
			end
		end
		Jokes.note(
			info.parent,
			onWall(info.at.X, 0.65, info.r.z0 - 0.05, FRONT),
			Vector2.new(4, 0.95),
			"joke_fresh",
			PAPER
		)
		body(info.parent, info.r, 2.6)
	end,

	bargain = function(info)
		local kit = Fillers.kit(info.parent, "BargainBin", CFrame.new(info.at))
		kit.box(
			0,
			1.1,
			0,
			Vector3.new(info.size.X, 2.2, info.size.Z),
			Color3.fromRGB(196, 158, 112),
			Enum.Material.Cardboard
		)
		kit.box(
			0,
			2.22,
			0,
			Vector3.new(info.size.X - 0.4, 0.06, info.size.Z - 0.4),
			Color3.fromRGB(120, 92, 62)
		)
		for index, id in { "conserva", "sapun", "baterii", "detergent", "ochelari", "paste" } do
			local x = ((index - 1) % 3 - 1) * info.size.X * 0.29
			local z = (if index > 3 then 0.5 else -0.5) * info.size.Z * 0.48
			local thing = kit.item(id, x, 2.3, z, 0.9, index * 1.3)
			thing:PivotTo(
				thing:GetPivot() * CFrame.Angles(math.rad(index * 9 - 30), 0, math.rad(22 - index * 7))
			)
		end
		Jokes.note(
			info.parent,
			onWall(info.at.X, 1.2, info.r.z0 - 0.05, FRONT),
			Vector2.new(3.8, 1.4),
			"joke_bargain",
			WHITE,
			Color3.fromRGB(190, 40, 40)
		)
		body(info.parent, info.r, 2.6)
	end,

	cardrack = function(info)
		local kit = Fillers.kit(info.parent, "CardRack", CFrame.new(info.at))
		local cards = {
			Color3.fromRGB(120, 164, 196),
			Color3.fromRGB(214, 186, 120),
			Color3.fromRGB(150, 176, 132),
			Color3.fromRGB(196, 130, 116),
		}
		kit.tube(0, 0, 0, 1.6, 0.2, DARK)
		kit.tube(0, 0.2, 0, 0.2, 4.9, STEEL)
		for side = 0, 3 do
			for row = 0, 2 do
				local card = kit.box(0, 0, 0, Vector3.new(1.2, 0.85, 0.08), cards[(side + row) % #cards + 1])
				card.CFrame = CFrame.new(info.at)
					* CFrame.Angles(0, side * math.pi / 2, 0)
					* CFrame.new(0, 1.7 + row * 1.15, -0.65)
					* CFrame.Angles(math.rad(8), 0, 0)
			end
		end
		twoSided(
			info.parent,
			CFrame.new(info.at + Vector3.new(0, 5.4, 0)),
			Vector2.new(2.6, 0.8),
			text("joke_postcard"),
			Color3.fromRGB(246, 244, 236)
		)
		body(info.parent, info.r, 4.6)
	end,

	-- scaunul pe care asteapta parintii
	waiting = function(info)
		local kit = Fillers.kit(info.parent, "Waiting", CFrame.new(info.at))
		local seat = Color3.fromRGB(104, 124, 112)
		kit.box(-1, 1.5, 0, Vector3.new(1.9, 0.25, 1.8), seat)
		kit.box(-1, 2.7, 0.85, Vector3.new(1.9, 2.2, 0.25), seat)
		for _, x in { -1.75, -0.25 } do
			for _, z in { -0.7, 0.7 } do
				kit.box(x, 0.75, z, Vector3.new(0.14, 1.5, 0.14), DARK)
			end
		end
		kit.tube(1.2, 0, 0, 0.3, 2, WOOD)
		kit.tube(1.2, 2, 0, 1.8, 0.16, WOOD)
		-- radio vechi si o cafea rece
		kit.box(1.1, 2.55, 0.2, Vector3.new(1.1, 0.75, 0.45), Color3.fromRGB(140, 74, 58))
		kit.wheel(0.85, 2.5, -0.04, 0.45, 0.06, DARK).CFrame *= CFrame.Angles(0, math.rad(90), 0)
		kit.box(1.55, 3.3, 0.3, Vector3.new(0.05, 0.9, 0.05), STEEL)
		kit.tube(1.5, 2.16, -0.5, 0.34, 0.45, WHITE)
		Jokes.note(
			info.parent,
			onWall(info.at.X - 1, 3.05, info.at.Z + 0.68, FRONT),
			Vector2.new(1.7, 0.9),
			"joke_parking"
		)
		body(info.parent, info.r, 2.4)
	end,

	vending = function(info)
		-- lipit de peretele din dreapta, cu fata spre magazin
		local frame = onWall(info.at.X, 0, info.at.Z, -Vector3.xAxis)
		local kit = Fillers.kit(info.parent, "Vending", frame)
		local w, d = info.size.Z, info.size.X
		kit.box(0, 3.5, 0, Vector3.new(w, 7, d), Color3.fromRGB(112, 46, 48))
		kit.box(0, 4, -d / 2 - 0.02, Vector3.new(w - 0.8, 4.8, 0.1), INK)
		for row = 0, 2 do
			kit.box(0, 2 + row * 1.5, -d / 2 - 0.2, Vector3.new(w - 0.9, 0.08, 0.4), STEEL)
			for column = 0, 2 do
				kit.item(
					({ "suc", "apa", "pufuleti" })[(row + column) % 3 + 1],
					(column - 1) * 0.95,
					2.05 + row * 1.5,
					-d / 2 - 0.25,
					0.6
				)
			end
		end
		kit.box(0, 0.9, -d / 2 - 0.05, Vector3.new(w - 1, 0.7, 0.1), INK)
		Jokes.note(
			info.parent,
			frame * CFrame.new(0, 4.6, -d / 2 - 0.62),
			Vector2.new(2.6, 1.5),
			"joke_vending",
			PAPER
		)
		body(info.parent, info.r, 7)
	end,

	atm = function(info)
		local frame = onWall(info.at.X, 0, info.at.Z, -Vector3.xAxis)
		local kit = Fillers.kit(info.parent, "Atm", frame)
		local w, d = info.size.Z, info.size.X
		kit.box(0, 2.6, 0, Vector3.new(w, 5.2, d), Color3.fromRGB(120, 132, 146))
		kit.box(0, 2.4, -d / 2 - 0.2, Vector3.new(w - 0.4, 0.2, 0.6), DARK)
		for index = 0, 5 do
			kit.box(
				(index % 3 - 1) * 0.35,
				2.54,
				-d / 2 - 0.1 - (index // 3) * 0.25,
				Vector3.new(0.24, 0.08, 0.16),
				WHITE
			)
		end
		board(info.parent, frame * CFrame.new(0, 3.6, -d / 2), w - 0.5, 1.4, text("joke_atm"), BLUE)
		board(info.parent, frame * CFrame.new(0, 5.7, 0), w, 0.9, "ATM", INK)
		body(info.parent, info.r, 5.2)
	end,

	-- raftul din spatele tejghelei, pe peretele din stanga
	backshelf = function(info)
		local frame = onWall(info.at.X, 0, info.at.Z, Vector3.xAxis)
		local kit = Fillers.kit(info.parent, "BackShelf", frame)
		local w, d = info.size.Z, info.size.X
		kit.box(0, 0.9, 0, Vector3.new(w, 1.8, d), Color3.fromRGB(150, 112, 72), Enum.Material.Wood)
		kit.box(
			0,
			3.2,
			d / 2 - 0.08,
			Vector3.new(w, 2.8, 0.15),
			Color3.fromRGB(176, 136, 92),
			Enum.Material.Wood
		)
		kit.box(0, 3.2, 0.1, Vector3.new(w, 0.12, d - 0.3), WOOD, Enum.Material.Wood)
		kit.box(0, 4.6, 0.1, Vector3.new(w, 0.12, d - 0.3), WOOD, Enum.Material.Wood)
		local things = { "zacusca", "cafea", "baterii", "ciocolata", "zacusca", "napolitane" }
		for index, id in things do
			local x = (index - (#things + 1) / 2) * w / #things
			kit.item(id, x, 1.8, 0, 0.75)
			kit.item(things[index % #things + 1], x, 3.27, 0, 0.75)
		end
		body(info.parent, info.r, 4.4)
	end,

	-- navete cu sticle goale
	bottles = function(info)
		local kit = Fillers.kit(info.parent, "BottleCrate", CFrame.new(info.at))
		local colors =
			{ Color3.fromRGB(150, 62, 56), Color3.fromRGB(196, 160, 70), Color3.fromRGB(70, 104, 140) }
		local glass = Color3.fromRGB(64, 104, 72)
		for index, levels in { 3, 2 } do
			local z = (index - 1.5) * info.size.Z / 2
			for level = 0, levels - 1 do
				kit.box(
					0,
					level * 1.1 + 0.5,
					z,
					Vector3.new(info.size.X, 1, info.size.Z / 2 - 0.15),
					colors[(index + level) % #colors + 1]
				)
			end
			for _, x in { -0.6, 0, 0.6 } do
				for _, side in { -0.4, 0.4 } do
					kit.tube(x, levels * 1.1 - 0.2, z + side, 0.3, 0.7, glass)
				end
			end
		end
		body(info.parent, info.r, 3.3)
	end,
}

function Fillers.store(parent: Instance, layout: Layout.Layout)
	local spec: Maps.MapSpec = layout.spec
	for _, prop in layout.props do
		local make = KINDS[prop.kind]
		if make then
			local r = prop.rect
			make({
				parent = parent,
				r = r,
				at = Vector3.new((r.x0 + r.x1) / 2, 0, (r.z0 + r.z1) / 2),
				size = Vector3.new(r.x1 - r.x0, 0, r.z1 - r.z0),
				item = prop.item or "",
				fun = spec.style == "fun",
			})
		end
	end
end

return Fillers
