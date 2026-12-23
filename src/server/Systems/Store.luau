--!strict
-- Construieste magazinul din planul calculat in Shared/Layout. Totul e facut din cod:
-- nicio piesa nu trebuie pusa de mana in Studio.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Products = require(ReplicatedStorage.Shared.Products)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)

type Color = { number }

local function text(key: string, args: Types.TextArgs?): string
	return Strings.get(Config.Language, key, args)
end

local Store = {}

local WALL_HEIGHT = 14
-- Rafturi pana la umar: peste ele se vad capetele (stii unde e lumea), dar nu si mainile
local SHELF_HEIGHT = 4.6
local LEVELS = { 0.4, 1.8, 3.2 }
local RESTOCK_SECONDS = 25

local model: Model? = nil
local currentLayout: Layout.Layout? = nil
local gate: BasePart? = nil
local stock: { [number]: { BasePart } } = {}

local function rgb(color: Color): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	local item = Instance.new("Part")
	item.Name = name
	item.Anchored = true
	item.Size = size
	item.Position = position
	item.Color = color
	item.Material = material or Enum.Material.SmoothPlastic
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Parent = parent
	return item
end

local function decor(item: BasePart)
	item.CanCollide = false
	item.CanQuery = false
	item.CanTouch = false
	item.CastShadow = false
end

-- Un bloc care acopera un dreptunghi din plan
local function block(
	parent: Instance,
	name: string,
	r: Layout.Rect,
	bottom: number,
	top: number,
	color: Color3,
	material: Enum.Material?
): Part
	return part(
		parent,
		name,
		Vector3.new(r.x1 - r.x0, top - bottom, r.z1 - r.z0),
		Vector3.new((r.x0 + r.x1) / 2, (bottom + top) / 2, (r.z0 + r.z1) / 2),
		color,
		material
	)
end

local function sign(
	target: BasePart,
	face: Enum.NormalId,
	text: string,
	background: Color3,
	foreground: Color3
)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.3
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = background
	label.BorderSizePixel = 0
	label.Text = text
	label.TextColor3 = foreground
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.12, 0)
	padding.PaddingBottom = UDim.new(0.12, 0)
	padding.PaddingLeft = UDim.new(0.04, 0)
	padding.PaddingRight = UDim.new(0.04, 0)
	padding.Parent = label
	label.Parent = gui
	gui.Parent = target
end

-- Un produs, in marime reala sau micsorat (pentru cos)
function Store.productPart(productId: string, scale: number): Part
	local product = Products.byId[productId]
	local item = Instance.new("Part")
	item.Name = "Product"
	item.Color = rgb(product.color)
	item.Material = if product.shape == "bag" then Enum.Material.Fabric else Enum.Material.SmoothPlastic
	local size = Vector3.new(product.size[1], product.size[2], product.size[3]) * scale
	if product.shape == "can" or product.shape == "bottle" then
		-- cilindrul Roblox sta culcat pe X, deci mesh-ul il tine drept
		local mesh = Instance.new("CylinderMesh")
		mesh.Parent = item
	elseif product.shape == "ball" then
		item.Shape = Enum.PartType.Ball
	end
	item.Size = size
	decor(item)
	return item
end

local function buildSlot(parent: Instance, slot: Layout.Slot)
	local product = Products.byId[slot.productId]
	local size = Vector3.new(product.size[1], product.size[2], product.size[3])
	local along = Vector3.new(math.abs(slot.normal.z), 0, math.abs(slot.normal.x))
	local inward = Vector3.new(-slot.normal.x, 0, -slot.normal.z)
	local face = Vector3.new(slot.face.x, 0, slot.face.z)
	local rotation = CFrame.lookAt(Vector3.zero, -inward)

	local items: { BasePart } = {}
	local perLevel = 5
	for _, level in LEVELS do
		for index = 1, perLevel do
			local offset = (index - (perLevel + 1) / 2) * (slot.width - 1) / perLevel
			local item = Store.productPart(slot.productId, 1)
			local position = face
				+ along * offset
				+ inward * 0.75
				+ Vector3.new(0, level + 0.12 + size.Y / 2, 0)
			item.Anchored = true
			item.CFrame = rotation + position
			item.Parent = parent
			table.insert(items, item)
		end
	end
	stock[slot.id] = items

	-- eticheta de pret, in culoarea produsului
	local tag = part(
		parent,
		"PriceTag",
		Vector3.new(math.max(along.X * 1.6, 0.08), 0.35, math.max(along.Z * 1.6, 0.08)),
		face - inward * 0.05 + Vector3.new(0, LEVELS[2] - 0.05, 0),
		rgb(product.color),
		Enum.Material.Neon
	)
	decor(tag)

	local anchor = part(
		parent,
		"SlotAnchor",
		Vector3.one * 0.4,
		face - inward * 0.3 + Vector3.new(0, 2.6, 0),
		Color3.new(),
		nil
	)
	decor(anchor)
	anchor.Transparency = 1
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

local function buildShelves(parent: Instance, layout: Layout.Layout, accent: Color3)
	local metal = Color3.fromRGB(225, 228, 232)
	for _, r in layout.shelves do
		local middle = (r.x0 + r.x1) / 2
		block(
			parent,
			"ShelfBack",
			{ x0 = middle - 0.2, x1 = middle + 0.2, z0 = r.z0, z1 = r.z1 },
			0,
			SHELF_HEIGHT,
			metal,
			Enum.Material.Metal
		)
		block(parent, "ShelfTop", r, SHELF_HEIGHT - 0.25, SHELF_HEIGHT, accent, nil)
		block(parent, "ShelfBase", r, 0, LEVELS[1], Color3.fromRGB(70, 74, 82), Enum.Material.Metal)
		for index, level in LEVELS do
			if index > 1 then
				block(parent, "Shelf", r, level - 0.05, level + 0.1, metal, Enum.Material.Metal)
			end
		end
		-- capetele randului
		block(
			parent,
			"ShelfEnd",
			{ x0 = r.x0, x1 = r.x1, z0 = r.z0 - 0.15, z1 = r.z0 },
			0,
			SHELF_HEIGHT,
			accent,
			nil
		)
		block(
			parent,
			"ShelfEnd",
			{ x0 = r.x0, x1 = r.x1, z0 = r.z1, z1 = r.z1 + 0.15 },
			0,
			SHELF_HEIGHT,
			accent,
			nil
		)
		-- corpul: opreste trecerea si vederea printre produse
		local core = block(parent, "ShelfBody", r, 0, SHELF_HEIGHT, metal, nil)
		core.Transparency = 1
		core.CastShadow = false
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

	block(
		parent,
		"Floor",
		{ x0 = -1, z0 = -1, x1 = layout.width + 1, z1 = office.z1 + 1 },
		-1,
		0,
		floorColor,
		Enum.Material.Marble
	)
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

	for index, r in layout.walls do
		block(parent, "Wall", r, 0, WALL_HEIGHT, wallColor, nil)
		if index > 3 then
			-- dunga colorata pe peretii din lateral si din spate
			local inset = 0.06
			local stripe = block(
				parent,
				"Stripe",
				{ x0 = r.x0 - inset, z0 = r.z0 - inset, x1 = r.x1 + inset, z1 = r.z1 + inset },
				9.5,
				10.6,
				accent,
				nil
			)
			decor(stripe)
		end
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
		Color3.fromRGB(245, 245, 245),
		nil
	)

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
		{ x0 = middle - 14, z0 = -1.6, x1 = middle + 14, z1 = -1 },
		9.6,
		13.4,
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

local function buildRegisters(parent: Instance, layout: Layout.Layout, accent: Color3)
	for _, register in layout.registers do
		local r = register.counter
		block(parent, "Counter", r, 0, 3.1, Color3.fromRGB(222, 224, 228), nil)
		block(
			parent,
			"Belt",
			{ x0 = r.x0 + 0.4, x1 = r.x1 - 0.4, z0 = r.z0 + 3, z1 = r.z1 - 0.3 },
			3.1,
			3.2,
			Color3.fromRGB(40, 42, 46),
			nil
		)
		block(
			parent,
			"Register",
			{ x0 = r.x0 + 0.6, x1 = r.x1 - 0.6, z0 = r.z0 + 0.8, z1 = r.z0 + 2 },
			3.1,
			5,
			Color3.fromRGB(55, 58, 66),
			nil
		)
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
		sign(
			plate,
			Enum.NormalId.Back,
			text("sign_register", { index = register.id }),
			accent,
			Color3.new(1, 1, 1)
		)
		sign(
			plate,
			Enum.NormalId.Front,
			text("sign_register", { index = register.id }),
			accent,
			Color3.new(1, 1, 1)
		)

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

local function buildCeilingDetails(parent: Instance, layout: Layout.Layout, accent: Color3)
	local columns = math.max(2, math.floor(layout.width / 17))
	local rows = math.max(2, math.floor(layout.depth / 17))
	local function light(x: number, z: number)
		local panel = part(
			parent,
			"CeilingLight",
			Vector3.new(5, 0.2, 2),
			Vector3.new(x, WALL_HEIGHT - 0.1, z),
			Color3.fromRGB(255, 252, 240),
			Enum.Material.Neon
		)
		decor(panel)
		local lamp = Instance.new("SurfaceLight")
		lamp.Face = Enum.NormalId.Bottom
		lamp.Angle = 150
		lamp.Range = 22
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

	-- numarul culoarului, agatat la capat
	for index, x in layout.aisles do
		for _, z0 in layout.blockStarts do
			local plate =
				part(parent, "AisleSign", Vector3.new(3, 1.8, 0.2), Vector3.new(x, 9.6, z0 + 1), accent, nil)
			decor(plate)
			sign(plate, Enum.NormalId.Front, tostring(index), accent, Color3.new(1, 1, 1))
			sign(plate, Enum.NormalId.Back, tostring(index), accent, Color3.new(1, 1, 1))
		end
	end

	-- camerele de supraveghere: shopkeeper-ul se uita prin ele
	local w, d = layout.width, layout.depth
	local cameras: { { at: Vector3, look: Vector3 } } = {
		{ at = Vector3.new(1.5, 12.5, 1.5), look = Vector3.new(w * 0.45, 0, 24) },
		{ at = Vector3.new(w - 1.5, 12.5, 28), look = Vector3.new(w * 0.35, 0, d * 0.62) },
		{ at = Vector3.new(1.5, 12.5, d - 4), look = Vector3.new(w * 0.65, 0, d * 0.55) },
		{ at = Vector3.new(w - 1.5, 12.5, d - 4), look = Vector3.new(w * 0.4, 0, d * 0.75) },
	}
	for index, camera in cameras do
		local box =
			part(parent, "Cctv", Vector3.new(0.7, 0.7, 1.3), camera.at, Color3.fromRGB(35, 37, 42), nil)
		box.CFrame = CFrame.lookAt(camera.at, camera.look)
		decor(box)
		box:SetAttribute("Index", index)
		CollectionService:AddTag(box, "Cctv")
	end
end

-- Tot ce nu conteaza la joc, dar face locul sa arate a magazin. Lipit de pereti, ca sa nu incurce.
local function buildDecor(parent: Instance, layout: Layout.Layout, accent: Color3)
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
				Vector3.new(math.min(paneWidth - 2, 5), 2, 0.1),
				Vector3.new(x, 5.4, -1.35),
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
			if index % 2 == 0 then white else accent,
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
	local accent = rgb(layout.spec.accent)
	buildShell(root, layout)
	buildShelves(root, layout, accent)
	for _, slot in layout.slots do
		buildSlot(root, slot)
	end
	buildRegisters(root, layout, accent)
	buildDecor(root, layout, accent)
	buildCeilingDetails(root, layout, accent)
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
	table.clear(stock)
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

-- Dispare un produs de pe raft; revine dupa o vreme
function Store.takeFromShelf(slotId: number)
	local items = stock[slotId]
	if not items then
		return
	end
	for index = #items, 1, -1 do
		local item = items[index]
		if item.Transparency == 0 then
			item.Transparency = 1
			task.delay(RESTOCK_SECONDS, function()
				if item.Parent then
					item.Transparency = 0
				end
			end)
			return
		end
	end
end

-- Produs scos din haina cu matura: ramane pe jos cateva secunde, ca dovada
function Store.dropOnFloor(productId: string, position: Vector3)
	if not model then
		return
	end
	local item = Store.productPart(productId, 1.4)
	item.Anchored = true
	item.CFrame = CFrame.new(position.X, item.Size.Y / 2, position.Z) * CFrame.Angles(0, math.random() * 6, 0)
	item.Parent = model
	task.delay(10, function()
		item:Destroy()
	end)
end

-- Parcarea in care se asteapta intre runde. O data, la pornirea serverului.
function Store.buildLobby(): Vector3
	local center = Vector3.new(0, 0, -260)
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
	local board =
		part(lobby, "Billboard", Vector3.new(60, 9, 0.6), at(0, 15, -37.7), Color3.fromRGB(196, 62, 48), nil)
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
	lobby.Parent = workspace
	return center
end

function Store.init()
	Store.buildLobby()
end

return Store
