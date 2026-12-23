--!strict
-- Magazinele care arata a magazine adevarate: Cloudies (hipermarket) si Corner Shop (banal).
-- Culorile sunt in Looks; aici sunt obiectele. Umorul vine din Jokes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local ProductModels = require(ReplicatedStorage.Shared.ProductModels)
local Products = require(ReplicatedStorage.Shared.Products)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Build = require(script.Parent.Build)
local Jokes = require(script.Parent.Jokes)
local Looks = require(script.Parent.Looks)

local RealDecor = {}

local part, soft, egg, tube, block = Build.part, Build.soft, Build.egg, Build.tube, Build.block

local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(34, 36, 42)
local STEEL = Color3.fromRGB(176, 182, 190)
local DARK = Color3.fromRGB(62, 66, 74)
local WOOD = Color3.fromRGB(198, 156, 106)
local PAPER = Color3.fromRGB(255, 246, 190)

local function text(key: string): string
	return Strings.get(Config.Language, key)
end

local function onWall(x: number, y: number, z: number, facing: Vector3): CFrame
	local at = Vector3.new(x, y, z)
	return CFrame.lookAt(at, at + facing)
end

-- Panou cu text pe o fata, prins de perete sau agatat
local function board(
	parent: Instance,
	frame: CFrame,
	width: number,
	height: number,
	words: string,
	color: Color3
): Part
	local plate = part(parent, "Board", Vector3.new(width, height, 0.2), Vector3.zero, color, nil)
	plate.CFrame = frame
	soft(plate)
	Build.sign(plate, Enum.NormalId.Front, words, color, Looks.ink(color))
	return plate
end

-- Panourile agatate: numarul culoarului si ce gasesti acolo, ca intr-un magazin adevarat
local function hangingSigns(parent: Instance, layout: Layout.Layout, look: Looks.Look)
	local simple = layout.spec.style == "plain"
	for _, sign in layout.signs do
		local color = look.sign(sign.tint)
		local number = sign.zone.number
		local words = if number then tostring(number) else Strings.upper(text("zone_" .. sign.zone.id))
		local width, height, y = if number then 2 else 7, 1.2, 9
		if not simple then
			width, height, y = if number then 5 else 13, if number then 3.2 else 2.4, 11.6
			if number then
				local shown: { [string]: boolean } = {}
				local count = 0
				for _, slot in layout.slots do
					local here = slot.zone.id == "aisle" and slot.zone.number == number
					if
						here
						and count < 2
						and Layout.distance(slot.face, sign.at) < 40
						and not shown[slot.productId]
					then
						shown[slot.productId] = true
						count += 1
						local product = Products.byId[slot.productId]
						words ..= "\n" .. (if Config.Language == "ro" then product.ro else product.en)
					end
				end
			end
		end
		local plate = board(parent, CFrame.new(sign.at.x, y, sign.at.z), width, height, words, color)
		Build.sign(plate, Enum.NormalId.Back, words, color, Looks.ink(color))
		for _, side in { -1, 1 } do
			local top = y + height / 2
			local x = sign.at.x + side * (width / 2 - 0.3)
			soft(
				part(
					parent,
					"Rod",
					Vector3.new(0.08, look.height - top, 0.08),
					Vector3.new(x, (look.height + top) / 2, sign.at.z),
					STEEL,
					nil
				)
			)
		end
	end
end

-- Palet de lemn cu marfa stivuita si o tablita cu pretul
local function pallet(parent: Instance, r: Layout.Rect, productId: string, scale: number)
	for index = 0, 3 do
		local step = (r.x1 - r.x0) / 4
		block(
			parent,
			"Pallet",
			{ x0 = r.x0 + index * step + 0.05, x1 = r.x0 + (index + 1) * step - 0.05, z0 = r.z0, z1 = r.z1 },
			0.25,
			0.42,
			WOOD,
			Enum.Material.Wood
		)
	end
	block(
		parent,
		"Pallet",
		{ x0 = r.x0 + 0.1, x1 = r.x1 - 0.1, z0 = r.z0 + 0.1, z1 = r.z1 - 0.1 },
		0,
		0.25,
		Color3.fromRGB(150, 112, 72),
		Enum.Material.Wood
	)
	local across = math.max(1, math.floor((r.x1 - r.x0) / (1.5 * scale)))
	local deep = math.max(1, math.floor((r.z1 - r.z0) / (1.3 * scale)))
	block(
		parent,
		"Carton",
		{ x0 = r.x0 + 0.15, x1 = r.x1 - 0.15, z0 = r.z0 + 0.15, z1 = r.z1 - 0.15 },
		0.42,
		1.9,
		Color3.fromRGB(196, 158, 112),
		Enum.Material.Cardboard
	)
	for column = 1, across do
		for row = 1, deep do
			local x = r.x0 + (column - 0.5) * (r.x1 - r.x0) / across
			local z = r.z0 + (row - 0.5) * (r.z1 - r.z0) / deep
			ProductModels.place(parent, productId, CFrame.new(x, 1.92, z), scale)
		end
	end
	local core = block(parent, "PalletBody", r, 0, 3.4, WOOD, nil)
	core.Transparency = 1
	core.CastShadow = false
end

local function cart(parent: Instance, at: Vector3)
	local basket = part(
		parent,
		"Cart",
		Vector3.new(2, 1.3, 1.9),
		at + Vector3.new(0, 2, 0),
		STEEL,
		Enum.Material.DiamondPlate
	)
	basket.Transparency = 0.45
	soft(basket)
	soft(
		part(
			parent,
			"Cart",
			Vector3.new(1.9, 0.12, 1.7),
			at + Vector3.new(0, 0.75, 0),
			STEEL,
			Enum.Material.Metal
		)
	)
	soft(
		part(
			parent,
			"CartHandle",
			Vector3.new(0.16, 0.16, 1.9),
			at + Vector3.new(-1.2, 2.9, 0),
			Color3.fromRGB(30, 84, 150),
			nil
		)
	)
	for _, x in { -0.8, 0.8 } do
		for _, z in { -0.75, 0.75 } do
			local wheel = part(parent, "CartWheel", Vector3.new(0.14, 0.46, 0.46), Vector3.zero, INK, nil)
			wheel.Shape = Enum.PartType.Cylinder
			wheel.CFrame = CFrame.new(at + Vector3.new(x, 0.25, z)) * CFrame.Angles(0, math.rad(90), 0)
			soft(wheel)
		end
	end
end

local function basketStacks(parent: Instance, x: number)
	for index = 0, 1 do
		local at = x - index * 2.4
		for level = 0, 4 do
			block(
				parent,
				"BasketStack",
				{ x0 = at - 0.95, z0 = 0.2, x1 = at + 0.95, z1 = 1.6 },
				level * 0.42,
				level * 0.42 + 0.34,
				Color3.fromRGB(205, 50, 50),
				nil
			)
		end
	end
end

local function windows(parent: Instance, layout: Layout.Layout, height: number)
	local left, right = layout.exit.x + 5.5, layout.entrance.x - 5.5
	local count = math.max(1, math.floor((right - left) / 9))
	local width = (right - left) / count
	for index = 1, count do
		local x = left + (index - 0.5) * width
		soft(
			part(
				parent,
				"WindowFrame",
				Vector3.new(width - 0.5, height + 0.6, 0.2),
				Vector3.new(x, height / 2 + 1.4, -1.1),
				DARK,
				nil
			)
		)
		local glass = part(
			parent,
			"Window",
			Vector3.new(width - 1, height, 0.2),
			Vector3.new(x, height / 2 + 1.4, -1.2),
			Color3.fromRGB(150, 178, 192),
			Enum.Material.Glass
		)
		glass.Reflectance = 0.25
		soft(glass)
	end
end

local PROPS: { [string]: (parent: Instance, center: Vector3, r: Layout.Rect) -> () } = {
	mannequin = function(parent, center)
		-- alb si fara fata, ca sa nu fie luat drept client
		local pale = Color3.fromRGB(245, 240, 235)
		tube(parent, "MannequinBase", center, 2, 0.35, DARK)
		tube(parent, "Mannequin", center + Vector3.new(0, 0.35, 0), 0.25, 1.7, STEEL)
		egg(parent, "Mannequin", CFrame.new(center + Vector3.new(0, 5.35, 0)), Vector3.new(1, 1.2, 1), pale)
		ProductModels.place(parent, "tricou", CFrame.new(center + Vector3.new(0, 1.9, 0)), 2.7)
		ProductModels.place(parent, "ochelari", CFrame.new(center + Vector3.new(0, 4.62, -0.35)), 0.95)
	end,
	crate = function(parent, center, r)
		local frame = Color3.fromRGB(150, 100, 58)
		for level = 0, 1 do
			local y, shift = level * 3, level * 0.25
			local area = { x0 = r.x0 + shift, x1 = r.x1 - shift, z0 = r.z0 + shift, z1 = r.z1 - shift }
			block(parent, "Crate", area, y, y + 2.95, WOOD, Enum.Material.WoodPlanks)
			for _, height in { y, y + 2.6 } do
				local band =
					{ x0 = area.x0 - 0.08, x1 = area.x1 + 0.08, z0 = area.z0 - 0.08, z1 = area.z1 + 0.08 }
				soft(block(parent, "CrateBand", band, height, height + 0.35, frame, Enum.Material.Wood))
			end
		end
		Jokes.note(
			parent,
			onWall(r.x0 - 0.12, 1.6, center.Z, -Vector3.xAxis),
			Vector2.new(2.4, 1.1),
			"joke_fragile"
		)
	end,
	ballbin = function(parent, center, r)
		-- cosul de sarma cu mingi, prezent in orice hipermarket
		for _, x in { r.x0 + 0.1, r.x1 - 0.1 } do
			for _, z in { r.z0 + 0.1, r.z1 - 0.1 } do
				part(
					parent,
					"BinPost",
					Vector3.new(0.2, 6.4, 0.2),
					Vector3.new(x, 3.2, z),
					STEEL,
					Enum.Material.Metal
				)
			end
		end
		for _, y in { 0.4, 3.2, 6.3 } do
			for _, side in { -1, 1 } do
				soft(
					part(
						parent,
						"BinRail",
						Vector3.new(r.x1 - r.x0, 0.14, 0.14),
						Vector3.new(center.X, y, center.Z + side * 2.4),
						STEEL,
						Enum.Material.Metal
					)
				)
				soft(
					part(
						parent,
						"BinRail",
						Vector3.new(0.14, 0.14, r.z1 - r.z0),
						Vector3.new(center.X + side * 2.4, y, center.Z),
						STEEL,
						Enum.Material.Metal
					)
				)
			end
		end
		for layer = 0, 2 do
			for index = 0, 3 do
				local x, z = (index % 2 - 0.5) * 2.2, (index // 2 - 0.5) * 2.2
				ProductModels.place(
					parent,
					"minge",
					CFrame.new(center + Vector3.new(x, 0.3 + layer * 1.9, z))
						* CFrame.Angles(0, index + layer, 0),
					1.85
				)
			end
		end
		local core = block(parent, "BinBody", r, 0, 6, WHITE, nil)
		core.Transparency = 1
		core.CastShadow = false
	end,
	demo = function(parent, center, r)
		block(parent, "DemoTable", r, 2.5, 2.8, Color3.fromRGB(232, 232, 230), nil)
		block(
			parent,
			"DemoTable",
			{ x0 = r.x0 + 0.5, x1 = r.x1 - 0.5, z0 = r.z0 + 0.5, z1 = r.z1 - 0.5 },
			0,
			2.5,
			DARK,
			nil
		)
		for index, id in { "laptop", "telefon", "camera", "consola", "laptop" } do
			local x = r.x0 + (index - 0.5) * (r.x1 - r.x0) / 5
			ProductModels.place(parent, id, CFrame.new(x, 2.82, center.Z), 1.15)
		end
	end,
	service = function(parent, _, r)
		local desk = { x0 = r.x0 + 4.5, x1 = r.x1, z0 = r.z0 + 1.2, z1 = r.z1 }
		block(parent, "ServiceDesk", desk, 0, 3.2, Color3.fromRGB(226, 228, 230), nil)
		block(
			parent,
			"ServiceDesk",
			{ x0 = desk.x0 - 0.1, x1 = desk.x1 + 0.1, z0 = desk.z0, z1 = desk.z1 + 0.15 },
			3.2,
			3.4,
			DARK,
			nil
		)
		for _, x in { desk.x0 + 2.5, desk.x1 - 2.5 } do
			soft(
				part(
					parent,
					"Monitor",
					Vector3.new(1.8, 1.2, 0.12),
					Vector3.new(x, 4.2, desk.z0 + 0.7),
					INK,
					nil
				)
			)
		end
		board(
			parent,
			onWall((desk.x0 + desk.x1) / 2, 8.4, 0.15, Vector3.zAxis),
			11,
			1.7,
			text("sign_service"),
			Color3.fromRGB(30, 84, 150)
		)
		board(
			parent,
			onWall((desk.x0 + desk.x1) / 2, 6.6, 0.15, Vector3.zAxis),
			5,
			1,
			text("sign_serving"),
			INK
		)
		Jokes.skeleton(parent, Vector3.new(r.x0 + 1.6, 0, r.z0 + 1.3))
	end,
	pallet = function(parent, center, r)
		pallet(parent, r, "apa", 1.25)
		board(
			parent,
			onWall(center.X, 5.2, r.z1 - 0.3, Vector3.zAxis),
			2.6,
			1.3,
			text("sign_special"),
			Color3.fromRGB(250, 250, 248)
		)
		soft(
			part(
				parent,
				"Rod",
				Vector3.new(0.1, 2.8, 0.1),
				Vector3.new(center.X, 3.3, r.z1 - 0.45),
				STEEL,
				nil
			)
		)
	end,
	carts = function(parent, center, r)
		local count = math.floor((r.x1 - r.x0 - 1) / 1.35)
		for index = 1, count do
			cart(parent, Vector3.new(r.x0 + 0.9 + (index - 1) * 1.35, 0, center.Z))
		end
		local core = block(parent, "CartsBody", r, 0, 3, STEEL, nil)
		core.Transparency = 1
		core.CastShadow = false
	end,
	beach = function(parent, center, r)
		block(parent, "Sand", r, 0, 0.35, Color3.fromRGB(236, 214, 164), Enum.Material.Sand)
		Jokes.palm(parent, Vector3.new(r.x0 + 1.4, 0.2, center.Z - 1), 6, 4)
		Jokes.flamingo(parent, Vector3.new(r.x1 - 1.3, 0.35, center.Z - 0.6))
		ProductModels.place(parent, "minge", CFrame.new(r.x1 - 2.9, 0.35, r.z1 - 1.3), 1.4)
		ProductModels.place(
			parent,
			"ratusca",
			CFrame.new(r.x0 + 3.4, 0.35, r.z1 - 1) * CFrame.Angles(0, math.pi, 0),
			1.2
		)
		-- sezlong
		local towel = part(
			parent,
			"Lounger",
			Vector3.new(1.7, 0.2, 2.8),
			Vector3.new(center.X, 1.1, center.Z + 0.3),
			Color3.fromRGB(70, 130, 190),
			Enum.Material.Fabric
		)
		soft(towel)
		local back = part(
			parent,
			"Lounger",
			Vector3.new(1.7, 0.2, 1.7),
			Vector3.zero,
			Color3.fromRGB(70, 130, 190),
			Enum.Material.Fabric
		)
		back.CFrame = CFrame.new(center.X, 1.7, center.Z - 1.65) * CFrame.Angles(math.rad(48), 0, 0)
		soft(back)
		for _, x in { -0.7, 0.7 } do
			for _, z in { -0.9, 1.5 } do
				soft(
					part(
						parent,
						"Lounger",
						Vector3.new(0.14, 0.8, 0.14),
						Vector3.new(center.X + x, 0.7, center.Z + z),
						WHITE,
						nil
					)
				)
			end
		end
		board(
			parent,
			onWall(center.X + 1.4, 10.4, 0.15, Vector3.zAxis),
			10,
			2,
			text("joke_summer"),
			Color3.fromRGB(250, 250, 248)
		)
		local core = block(parent, "BeachBody", r, 0, 2.2, WHITE, nil)
		core.Transparency = 1
		core.CastShadow = false
	end,
	freezer = function(parent, center, r)
		block(parent, "Freezer", r, 0, 2.7, Color3.fromRGB(240, 242, 244), nil)
		block(
			parent,
			"FreezerInside",
			{ x0 = r.x0 + 0.3, x1 = r.x1 - 0.3, z0 = r.z0 + 0.3, z1 = r.z1 - 0.3 },
			2.7,
			2.74,
			Color3.fromRGB(190, 215, 230),
			nil
		)
		for index = 1, 4 do
			local x = r.x0 + (index - 0.5) * (r.x1 - r.x0) / 4
			ProductModels.place(
				parent,
				"inghetata",
				CFrame.new(x, 2.75, center.Z) * CFrame.Angles(0, math.pi, 0),
				0.85
			)
		end
		local lid = block(
			parent,
			"FreezerLid",
			{ x0 = r.x0 + 0.1, x1 = r.x1 - 0.1, z0 = r.z0 + 0.1, z1 = r.z1 - 0.1 },
			3.75,
			3.85,
			Color3.fromRGB(190, 220, 235),
			Enum.Material.Glass
		)
		lid.Transparency = 0.6
		soft(lid)
		board(
			parent,
			onWall(center.X, 1.5, r.z1 + 0.05, Vector3.zAxis),
			4.6,
			1,
			text("sign_icecream"),
			Color3.fromRGB(70, 130, 180)
		)
	end,
	newsstand = function(parent, center, r)
		block(parent, "Newsstand", r, 0, 4.6, Color3.fromRGB(120, 92, 66), Enum.Material.Wood)
		local covers = {
			Color3.fromRGB(196, 82, 74),
			Color3.fromRGB(84, 122, 168),
			Color3.fromRGB(214, 186, 96),
			Color3.fromRGB(110, 148, 104),
		}
		for row = 0, 2 do
			for column = 0, 3 do
				local x = r.x0 + 0.55 + column * (r.x1 - r.x0 - 0.3) / 4
				soft(
					part(
						parent,
						"Magazine",
						Vector3.new(0.75, 1.05, 0.06),
						Vector3.new(x, 1 + row * 1.25, r.z1 + 0.04),
						covers[(row * 3 + column) % #covers + 1],
						nil
					)
				)
			end
		end
		board(
			parent,
			onWall(center.X, 5.1, r.z1 - 0.2, Vector3.zAxis),
			4,
			0.8,
			text("sign_news"),
			Color3.fromRGB(246, 244, 236)
		)
	end,
}

local function hyper(parent: Instance, layout: Layout.Layout, look: Looks.Look)
	local width, depth, height = layout.width, layout.depth, look.height
	local blue = look.sign(1)

	-- rosturile din podeaua lustruita
	for x = 12, width - 6, 12 do
		soft(
			part(
				parent,
				"Joint",
				Vector3.new(0.06, 0.02, depth),
				Vector3.new(x, 0.005, depth / 2),
				Color3.fromRGB(172, 175, 178),
				nil
			)
		)
	end
	for z = 12, depth - 6, 12 do
		soft(
			part(
				parent,
				"Joint",
				Vector3.new(width, 0.02, 0.06),
				Vector3.new(width / 2, 0.005, z),
				Color3.fromRGB(172, 175, 178),
				nil
			)
		)
	end

	-- grinzi de otel si tubulatura
	local steel = Color3.fromRGB(150, 156, 164)
	for z = 8, depth, 18 do
		for _, y in { height - 0.4, height - 1.7 } do
			soft(
				part(
					parent,
					"Truss",
					Vector3.new(width, 0.3, 0.3),
					Vector3.new(width / 2, y, z),
					steel,
					Enum.Material.Metal
				)
			)
		end
		for index = 0, math.floor(width / 8) do
			local web =
				part(parent, "Truss", Vector3.new(0.18, 1.9, 0.18), Vector3.zero, steel, Enum.Material.Metal)
			web.CFrame = CFrame.new(index * 8 + 2, height - 1.05, z)
				* CFrame.Angles(0, 0, math.rad(if index % 2 == 0 then 45 else -45))
			soft(web)
		end
	end
	for _, x in { width * 0.3, width * 0.78 } do
		local duct = part(
			parent,
			"Duct",
			Vector3.new(depth - 8, 2, 2),
			Vector3.zero,
			Color3.fromRGB(190, 196, 202),
			Enum.Material.Metal
		)
		duct.Shape = Enum.PartType.Cylinder
		duct.CFrame = CFrame.new(x, height - 3, depth / 2) * CFrame.Angles(0, math.rad(90), 0)
		soft(duct)
	end

	-- o singura dunga discreta pe pereti
	for _, x in { 0.08, width - 0.08 } do
		soft(part(parent, "Band", Vector3.new(0.08, 0.7, depth), Vector3.new(x, 12.4, depth / 2), blue, nil))
	end
	soft(part(parent, "Band", Vector3.new(width, 0.7, 0.08), Vector3.new(width / 2, 12.4, 0.08), blue, nil))
	soft(
		part(
			parent,
			"Band",
			Vector3.new(width, 0.7, 0.08),
			Vector3.new(width / 2, 12.4, depth - 0.08),
			blue,
			nil
		)
	)

	-- covor gri doar la haine
	for _, runner in layout.runners do
		if runner.tint == 3 and runner.rect.x0 > 71 then
			soft(
				block(
					parent,
					"Carpet",
					runner.rect,
					0,
					0.03,
					Color3.fromRGB(128, 132, 140),
					Enum.Material.Fabric
				)
			)
		end
	end
	local order = Layout.shuffle(
		{ "suc", "apa", "conserva", "paste", "cafea", "detergent", "hartie", "pufuleti" },
		math.random
	)
	for index, r in layout.endcaps do
		pallet(parent, r, order[(index - 1) % #order + 1], 0.95)
	end

	-- glumele: se vad doar daca te uiti
	local front, left, right = Vector3.zAxis, Vector3.xAxis, -Vector3.xAxis
	local cream = Color3.fromRGB(250, 250, 246)
	board(parent, onWall(layout.exit.x + 11, 8.2, 0.15, front), 11, 2, text("joke_thanks"), blue)
	Jokes.note(
		parent,
		onWall(layout.exit.x + 21.5, 6.6, 0.1, front),
		Vector2.new(5, 3.4),
		"joke_days",
		cream,
		Color3.fromRGB(190, 40, 40)
	)
	Jokes.note(
		parent,
		onWall(layout.exit.x + 29.5, 6.4, 0.1, front),
		Vector2.new(5.4, 3),
		"joke_broom",
		PAPER
	)
	Jokes.note(parent, onWall(0.1, 7, 24, left), Vector2.new(5.4, 2.8), "joke_swept", cream)
	Jokes.note(parent, onWall(0.1, 6.6, 68, left), Vector2.new(4.4, 3), "joke_sock", PAPER)
	Jokes.note(parent, onWall(width - 0.1, 7.2, 80, right), Vector2.new(5, 2.6), "joke_npc", cream)
	Jokes.wetFloor(parent, Vector3.new(47, 0, 26.5))
	Jokes.palm(parent, Vector3.new(width - 1.8, 0, 22), 7.5, 2)
	Jokes.palm(parent, Vector3.new(1.8, 0, 26), 7.5, -2)
	Jokes.palm(parent, Vector3.new(width - 2, 0, 110), 7, 3)
	basketStacks(parent, layout.entrance.x - 6.5)

	-- in fata: copertina dreapta, stalpi, parcare
	windows(parent, layout, 6.4)
	local canopy = part(
		parent,
		"Canopy",
		Vector3.new(width + 2, 0.7, 6),
		Vector3.new(width / 2, 10, -4),
		Color3.fromRGB(222, 224, 226),
		nil
	)
	soft(canopy)
	soft(
		part(
			parent,
			"CanopyEdge",
			Vector3.new(width + 2, 0.75, 0.2),
			Vector3.new(width / 2, 10, -7.05),
			blue,
			nil
		)
	)
	for x = 3, width - 2, 14 do
		local bollard =
			tube(parent, "Bollard", Vector3.new(x, 0, -12.5), 0.9, 2.6, Color3.fromRGB(228, 190, 60))
		soft(bollard)
	end
	for x = -20, width + 20, 9 do
		soft(part(parent, "ParkingLine", Vector3.new(0.35, 0.04, 14), Vector3.new(x, -0.27, -26), WHITE, nil))
	end
	for index = 0, 5 do
		cart(parent, Vector3.new(width * 0.5 + index * 1.35, 0, -13.4))
	end
	for _, x in { layout.exit.x + 6.5, layout.entrance.x - 6.5 } do
		Jokes.palm(parent, Vector3.new(x, 0, -8.5), 8, if x < width / 2 then -3 else 3)
	end
	board(parent, onWall(layout.exit.x + 24, 4.6, -14.6, -Vector3.zAxis), 6, 2, text("joke_getaway"), blue)
	soft(
		part(
			parent,
			"Rod",
			Vector3.new(0.2, 3.6, 0.2),
			Vector3.new(layout.exit.x + 24, 1.8, -14.5),
			STEEL,
			nil
		)
	)
end

local function corner(parent: Instance, layout: Layout.Layout, look: Looks.Look)
	local width, depth, height = layout.width, layout.depth, look.height

	-- placi de tavan, ca intr-un birou vechi
	for x = 6, width - 2, 6 do
		soft(
			part(
				parent,
				"CeilingGrid",
				Vector3.new(0.1, 0.05, depth),
				Vector3.new(x, height - 0.03, depth / 2),
				Color3.fromRGB(196, 193, 184),
				nil
			)
		)
	end
	for z = 6, depth - 2, 6 do
		soft(
			part(
				parent,
				"CeilingGrid",
				Vector3.new(width, 0.05, 0.1),
				Vector3.new(width / 2, height - 0.03, z),
				Color3.fromRGB(196, 193, 184),
				nil
			)
		)
	end
	-- plinta
	for _, x in { 0.06, width - 0.06 } do
		soft(
			part(
				parent,
				"Skirting",
				Vector3.new(0.1, 0.6, depth),
				Vector3.new(x, 0.3, depth / 2),
				Color3.fromRGB(120, 110, 96),
				nil
			)
		)
	end
	for index, r in layout.endcaps do
		pallet(parent, r, if index % 2 == 0 then "apa" else "suc", 0.95)
	end

	local front, left, right = Vector3.zAxis, Vector3.xAxis, -Vector3.xAxis
	-- pisica pe tejghea, cu placuta ei
	Jokes.cat(parent, Vector3.new(6.5, 3.2, 18.4))
	Jokes.note(parent, onWall(6.5, 2.4, 20.06, front), Vector2.new(1.9, 0.7), "joke_manager")
	Jokes.note(parent, onWall(0.1, 6.4, 10, left), Vector2.new(4.2, 2.6), "joke_credit", PAPER)
	Jokes.note(parent, onWall(0.1, 6.2, 17, left), Vector2.new(3.8, 2.4), "joke_wifi")
	Jokes.note(parent, onWall(19.6, 6.6, 0.1, front), Vector2.new(5.4, 2.4), "joke_everything", PAPER)
	Jokes.note(parent, onWall(12, 6.6, 59.4, -front), Vector2.new(3.6, 2.2), "joke_back")
	Jokes.palm(parent, Vector3.new(44.3, 0, 60), 5.6, 9)
	Jokes.note(parent, onWall(width - 0.1, 4.6, 63.5, right), Vector2.new(3.4, 1.9), "joke_water")
	Jokes.wetFloor(parent, Vector3.new(24, 0, 63))
	-- galeata de sub tavanul care curge
	tube(parent, "Bucket", Vector3.new(21, 0, 57.6), 1.2, 1.1, Color3.fromRGB(90, 130, 170))
	egg(
		parent,
		"Drip",
		CFrame.new(21, 4.5, 57.6),
		Vector3.new(0.16, 0.34, 0.16),
		Color3.fromRGB(130, 190, 230)
	)
	egg(
		parent,
		"Stain",
		CFrame.new(21, height - 0.04, 57.6),
		Vector3.new(2.6, 0.06, 2.1),
		Color3.fromRGB(190, 176, 138)
	)
	basketStacks(parent, layout.entrance.x + 6.2)

	-- in fata: o copertina simpla, o banca, un cos de gunoi
	windows(parent, layout, 5)
	local accent = Build.rgb(layout.spec.accent)
	local awning =
		part(parent, "Awning", Vector3.new(width + 1, 0.2, 3.4), Vector3.zero, accent, Enum.Material.Fabric)
	awning.CFrame = CFrame.new(width / 2, 8.4, -2.6) * CFrame.Angles(math.rad(-16), 0, 0)
	soft(awning)
	block(parent, "Bench", { x0 = 16, x1 = 23, z0 = -3.6, z1 = -1.9 }, 1.5, 1.8, WOOD, Enum.Material.Wood)
	for _, x in { 17, 22 } do
		block(parent, "Bench", { x0 = x - 0.15, x1 = x + 0.15, z0 = -3.4, z1 = -2.1 }, 0, 1.5, DARK, nil)
	end
	tube(parent, "Bin", Vector3.new(27, 0, -2.8), 1.7, 2.8, Color3.fromRGB(84, 96, 88))
	Jokes.note(parent, onWall(layout.entrance.x - 6.6, 5.4, -1.45, -front), Vector2.new(3, 2), "joke_open")
end

function RealDecor.store(parent: Instance, layout: Layout.Layout)
	local look = Looks.of(layout.spec)
	hangingSigns(parent, layout, look)
	for _, item in layout.props do
		local r = item.rect
		local make = PROPS[item.kind]
		if make then
			make(parent, Vector3.new((r.x0 + r.x1) / 2, 0, (r.z0 + r.z1) / 2), r)
		end
	end
	if layout.spec.style == "real" then
		hyper(parent, layout, look)
	else
		corner(parent, layout, look)
	end
end

return RealDecor
