--!strict
-- Tot ce face magazinul vesel: culori, baloane, stegulete, colt de joaca, produse uriase, mascote.
-- Nimic de aici nu schimba jocul. Ce ocupa loc pe jos vine din Layout, deci NPC-urile ocolesc.
-- Obiectele cu eticheta "Spin" se rotesc si cele cu "Bob" plutesc (pe client, in Controllers/Toys).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local ProductModels = require(ReplicatedStorage.Shared.ProductModels)
local Products = require(ReplicatedStorage.Shared.Products)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Build = require(script.Parent.Build)

local Decor = {}

local WHITE = Color3.new(1, 1, 1)
local CEILING = 14
local rainbow, part, soft, egg, tube = Build.rainbow, Build.part, Build.soft, Build.egg, Build.tube

local function text(key: string): string
	return Strings.get(Config.Language, key)
end

local function pastel(color: Color3, amount: number): Color3
	return color:Lerp(WHITE, amount)
end

local function balloon(parent: Instance, at: Vector3, color: Color3, size: number, anchorY: number?)
	local model = Instance.new("Model")
	model.Name = "Balloon"
	model.WorldPivot = CFrame.new(at)
	egg(model, "Balloon", CFrame.new(at), Vector3.new(size, size * 1.2, size), color)
	egg(
		model,
		"Shine",
		CFrame.new(at + Vector3.new(-0.22, 0.32, -0.3) * size),
		Vector3.new(0.2, 0.28, 0.16) * size,
		WHITE
	)
	model.Parent = parent
	CollectionService:AddTag(model, "Bob")
	if anchorY then
		local bottom = at.Y - size * 0.6
		local thread = part(
			parent,
			"Thread",
			Vector3.new(0.06, bottom - anchorY, 0.06),
			Vector3.new(at.X, (bottom + anchorY) / 2, at.Z),
			WHITE,
			nil
		)
		soft(thread)
	end
end

local function bunch(parent: Instance, base: Vector3, seed: number, height: number)
	for index = 0, 4 do
		local angle = index * 2.4 + seed
		local radius = if index == 0 then 0 else 1
		local at = base
			+ Vector3.new(
				math.cos(angle) * radius,
				height + (index % 3) * 0.9,
				math.sin(angle) * radius * 0.6
			)
		balloon(parent, at, rainbow(index + seed), 1.5, base.Y)
	end
end

-- Sir de stegulete intre doua puncte, usor lasat la mijloc
local function bunting(parent: Instance, from: Vector3, to: Vector3)
	local count = math.max(4, math.floor((to - from).Magnitude / 2))
	local side = (to - from).Unit
	for index = 0, count - 1 do
		local t = (index + 0.5) / count
		local at = from:Lerp(to, t) - Vector3.new(0, math.sin(t * math.pi) * 1.4, 0)
		-- romb: din profil se vede ca un triunghi agatat
		local flag = part(parent, "Flag", Vector3.new(0.95, 0.95, 0.06), at, rainbow(index + 1), nil)
		flag.CFrame = CFrame.lookAt(at, at + side:Cross(Vector3.yAxis)) * CFrame.Angles(0, 0, math.rad(45))
		soft(flag)
	end
end

local function sparkle(target: BasePart, color: Color3)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(0.35)
	emitter.Rate = 3
	emitter.Lifetime = NumberRange.new(1, 2)
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = 0.6
	emitter.Parent = target
end

-- Atractiile din coltul de joaca -------------------------------------------

local function gumballs(parent: Instance, center: Vector3)
	tube(parent, "Gumball", center, 3, 0.5, Color3.fromRGB(180, 30, 45))
	tube(parent, "Gumball", center + Vector3.new(0, 0.5, 0), 2, 1.8, rainbow(1))
	tube(parent, "Gumball", center + Vector3.new(0, 2.3, 0), 2.6, 0.3, rainbow(3))
	for index = 0, 23 do
		local angle, layer = index * 2.4, index // 8
		local radius = 1.1 - (index % 8) * 0.12
		local at = center
			+ Vector3.new(math.cos(angle) * radius, 3.05 + layer * 0.55, math.sin(angle) * radius)
		egg(parent, "Candy", CFrame.new(at), Vector3.one * 0.62, rainbow(index + 1))
	end
	local globe = egg(
		parent,
		"Globe",
		CFrame.new(center + Vector3.new(0, 4, 0)),
		Vector3.one * 3.5,
		Color3.fromRGB(215, 240, 255)
	)
	globe.Transparency = 0.7
	tube(parent, "Gumball", center + Vector3.new(0, 5.5, 0), 1.6, 0.4, rainbow(1))
	Build.smile(parent, CFrame.new(center + Vector3.new(0, 1.4, 1.02)) * CFrame.Angles(0, math.pi, 0), 1.6)
end

local function ballPit(parent: Instance, center: Vector3)
	for side = 0, 3 do
		local angle = side * math.pi / 2
		local wall = part(parent, "PitWall", Vector3.new(4.8, 1.5, 0.6), Vector3.zero, rainbow(side + 3), nil)
		wall.CFrame = CFrame.new(center + Vector3.new(0, 0.75, 0))
			* CFrame.Angles(0, angle, 0)
			* CFrame.new(0, 0, 2.1)
		local post = center
			+ Vector3.new(math.cos(angle + math.pi / 4) * 3, 0, math.sin(angle + math.pi / 4) * 3)
		tube(parent, "PitPost", post, 0.7, 2.6, rainbow(side + 1))
		egg(parent, "PitPost", CFrame.new(post + Vector3.new(0, 2.8, 0)), Vector3.one, rainbow(side + 5))
	end
	for index = 0, 35 do
		local column, row = index % 6, index // 6
		local wobble = math.sin(index * 12.9) * 0.2
		local at = center
			+ Vector3.new(
				(column - 2.5) * 0.66 + wobble,
				1.1 + math.abs(wobble) * 1.6,
				(row - 2.5) * 0.66 - wobble
			)
		egg(parent, "PitBall", CFrame.new(at), Vector3.one * 0.82, rainbow(index * 3 + row))
	end
end

local function rocket(parent: Instance, center: Vector3)
	tube(parent, "RocketBase", center, 4, 0.6, rainbow(5))
	tube(parent, "RocketBase", center + Vector3.new(0, 0.6, 0), 0.8, 0.8, Color3.fromRGB(200, 205, 215))
	local up = center + Vector3.new(0, 3.2, 0)
	egg(parent, "Rocket", CFrame.new(up), Vector3.new(2.2, 4.4, 2.2), WHITE)
	egg(parent, "Rocket", CFrame.new(up + Vector3.new(0, 1.55, 0)), Vector3.new(1.5, 1.6, 1.5), rainbow(1))
	egg(
		parent,
		"RocketWindow",
		CFrame.new(up + Vector3.new(0, 0.5, 0.92)),
		Vector3.new(1, 1, 0.5),
		rainbow(3)
	)
	egg(
		parent,
		"RocketWindow",
		CFrame.new(up + Vector3.new(0, 0.5, 1.02)),
		Vector3.new(0.75, 0.75, 0.5),
		Color3.fromRGB(120, 210, 255)
	)
	for index = 0, 2 do
		local fin = part(parent, "RocketFin", Vector3.new(0.3, 1.5, 1.3), Vector3.zero, rainbow(1), nil)
		fin.Shape = Enum.PartType.Wedge
		fin.CFrame = CFrame.new(up + Vector3.new(0, -1.4, 0))
			* CFrame.Angles(0, index * math.pi * 2 / 3, 0)
			* CFrame.new(0, 0, 1.2)
			* CFrame.Angles(0, math.pi, 0)
		soft(fin)
	end
	local flame =
		egg(parent, "Flame", CFrame.new(up + Vector3.new(0, -2.3, 0)), Vector3.new(0.9, 1.3, 0.9), rainbow(2))
	flame.Material = Enum.Material.Neon
	sparkle(flame, rainbow(3))
end

local function clawMachine(parent: Instance, center: Vector3)
	part(parent, "Claw", Vector3.new(3.8, 2.2, 3.8), center + Vector3.new(0, 1.1, 0), rainbow(7), nil)
	part(parent, "Claw", Vector3.new(3.8, 1, 3.8), center + Vector3.new(0, 5.8, 0), rainbow(6), nil)
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			part(
				parent,
				"Claw",
				Vector3.new(0.3, 3.2, 0.3),
				center + Vector3.new(x * 1.75, 3.8, z * 1.75),
				rainbow(6),
				nil
			)
		end
	end
	local window = part(
		parent,
		"ClawGlass",
		Vector3.new(3.4, 3.1, 3.4),
		center + Vector3.new(0, 3.75, 0),
		Color3.fromRGB(215, 240, 255),
		Enum.Material.Glass
	)
	window.Transparency = 0.8
	soft(window)
	-- premiile sunt chiar produse din magazin
	for index, id in { "inghetata", "lapte", "ciocolata", "oua", "suc" } do
		local angle = index * 2.5
		local at = center + Vector3.new(math.cos(angle) * 0.95, 2.2, math.sin(angle) * 0.95)
		ProductModels.place(parent, id, CFrame.new(at) * CFrame.Angles(0, angle, 0), 1)
	end
	local rope = part(
		parent,
		"ClawRope",
		Vector3.new(0.1, 1, 0.1),
		center + Vector3.new(0, 4.8, 0),
		Color3.fromRGB(90, 95, 105),
		nil
	)
	soft(rope)
	egg(
		parent,
		"ClawHand",
		CFrame.new(center + Vector3.new(0, 4.2, 0)),
		Vector3.new(0.8, 0.5, 0.8),
		Color3.fromRGB(190, 195, 205)
	)
	Build.smile(parent, CFrame.new(center + Vector3.new(0, 1.25, 1.95)) * CFrame.Angles(0, math.pi, 0), 1.9)
	sparkle(window, rainbow(7))
end

local ATTRACTIONS = { gumballs, ballPit, rocket, clawMachine }

-- Produsul-vedeta de la capatul unui rand, pe podium
local function podium(parent: Instance, r: Layout.Rect, productId: string, color: Color3)
	local center = Vector3.new((r.x0 + r.x1) / 2, 0, (r.z0 + r.z1) / 2)
	local width = math.min(r.x1 - r.x0, r.z1 - r.z0)
	tube(parent, "Podium", center, width, 0.7, color)
	tube(parent, "Podium", center + Vector3.new(0, 0.7, 0), width * 0.82, 0.25, WHITE)
	local hero = ProductModels.place(parent, productId, CFrame.new(center + Vector3.new(0, 0.95, 0)), 2.1)
	hero.Name = "Hero"
	CollectionService:AddTag(hero, "Spin")
	-- corp invizibil: nu se trece prin el
	local core = Build.block(parent, "PodiumBody", r, 0, 3.6, color, nil)
	core.Transparency = 1
	core.CastShadow = false
end

-- Fruct vesel pe perete. `facing` arata dinspre perete spre incapere.
local function fruitFace(parent: Instance, at: Vector3, facing: Vector3, size: number, color: Color3)
	local frame = CFrame.lookAt(at, at + facing)
	egg(parent, "Mascot", frame, Vector3.new(size, size, 0.5), color)
	egg(
		parent,
		"Mascot",
		frame * CFrame.new(size * 0.14, size * 0.54, 0) * CFrame.Angles(0, 0, math.rad(28)),
		Vector3.new(size * 0.42, size * 0.18, 0.3),
		Color3.fromRGB(70, 190, 80)
	)
	Build.smile(parent, frame * CFrame.new(0, 0, -0.26), size * 0.75)
end

-- Obiectele care dau personalitate fiecarui magazin -----------------------

local function cat(parent: Instance, at: Vector3)
	local fur, light = Color3.fromRGB(255, 160, 70), Color3.fromRGB(255, 236, 210)
	egg(parent, "Cat", CFrame.new(at + Vector3.new(0, 0.55, 0)), Vector3.new(1.1, 1, 1.9), fur)
	egg(parent, "Cat", CFrame.new(at + Vector3.new(0, 1.15, -0.85)), Vector3.new(1.05, 0.95, 0.95), fur)
	for side = -1, 1, 2 do
		local ear = part(
			parent,
			"CatEar",
			Vector3.new(0.12, 0.42, 0.4),
			at + Vector3.new(side * 0.32, 1.7, -0.8),
			fur,
			nil
		)
		ear.Shape = Enum.PartType.Wedge
		soft(ear)
		egg(
			parent,
			"Cat",
			CFrame.new(at + Vector3.new(side * 0.3, 0.2, -0.9)),
			Vector3.new(0.36, 0.3, 0.6),
			light
		)
	end
	Build.smile(parent, CFrame.new(at + Vector3.new(0, 1.2, -1.3)), 0.72)
	local tail = Instance.new("Model")
	tail.Name = "CatTail"
	tail.WorldPivot = CFrame.new(at + Vector3.new(0, 0.6, 0.9))
	egg(
		tail,
		"Cat",
		CFrame.new(at + Vector3.new(0.1, 1, 1.15)) * CFrame.Angles(math.rad(24), 0, 0),
		Vector3.new(0.3, 1.3, 0.3),
		fur
	)
	egg(tail, "Cat", CFrame.new(at + Vector3.new(0.1, 1.62, 1.4)), Vector3.new(0.34, 0.4, 0.34), light)
	tail.Parent = parent
	CollectionService:AddTag(tail, "Bob")
end

-- Sneaky, ratonul-mascota: masca de hot si coada in dungi
local function raccoon(parent: Instance, at: Vector3, scale: number)
	local grey, dark, light =
		Color3.fromRGB(150, 156, 172), Color3.fromRGB(58, 60, 76), Color3.fromRGB(240, 240, 246)
	local frame = CFrame.new(at) * CFrame.Angles(0, 0, 0)
	local function bit(x: number, y: number, z: number, size: Vector3, color: Color3, tilt: number?)
		egg(
			parent,
			"Raccoon",
			frame * CFrame.new(x * scale, y * scale, z * scale) * CFrame.Angles(0, 0, math.rad(tilt or 0)),
			size * scale,
			color
		)
	end
	bit(0, 1.3, 0, Vector3.new(1.7, 2, 1.4), grey)
	bit(0, 1.2, -0.45, Vector3.new(1.1, 1.4, 0.8), light)
	bit(0, 2.75, 0, Vector3.new(1.8, 1.45, 1.4), grey)
	bit(0, 2.8, -0.42, Vector3.new(1.66, 0.6, 0.75), dark)
	bit(0, 2.42, -0.6, Vector3.new(0.7, 0.5, 0.5), light)
	bit(0, 2.5, -0.86, Vector3.new(0.22, 0.17, 0.14), Color3.fromRGB(30, 28, 36))
	for side = -1, 1, 2 do
		bit(side * 0.66, 3.42, 0, Vector3.new(0.5, 0.6, 0.3), grey)
		bit(side * 0.66, 3.4, -0.1, Vector3.new(0.3, 0.4, 0.24), dark)
		bit(side * 0.34, 2.82, -0.74, Vector3.new(0.28, 0.34, 0.16), WHITE)
		bit(side * 0.32, 2.82, -0.82, Vector3.new(0.13, 0.18, 0.08), Color3.fromRGB(20, 20, 26))
		bit(side * 0.45, 0.25, -0.2, Vector3.new(0.7, 0.5, 1), dark)
		bit(side * 0.95, 1.6, -0.35, Vector3.new(0.45, 1, 0.45), grey, side * 24)
	end
	for ring = 0, 4 do
		bit(
			1 + ring * 0.24,
			0.7 + ring * 0.42,
			0.6,
			Vector3.new(0.8, 0.62, 0.7),
			if ring % 2 == 0 then grey else dark,
			-30
		)
	end
	-- tine prada in brate
	ProductModels.place(parent, "gogoasa", frame * CFrame.new(0, 0.95 * scale, -1.05 * scale), scale * 0.8)
end

local function clouds(parent: Instance, layout: Layout.Layout)
	for index = 1, math.floor(layout.width * layout.depth / 620) do
		local x = (index * 41.3) % (layout.width - 14) + 7
		local z = (index * 29.9) % (layout.depth - 16) + 8
		local cloud = Instance.new("Model")
		cloud.Name = "CloudPuff"
		local at = Vector3.new(x, 12.2, z)
		cloud.WorldPivot = CFrame.new(at)
		for puff = -1, 1 do
			local size = if puff == 0 then 3.4 else 2.3
			egg(
				cloud,
				"Cloud",
				CFrame.new(at + Vector3.new(puff * 1.5, if puff == 0 then 0.2 else -0.1, 0)),
				Vector3.new(size, size * 0.62, size * 0.75),
				WHITE
			)
		end
		cloud.Parent = parent
		CollectionService:AddTag(cloud, "Bob")
	end
end

local PROPS: { [Layout.PropKind]: (parent: Instance, center: Vector3, r: Layout.Rect) -> () } = {
	teddy = function(parent, center, r)
		tube(parent, "Podium", center, r.x1 - r.x0, 0.6, rainbow(7))
		ProductModels.place(parent, "ursulet", CFrame.new(center + Vector3.new(0, 0.6, 0)), 6.4)
		local core = Build.block(
			parent,
			"TeddyBody",
			{ x0 = r.x0 + 1.2, x1 = r.x1 - 1.2, z0 = r.z0 + 1.2, z1 = r.z1 - 1.2 },
			0,
			8.5,
			WHITE,
			nil
		)
		core.Transparency = 1
		core.CastShadow = false
	end,
	arcade = function(parent, center, r)
		local color = rainbow(math.floor(center.X) % 7 + 1)
		Build.block(parent, "Arcade", r, 0, 2.6, color, nil)
		Build.block(
			parent,
			"Arcade",
			{ x0 = r.x0, x1 = r.x1, z0 = r.z0 + 1.6, z1 = r.z1 },
			2.6,
			6.4,
			color,
			nil
		)
		Build.block(
			parent,
			"Arcade",
			{ x0 = r.x0, x1 = r.x1, z0 = r.z0 + 0.7, z1 = r.z1 },
			5.7,
			6.6,
			rainbow(3),
			nil
		)
		local screen = Build.block(
			parent,
			"ArcadeScreen",
			{ x0 = r.x0 + 0.35, x1 = r.x1 - 0.35, z0 = r.z0 + 1.5, z1 = r.z0 + 1.62 },
			3.3,
			5.5,
			Color3.fromRGB(80, 230, 200),
			Enum.Material.Neon
		)
		soft(screen)
		Build.smile(parent, CFrame.new(center.X, 4.4, r.z0 + 1.45), 1.5)
		egg(parent, "ArcadeStick", CFrame.new(center.X - 0.6, 3, r.z0 + 0.8), Vector3.one * 0.45, rainbow(1))
		egg(
			parent,
			"ArcadeButton",
			CFrame.new(center.X + 0.4, 2.65, r.z0 + 0.8),
			Vector3.new(0.4, 0.2, 0.4),
			rainbow(4)
		)
		egg(
			parent,
			"ArcadeButton",
			CFrame.new(center.X + 0.95, 2.65, r.z0 + 0.8),
			Vector3.new(0.4, 0.2, 0.4),
			rainbow(2)
		)
	end,
	mannequin = function(parent, center)
		-- alb si fara fata, ca sa nu fie luat drept client
		local pale = Color3.fromRGB(245, 240, 235)
		tube(parent, "MannequinBase", center, 2, 0.35, rainbow(5))
		tube(parent, "Mannequin", center + Vector3.new(0, 0.35, 0), 0.25, 1.7, Color3.fromRGB(170, 175, 185))
		egg(parent, "Mannequin", CFrame.new(center + Vector3.new(0, 5.35, 0)), Vector3.new(1, 1.2, 1), pale)
		ProductModels.place(parent, "tricou", CFrame.new(center + Vector3.new(0, 1.9, 0)), 2.7)
		ProductModels.place(parent, "ochelari", CFrame.new(center + Vector3.new(0, 4.62, -0.35)), 0.95)
	end,
	crate = function(parent, _, r)
		local wood, frame = Color3.fromRGB(206, 154, 98), Color3.fromRGB(150, 100, 58)
		for level = 0, 1 do
			local y = level * 3
			local shift = level * 0.25
			local area = { x0 = r.x0 + shift, x1 = r.x1 - shift, z0 = r.z0 + shift, z1 = r.z1 - shift }
			Build.block(parent, "Crate", area, y, y + 2.95, wood, Enum.Material.WoodPlanks)
			for _, height in { y, y + 2.6 } do
				local band =
					{ x0 = area.x0 - 0.08, x1 = area.x1 + 0.08, z0 = area.z0 - 0.08, z1 = area.z1 + 0.08 }
				soft(Build.block(parent, "CrateBand", band, height, height + 0.35, frame, Enum.Material.Wood))
			end
		end
	end,
	oven = function(parent, center, r)
		Build.block(parent, "Oven", r, 0, 6.6, Color3.fromRGB(214, 96, 70), Enum.Material.Brick)
		local mouth = Build.block(
			parent,
			"OvenFire",
			{ x0 = r.x0 - 0.06, x1 = r.x0, z0 = r.z0 + 1.2, z1 = r.z1 - 1.2 },
			2.4,
			4.6,
			Color3.fromRGB(255, 150, 40),
			Enum.Material.Neon
		)
		soft(mouth)
		sparkle(mouth, rainbow(2))
		tube(parent, "Chimney", center + Vector3.new(0, 6.6, 0), 1.8, 7.4, Color3.fromRGB(170, 74, 56))
		ProductModels.place(
			parent,
			"paine",
			CFrame.new(r.x0 - 0.9, 2.2, center.Z) * CFrame.Angles(0, math.pi / 2, 0),
			1.2
		)
	end,
	cat = function(parent, center)
		cat(parent, center)
	end,
	raccoon = function(parent, center)
		raccoon(parent, center, 1)
		local core =
			part(parent, "RaccoonBody", Vector3.new(2, 4, 2), center + Vector3.new(0, 2, 0), WHITE, nil)
		core.Transparency = 1
		core.CastShadow = false
	end,
}

function Decor.store(parent: Instance, layout: Layout.Layout)
	local width, depth = layout.width, layout.depth
	local middle = width / 2

	-- podeaua: sah pastel in fata, covor colorat pe fiecare culoar
	local tile = 5
	local columns = math.floor(width / tile)
	local tileWidth = width / columns
	for row = 0, 5 do
		for column = 0, columns - 1 do
			if (row + column) % 2 == 0 then
				local r = {
					x0 = column * tileWidth,
					x1 = (column + 1) * tileWidth,
					z0 = row * tile,
					z1 = (row + 1) * tile,
				}
				soft(
					Build.block(parent, "Tile", r, 0, 0.03, pastel(rainbow(column + row * 2 + 1), 0.62), nil)
				)
			end
		end
	end
	for _, runner in layout.runners do
		local r, color = runner.rect, rainbow(runner.tint)
		soft(Build.block(parent, "Runner", r, 0, 0.03, pastel(color, 0.62), nil))
		-- margine mai tare, ca la un covor
		for _, edge in
			{
				{ x0 = r.x0, x1 = r.x0 + 0.35, z0 = r.z0, z1 = r.z1 },
				{ x0 = r.x1 - 0.35, x1 = r.x1, z0 = r.z0, z1 = r.z1 },
			}
		do
			soft(Build.block(parent, "RunnerEdge", edge, 0, 0.05, pastel(color, 0.2), nil))
		end
	end

	-- semnul fiecarei zone si, deasupra lui, doua produse uriase din ce gasesti acolo
	for _, sign in layout.signs do
		local color = rainbow(sign.tint)
		local number = sign.zone.number
		local words = if number then tostring(number) else Strings.upper(text("zone_" .. sign.zone.id))
		local wide = if number then 3 else 8
		local plate = part(
			parent,
			"AisleSign",
			Vector3.new(wide, 1.8, 0.3),
			Vector3.new(sign.at.x, 9.4, sign.at.z),
			color,
			nil
		)
		soft(plate)
		Build.sign(plate, Enum.NormalId.Front, words, color, WHITE)
		Build.sign(plate, Enum.NormalId.Back, words, color, WHITE)
		for _, side in { -1, 1 } do
			local x = sign.at.x + side * (wide / 2 - 0.3)
			soft(
				part(
					parent,
					"Thread",
					Vector3.new(0.08, CEILING - 10.3, 0.08),
					Vector3.new(x, (CEILING + 10.3) / 2, sign.at.z),
					WHITE,
					nil
				)
			)
		end
		local shown: { [string]: boolean } = {}
		local count = 0
		for _, slot in layout.slots do
			local here = slot.zone.id == sign.zone.id and slot.zone.number == number
			local near = Layout.distance(slot.face, sign.at) < 45
			if count < 2 and here and near and not shown[slot.productId] then
				shown[slot.productId] = true
				count += 1
				local at = Vector3.new(sign.at.x + (count - 1.5) * 3.1, 10.5, sign.at.z)
				local giant = ProductModels.place(parent, slot.productId, CFrame.new(at), 1.9)
				giant.Name = "Giant"
				CollectionService:AddTag(giant, "Spin")
			end
		end
	end

	-- podiumurile de la capete
	local order = Layout.shuffle(Products.list, math.random)
	for index, r in layout.endcaps do
		podium(parent, r, order[(index - 1) % #order + 1].id, rainbow(index + 1))
	end

	-- coltul de joaca
	for index, r in layout.attractions do
		local center = Vector3.new((r.x0 + r.x1) / 2, 0, (r.z0 + r.z1) / 2)
		soft(Build.tube(parent, "PlayRug", center, 6.4, 0.06, pastel(rainbow(index * 2), 0.35)))
		ATTRACTIONS[(index - 1) % #ATTRACTIONS + 1](parent, center)
		local core = Build.block(parent, "PlayBody", r, 0, 2.4, WHITE, nil)
		core.Transparency = 1
		core.CastShadow = false
	end

	for _, item in layout.props do
		local r = item.rect
		local center = Vector3.new((r.x0 + r.x1) / 2, 0, (r.z0 + r.z1) / 2)
		PROPS[item.kind](parent, center, r)
	end
	if layout.spec.plan == "corner" then
		cat(parent, Vector3.new(6.5, 3.2, 18.4))
	elseif layout.spec.plan == "market" then
		raccoon(parent, Vector3.new(layout.entrance.x - 14, 0, -6), 1.5)
	else
		clouds(parent, layout)
	end

	-- stegulete peste coridoare si baloane la usi si la case
	bunting(parent, Vector3.new(0.5, 12.6, 9.5), Vector3.new(width - 0.5, 12.6, 9.5))
	bunting(parent, Vector3.new(0.5, 12.6, 24), Vector3.new(width - 0.5, 12.6, 24))
	bunting(parent, Vector3.new(0.5, 12.6, depth - 8), Vector3.new(width - 0.5, 12.6, depth - 8))
	bunch(parent, Vector3.new(layout.entrance.x - 5, 1, 1.2), 1, 6)
	bunch(parent, Vector3.new(layout.exit.x + 5.2, 1, 1.2), 4, 6)
	for _, register in layout.registers do
		local at = Vector3.new(register.counter.x0 + 0.5, 3.1, register.counter.z0 + 0.4)
		balloon(parent, at + Vector3.new(0, 3.2, 0), rainbow(register.id * 2), 1.3, at.Y)
	end

	-- pe pereti: trei dungi de curcubeu si mascote-fruct care zambesc
	for stripe = 0, 2 do
		local y = 9.6 + stripe * 0.5
		for _, x in { 0.12, width - 0.12 } do
			soft(
				part(
					parent,
					"Rainbow",
					Vector3.new(0.12, 0.5, depth),
					Vector3.new(x, y, depth / 2),
					rainbow(stripe * 2 + 1),
					nil
				)
			)
		end
	end
	local spots = math.max(2, math.floor(depth / 24))
	for index = 1, spots - 1 do
		local z = index * depth / spots
		fruitFace(parent, Vector3.new(0.2, 6.6, z), Vector3.xAxis, 3.4, rainbow(index))
		if not Layout.byCabins(layout, z, 3) then
			fruitFace(parent, Vector3.new(width - 0.2, 6.6, z), -Vector3.xAxis, 3.4, rainbow(index + 3))
		end
	end

	-- zidul din fata, pe dinauntru si pe dinafara: sir de fructe care fac cu ochiul
	local from, to = layout.exit.x + 9.5, layout.entrance.x - 9.5
	local faces = math.max(1, math.floor((to - from) / 7))
	for index = 1, faces do
		local x = from + (index - 0.5) * (to - from) / faces
		local bounce = if index % 2 == 0 then 1 else 0
		fruitFace(parent, Vector3.new(x, 6 + bounce, 0.2), Vector3.zAxis, 3.2, rainbow(index + 1))
		fruitFace(parent, Vector3.new(x, 5 + bounce * 0.5, -1.5), -Vector3.zAxis, 2.8, rainbow(index + 4))
	end
	for stripe = 0, 2 do
		local y = 9.6 + stripe * 0.5
		local half = middle - Layout.OFFICE_DOOR_HALF
		for _, x in { half / 2, width - half / 2 } do
			soft(
				part(
					parent,
					"Rainbow",
					Vector3.new(half, 0.5, 0.12),
					Vector3.new(x, y, depth - 0.12),
					rainbow(stripe * 2 + 1),
					nil
				)
			)
		end
	end

	-- plafonul: buline colorate
	for index = 1, math.floor(width * depth / 260) do
		local x = (index * 37.7) % (width - 6) + 3
		local z = (index * 23.3) % (depth - 6) + 3
		egg(
			parent,
			"CeilingDot",
			CFrame.new(x, CEILING - 0.05, z),
			Vector3.new(2.4, 0.25, 2.4),
			pastel(rainbow(index), 0.35)
		)
	end

	-- in fata magazinului: produse uriase care te cheama inauntru, si o arcada de baloane
	local fronts = { { layout.exit.x + 7.5, "inghetata" }, { layout.entrance.x - 7.5, "suc" } }
	for index, spot in fronts :: { { any } } do
		local base = Vector3.new(spot[1], 0, -6)
		tube(parent, "Podium", base, 4.4, 0.8, rainbow(index * 3))
		local giant = ProductModels.place(parent, spot[2], CFrame.new(base + Vector3.new(0, 0.8, 0)), 3.6)
		CollectionService:AddTag(giant, "Spin")
	end
	for step = 0, 12 do
		local angle = math.pi * step / 12
		local at = Vector3.new(layout.entrance.x + math.cos(angle) * 5.2, 1 + math.sin(angle) * 9.6, -4.6)
		egg(parent, "Arch", CFrame.new(at), Vector3.one * 1.7, rainbow(step + 1))
	end
	local banner =
		part(parent, "PlaySign", Vector3.new(9, 1.6, 0.2), Vector3.new(middle, 11.6, 0.3), rainbow(7), nil)
	soft(banner)
	Build.sign(banner, Enum.NormalId.Back, text("sign_play"), rainbow(7), WHITE)
end

-- Parcarea dintre runde
function Decor.lobby(parent: Instance, center: Vector3)
	local function at(x: number, y: number, z: number): Vector3
		return center + Vector3.new(x, y, z)
	end
	-- drumul curcubeu spre magazin
	for index = 0, 6 do
		soft(
			part(
				parent,
				"Path",
				Vector3.new(3.4, 0.06, 38),
				at((index - 3) * 3.4, 0.03, -18),
				rainbow(index + 1),
				nil
			)
		)
	end
	-- parada produselor uriase
	local parade = { "inghetata", "lapte", "cascaval", "suc", "ciocolata", "oua", "paine", "iaurt" }
	for index, id in parade do
		local side = if index % 2 == 0 then 1 else -1
		local spot = at(side * 24, 0, -26 + ((index - 1) // 2) * 14)
		tube(parent, "Podium", spot, 8, 1, rainbow(index))
		local giant = ProductModels.place(
			parent,
			id,
			CFrame.lookAt(spot + Vector3.new(0, 1, 0), center + Vector3.new(0, 1, 0)),
			5.5
		)
		CollectionService:AddTag(giant, "Spin")
		balloon(parent, spot + Vector3.new(side * 5, 8, 0), rainbow(index + 2), 2.4, 0)
	end
	-- arcada de baloane deasupra drumului
	for step = 0, 20 do
		local angle = math.pi * step / 20
		egg(
			parent,
			"Arch",
			CFrame.new(at(math.cos(angle) * 18, 1 + math.sin(angle) * 20, -8)),
			Vector3.one * 2.6,
			rainbow(step + 1)
		)
	end
	bunting(parent, at(-62, 17, -20), at(-18, 14, -8))
	bunting(parent, at(18, 14, -8), at(62, 17, -20))
	-- joaca
	gumballs(parent, at(-46, 0, -20))
	ballPit(parent, at(-46, 0, -6))
	rocket(parent, at(46, 0, -20))
	clawMachine(parent, at(46, 0, -6))
	-- copaci rotunzi, flori si nori
	for index = 0, 15 do
		local side = if index % 2 == 0 then 1 else -1
		local tree = at(side * (80 + (index * 7) % 22), 0, -70 + (index // 2) * 20)
		tube(parent, "Trunk", tree, 1.6, 7, Color3.fromRGB(140, 92, 60))
		egg(
			parent,
			"Crown",
			CFrame.new(tree + Vector3.new(0, 10, 0)),
			Vector3.new(9, 9, 9),
			pastel(rainbow(index + 3), 0.25)
		)
	end
	for index = 0, 9 do
		local cloud = at(-100 + index * 22, 44 + (index % 3) * 7, -70 - (index % 4) * 10)
		for puff = -1, 1 do
			local size = if puff == 0 then 13 else 9
			egg(
				parent,
				"Cloud",
				CFrame.new(cloud + Vector3.new(puff * 6, 0, 0)),
				Vector3.new(size, size * 0.6, size * 0.7),
				WHITE
			)
		end
	end
	local sun = CFrame.lookAt(at(-52, 38, -66), at(0, 10, 0))
	local disk = egg(parent, "Sun", sun, Vector3.new(20, 20, 6), rainbow(3))
	disk.Material = Enum.Material.Neon
	Build.smile(parent, sun * CFrame.new(0, 0, -3), 15)
end

-- Scena castigatorilor. Se vede doar prin camera ei, deci are doar fata.
function Decor.stage(parent: Instance, center: Vector3)
	local stage = Instance.new("Model")
	stage.Name = "Stage"
	local function at(x: number, y: number, z: number): Vector3
		return center + Vector3.new(x, y, z)
	end
	part(stage, "StageFloor", Vector3.new(46, 1.5, 18), at(0, 0.75, -2), Color3.fromRGB(94, 60, 170), nil)
	for index = 0, 10 do
		local tile = part(
			stage,
			"StageTile",
			Vector3.new(4, 0.08, 17),
			at((index - 5) * 4.1, 1.53, -2),
			pastel(rainbow(index + 1), 0.25),
			nil
		)
		soft(tile)
	end
	part(stage, "Ground", Vector3.new(160, 1, 90), at(0, -0.5, 10), Color3.fromRGB(58, 38, 112), nil)

	-- fundal: raze de curcubeu care pornesc din spatele castigatorilor
	part(stage, "Backdrop", Vector3.new(110, 60, 1), at(0, 25, -16), Color3.fromRGB(72, 46, 150), nil)
	for index = 0, 12 do
		local ray = part(stage, "Ray", Vector3.new(3.4, 46, 0.3), Vector3.zero, rainbow(index + 1), nil)
		ray.CFrame = CFrame.new(at(0, 3, -15.2 + index * 0.05)) -- decalate, ca sa nu palpaie
			* CFrame.Angles(0, 0, math.rad((index - 6) * 14))
			* CFrame.new(0, 25, 0)
		soft(ray)
	end
	-- cortina
	for side = -1, 1, 2 do
		for fold = 0, 4 do
			local cloth = part(
				stage,
				"Curtain",
				Vector3.new(34, 3, 3),
				Vector3.zero,
				Color3.fromRGB(226, 44, 66 + fold % 2 * 18),
				nil
			)
			cloth.Shape = Enum.PartType.Cylinder
			cloth.CFrame = CFrame.new(at(side * (17.5 + fold * 2.4), 17, -12 + fold * 0.9))
				* CFrame.Angles(0, 0, math.rad(90))
			soft(cloth)
		end
		bunch(stage, at(side * 15.5, 1.5, -7), 2 + side, 5)
		tube(stage, "Podium", at(side * 13, 1.5, -9.5), 5, 1, rainbow(4 + side))
		local prize = ProductModels.place(
			stage,
			if side < 0 then "inghetata" else "lapte",
			CFrame.new(at(side * 13, 2.5, -9.5)) * CFrame.Angles(0, math.pi, 0),
			3.4
		)
		CollectionService:AddTag(prize, "Spin")
	end
	local board = part(stage, "WinnersSign", Vector3.new(20, 3.4, 0.5), at(0, 13.4, -12), rainbow(3), nil)
	soft(board)
	Build.sign(board, Enum.NormalId.Back, text("sign_winners"), rainbow(3), Color3.fromRGB(200, 30, 60))
	for index = 0, 14 do
		-- beculete in jurul firmei
		for _, y in { 11.4, 15.4 } do
			local bulb = egg(
				stage,
				"Bulb",
				CFrame.new(at((index - 7) * 1.46, y, -11.6)),
				Vector3.one * 0.55,
				Color3.fromRGB(255, 244, 200)
			)
			bulb.Material = Enum.Material.Neon
		end
	end
	for index = -1, 1 do
		local lamp = part(stage, "StageLamp", Vector3.one, at(index * 9, 15, 9), WHITE, nil)
		lamp.Transparency = 1
		soft(lamp)
		local light = Instance.new("PointLight")
		light.Range = 34
		light.Brightness = 1.3
		light.Parent = lamp
	end
	-- camera: castigatorii in stanga-centru, ca tabelul cu rezultate sa incapa in dreapta
	local camera = part(stage, "StageCamera", Vector3.one, at(5, 7, 23), WHITE, nil)
	camera.CFrame = CFrame.lookAt(at(5, 7, 23), at(5, 5.6, 0))
	camera.Transparency = 1
	soft(camera)
	CollectionService:AddTag(camera, "StageCamera")
	stage.Parent = parent
end

return Decor
