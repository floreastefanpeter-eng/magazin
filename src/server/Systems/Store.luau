--!strict
-- Construieste magazinul din planul calculat in Shared/Layout. Totul e facut din cod:
-- nicio piesa nu trebuie pusa de mana in Studio.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local ProductModels = require(ReplicatedStorage.Shared.ProductModels)
local Products = require(ReplicatedStorage.Shared.Products)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Build = require(script.Parent.Build)
local Decor = require(script.Parent.Decor)
local Fillers = require(script.Parent.Fillers)
local Looks = require(script.Parent.Looks)
local RealDecor = require(script.Parent.RealDecor)
local Walls = require(script.Parent.Walls)

local rgb, part, decor, block, sign = Build.rgb, Build.part, Build.soft, Build.block, Build.sign

local function text(key: string, args: Types.TextArgs?): string
	return Strings.get(Config.Language, key, args)
end

local Store = {}

-- Rafturi pana la umar: peste ele se vad capetele (stii unde e lumea), dar nu si mainile
local SHELF_HEIGHT = 4.6
local LEVELS = ProductModels.LEVELS
local FULL_STOCK = 12
local RESTOCK_SECONDS = 25

local model: Model? = nil
local currentLayout: Layout.Layout? = nil
local curtains: { [number]: BasePart } = {}
local gate: BasePart? = nil
local anchors: { [number]: BasePart } = {}

local function buildSlot(parent: Instance, slot: Layout.Slot, look: Looks.Look)
	local product = Products.byId[slot.productId]
	local outward = Vector3.new(slot.normal.x, 0, slot.normal.z)
	local face = Vector3.new(slot.face.x, 0, slot.face.z)
	local frame = CFrame.lookAt(face, face + outward)

	-- eticheta de pe raft: numele produsului, in culoarea lui
	local color, ink = look.label(rgb(product.color))
	local tag = part(parent, "PriceTag", Vector3.new(4.2, 0.42, 0.08), Vector3.zero, color, nil)
	local labelHeight = if slot.display == "table"
		then ProductModels.TABLE_HEIGHT - 0.35
		else LEVELS[2] - 0.12
	tag.CFrame = frame * CFrame.new(0, labelHeight, -0.05)
	decor(tag)
	local name = if Config.Language == "ro" then product.ro else product.en
	sign(tag, Enum.NormalId.Front, Strings.upper(name), color, ink, 50)

	-- Produsele le deseneaza clientul (Controllers/Shelves), ca serverul sa nu trimita mii de piese.
	-- Ancora ii spune ce, unde si cate.
	local anchor = part(parent, "SlotAnchor", Vector3.one * 0.4, Vector3.zero, Color3.new(), nil)
	anchor.CFrame = frame * CFrame.new(0, 2.6, -0.3)
	decor(anchor)
	anchor.Transparency = 1
	anchor:SetAttribute("Product", slot.productId)
	anchor:SetAttribute("Width", slot.width)
	anchor:SetAttribute("Display", slot.display)
	anchor:SetAttribute("Stock", FULL_STOCK)
	anchor:SetAttribute("Full", FULL_STOCK)
	CollectionService:AddTag(anchor, "SlotAnchor")
	anchors[slot.id] = anchor
	local prompt = Instance.new("ProximityPrompt")
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 5.5
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt:SetAttribute("Slot", slot.id)
	prompt:SetAttribute("Product", slot.productId)
	CollectionService:AddTag(prompt, "SlotPrompt")
	prompt.Parent = anchor
end

local METAL = Color3.fromRGB(225, 228, 232)

local function buildTable(parent: Instance, r: Layout.Rect, tint: Color3)
	local top = ProductModels.TABLE_HEIGHT
	local wood = Color3.fromRGB(196, 142, 88)
	block(parent, "TableSkirt", r, 0, top - 0.3, tint, nil)
	block(parent, "TableTop", r, top - 0.3, top, wood, Enum.Material.Wood)
	-- treapta din mijloc, pentru randul din spate al fiecarei laturi
	local middle = (r.x0 + r.x1) / 2
	block(
		parent,
		"TableStep",
		{ x0 = middle - 1.1, x1 = middle + 1.1, z0 = r.z0, z1 = r.z1 },
		top,
		top + 0.4,
		wood,
		Enum.Material.Wood
	)
end

local function buildShelf(parent: Instance, r: Layout.Rect, tint: Color3, normal: Layout.Point?)
	local alongZ = r.z1 - r.z0 > r.x1 - r.x0
	-- spatele: la mijloc pentru rafturile cu doua fete, langa perete pentru celelalte
	local back: Layout.Rect
	if normal then
		back = if normal.x > 0
			then { x0 = r.x0, x1 = r.x0 + 0.3, z0 = r.z0, z1 = r.z1 }
			else { x0 = r.x1 - 0.3, x1 = r.x1, z0 = r.z0, z1 = r.z1 }
	elseif alongZ then
		local middle = (r.x0 + r.x1) / 2
		back = { x0 = middle - 0.2, x1 = middle + 0.2, z0 = r.z0, z1 = r.z1 }
	else
		local middle = (r.z0 + r.z1) / 2
		back = { x0 = r.x0, x1 = r.x1, z0 = middle - 0.2, z1 = middle + 0.2 }
	end
	block(parent, "ShelfBack", back, 0, SHELF_HEIGHT, METAL, Enum.Material.Metal)
	block(parent, "ShelfTop", r, SHELF_HEIGHT - 0.25, SHELF_HEIGHT, tint, nil)
	block(parent, "ShelfBase", r, 0, LEVELS[1], Color3.fromRGB(70, 74, 82), Enum.Material.Metal)
	for index, level in LEVELS do
		if index > 1 then
			block(parent, "Shelf", r, level - 0.05, level + 0.1, METAL, Enum.Material.Metal)
		end
	end
	local ends: { Layout.Rect } = if alongZ
		then {
			{ x0 = r.x0, x1 = r.x1, z0 = r.z0 - 0.15, z1 = r.z0 },
			{ x0 = r.x0, x1 = r.x1, z0 = r.z1, z1 = r.z1 + 0.15 },
		}
		else {
			{ x0 = r.x0 - 0.15, x1 = r.x0, z0 = r.z0, z1 = r.z1 },
			{ x0 = r.x1, x1 = r.x1 + 0.15, z0 = r.z0, z1 = r.z1 },
		}
	for _, side in ends do
		block(parent, "ShelfEnd", side, 0, SHELF_HEIGHT, tint, nil)
	end
	-- corpul: opreste trecerea si vederea printre produse
	local core = block(parent, "ShelfBody", r, 0, SHELF_HEIGHT, METAL, nil)
	core.Transparency = 1
	core.CastShadow = false
end

local function buildShelves(parent: Instance, layout: Layout.Layout)
	local look = Looks.of(layout.spec)
	for _, shelf in layout.shelves do
		local tint = look.shelf(shelf.tint)
		if shelf.display == "table" then
			buildTable(parent, shelf.rect, tint)
		else
			buildShelf(parent, shelf.rect, tint, shelf.normal)
		end
	end
	for _, r in layout.fridges do
		local white = Color3.fromRGB(238, 242, 246)
		block(
			parent,
			"FridgeBack",
			{ x0 = r.x0, x1 = r.x1, z0 = r.z1 - 0.4, z1 = r.z1 },
			0,
			7.5,
			Color3.fromRGB(205, 225, 240),
			nil
		)
		block(parent, "FridgeTop", r, 6.6, 7.5, white, nil)
		block(parent, "FridgeBase", r, 0, LEVELS[1], white, nil)
		for index, level in LEVELS do
			if index > 1 then
				block(
					parent,
					"FridgeShelf",
					{ x0 = r.x0, x1 = r.x1, z0 = r.z0 + 0.3, z1 = r.z1 },
					level - 0.05,
					level + 0.1,
					white,
					nil
				)
			end
		end
		block(parent, "FridgeSide", { x0 = r.x0, x1 = r.x0 + 0.2, z0 = r.z0, z1 = r.z1 }, 0, 7.5, white, nil)
		block(parent, "FridgeSide", { x0 = r.x1 - 0.2, x1 = r.x1, z0 = r.z0, z1 = r.z1 }, 0, 7.5, white, nil)
		local glass = block(
			parent,
			"FridgeGlass",
			{ x0 = r.x0, x1 = r.x1, z0 = r.z0, z1 = r.z0 + 0.12 },
			LEVELS[1],
			6.6,
			Color3.fromRGB(190, 225, 245),
			Enum.Material.Glass
		)
		glass.Transparency = 0.75
		glass.CastShadow = false
	end
end

local function buildShell(parent: Instance, layout: Layout.Layout)
	local spec = layout.spec
	local floorColor, wallColor, accent = rgb(spec.floor), rgb(spec.wall), rgb(spec.accent)
	local office = layout.office
	local look = Looks.of(spec)
	local WALL_HEIGHT = look.height

	local ground = block(
		parent,
		"Floor",
		{ x0 = -1, z0 = -1, x1 = layout.width + 1, z1 = office.z1 + 1 },
		-1,
		0,
		floorColor,
		look.floor
	)
	ground.Reflectance = look.shine
	block(
		parent,
		"Sidewalk",
		{ x0 = -30, z0 = -16, x1 = layout.width + 30, z1 = -1 },
		-1,
		-0.02,
		Color3.fromRGB(150, 150, 150),
		Enum.Material.Concrete
	)
	block(
		parent,
		"Street",
		{ x0 = -30, z0 = -50, x1 = layout.width + 30, z1 = -16 },
		-1,
		-0.3,
		Color3.fromRGB(62, 64, 68),
		Enum.Material.Asphalt
	)

	for _, r in layout.walls do
		block(parent, "Wall", r, 0, WALL_HEIGHT, wallColor, nil)
	end
	-- deasupra usilor
	for _, door in { layout.exit, layout.entrance } do
		block(
			parent,
			"Wall",
			{ x0 = door.x - Layout.DOOR_HALF, z0 = -1, x1 = door.x + Layout.DOOR_HALF, z1 = 0 },
			9,
			WALL_HEIGHT,
			wallColor,
			nil
		)
	end
	local middle = layout.width / 2
	block(parent, "Wall", {
		x0 = middle - Layout.OFFICE_DOOR_HALF,
		z0 = layout.depth,
		x1 = middle + Layout.OFFICE_DOOR_HALF,
		z1 = layout.depth + 1,
	}, 9, WALL_HEIGHT, wallColor, nil)

	block(
		parent,
		"Ceiling",
		{ x0 = -1, z0 = -1, x1 = layout.width + 1, z1 = office.z1 + 1 },
		WALL_HEIGHT,
		WALL_HEIGHT + 1,
		look.ceiling,
		nil
	)

	-- peretii dinauntru: depozitul ajunge pana sus, cabinele nu
	for _, r in layout.partitions do
		local cabin = #layout.cabins > 0
		block(
			parent,
			"Partition",
			r,
			0,
			if cabin then 8 else WALL_HEIGHT,
			if cabin then look.cabin else wallColor,
			nil
		)
	end

	-- biroul
	local dark = Color3.fromRGB(96, 104, 118)
	block(
		parent,
		"OfficeWall",
		{ x0 = office.x0 - 1, z0 = office.z0, x1 = office.x0, z1 = office.z1 + 1 },
		0,
		WALL_HEIGHT,
		dark,
		nil
	)
	block(
		parent,
		"OfficeWall",
		{ x0 = office.x1, z0 = office.z0, x1 = office.x1 + 1, z1 = office.z1 + 1 },
		0,
		WALL_HEIGHT,
		dark,
		nil
	)
	block(
		parent,
		"OfficeWall",
		{ x0 = office.x0, z0 = office.z1, x1 = office.x1, z1 = office.z1 + 1 },
		0,
		WALL_HEIGHT,
		dark,
		nil
	)
	block(
		parent,
		"Desk",
		{ x0 = middle - 6, z0 = office.z1 - 3, x1 = middle + 6, z1 = office.z1 - 0.2 },
		0,
		3,
		Color3.fromRGB(120, 82, 52),
		Enum.Material.Wood
	)
	for index = -1, 1 do
		local screen = block(parent, "Monitor", {
			x0 = middle + index * 4 - 1.6,
			z0 = office.z1 - 1.4,
			x1 = middle + index * 4 + 1.6,
			z1 = office.z1 - 1.1,
		}, 3.6, 5.6, Color3.fromRGB(90, 170, 200), Enum.Material.Neon)
		screen.CastShadow = false
	end

	local shutter = block(parent, "OfficeGate", {
		x0 = middle - Layout.OFFICE_DOOR_HALF,
		z0 = layout.depth + 0.3,
		x1 = middle + Layout.OFFICE_DOOR_HALF,
		z1 = layout.depth + 0.7,
	}, 0, 9, Color3.fromRGB(150, 155, 165), Enum.Material.DiamondPlate)
	gate = shutter

	-- firma si usile
	local name = Strings.upper(if Config.Language == "ro" then spec.ro else spec.en)
	local board = block(
		parent,
		"StoreSign",
		{ x0 = middle - look.storeSign.width / 2, z0 = -1.6, x1 = middle + look.storeSign.width / 2, z1 = -1 },
		look.storeSign.bottom,
		look.storeSign.top,
		accent,
		nil
	)
	sign(board, Enum.NormalId.Front, name, accent, Color3.new(1, 1, 1))
	local doors: { { at: Layout.Point, text: string, color: Color3 } } = {
		{ at = layout.exit, text = text("sign_exit"), color = Color3.fromRGB(200, 60, 55) },
		{ at = layout.entrance, text = text("sign_entrance"), color = Color3.fromRGB(50, 150, 90) },
	}
	for _, door in doors do
		local plate = block(
			parent,
			"DoorSign",
			{ x0 = door.at.x - 3, z0 = 0, x1 = door.at.x + 3, z1 = 0.2 },
			9.3,
			11,
			door.color,
			nil
		)
		sign(plate, Enum.NormalId.Back, door.text, door.color, Color3.new(1, 1, 1))
		if door.at == layout.exit then
			CollectionService:AddTag(plate, "ExitSign")
		end
	end
	-- portile antifurt
	for _, side in { -1, 1 } do
		local x = layout.exit.x + side * 3.6
		local post = block(
			parent,
			"SecurityGate",
			{ x0 = x - 0.15, z0 = 1.4, x1 = x + 0.15, z1 = 3.6 },
			0,
			5.4,
			Color3.fromRGB(210, 215, 220),
			nil
		)
		decor(post)
		local strip = block(
			parent,
			"SecurityStrip",
			{ x0 = x - 0.2, z0 = 2.2, x1 = x + 0.2, z1 = 2.8 },
			1,
			5,
			accent,
			Enum.Material.Neon
		)
		decor(strip)
	end
end

local function buildRegisters(parent: Instance, layout: Layout.Layout)
	local look = Looks.of(layout.spec)
	for _, register in layout.registers do
		local body, accent = look.shelf(register.id * 2 - 1), look.sign(register.id * 2 - 1)
		local ink = Looks.ink(accent)
		local r = register.counter
		block(parent, "Counter", r, 0, 3.1, body, nil)
		block(
			parent,
			"Belt",
			{ x0 = r.x0 + 0.4, x1 = r.x1 - 0.4, z0 = r.z0 + 3, z1 = r.z1 - 0.3 },
			3.1,
			3.2,
			Color3.fromRGB(40, 42, 46),
			nil
		)
		local till = block(
			parent,
			"Register",
			{ x0 = r.x0 + 0.6, x1 = r.x1 - 0.6, z0 = r.z0 + 0.8, z1 = r.z0 + 2 },
			3.1,
			5,
			Color3.fromRGB(55, 58, 66),
			nil
		)
		CollectionService:AddTag(till, "Register")
		local screen = block(
			parent,
			"RegisterScreen",
			{ x0 = r.x1 - 0.62, x1 = r.x1 - 0.55, z0 = r.z0 + 0.95, z1 = r.z0 + 1.85 },
			3.7,
			4.8,
			Color3.fromRGB(110, 220, 160),
			Enum.Material.Neon
		)
		decor(screen)
		local plate = block(
			parent,
			"RegisterSign",
			{ x0 = r.x0, x1 = r.x1, z0 = r.z0 + 3.9, z1 = r.z0 + 4.1 },
			8,
			9.8,
			accent,
			nil
		)
		decor(plate)
		sign(plate, Enum.NormalId.Back, text("sign_register", { index = register.id }), accent, ink)
		sign(plate, Enum.NormalId.Front, text("sign_register", { index = register.id }), accent, ink)

		local anchor = part(
			parent,
			"PayAnchor",
			Vector3.one * 0.4,
			Vector3.new(r.x1, 3.6, register.pay.z),
			Color3.new(),
			nil
		)
		decor(anchor)
		anchor.Transparency = 1
		local prompt = Instance.new("ProximityPrompt")
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.MaxActivationDistance = 6
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("Register", register.id)
		CollectionService:AddTag(prompt, "PayPrompt")
		prompt.Parent = anchor
	end
end

-- Cabinele de proba: oglinda, preș si o perdea care se trage cand e cineva inauntru
local function buildCabins(parent: Instance, layout: Layout.Layout)
	local look = Looks.of(layout.spec)
	for _, cabin in layout.cabins do
		local r = cabin.rect
		local tint = look.sign(cabin.id * 2)
		local mirror = block(
			parent,
			"Mirror",
			{ x0 = r.x1 - 0.2, x1 = r.x1, z0 = r.z0 + 1.2, z1 = r.z1 - 1.2 },
			0.8,
			7,
			Color3.fromRGB(200, 228, 245),
			Enum.Material.Glass
		)
		mirror.Reflectance = 0.45
		decor(mirror)
		decor(
			block(
				parent,
				"CabinRug",
				{ x0 = r.x0 + 0.6, x1 = r.x1 - 0.6, z0 = r.z0 + 0.8, z1 = r.z1 - 0.8 },
				0,
				0.06,
				tint,
				nil
			)
		)
		block(parent, "CabinTop", { x0 = r.x0, x1 = r.x0 + 0.5, z0 = r.z0, z1 = r.z1 }, 7.4, 8.6, tint, nil)
		local plate = block(
			parent,
			"CabinSign",
			{ x0 = r.x0 - 0.1, x1 = r.x0, z0 = r.z0 + 1, z1 = r.z1 - 1 },
			7.5,
			8.5,
			tint,
			nil
		)
		decor(plate)
		sign(plate, Enum.NormalId.Left, text("sign_cabin", { index = cabin.id }), tint, Color3.new(1, 1, 1))
		-- perdeaua stransa intr-o parte, mereu vizibila
		decor(
			block(
				parent,
				"CurtainFold",
				{ x0 = r.x0, x1 = r.x0 + 0.5, z0 = r.z0, z1 = r.z0 + 0.7 },
				0.3,
				7.4,
				tint,
				Enum.Material.Fabric
			)
		)
		local curtain = block(
			parent,
			"Curtain",
			{ x0 = r.x0 + 0.1, x1 = r.x0 + 0.4, z0 = r.z0, z1 = r.z1 },
			0.3,
			7.4,
			tint,
			Enum.Material.Fabric
		)
		decor(curtain)
		curtain.Transparency = 1
		curtains[cabin.id] = curtain

		local anchor = part(
			parent,
			"CabinAnchor",
			Vector3.one * 0.4,
			Vector3.new(cabin.inside.x - 1.5, 3, cabin.inside.z),
			Color3.new(),
			nil
		)
		decor(anchor)
		anchor.Transparency = 1
		local prompt = Instance.new("ProximityPrompt")
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.MaxActivationDistance = 7
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("Cabin", cabin.id)
		CollectionService:AddTag(prompt, "CabinPrompt")
		prompt.Parent = anchor
	end
end

local function buildCeilingDetails(parent: Instance, layout: Layout.Layout)
	local look = Looks.of(layout.spec)
	local columns = math.max(2, math.floor(layout.width / 17))
	local rows = math.max(2, math.floor(layout.depth / 17))
	local function light(x: number, z: number)
		local panel = part(
			parent,
			"CeilingLight",
			look.lamp,
			Vector3.new(x, look.height - look.lampDrop, z),
			Color3.fromRGB(255, 252, 240),
			Enum.Material.Neon
		)
		decor(panel)
		local lamp = Instance.new("SurfaceLight")
		lamp.Face = Enum.NormalId.Bottom
		lamp.Angle = 150
		lamp.Range = look.lampRange
		lamp.Brightness = 1.1
		lamp.Shadows = false
		lamp.Parent = panel
		CollectionService:AddTag(panel, "CeilingLight")
	end
	for column = 1, columns do
		for row = 1, rows do
			light((column - 0.5) * layout.width / columns, (row - 0.5) * layout.depth / rows)
		end
	end
	light(layout.width / 2, layout.office.z0 + 7)

	-- camerele de supraveghere: shopkeeper-ul se uita prin ele
	local w, d = layout.width, layout.depth
	local high = math.min(12.5, look.height - 1.1)
	local cameras: { { at: Vector3, look: Vector3 } } = {
		{ at = Vector3.new(1.5, high, 1.5), look = Vector3.new(w * 0.45, 0, 24) },
		{ at = Vector3.new(w - 1.5, high, 28), look = Vector3.new(w * 0.35, 0, d * 0.62) },
		{ at = Vector3.new(1.5, high, d - 4), look = Vector3.new(w * 0.65, 0, d * 0.55) },
		{ at = Vector3.new(w - 1.5, high, d - 4), look = Vector3.new(w * 0.4, 0, d * 0.75) },
	}
	if w > 90 then
		-- magazinele late au nevoie de ochi si in aripa din dreapta
		table.insert(
			cameras,
			{ at = Vector3.new(w * 0.58, high, 26), look = Vector3.new(w * 0.86, 0, d * 0.52) }
		)
		table.insert(
			cameras,
			{ at = Vector3.new(w * 0.58, high, d - 6), look = Vector3.new(w * 0.86, 0, d * 0.68) }
		)
	end
	for index, camera in cameras do
		local box =
			part(parent, "Cctv", Vector3.new(0.7, 0.7, 1.3), camera.at, Color3.fromRGB(35, 37, 42), nil)
		box.CFrame = CFrame.lookAt(camera.at, camera.look)
		decor(box)
		box:SetAttribute("Index", index)
		CollectionService:AddTag(box, "Cctv")
	end
end

-- Vitrine, copertina, plante si afise pentru magazinul vesel. Partea amuzanta e in Decor.
local function buildFittings(parent: Instance, layout: Layout.Layout, accent: Color3)
	local white = Color3.new(1, 1, 1)
	local width, depth = layout.width, layout.depth
	local left, right = layout.exit.x + Layout.DOOR_HALF + 1.5, layout.entrance.x - Layout.DOOR_HALF - 1.5

	-- vitrinele din fata, cu afise
	local panes = math.max(1, math.floor((right - left) / 9))
	local paneWidth = (right - left) / panes
	for index = 1, panes do
		local x = left + (index - 0.5) * paneWidth
		local frame = part(
			parent,
			"WindowFrame",
			Vector3.new(paneWidth - 0.6, 6.4, 0.2),
			Vector3.new(x, 5.2, -1.1),
			Color3.fromRGB(70, 74, 82),
			nil
		)
		decor(frame)
		local glass = part(
			parent,
			"Window",
			Vector3.new(paneWidth - 1.2, 5.8, 0.2),
			Vector3.new(x, 5.2, -1.2),
			Color3.fromRGB(165, 210, 230),
			Enum.Material.Glass
		)
		glass.Reflectance = 0.2
		decor(glass)
		if index % 2 == 1 then
			local offers = { text("sign_offer_1"), text("sign_offer_2"), text("sign_offer_3") }
			local poster = part(
				parent,
				"Poster",
				Vector3.new(math.min(paneWidth - 2, 5), 1.5, 0.1),
				Vector3.new(x, 7.6, -1.35),
				Color3.fromRGB(255, 212, 0),
				nil
			)
			decor(poster)
			sign(
				poster,
				Enum.NormalId.Front,
				offers[(index // 2) % #offers + 1],
				Color3.fromRGB(255, 212, 0),
				Color3.fromRGB(200, 30, 35)
			)
		end
	end
	-- copertina in dungi
	local stripes = math.floor((width + 2) / 3)
	for index = 1, stripes do
		local x = -1 + (index - 0.5) * (width + 2) / stripes
		local strip = part(
			parent,
			"Awning",
			Vector3.new((width + 2) / stripes, 0.25, 3.4),
			Vector3.zero,
			if index % 2 == 0 then white else Build.rainbow((index + 1) // 2),
			nil
		)
		strip.CFrame = CFrame.new(x, 9, -2.6) * CFrame.Angles(math.rad(-16), 0, 0)
		decor(strip)
	end

	-- langa intrare: turnuri de cosuri si plante
	for index = 0, 1 do
		local x = right - 1.5 - index * 2.4
		for level = 0, 4 do
			block(
				parent,
				"BasketStack",
				{ x0 = x - 0.95, z0 = 0.2, x1 = x + 0.95, z1 = 1.6 },
				level * 0.42,
				level * 0.42 + 0.34,
				Color3.fromRGB(205, 50, 50),
				nil
			)
		end
	end
	for _, spot in
		{
			Vector3.new(left + 0.4, 0, 1.1),
			Vector3.new(width - 1.3, 0, 1.3),
			Vector3.new(1.3, 0, depth - 1.4),
		}
	do
		local pot = part(
			parent,
			"Pot",
			Vector3.new(1.4, 1.3, 1.4),
			spot + Vector3.new(0, 0.65, 0),
			Color3.fromRGB(150, 92, 62),
			nil
		)
		local leaf = Color3.fromRGB(66, 130, 70)
		for index = 0, 3 do
			local bush = part(
				parent,
				"Leaf",
				Vector3.one * (1.9 - index * 0.3),
				pot.Position
					+ Vector3.new(math.cos(index * 2) * 0.35, 1.2 + index * 0.6, math.sin(index * 2) * 0.35),
				leaf,
				Enum.Material.Grass
			)
			bush.Shape = Enum.PartType.Ball
			decor(bush)
		end
	end

	-- afise pe peretii laterali
	local texts =
		{ text("sign_poster_1"), text("sign_poster_2"), text("sign_poster_3"), text("sign_poster_4") }
	local count = math.max(2, math.floor(depth / 24))
	for index = 1, count do
		local z = (index - 0.5) * depth / count
		for side = 0, 1 do
			if side == 1 and Layout.byCabins(layout, z, 4) then
				continue -- acolo sunt cabinele
			end
			local yellow = (index + side) % 2 == 0
			local background = if yellow then Color3.fromRGB(255, 212, 0) else Color3.fromRGB(252, 250, 243)
			local poster = part(
				parent,
				"Poster",
				Vector3.new(0.1, 2.6, 7),
				Vector3.new(if side == 0 then 0.1 else width - 0.1, 6.6, z),
				background,
				nil
			)
			decor(poster)
			sign(
				poster,
				if side == 0 then Enum.NormalId.Right else Enum.NormalId.Left,
				texts[(index + side * 2 - 1) % #texts + 1],
				background,
				if yellow then Color3.fromRGB(200, 30, 35) else accent
			)
		end
	end
end

function Store.build(layout: Layout.Layout): Model
	Store.destroy()
	local root = Instance.new("Model")
	root.Name = "Store"
	local accent, look = rgb(layout.spec.accent), Looks.of(layout.spec)
	buildShell(root, layout)
	buildShelves(root, layout)
	for _, slot in layout.slots do
		buildSlot(root, slot, look)
	end
	buildRegisters(root, layout)
	buildCabins(root, layout)
	buildCeilingDetails(root, layout)
	if layout.spec.style == "fun" then
		buildFittings(root, layout, accent)
		Decor.store(root, layout)
	else
		RealDecor.store(root, layout)
	end
	Fillers.store(root, layout)
	Walls.store(root, layout)
	root.Parent = workspace
	model = root
	currentLayout = layout
	return root
end

function Store.destroy()
	if model then
		model:Destroy()
	end
	model = nil
	currentLayout = nil
	gate = nil
	table.clear(anchors)
	table.clear(curtains)
end

function Store.model(): Model?
	return model
end

function Store.layout(): Layout.Layout?
	return currentLayout
end

-- Se vede drept intre doua puncte? Doar magazinul blocheaza, nu si oamenii.
function Store.canSee(from: Vector3, to: Vector3): boolean
	if not model then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	return workspace:Raycast(from, to - from, params) == nil
end

function Store.openOffice()
	if gate then
		gate:Destroy()
		gate = nil
	end
end

-- Perdeaua trasa opreste si vederea, si taserul
function Store.setCurtain(cabinId: number, closed: boolean)
	local curtain = curtains[cabinId]
	if curtain then
		curtain.Transparency = if closed then 0 else 1
		curtain.CanQuery = closed
	end
end

-- Dispare un produs de pe raft; revine dupa o vreme
function Store.takeFromShelf(slotId: number)
	local anchor = anchors[slotId]
	if not anchor then
		return
	end
	local function change(by: number)
		local now = anchor:GetAttribute("Stock")
		if anchor.Parent and typeof(now) == "number" then
			anchor:SetAttribute("Stock", math.clamp(now + by, 0, FULL_STOCK))
		end
	end
	change(-1)
	task.delay(RESTOCK_SECONDS, change, 1)
end

-- Produs scos din haina cu matura: ramane pe jos cateva secunde, ca dovada
function Store.dropOnFloor(productId: string, position: Vector3)
	if not model then
		return
	end
	local base = CFrame.new(position.X, 0.02, position.Z) * CFrame.Angles(0, math.random() * 6, 0)
	local item = ProductModels.place(model, productId, base, 1.4)
	task.delay(10, function()
		item:Destroy()
	end)
end

-- Parcarea in care se asteapta intre runde. O data, la pornirea serverului.
Store.LobbyCenter = Vector3.new(0, 0, -260)

function Store.buildLobby(): Vector3
	local center = Store.LobbyCenter
	local lobby = Instance.new("Model")
	lobby.Name = "Lobby"
	local function at(x: number, y: number, z: number): Vector3
		return center + Vector3.new(x, y, z)
	end
	part(
		lobby,
		"Asphalt",
		Vector3.new(140, 1, 100),
		at(0, -0.5, 0),
		Color3.fromRGB(66, 68, 73),
		Enum.Material.Asphalt
	)
	part(
		lobby,
		"Grass",
		Vector3.new(260, 1, 220),
		at(0, -0.8, 0),
		Color3.fromRGB(92, 140, 74),
		Enum.Material.Grass
	)
	for index = -5, 5 do
		local line = part(
			lobby,
			"Line",
			Vector3.new(0.4, 0.05, 16),
			at(index * 10, 0.02, 30),
			Color3.new(1, 1, 1),
			nil
		)
		decor(line)
	end
	local carColors = {
		Color3.fromRGB(190, 45, 45),
		Color3.fromRGB(45, 95, 170),
		Color3.fromRGB(235, 235, 235),
		Color3.fromRGB(60, 65, 70),
		Color3.fromRGB(230, 180, 50),
	}
	for index, color in carColors do
		local x = -45 + (index - 1) * 20
		part(lobby, "CarBody", Vector3.new(6, 2, 12), at(x + 5, 1.8, 30), color, nil)
		part(
			lobby,
			"CarCabin",
			Vector3.new(5.2, 1.8, 6),
			at(x + 5, 3.6, 30.5),
			Color3.fromRGB(40, 48, 58),
			Enum.Material.Glass
		)
		for _, wheel in
			{
				Vector3.new(-2.8, 0.9, -3.8),
				Vector3.new(2.8, 0.9, -3.8),
				Vector3.new(-2.8, 0.9, 3.8),
				Vector3.new(2.8, 0.9, 3.8),
			}
		do
			local tyre = part(
				lobby,
				"Wheel",
				Vector3.new(0.9, 1.8, 1.8),
				at(x + 5, 0, 30) + wheel,
				Color3.fromRGB(28, 28, 30),
				nil
			)
			tyre.Shape = Enum.PartType.Cylinder
		end
	end
	local front =
		part(lobby, "Facade", Vector3.new(110, 22, 4), at(0, 11, -40), Color3.fromRGB(236, 238, 234), nil)
	local board = part(
		lobby,
		"Billboard",
		Vector3.new(46, 8.4, 0.6),
		at(0, 15, -37.7),
		Color3.fromRGB(196, 62, 48),
		nil
	)
	sign(board, Enum.NormalId.Back, text("sign_lobby"), Color3.fromRGB(196, 62, 48), Color3.new(1, 1, 1))
	for index = -4, 4 do
		local window = part(
			lobby,
			"Window",
			Vector3.new(9, 7, 0.4),
			at(index * 11, 4.5, -37.8),
			Color3.fromRGB(150, 200, 225),
			Enum.Material.Glass
		)
		window.Reflectance = 0.15
	end
	-- zid invizibil, sa nu cada nimeni de pe harta
	for _, side in { { 71, 0, 1, 100 }, { -71, 0, 1, 100 }, { 0, 51, 140, 1 } } do
		local wall = part(
			lobby,
			"Border",
			Vector3.new(side[3], 60, side[4]),
			at(side[1], 30, side[2]),
			Color3.new(),
			nil
		)
		wall.Transparency = 1
	end
	front.CastShadow = false
	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Anchored = true
	spawnPad.Size = Vector3.new(24, 0.2, 14)
	spawnPad.Position = at(0, 0.05, 0)
	spawnPad.Color = Color3.fromRGB(196, 62, 48)
	spawnPad.Material = Enum.Material.SmoothPlastic
	spawnPad.Neutral = true
	spawnPad.Duration = 0
	spawnPad.CFrame = CFrame.lookAt(spawnPad.Position, at(0, 0.05, -40))
	spawnPad.Parent = lobby
	Decor.lobby(lobby, center)
	lobby.Parent = workspace
	return center
end

function Store.init()
	Store.buildLobby()
end

return Store
