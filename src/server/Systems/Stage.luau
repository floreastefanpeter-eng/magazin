--!strict
-- Scena de la finalul rundei: castigatorii danseaza, in tinutele pe care le-au purtat.
-- Aici doar ii asezam. Miscarea, camera si confetti sunt pe client (Controllers/Show).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outfits = require(ReplicatedStorage.Shared.Outfits)
local Characters = require(script.Parent.Characters)
local Decor = require(script.Parent.Decor)

export type Performer = { name: string, outfit: Outfits.Outfit, emote: string }

local Stage = {}

local CENTER = Vector3.new(500, 0, -260) -- departe de magazin si de lobby
local MAX_PERFORMERS = 6

local folder: Folder? = nil

-- Personaj de decor: fix, fara nicio fizica
local function freeze(model: Model)
	local parts = 0
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			parts += 1
		end
	end
	model:SetAttribute("Parts", parts) -- clientul asteapta sa le aiba pe toate
end

local function nameTag(model: Model, name: string)
	local head = model:FindFirstChild("Head")
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromScale(5, 0.9)
	gui.StudsOffset = Vector3.new(0, 1.9, 0)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = name
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.Parent = gui
	gui.Parent = head
end

function Stage.show(performers: { Performer })
	Stage.clear()
	local holder = Instance.new("Folder")
	holder.Name = "Performers"
	folder = holder
	local count = math.min(#performers, MAX_PERFORMERS)
	for index = 1, count do
		local performer = performers[index]
		local x = (index - (count + 1) / 2) * 5
		-- usor in semicerc, ca sa se vada toti
		local spot = CENTER + Vector3.new(x, 1.5, math.abs(x) * -0.12)
		local model = Characters.create(performer.outfit, spot, spot + Vector3.zAxis, false)
		model.Name = "Performer"
		freeze(model)
		nameTag(model, performer.name)
		model:SetAttribute("Emote", performer.emote)
		CollectionService:AddTag(model, "Performer")
		model.Parent = holder
	end
	holder.Parent = workspace
end

function Stage.clear()
	if folder then
		folder:Destroy()
		folder = nil
	end
end

function Stage.init()
	Decor.stage(workspace, CENTER)
end

function Stage.start()
	-- manechinul din meniul de emote-uri
	local dummy = Characters.create(Outfits.list[#Outfits.list - 1], Vector3.zero, -Vector3.zAxis, false)
	dummy.Name = "EmoteDummy"
	freeze(dummy)
	dummy.Parent = ReplicatedStorage
end

return Stage
