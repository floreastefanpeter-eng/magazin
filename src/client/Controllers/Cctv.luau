--!strict
-- Camerele de supraveghere: shopkeeper-ul (si cine a iesit din runda) vede magazinul de sus.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Sounds = require(ReplicatedStorage.Shared.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Cctv = {}

local player = Players.LocalPlayer
local active = false
local index = 1
local overlay: Frame? = nil
local caption: TextLabel? = nil

local function cameras(): { BasePart }
	local list: { BasePart } = {}
	for _, item in CollectionService:GetTagged("Cctv") do
		if item:IsA("BasePart") and item:IsDescendantOf(workspace) then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a: BasePart, b: BasePart)
		return (a:GetAttribute("Index") :: number) < (b:GetAttribute("Index") :: number)
	end)
	return list
end

local function setControls(enabled: boolean)
	pcall(function()
		local module = (require)(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)) :: any
		local controls = module:GetControls()
		if enabled then
			controls:Enable()
		else
			controls:Disable()
		end
	end)
end

local function show()
	local list = cameras()
	local camera = workspace.CurrentCamera
	if #list == 0 or not camera then
		Cctv.close()
		return
	end
	index = (index - 1) % #list + 1
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = list[index].CFrame * CFrame.new(0, 0, -1)
	camera.FieldOfView = 80
	if caption then
		caption.Text = "● REC   " .. State.text("camera_name", { index = index, count = #list })
	end
	Ui.sound(Sounds.click, 0.4)
end

local function allowed(): boolean
	local round, role = State.round, State.role.role
	return round ~= nil
		and round.phase == "round"
		and (role == "shopkeeper" or role == "escaped" or role == "lobby")
end

function Cctv.isActive(): boolean
	return active
end

function Cctv.close()
	if not active then
		return
	end
	active = false
	if overlay then
		overlay.Visible = false
	end
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end
	setControls(true)
end

function Cctv.toggle()
	if active then
		Cctv.close()
	elseif allowed() then
		active = true
		if overlay then
			overlay.Visible = true
		end
		setControls(false)
		show()
	end
end

local function step(by: number)
	index += by
	show()
end

function Cctv.init()
	local gui = Ui.screen("Cctv", 0)
	gui.IgnoreGuiInset = true
	local label = Ui.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -84),
		Size = UDim2.fromOffset(320, 26),
		Font = Ui.Mono,
		TextSize = 20,
		TextColor3 = Color3.new(1, 1, 1),
	})
	caption = label
	local frame: Frame = Ui.make("Frame", {
		-- mai mare decat ecranul, ca UIScale sa nu lase margini
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2, 2),
		BackgroundColor3 = Color3.fromRGB(10, 40, 24),
		BackgroundTransparency = 0.78,
		Visible = false,
		Parent = gui,
	})
	local center = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Parent = frame,
	}, { label })
	overlay = frame
	for _, side in { -1, 1 } do
		Ui.button({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, side * 70, 1, -24),
			Size = UDim2.fromOffset(120, 48),
			Text = if side < 0 then "◀" else "▶",
			TextSize = 24,
			Parent = center,
		}, function()
			step(side)
		end)
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.DPadUp then
			Cctv.toggle()
		elseif active and (input.KeyCode == Enum.KeyCode.D or input.KeyCode == Enum.KeyCode.Right) then
			step(1)
		elseif active and (input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.Left) then
			step(-1)
		end
	end)
	local function check()
		if active and not allowed() then
			Cctv.close()
		end
	end
	State.roundChanged.connect(check)
	State.roleChanged.connect(check)
	player.CharacterAdded:Connect(Cctv.close)
end

return Cctv
