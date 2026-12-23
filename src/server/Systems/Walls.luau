--!strict
-- Ce umple peretii, partea de sus a rafturilor si parcarea din fata. Nimic de aici nu te opreste
-- din mers (in afara de masini) si nimic nu ascunde pe cineva de shopkeeper.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local ProductModels = require(ReplicatedStorage.Shared.ProductModels)
local Products = require(ReplicatedStorage.Shared.Products)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Build = require(script.Parent.Build)
local Fillers = require(script.Parent.Fillers)
local Jokes = require(script.Parent.Jokes)
local Looks = require(script.Parent.Looks)

local Walls = {}

local part, soft = Build.part, Build.soft
local board, onWall = Looks.board, Looks.onWall
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(34, 36, 42)
local DARK = Color3.fromRGB(62, 66, 74)
local STEEL = Color3.fromRGB(176, 182, 190)
local LEFT, RIGHT = Vector3.xAxis, -Vector3.xAxis -- incotro priveste peretele din stanga / dreapta
local SHELF_TOP = 4.6

local function text(key: string): string
	return Strings.get(Config.Language, key)
end

-- Litere mari scrise direct pe perete
local function lettering(
	parent: Instance,
	frame: CFrame,
	size: Vector2,
	words: string,
	wall: Color3,
	ink: Color3
)
	local plate = part(parent, "Lettering", Vector3.new(size.X, size.Y, 0.1), Vector3.zero, wall, nil)
	plate.CFrame = frame
	soft(plate)
	plate.Transparency = 1 -- se vad doar literele, nu si placa
	Build.sign(plate, Enum.NormalId.Front, words, wall, ink)
	local gui = plate:FindFirstChildOfClass("SurfaceGui")
	local label = if gui then gui:FindFirstChildOfClass("TextLabel") else nil
	if label then
		label.BackgroundTransparency = 1
	end
end

-- Reclama inramata: un produs urias pe fundal colorat
local function picture(parent: Instance, frame: CFrame, size: Vector2, id: string, back: Color3, rim: Color3)
	local kit = Fillers.kit(parent, "Picture", frame)
	kit.box(0, 0, 0, Vector3.new(size.X, size.Y, 0.15), rim)
	kit.box(0, 0, -0.08, Vector3.new(size.X - 0.4, size.Y - 0.4, 0.12), back)
	local scale = size.Y * 0.36
	local product = Products.byId[id]
	kit.item(id, -size.X * 0.27, -size.Y * 0.3, -0.75, scale)
	board(
		parent,
		frame * CFrame.new(size.X * 0.23, 0, -0.1),
		size.X * 0.42,
		size.Y * 0.4,
		Strings.upper(if Config.Language == "ro" then product.ro else product.en),
		back
	)
end

local function clock(
	parent: Instance,
	frame: CFrame,
	size: number,
	hour: number,
	label: string?,
	wall: Color3
)
	local kit = Fillers.kit(parent, "Clock", frame * CFrame.Angles(0, math.rad(90), 0))
	kit.wheel(0, 0, 0, size, 0.2, INK)
	kit.wheel(0.06, 0, 0, size * 0.88, 0.2, WHITE)
	local hands = Fillers.kit(parent, "Clock", frame * CFrame.new(0, 0, -0.18))
	local long = hands.box(0, 0, 0, Vector3.new(0.08, size * 0.38, 0.05), INK)
	long.CFrame *= CFrame.Angles(0, 0, math.rad(-hour * 47)) * CFrame.new(0, size * 0.17, 0)
	local short = hands.box(0, 0, 0, Vector3.new(0.12, size * 0.26, 0.05), INK)
	short.CFrame *= CFrame.Angles(0, 0, math.rad(-hour * 30)) * CFrame.new(0, size * 0.11, 0)
	if label then
		lettering(
			parent,
			frame * CFrame.new(0, -size * 0.8, 0),
			Vector2.new(size * 1.5, 0.7),
			label,
			wall,
			INK
		)
	end
end

local function extinguisher(parent: Instance, frame: CFrame)
	local kit = Fillers.kit(parent, "Extinguisher", frame)
	kit.tube(0, -0.8, -0.35, 0.6, 1.5, Color3.fromRGB(196, 44, 40))
	kit.tube(0, 0.7, -0.35, 0.22, 0.35, INK)
	kit.box(0, 1.6, -0.05, Vector3.new(0.9, 0.9, 0.06), Color3.fromRGB(196, 44, 40))
end

-- Marfa pusa deasupra rafturilor
local function shelfTops(parent: Instance, layout: Layout.Layout)
	local style = layout.spec.style
	local cartons = {
		Color3.fromRGB(196, 158, 112),
		Color3.fromRGB(182, 144, 100),
		Color3.fromRGB(224, 226, 228),
		Color3.fromRGB(150, 170, 192),
	}
	local giants = Layout.shuffle(
		{ "ursulet", "minge", "ratusca", "pepene", "tort", "masinuta", "gogoasa", "cuburi" },
		math.random
	)
	local count = 0
	for _, shelf in layout.shelves do
		if shelf.display ~= "shelf" then
			continue
		end
		local r = shelf.rect
		local alongZ = r.z1 - r.z0 > r.x1 - r.x0
		local length = if alongZ then r.z1 - r.z0 else r.x1 - r.x0
		local depth = if alongZ then r.x1 - r.x0 else r.z1 - r.z0
		local middle = Vector3.new((r.x0 + r.x1) / 2, SHELF_TOP, (r.z0 + r.z1) / 2)
		local frame = CFrame.new(middle) * CFrame.Angles(0, if alongZ then math.rad(90) else 0, 0)
		if style == "fun" then
			if shelf.normal then
				continue -- acolo sunt afisele
			end
			for index = 1, math.floor(length / Layout.SEGMENT) do
				count += 1
				local x = (index - 0.5) * Layout.SEGMENT - length / 2
				ProductModels.place(
					parent,
					giants[(count - 1) % #giants + 1],
					frame
						* CFrame.new(x, 0, 0)
						* CFrame.Angles(0, math.rad(if count % 2 == 0 then 90 else -90), 0),
					1.7
				)
			end
		else
			local spots = math.floor(length / 4)
			for index = 1, spots do
				if math.random() < (if style == "real" then 0.72 else 0.4) then
					local wide, tall = 1.8 + math.random() * 1.5, 0.7 + math.random() * 0.6
					local box = part(
						parent,
						"TopStock",
						Vector3.new(wide, tall, math.min(depth - 0.5, 1.6 + math.random() * 1.4)),
						Vector3.zero,
						cartons[math.random(1, #cartons)],
						Enum.Material.Cardboard
					)
					box.CFrame = frame
						* CFrame.new((index - 0.5) * length / spots - length / 2, tall / 2, 0)
						* CFrame.Angles(0, math.rad(math.random(-6, 6)), 0)
					soft(box)
				end
			end
		end
	end
end

local function car(parent: Instance, frame: CFrame, color: Color3, getaway: boolean)
	local kit = Fillers.kit(parent, "Car", frame)
	local glass = Color3.fromRGB(60, 74, 88)
	local shell = kit.box(0, 1.5, 0, Vector3.new(4.6, 1.5, 9.4), color)
	shell.CanCollide = true
	kit.box(0, 2.9, 0.4, Vector3.new(4, 1.4, 4.9), glass)
	kit.box(0, 3.65, 0.4, Vector3.new(4.1, 0.2, 4.6), color)
	for _, x in { -2.2, 2.2 } do
		for _, z in { -2.9, 2.9 } do
			kit.wheel(x, 0.85, z, 1.7, 0.5, INK)
			kit.wheel(x * 1.03, 0.85, z, 0.9, 0.5, STEEL)
		end
		kit.box(x * 0.72, 1.7, 4.72, Vector3.new(0.9, 0.45, 0.06), Color3.fromRGB(255, 244, 200))
		kit.box(x * 0.72, 1.7, -4.72, Vector3.new(0.9, 0.45, 0.06), Color3.fromRGB(180, 40, 40))
	end
	if getaway then
		-- masca de hot pe parbriz, ochi si un sac pe plafon
		kit.box(0, 3, 2.88, Vector3.new(4.1, 0.9, 0.08), INK)
		for _, x in { -0.9, 0.9 } do
			kit.ball(x, 3, 2.95, Vector3.new(0.8, 0.6, 0.1), WHITE)
			kit.ball(x + 0.12, 3, 3, Vector3.new(0.3, 0.34, 0.1), INK)
		end
		kit.ball(0, 4.6, 0.2, Vector3.new(2.2, 1.9, 2), Color3.fromRGB(186, 156, 108))
		kit.tube(0, 5.4, 0.2, 0.7, 0.6, Color3.fromRGB(168, 138, 92))
	end
	board(
		parent,
		frame * CFrame.new(0, 1.2, 4.75) * CFrame.Angles(0, math.pi, 0),
		1.8,
		0.55,
		text(if getaway then "joke_plate" else "sign_plate"),
		WHITE
	)
end

local function hyper(parent: Instance, layout: Layout.Layout, wall: Color3)
	local width, depth = layout.width, layout.depth
	local blue, pale = Looks.of(layout.spec).sign(1), Color3.fromRGB(226, 234, 242)

	lettering(parent, onWall(0.1, 15.8, 47, LEFT), Vector2.new(30, 3), text("sign_groceries"), wall, blue)
	lettering(parent, onWall(0.1, 15.8, 90, LEFT), Vector2.new(30, 3), text("joke_aisle"), wall, blue)
	for _, entry in { { "toys", 44 }, { "tech", 68 }, { "clothes", 95 } } do
		lettering(
			parent,
			onWall(width - 0.1, 15.8, entry[2] :: number, RIGHT),
			Vector2.new(20, 3),
			Strings.upper(text("zone_" .. entry[1] :: string)),
			wall,
			blue
		)
	end
	lettering(
		parent,
		onWall(60, 15.8, 0.1, Vector3.zAxis),
		Vector2.new(56, 3),
		text("joke_slogan"),
		wall,
		blue
	)
	lettering(
		parent,
		onWall(28, 15.8, depth - 0.1, -Vector3.zAxis),
		Vector2.new(24, 3),
		text("sign_fresh"),
		wall,
		blue
	)
	lettering(
		parent,
		onWall(98, 15.8, depth - 0.1, -Vector3.zAxis),
		Vector2.new(24, 3),
		text("sign_frozen"),
		wall,
		blue
	)

	local function row(frames: { CFrame }, ids: { string }, size: Vector2)
		for index, frame in frames do
			local tinted = index % 2 == 0
			picture(parent, frame, size, ids[(index - 1) % #ids + 1], if tinted then blue else pale, STEEL)
		end
	end
	row({
		onWall(0.1, 8.6, 36, LEFT),
		onWall(0.1, 8.6, 47, LEFT),
		onWall(0.1, 8.6, 58, LEFT),
		onWall(0.1, 8.6, 79, LEFT),
		onWall(0.1, 8.6, 90, LEFT),
		onWall(0.1, 8.6, 101, LEFT),
	}, { "cafea", "suc", "ciocolata", "paste", "detergent", "pufuleti" }, Vector2.new(8, 4.2))
	row({
		onWall(width - 0.1, 8.6, 38, RIGHT),
		onWall(width - 0.1, 8.6, 50, RIGHT),
		onWall(width - 0.1, 8.6, 64, RIGHT),
		onWall(width - 0.1, 8.6, 73, RIGHT),
	}, { "masinuta", "ursulet", "consola", "camera" }, Vector2.new(8, 4.2))
	row({
		onWall(93, 8.4, 0.1, Vector3.zAxis),
		onWall(103.5, 8.4, 0.1, Vector3.zAxis),
	}, { "banane", "pepene" }, Vector2.new(8, 4.2))
	local back: { CFrame } = {}
	for _, x in { 10, 24, 38, 86, 100, 114 } do
		table.insert(back, onWall(x, 9.9, depth - 0.1, -Vector3.zAxis))
	end
	row(back, { "lapte", "cascaval", "iaurt", "inghetata", "oua", "salam" }, Vector2.new(8, 3.4))

	-- trei ceasuri, trei ore gresite
	for index, key in { "joke_clock_1", "joke_clock_2", "joke_clock_3" } do
		clock(
			parent,
			onWall(width / 2 + (index - 2) * 5, 15.9, depth - 0.12, -Vector3.zAxis),
			2.6,
			index * 3.4,
			text(key),
			wall
		)
	end
	for _, z in { 28, 69 } do
		extinguisher(parent, onWall(0.1, 3.4, z, LEFT))
	end
	Jokes.note(
		parent,
		onWall(width - 0.1, 6, 28, RIGHT),
		Vector2.new(4.6, 2.6),
		"joke_height",
		Color3.fromRGB(255, 246, 190)
	)

	-- parcarea
	local spots = {
		{ 20.5, Color3.fromRGB(148, 152, 158) },
		{ 29.5, Color3.fromRGB(70, 72, 80) },
		{ 56.5, Color3.fromRGB(226, 228, 230) },
		{ 65.5, Color3.fromRGB(48, 70, 108) },
		{ 92.5, Color3.fromRGB(132, 48, 50) },
		{ 101.5, Color3.fromRGB(148, 152, 158) },
	}
	for index, spot in spots do
		car(parent, CFrame.new(spot[1] :: number, -0.3, -26), spot[2] :: Color3, index == 2)
	end
	for _, x in { 43, 79 } do
		local kit = Fillers.kit(parent, "ParkingLamp", CFrame.new(x, -0.3, -26))
		kit.tube(0, 0, 0, 1.2, 1.4, Color3.fromRGB(228, 190, 60))
		kit.tube(0, 1.4, 0, 0.4, 14, DARK)
		kit.box(0, 15.5, 0, Vector3.new(5, 0.3, 1), DARK)
	end
end

local function corner(parent: Instance, layout: Layout.Layout, wall: Color3)
	local width, depth = layout.width, layout.depth
	local cream, beige = Color3.fromRGB(246, 240, 222), Color3.fromRGB(206, 196, 172)

	-- reclame vechi, putin decolorate
	for _, entry in { { "cafea", 36 }, { "paste", 49 } } do
		picture(
			parent,
			onWall(0.1, 7.6, entry[2] :: number, LEFT),
			Vector2.new(6, 3.2),
			entry[1] :: string,
			cream,
			DARK
		)
	end
	for _, entry in { { "suc", 37 }, { "sapun", 49 } } do
		picture(
			parent,
			onWall(width - 0.1, 7.6, entry[2] :: number, RIGHT),
			Vector2.new(6, 3.2),
			entry[1] :: string,
			beige,
			DARK
		)
	end
	lettering(
		parent,
		onWall(35, 9.4, depth - 0.1, -Vector3.zAxis),
		Vector2.new(12, 1.4),
		text("joke_cold"),
		wall,
		Build.rgb(layout.spec.accent)
	)
	clock(parent, onWall(0.12, 9.2, 13.5, LEFT), 2, 5, nil, wall)
	extinguisher(parent, onWall(width - 0.1, 3.4, 29, RIGHT))

	-- avizierul: hartii prinse in pioneze
	local kit = Fillers.kit(parent, "Noticeboard", onWall(0.1, 5.6, 25.5, LEFT))
	kit.box(0, 0, 0, Vector3.new(6, 3.6, 0.2), Color3.fromRGB(120, 88, 58), Enum.Material.Wood)
	kit.box(0, 0, -0.06, Vector3.new(5.5, 3.1, 0.2), Color3.fromRGB(196, 156, 108), Enum.Material.Cardboard)
	for index = 0, 4 do
		local paper = kit.box(
			(index % 3 - 1) * 1.7,
			if index < 3 then 0.75 else -0.75,
			-0.2,
			Vector3.new(1.2, 1.2, 0.04),
			({ WHITE, cream, Color3.fromRGB(190, 212, 226), WHITE, Color3.fromRGB(236, 206, 206) })[index + 1]
		)
		paper.CFrame *= CFrame.Angles(0, 0, math.rad((index * 5) % 9 - 4))
	end
	Jokes.note(parent, onWall(0.4, 4.85, 23.7, LEFT), Vector2.new(1.7, 1.3), "joke_cat")

	-- aerul conditionat care picura, cutia electrica si teava de sub tavan
	local cooler = Fillers.kit(parent, "Cooler", onWall(width - 0.1, 9.4, 21.5, RIGHT))
	cooler.box(0, 0, -0.6, Vector3.new(4.6, 1.5, 1.2), Color3.fromRGB(232, 230, 222))
	cooler.box(0, -0.5, -1.22, Vector3.new(4.2, 0.12, 0.06), DARK)
	cooler.box(0, -0.25, -1.22, Vector3.new(4.2, 0.12, 0.06), DARK)
	local fuse = Fillers.kit(parent, "FuseBox", onWall(width - 0.1, 5.4, 25.5, RIGHT))
	fuse.box(0, 0, -0.2, Vector3.new(1.8, 2.4, 0.4), Color3.fromRGB(168, 172, 170))
	Jokes.note(
		parent,
		onWall(width - 0.55, 5.6, 25.5, RIGHT),
		Vector2.new(1.5, 1),
		"joke_fuse",
		Color3.fromRGB(255, 220, 90)
	)
	local pipe = part(parent, "Pipe", Vector3.new(depth, 0.4, 0.4), Vector3.zero, beige, nil)
	pipe.Shape = Enum.PartType.Cylinder
	pipe.CFrame = CFrame.new(width - 0.5, 10.9, depth / 2) * CFrame.Angles(0, math.rad(90), 0)
	soft(pipe)

	-- in fata: o masina parcata pe lung si o cutie postala
	car(
		parent,
		CFrame.new(23, -0.3, -21) * CFrame.Angles(0, math.rad(90), 0),
		Color3.fromRGB(122, 134, 120),
		false
	)
	local mail = Fillers.kit(parent, "Mailbox", CFrame.new(-5, 0, -4))
	mail.box(0, 1.8, 0, Vector3.new(1.8, 3, 1.6), Color3.fromRGB(48, 70, 108))
	mail.box(0, 2.6, -0.82, Vector3.new(1.2, 0.18, 0.06), INK)
	local hydrant = Fillers.kit(parent, "Hydrant", CFrame.new(width + 6, 0, -9))
	hydrant.tube(0, 0, 0, 1, 2, Color3.fromRGB(176, 60, 52))
	hydrant.ball(0, 2.1, 0, Vector3.new(1.1, 0.9, 1.1), Color3.fromRGB(176, 60, 52))
end

local function cheerful(parent: Instance, layout: Layout.Layout)
	local width, depth = layout.width, layout.depth
	-- peretele de deasupra frigiderelor
	for index, x in { 12, 32, 62, 82 } do
		local color = Build.rainbow(index * 2 + 3)
		board(
			parent,
			onWall(x, 8.45, depth - 0.1, -Vector3.zAxis),
			13,
			1.5,
			text("joke_cool_" .. index),
			color
		)
	end
	for index, x in { 26, 62 } do
		car(parent, CFrame.new(x, -0.3, -26), Build.rainbow(index * 2 + 3), index == 1)
	end
	-- umbrelute colorate deasupra zonei din fata
	for index = 0, 5 do
		local kit = Fillers.kit(
			parent,
			"Umbrella",
			CFrame.new(18 + index * (width - 36) / 5, 11.6, 14 + (index % 2) * 5)
		)
		for ring, size in { 3.6, 2.4, 1.1 } do
			kit.tube(0, ring * 0.28, 0, size, 0.3, if ring == 2 then WHITE else Build.rainbow(index + 1))
		end
		kit.tube(0, -1.6, 0, 0.12, 1.9, WHITE)
	end
end

function Walls.store(parent: Instance, layout: Layout.Layout)
	local wall = Build.rgb(layout.spec.wall)
	shelfTops(parent, layout)
	if layout.spec.style == "real" then
		hyper(parent, layout, wall)
	elseif layout.spec.style == "plain" then
		corner(parent, layout, wall)
	else
		cheerful(parent, layout)
	end
end

return Walls
