--!strict
-- Pune produsele 3D pe rafturi. Serverul trimite doar "aici e lapte, au ramas 11".

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local ProductModels = require(ReplicatedStorage.Shared.ProductModels)
local Products = require(ReplicatedStorage.Shared.Products)

local Shelves = {}

-- Un hipermarket plin are peste zece mii de piese de produse, iar telefonul le simte. De aproape
-- vezi modelele adevarate; de departe, cateva cutii in culoarea produsului, cat stocul de pe raft.
-- Conteaza camera, nu personajul, ca sa mearga si pe camerele de supraveghere.
type Shelf = {
	anchor: BasePart,
	product: string,
	width: number,
	full: number,
	table: boolean,
	frame: CFrame,
	boxes: { Part },
	far: Folder,
	near: Folder?,
	items: { Model },
}
type Wanted = { shelf: Shelf, away: number }
local shelves: { [BasePart]: Shelf } = {}
local waiting: { BasePart } = {}
local REACH_PHONE, REACH_DESKTOP = 45, 160
local MARGIN = 8 -- ca sa nu clipeasca un raft aflat fix la limita

local function touch(): boolean
	return UserInputService.TouchEnabled
end

local function share(shelf: Shelf): number
	local stock = shelf.anchor:GetAttribute("Stock")
	return if typeof(stock) == "number" then math.clamp(stock / shelf.full, 0, 1) else 1
end

local function refreshStock(shelf: Shelf)
	local left = share(shelf)
	local visible = math.ceil(left * #shelf.items)
	for index, item in shelf.items do
		item.Parent = if index <= visible then shelf.near else nil
	end
	-- cutiile se golesc de sus in jos, ca si produsele
	local count = #shelf.boxes
	for index, box in shelf.boxes do
		local part = math.clamp(left * count - (index - 1), 0, 1)
		local width = math.max(0.05, (shelf.width - 0.5) * part)
		local height = if shelf.table then ProductModels.TABLE_HEIGHT else ProductModels.LEVELS[index]
		local depth = if shelf.table then 1.9 else 0.95
		box.Transparency = if part > 0 then 0 else 1
		box.Size = Vector3.new(width, 0.95, depth)
		box.CFrame = shelf.frame
			* CFrame.new((width - shelf.width + 0.5) / 2, height + 0.6, if shelf.table then 1.15 else 0.8)
	end
end

local function add(anchor: BasePart)
	local product, width = anchor:GetAttribute("Product"), anchor:GetAttribute("Width")
	local full = anchor:GetAttribute("Full")
	local info = if typeof(product) == "string" then Products.byId[product] else nil
	if not info or typeof(width) ~= "number" or typeof(full) ~= "number" or shelves[anchor] then
		return
	end
	local far = Instance.new("Folder")
	far.Name = "Boxes"
	local shelf: Shelf = {
		anchor = anchor,
		product = info.id,
		width = width,
		full = full,
		table = anchor:GetAttribute("Display") == "table",
		-- ancora sta la 2.6 inaltime si 0.3 in fata raftului; ne intoarcem la podea
		frame = anchor.CFrame * CFrame.new(0, -2.6, 0.3),
		boxes = {},
		far = far,
		items = {},
	}
	for index = 1, if shelf.table then 1 else #ProductModels.LEVELS do
		local box = Instance.new("Part")
		box.Name = "Box"
		box.Anchored = true
		box.CanCollide, box.CanQuery, box.CanTouch, box.CastShadow = false, false, false, false
		box.Material = Enum.Material.SmoothPlastic
		box.Color = Color3.fromRGB(info.color[1], info.color[2], info.color[3])
		box.Parent = far
		shelf.boxes[index] = box
	end
	shelves[anchor] = shelf
	refreshStock(shelf)
	far.Parent = anchor
	anchor:GetAttributeChangedSignal("Stock"):Connect(function()
		refreshStock(shelf)
	end)
	anchor.Destroying:Connect(function()
		shelves[anchor] = nil
		for _, item in shelf.items do
			item:Destroy() -- si cele ascunse, care nu mai sunt in ancora
		end
		far:Destroy()
	end)
end

local function build(shelf: Shelf)
	local near = Instance.new("Folder")
	near.Name = "Products"
	shelf.near = near
	shelf.items = ProductModels.fillShelf(
		near,
		shelf.product,
		shelf.frame,
		shelf.width,
		if touch() then 3 else 4, -- pe telefon mai putine bucati
		if shelf.table then "table" else "shelf"
	)
	refreshStock(shelf)
	near.Parent = shelf.anchor
	shelf.far.Parent = nil
end

local function strip(shelf: Shelf)
	shelf.far.Parent = shelf.anchor
	for _, item in shelf.items do
		item:Destroy()
	end
	shelf.items = {}
	if shelf.near then
		shelf.near:Destroy()
		shelf.near = nil
	end
end

-- Cate un pic pe cadru, intai rafturile de langa tine, fara sacadare
local function refreshDistance(budget: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local reach = if touch() then REACH_PHONE else REACH_DESKTOP
	local wanted: { Wanted } = {}
	for _, shelf in shelves do
		local away = (shelf.anchor.Position - eye).Magnitude
		if shelf.near then
			if away > reach + MARGIN then
				strip(shelf)
			end
		elseif away < reach then
			table.insert(wanted, { shelf = shelf, away = away })
		end
	end
	table.sort(wanted, function(a: Wanted, b: Wanted): boolean
		return a.away < b.away
	end)
	for index = 1, math.min(budget, #wanted) do
		build(wanted[index].shelf)
	end
end

function Shelves.init()
	local function enqueue(anchor: Instance)
		if anchor:IsA("BasePart") then
			table.insert(waiting, anchor)
		end
	end
	CollectionService:GetInstanceAddedSignal("SlotAnchor"):Connect(enqueue)
	for _, anchor in CollectionService:GetTagged("SlotAnchor") do
		enqueue(anchor)
	end
end

function Shelves.start()
	while true do
		task.wait(0.05)
		for _, anchor in waiting do
			if anchor:IsDescendantOf(workspace) then
				add(anchor)
			end
		end
		table.clear(waiting)
		refreshDistance(if touch() then 3 else 8)
	end
end

return Shelves
