--!strict
-- Pune produsele 3D pe rafturi. Serverul trimite doar "aici e lapte, au ramas 11".

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local ProductModels = require(ReplicatedStorage.Shared.ProductModels)

local Shelves = {}

local waiting: { BasePart } = {}

-- Ce e departe nu se mai deseneaza: un hipermarket plin are mii de produse, iar telefonul le simte.
-- Camera conteaza, nu personajul, ca sa mearga si cand te uiti pe camerele de supraveghere.
type Shown = { anchor: BasePart, holder: Folder, visible: boolean }
local shown: { [BasePart]: Shown } = {}
local REACH_PHONE, REACH_DESKTOP = 75, 160
local MARGIN = 8 -- ca sa nu clipeasca un raft aflat fix la limita

local function refreshDistance()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local reach = if UserInputService.TouchEnabled then REACH_PHONE else REACH_DESKTOP
	for _, shelf in shown do
		local away = (shelf.anchor.Position - eye).Magnitude
		local visible = away < (if shelf.visible then reach + MARGIN else reach)
		if visible ~= shelf.visible then
			shelf.visible = visible
			shelf.holder.Parent = if visible then shelf.anchor else nil
		end
	end
end

local function fill(anchor: BasePart)
	local product = anchor:GetAttribute("Product")
	local width = anchor:GetAttribute("Width")
	local full = anchor:GetAttribute("Full")
	if typeof(product) ~= "string" or typeof(width) ~= "number" or typeof(full) ~= "number" then
		return
	end
	-- ancora sta la 2.6 inaltime si 0.3 in fata raftului; ne intoarcem la podea
	local frame = anchor.CFrame * CFrame.new(0, -2.6, 0.3)
	-- pe telefon mai putine bucati, ca sa mearga fluent
	local perLevel = if UserInputService.TouchEnabled then 3 else 4
	local display = anchor:GetAttribute("Display")
	local holder = Instance.new("Folder")
	holder.Name = "Products"
	local items = ProductModels.fillShelf(
		holder,
		product,
		frame,
		width,
		perLevel,
		if display == "table" then "table" else "shelf"
	)
	local function refresh()
		local stock = anchor:GetAttribute("Stock")
		local visible = if typeof(stock) == "number" then math.ceil(stock / full * #items) else #items
		for index, item in items do
			item.Parent = if index <= visible then holder else nil
		end
	end
	anchor:GetAttributeChangedSignal("Stock"):Connect(refresh)
	refresh()
	holder.Parent = anchor
	shown[anchor] = { anchor = anchor, holder = holder, visible = true }
	anchor.Destroying:Connect(function()
		for _, item in items do
			item:Destroy() -- si cele ascunse, care nu mai sunt in ancora
		end
		shown[anchor] = nil
		holder:Destroy()
	end)
end

function Shelves.init()
	local function add(anchor: Instance)
		if anchor:IsA("BasePart") then
			table.insert(waiting, anchor)
		end
	end
	CollectionService:GetInstanceAddedSignal("SlotAnchor"):Connect(add)
	for _, anchor in CollectionService:GetTagged("SlotAnchor") do
		add(anchor)
	end
end

function Shelves.start()
	task.spawn(function()
		while true do
			task.wait(0.4)
			refreshDistance()
		end
	end)
	while true do
		task.wait()
		-- cateva rafturi pe cadru: magazinul mare se umple in cateva clipe, fara sacadare
		for _ = 1, 4 do
			local anchor = table.remove(waiting, 1)
			if not anchor then
				break
			end
			if anchor:IsDescendantOf(workspace) then
				fill(anchor)
			end
		end
	end
end

return Shelves
