--!strict
-- Meniul din lobby: o singura fereastra, cu cate o fila pentru emote-uri, uniforme si clasament.
-- Cat e deschis, lumea din spate se estompeaza, iar restul interfetei din lobby se da la o parte.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Signal = require(ReplicatedStorage.Shared.Signal)
local Audio = require(script.Parent.Audio)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Menu = {
	openChanged = Signal.new() :: Signal.Signal<boolean>,
}

type Tab = { page: Frame, button: TextButton, label: TextLabel, order: number }
type Shell = { window: Frame, dock: Frame, tabs: Frame, scale: UIScale, blur: BlurEffect }

local shell: Shell? = nil
local tabs: { [string]: Tab } = {}
local current: string? = nil

function Menu.isOpen(): boolean
	return current ~= nil
end

local function show(id: string?)
	local parts = shell
	if not parts or id == current then
		return
	end
	local wasOpen = current ~= nil
	current = id
	for name, tab in tabs do
		local on = name == id
		tab.page.Visible = on
		tab.button.BackgroundTransparency = if on then 0 else 1
		tab.label.TextColor3 = if on then Ui.Ink else Ui.Soft
	end
	parts.window.Visible = id ~= nil
	if (id ~= nil) ~= wasOpen then
		parts.blur.Enabled = id ~= nil
		if id then
			parts.blur.Size = 0
			Ui.tween(parts.blur, Ui.Fast, { Size = 18 })
			parts.scale.Scale = 0.92
			Ui.tween(parts.scale, Ui.Pop, { Scale = 1 })
		end
		Menu.openChanged.fire(id ~= nil)
	end
	Ui.focus(if id then tabs[id].button else nil)
end

-- L1 / R1 pe controller: fila dinainte, fila urmatoare
local function turn(by: number)
	local count, at = 0, 0
	for name, tab in tabs do
		count += 1
		at = if name == current then tab.order else at
	end
	for name, tab in tabs do
		if tab.order == (at + by - 1) % count + 1 then
			show(name)
			return
		end
	end
end

function Menu.close()
	show(nil)
end

-- Banii: un banut galben si suma, oriunde apar. Intoarce rama si textul din ea.
function Menu.coins(props: { [string]: any }, textSize: number): (Frame, TextLabel)
	props.BackgroundTransparency = 1
	local holder: Frame = Ui.make("Frame", props)
	Ui.make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = Ui.Yellow,
		BorderSizePixel = 0,
		Parent = holder,
	}, { Ui.corner(8), Ui.stroke(Color3.fromRGB(190, 134, 0), 2) })
	local label = Ui.label({
		Position = UDim2.fromOffset(26, 0),
		Size = UDim2.new(1, -26, 1, 0),
		Font = Ui.Title,
		TextSize = textSize,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = holder,
	})
	return holder, label
end

local function build(): Shell
	local gui = Ui.screen("Menu", 3)
	local dock = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -20),
		Size = UDim2.fromOffset(176, 290),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	}, {
		Ui.make("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, 8),
		}),
	})
	local purse = Ui.glass({ Size = UDim2.new(1, 0, 0, 42), Parent = dock }, 12)
	local _, dockCoins =
		Menu.coins({ Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -20, 1, 0), Parent = purse }, 18)

	Ui.keycap("", "X", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Parent = purse,
	})
	-- butonul de muzica apare doar daca avem muzica
	if Audio.hasMusic() then
		local sound = Ui.glassButton({
			Name = "Music",
			Size = UDim2.new(1, 0, 0, 42),
			LayoutOrder = 9,
			Text = "",
			TextSize = 16,
			Parent = dock,
		}, Audio.toggleMusic)
		local function refreshSound()
			sound.Text = State.text(if Audio.isMuted() then "music_off" else "music_on")
		end
		State.profileChanged.connect(refreshSound)
		refreshSound()
	end

	local scale = Ui.make("UIScale", {})
	local strip = Ui.make("Frame", {
		Size = UDim2.fromOffset(8, 44),
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
	}, {
		Ui.corner(14),
		Ui.padding(4, 4),
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local window = Ui.glass({
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 36),
		Size = UDim2.fromOffset(760, 414),
		Visible = false,
		Parent = gui,
	}, 24, { scale, Ui.padding(20, 18), strip })
	local _, windowCoins = Menu.coins({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -60, 0, 0),
		Size = UDim2.fromOffset(150, 44),
		Parent = window,
	}, 18)
	Ui.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 0.9,
		Text = "✕",
		TextSize = 20,
		Parent = window,
	}, Menu.close)

	local function refreshCoins()
		local amount = State.text("coins", { count = State.profile.coins })
		dockCoins.Text = amount
		windowCoins.Text = amount
	end
	State.profileChanged.connect(refreshCoins)
	refreshCoins()

	-- meniul e al celor care nu joaca acum; la final toti se uita la scena
	local function visibility()
		local round = State.round
		local free = round ~= nil
			and round.phase ~= "results"
			and (State.role.role == "lobby" or not State.isPlaying())
		if not free then
			Menu.close()
		end
		dock.Visible = free and not Menu.isOpen()
	end
	State.roundChanged.connect(visibility)
	State.roleChanged.connect(visibility)
	Menu.openChanged.connect(visibility)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB then
			Menu.close()
		elseif Menu.isOpen() and input.KeyCode == Enum.KeyCode.ButtonL1 then
			turn(-1)
		elseif input.KeyCode == (if Menu.isOpen() then Enum.KeyCode.ButtonR1 else Enum.KeyCode.ButtonX) then
			if dock.Visible or Menu.isOpen() then
				turn(1)
			end
		end
	end)

	local blur = Ui.make("BlurEffect", { Name = "MenuBlur", Size = 0, Enabled = false, Parent = Lighting })
	return { window = window, dock = dock, tabs = strip, scale = scale, blur = blur }
end

-- Adauga o fila si intoarce pagina ei goala (720 x 318)
function Menu.page(id: string, order: number, title: string): Frame
	local parts = shell or build()
	shell = parts
	local page: Frame = Ui.make("Frame", {
		Name = id,
		Position = UDim2.fromOffset(0, 60),
		Size = UDim2.new(1, 0, 1, -60),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = parts.window,
	})
	local button = Ui.button({
		Size = UDim2.new(0, 138, 1, 0),
		BackgroundColor3 = Ui.White,
		BackgroundTransparency = 1,
		Text = "",
		LayoutOrder = order,
		Parent = parts.tabs,
	}, function()
		show(id)
	end)
	local label = Ui.label({
		Size = UDim2.fromScale(1, 1),
		Font = Ui.Title,
		TextSize = 17,
		TextColor3 = Ui.Soft,
		Text = title,
		Parent = button,
	})
	parts.tabs.Size += UDim2.fromOffset(138, 0)
	tabs[id] = { page = page, button = button, label = label, order = order }
	Ui.glassButton({
		Name = id,
		Size = UDim2.new(1, 0, 0, 50),
		Text = title,
		LayoutOrder = order,
		Parent = parts.dock,
	}, function()
		show(id)
	end)
	return page
end

return Menu
