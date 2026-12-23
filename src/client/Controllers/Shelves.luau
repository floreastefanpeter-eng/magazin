--!strict
-- Pune produsele 3D pe rafturi. Serverul trimite doar "aici e lapte, au ramas 11".

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local ProductModels = require(ReplicatedStorage.Shared.ProductModels)

local Shelves = {}

local waiting: { BasePart } = {}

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
	local items = ProductModels.fillShelf(
		anchor,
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
			item.Parent = if index <= visible then anchor else nil
		end
	end
	anchor:GetAttributeChangedSignal("Stock"):Connect(refresh)
	refresh()
	anchor.Destroying:Connect(function()
		for _, item in items do
			item:Destroy() -- si cele ascunse, care nu mai sunt in ancora
		end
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
