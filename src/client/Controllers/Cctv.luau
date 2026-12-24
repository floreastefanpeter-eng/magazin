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
local overlay: { Frame } = {}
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
		caption.Text = State.text("camera_name", { index = index, count = #list })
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
	for _, frame in overlay do
		frame.Visible = false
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
		for _, frame in overlay do
			frame.Visible = true
		end
		show()
		setControls(false) -- la urma: poate astepta dupa scripturile Roblox
	end
end

local function step(by: number)
	index += by
	show()
end

function Cctv.init()
	local gui = Ui.screen("Cctv", 0)
	gui.IgnoreGuiInset = true
	local film: Frame = Ui.make("Frame", {
		-- mai mare decat ecranul, ca UIScale sa nu lase margini
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2, 2),
		BackgroundColor3 = Color3.fromRGB(10, 40, 34),
		BackgroundTransparency = 0.86,
		Visible = false,
		Parent = gui,
	})
	-- o singura bara: inapoi, camera, inainte, iesire
	local bar = Ui.glass(
		{
			Name = "Bar",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -20),
			Size = UDim2.fromOffset(500, 68),
			Visible = false,
			Parent = gui,
		},
		18,
		{
			Ui.padding(8, 8),
			Ui.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 8),
			}),
		}
	)
	overlay = { film, bar }
	local middle = Ui.make("Frame", {
		Size = UDim2.new(0, 196, 1, 0),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = bar,
	}, {
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 14, 0.5, 0),
			Size = UDim2.fromOffset(12, 12),
			BackgroundColor3 = Ui.Red,
			BorderSizePixel = 0,
		}, { Ui.corner(6) }),
	})
	caption = Ui.label({
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -30, 1, 0),
		Font = Ui.Title,
		TextSize = 18,
		Parent = middle,
	})
	for _, side in { -1, 1 } do
		Ui.button({
			Size = UDim2.new(0, 64, 1, 0),
			BackgroundColor3 = Ui.White,
			BackgroundTransparency = 0.35,
			Text = if side < 0 then "◀" else "▶",
			TextSize = 22,
			LayoutOrder = 2 + side,
			Parent = bar,
		}, function()
			step(side)
		end)
	end
	Ui.button({
		Name = "Exit",
		Size = UDim2.new(0, 136, 1, 0),
		Text = State.text("camera_exit"),
		LayoutOrder = 4,
		Parent = bar,
	}, Cctv.close)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.DPadUp then
			Cctv.toggle()
		elseif
			active
			and (
				input.KeyCode == Enum.KeyCode.D
				or input.KeyCode == Enum.KeyCode.Right
				or input.KeyCode == Enum.KeyCode.DPadRight
			)
		then
			step(1)
		elseif
			active
			and (
				input.KeyCode == Enum.KeyCode.A
				or input.KeyCode == Enum.KeyCode.Left
				or input.KeyCode == Enum.KeyCode.DPadLeft
			)
		then
			step(-1)
		elseif input.KeyCode == Enum.KeyCode.ButtonB then
			Cctv.close()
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
