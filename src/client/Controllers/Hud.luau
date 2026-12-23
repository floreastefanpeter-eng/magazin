--!strict
-- Ce se vede in timpul rundei: ceas, reputatie, lista de furat, mesaje, butoane.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Net = require(ReplicatedStorage.Shared.Net)
local Products = require(ReplicatedStorage.Shared.Products)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Cctv = require(script.Parent.Cctv)
local Movement = require(script.Parent.Movement)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Hud = {}

local MAX_TOASTS = 4

local function buildTill(gui: ScreenGui)
	local title = Ui.label({
		Size = UDim2.new(1, 0, 0, 18),
		Font = Ui.Mono,
		TextSize = 14,
		TextColor3 = Ui.Till,
		Text = "",
		LayoutOrder = 1,
	})
	local clock = Ui.label({
		Size = UDim2.new(1, 0, 0, 36),
		Font = Ui.Mono,
		TextSize = 38,
		TextColor3 = Ui.Till,
		Text = "0:00",
		LayoutOrder = 2,
	})
	Ui.make("Frame", {
		Name = "Till",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(250, 74),
		BackgroundColor3 = Ui.Ink,
		Parent = gui,
	}, {
		Ui.corner(8),
		Ui.stroke(Color3.fromRGB(70, 72, 78), 3),
		Ui.padding(10, 8),
		Ui.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
		title,
		clock,
	})

	local fill = Ui.make(
		"Frame",
		{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.Green },
		{ Ui.corner(5) }
	)
	local reputationText = Ui.label({
		Size = UDim2.fromScale(1, 1),
		Font = Ui.Title,
		TextSize = 13,
		TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
	}, { Ui.make("UIStroke", { Thickness = 1.5, Color = Ui.Ink }) })
	local bar = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 90),
		Size = UDim2.fromOffset(250, 20),
		BackgroundColor3 = Color3.fromRGB(60, 62, 68),
		Visible = false,
		Parent = gui,
	}, { Ui.corner(5), fill, reputationText })
	local thieves = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 113),
		Size = UDim2.fromOffset(300, 20),
		Font = Ui.Title,
		TextSize = 14,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
		Parent = gui,
	}, { Ui.make("UIStroke", { Thickness = 1.5, Color = Ui.Ink }) })

	local function refresh()
		local round = State.round
		if not round then
			return
		end
		local map = Maps.byId[round.mapId]
		title.Text = Strings.upper(
			if State.isPlaying() and map then State.pick(map) else State.text("phase_" .. round.phase)
		)
		local playing = State.isPlaying()
		bar.Visible = playing
		thieves.Visible = playing
		thieves.Text = State.text("thieves_left", { active = round.thievesActive })
		reputationText.Text = `{State.text("reputation")} {round.reputation}`
		local share = round.reputation / Config.Shopkeeper.ReputationStart
		Ui.tween(fill, Ui.Fast, {
			Size = UDim2.fromScale(share, 1),
			BackgroundColor3 = if share > 0.6
				then Ui.Green
				elseif share > 0.3 then Color3.fromRGB(230, 145, 30)
				else Ui.Red,
		})
	end
	State.roundChanged.connect(refresh)

	task.spawn(function()
		while true do
			local round = State.round
			if round then
				local left = math.max(0, math.ceil(round.endsAt - workspace:GetServerTimeNow()))
				clock.Text = string.format("%d:%02d", left // 60, left % 60)
				clock.TextColor3 = if left <= 15 and round.phase == "round"
					then Color3.fromRGB(255, 110, 100)
					else Ui.Till
			end
			task.wait(0.2)
		end
	end)
end

-- Bonul: lista de furat
local function buildReceipt(gui: ScreenGui)
	local rows = Ui.make("Frame", {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
	}, { Ui.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }) })
	local footer = Ui.label({
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = Ui.Mono,
		TextSize = 14,
		LayoutOrder = 3,
	})
	local receipt = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.42, 0),
		Size = UDim2.fromOffset(230, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Ui.Paper,
		Rotation = -1.5,
		Visible = false,
		Parent = gui,
	}, {
		Ui.padding(14, 12),
		Ui.stroke(Color3.fromRGB(205, 200, 185), 1),
		Ui.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }),
		Ui.label({
			Size = UDim2.new(1, 0, 0, 24),
			Font = Ui.Title,
			TextSize = 20,
			Text = Strings.upper(State.text("list_title")),
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 1,
		}),
		rows,
		footer,
	})

	-- cate un rand pentru fiecare produs, cu modelul lui 3D
	type Row = { productId: string, label: TextLabel, picture: ViewportFrame, camera: Camera }
	local shown: { Row } = {}

	local function rebuild(list: { Types.ListEntry })
		for _, child in rows:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		shown = {}
		for index, entry in list do
			local row: Frame = Ui.make("Frame", {
				Size = UDim2.new(1, 0, 0, 46),
				BackgroundTransparency = 1,
				LayoutOrder = index,
				Parent = rows,
			})
			local picture, camera =
				Ui.productIcon(entry.productId, { Size = UDim2.fromOffset(50, 46), Parent = row })
			local label = Ui.label({
				Position = UDim2.fromOffset(58, 0),
				Size = UDim2.new(1, -58, 1, 0),
				Font = Ui.Title,
				TextSize = 16,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			})
			shown[index] = { productId = entry.productId, label = label, picture = picture, camera = camera }
		end
	end

	-- produsele se leagana usor stanga-dreapta, ca sa le vezi forma
	task.spawn(function()
		while true do
			task.wait(1 / 20)
			if receipt.Visible then
				for index, row in shown do
					Ui.orbit(row.camera, math.sin(os.clock() * 1.3 + index) * 0.7)
				end
			end
		end
	end)

	local function refresh()
		local role = State.role
		receipt.Visible = role.role == "thief" and State.isPlaying()
		local same = #shown == #role.list
		for index, entry in role.list do
			same = same and shown[index] ~= nil and shown[index].productId == entry.productId
		end
		if not same then
			rebuild(role.list)
		end
		local done = #role.list > 0
		for index, entry in role.list do
			local row = shown[index]
			local stashed = entry.state == "stashed"
			done = done and stashed
			row.label.Text = State.productName(entry.productId)
				.. (if stashed then "  ✔" elseif entry.state == "basket" then "  …" else "")
			row.label.TextColor3 = if stashed
				then Ui.Green
				elseif entry.state == "basket" then Color3.fromRGB(176, 104, 0)
				else Ui.Ink
			row.picture.ImageTransparency = if stashed then 0.6 else 0
		end
		footer.Text = if done
			then State.text("list_done")
			else State.text("basket", { count = role.basketCount, max = Config.Shopper.BasketCapacity })
		footer.TextColor3 = if done then Ui.Green else Ui.Grey
	end
	State.roleChanged.connect(refresh)
	State.roundChanged.connect(refresh)
end

local function buildToasts(gui: ScreenGui)
	local stack = Ui.make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 110),
		Size = UDim2.fromOffset(300, 300),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Ui.make("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
		}),
	})
	local order = 0
	Net.listen("Toast", function(key: string, args: Types.TextArgs, style: Types.ToastStyle)
		order += 1
		local accent = if style == "good" then Ui.Green elseif style == "bad" then Ui.Red else Ui.Yellow
		local scale = Ui.make("UIScale", { Scale = 0.6 })
		local toast = Ui.label({
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 0,
			BackgroundColor3 = Ui.Paper,
			Font = Ui.Title,
			TextSize = 15,
			Text = State.text(key, args),
			LayoutOrder = order,
			Parent = stack,
		}, { scale, Ui.corner(6), Ui.stroke(accent, 3) })
		local padding = Ui.padding(12, 9)
		padding.Parent = toast
		-- mesajele despre un produs au si poza lui
		local product = args and args.product
		if typeof(product) == "string" and string.sub(product, 1, 1) == "@" then
			local id = string.sub(product, 2)
			if Products.byId[id] then
				padding.PaddingLeft = UDim.new(0, 58)
				Ui.productIcon(id, {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, -52, 0.5, 0),
					Size = UDim2.fromOffset(46, 42),
					Parent = toast,
				})
			end
		end
		Ui.tween(scale, Ui.Pop, { Scale = 1 })
		Ui.sound(if style == "bad" then Sounds.alert else Sounds.click, 0.35)

		local toasts: { TextLabel } = {}
		for _, child in stack:GetChildren() do
			if child:IsA("TextLabel") then
				table.insert(toasts, child)
			end
		end
		if #toasts > MAX_TOASTS then
			table.sort(toasts, function(a: TextLabel, b: TextLabel)
				return a.LayoutOrder < b.LayoutOrder
			end)
			toasts[1]:Destroy()
		end
		task.delay(5, function()
			if toast.Parent then
				Ui.tween(scale, Ui.Fast, { Scale = 0 })
				task.wait(0.2)
				toast:Destroy()
			end
		end)
	end)
end

local function buildRoleCard(gui: ScreenGui)
	local title = Ui.label({ Size = UDim2.new(1, 0, 0, 52), Font = Ui.Title, TextSize = 46, LayoutOrder = 1 })
	local hint = Ui.label({
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = 18,
		LayoutOrder = 2,
	})
	local scale = Ui.make("UIScale", { Scale = 0 })
	local card = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(470, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Ui.Yellow,
		Rotation = -2,
		Visible = false,
		Parent = gui,
	}, {
		scale,
		Ui.corner(10),
		Ui.stroke(Ui.Ink, 4),
		Ui.padding(22, 18),
		Ui.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }),
		title,
		hint,
	})
	local shown: Types.Role = "lobby"
	local token = 0
	State.roleChanged.connect(function()
		local role = State.role.role
		if role == shown then
			return
		end
		shown = role
		token += 1
		local mine = token
		if role == "lobby" then
			card.Visible = false
			return
		end
		title.Text = State.text("role_" .. role)
		title.TextColor3 = if role == "shopkeeper" then Ui.Ink else Ui.Red
		hint.Text = State.text(`role_{role}_hint`)
		card.Visible = true
		scale.Scale = 0.4
		Ui.tween(scale, Ui.Pop, { Scale = 1 })
		task.wait(6)
		if token == mine then
			Ui.tween(scale, Ui.Fast, { Scale = 0 })
			task.wait(0.2)
			if token == mine then
				card.Visible = false
			end
		end
	end)
end

local function buildActions(gui: ScreenGui)
	local touch = UserInputService.TouchEnabled
	local function hint(text: string, key: string): string
		return if touch then text else `{text}  [{key}]`
	end
	local column = Ui.make("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = if touch then UDim2.new(1, -14, 1, -150) else UDim2.new(1, -14, 1, -20),
		Size = UDim2.fromOffset(180, 190),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Ui.make("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, 8),
		}),
	})
	local size = UDim2.new(1, 0, 0, 52)

	local taserLabel = Ui.label({
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 0,
		BackgroundColor3 = Ui.Ink,
		Font = Ui.Mono,
		TextColor3 = Ui.Till,
		TextSize = 18,
		LayoutOrder = 1,
		Parent = column,
	}, { Ui.corner(6) })
	local cameras = Ui.button(
		{ Size = size, Text = hint(State.text("action_cameras"), "C"), LayoutOrder = 2, Parent = column },
		Cctv.toggle
	)
	local sprint = Ui.button({
		Size = size,
		Text = hint(State.text("action_sprint"), "Shift"),
		BackgroundColor3 = Ui.Paper,
		LayoutOrder = 3,
		Parent = column,
	}, Movement.toggleSprint)
	local stash = Ui.button({
		Size = UDim2.new(1, 0, 0, 62),
		Text = hint(State.text("action_stash"), "F"),
		TextSize = 22,
		LayoutOrder = 4,
		Parent = column,
	}, Hud.stash)

	local crosshair = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = gui,
	}, { Ui.corner(3), Ui.stroke(Ui.Ink, 1.5) })

	local function refresh()
		local role, playing = State.role.role, State.isPlaying()
		local round = State.round
		local thief = playing and (role == "thief" or role == "decoy")
		local keeper = playing and role == "shopkeeper"
		local ready = role == "decoy"
		for _, entry in State.role.list do
			ready = ready or entry.state == "basket"
		end
		stash.Visible = thief
		stash.BackgroundColor3 = if ready then Ui.Yellow else Color3.fromRGB(190, 188, 180)
		stash.TextTransparency = if ready then 0 else 0.45
		sprint.Visible = thief
		taserLabel.Visible = keeper
		crosshair.Visible = keeper
		cameras.Visible = round ~= nil
			and round.phase == "round"
			and (role == "shopkeeper" or role == "escaped" or role == "lobby")
	end
	State.roleChanged.connect(refresh)
	State.roundChanged.connect(refresh)
	refresh()

	Net.listen("Taser", function(count: number, max: number)
		taserLabel.Text = State.text("taser_charges", { count = count, max = max })
	end)
end

function Hud.stash()
	local role = State.role.role
	if State.isPlaying() and (role == "thief" or role == "decoy") then
		Net.request("Stash")
	end
end

function Hud.init()
	local gui = Ui.screen("Hud", 1)
	buildTill(gui)
	buildReceipt(gui)
	buildToasts(gui)
	buildActions(gui)
	buildRoleCard(gui)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonY) then
			Hud.stash()
		end
	end)
end

return Hud
