--!strict
-- Ce se vede in timpul rundei: ceas, reputatie, lista de furat, mesaje, butoane.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Net = require(ReplicatedStorage.Shared.Net)
local Products = require(ReplicatedStorage.Shared.Products)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local Types = require(ReplicatedStorage.Shared.Types)
local Cctv = require(script.Parent.Cctv)
local Movement = require(script.Parent.Movement)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Hud = {}

local MAX_TOASTS = 3
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

-- Bara de sus: reputatia, ceasul, hotii. In lobby ramane doar ceasul.
local function buildStatus(gui: ScreenGui)
	local bar = Ui.glass({
		Name = "Status",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(240, 66),
		Parent = gui,
	}, 18)
	local title = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(200, 16),
		TextSize = 14,
		TextColor3 = Ui.Soft,
		Text = "",
		Parent = bar,
	})
	local clock = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 24),
		Size = UDim2.fromOffset(160, 36),
		Font = Ui.Title,
		TextSize = 34,
		Text = "0:00",
		Parent = bar,
	})

	local left = Ui.make("Frame", {
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.fromOffset(130, 46),
		BackgroundTransparency = 1,
		Parent = bar,
	})
	Ui.label({
		Size = UDim2.new(1, 0, 0, 16),
		TextSize = 14,
		TextColor3 = Ui.Soft,
		Text = State.text("reputation"),
		TextXAlignment = LEFT,
		Parent = left,
	})
	local reputation = Ui.label({
		Size = UDim2.new(1, 0, 0, 16),
		Font = Ui.Title,
		TextSize = 16,
		TextXAlignment = RIGHT,
		Parent = left,
	})
	local fill = Ui.make(
		"Frame",
		{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.Green, BorderSizePixel = 0 },
		{ Ui.corner(5) }
	)
	Ui.make("Frame", {
		Position = UDim2.fromOffset(0, 28),
		Size = UDim2.new(1, 0, 0, 10),
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 0.84,
		BorderSizePixel = 0,
		Parent = left,
	}, { Ui.corner(5), fill })

	local right = Ui.make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 10),
		Size = UDim2.fromOffset(130, 46),
		BackgroundTransparency = 1,
		Parent = bar,
	})
	Ui.label({
		Size = UDim2.new(1, 0, 0, 16),
		TextSize = 14,
		TextColor3 = Ui.Soft,
		Text = State.text("thieves_inside"),
		TextXAlignment = RIGHT,
		Parent = right,
	})
	local thieves = Ui.label({
		Position = UDim2.fromOffset(0, 18),
		Size = UDim2.new(1, 0, 0, 28),
		Font = Ui.Title,
		TextSize = 26,
		TextXAlignment = RIGHT,
		Parent = right,
	})

	local function refresh()
		local round = State.round
		if not round then
			return
		end
		local map = Maps.byId[round.mapId]
		title.Text = if round.phase == "round" and map
			then State.pick(map)
			else State.text("phase_" .. round.phase)
		local playing = State.isPlaying()
		Ui.setTint(if playing and map then rgb(map.accent) else Ui.Sky)
		left.Visible = playing
		right.Visible = playing
		bar.Size = UDim2.fromOffset(if playing then 500 else 240, 66)
		thieves.Text = tostring(round.thievesActive)
		reputation.Text = tostring(round.reputation)
		local share = math.clamp(round.reputation / Config.Shopkeeper.ReputationStart, 0, 1)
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
				local remaining = math.max(0, math.ceil(round.endsAt - workspace:GetServerTimeNow()))
				clock.Text = string.format("%d:%02d", remaining // 60, remaining % 60)
				clock.TextColor3 = if remaining <= 15 and round.phase == "round" then Ui.Red else Ui.Ink
			end
			task.wait(0.2)
		end
	end)
end

-- Lista de furat: ce cauti, ce ai deja si ce faci mai departe
local function buildList(gui: ScreenGui)
	local progress = Ui.label({
		Size = UDim2.fromScale(1, 1),
		Font = Ui.Title,
		TextSize = 18,
		TextXAlignment = RIGHT,
	})
	local rows = Ui.make("Frame", {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
	}, { Ui.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }) })
	local pips, setBasket = Ui.pips({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, Config.Shopper.BasketCapacity * 17 - 5, 1, 0),
	}, 12)
	local step = Ui.label({
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = Ui.Title,
		TextSize = 15,
		TextXAlignment = LEFT,
		LayoutOrder = 4,
	})
	local panel = Ui.glass(
		{
			Name = "List",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 16, 0.42, 0),
			Size = UDim2.fromOffset(250, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Visible = false,
			Parent = gui,
		},
		18,
		{
			Ui.padding(14, 14),
			Ui.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }),
			Ui.make("Frame", {
				Size = UDim2.new(1, 0, 0, 22),
				BackgroundTransparency = 1,
				LayoutOrder = 1,
			}, {
				Ui.label({
					Size = UDim2.fromScale(1, 1),
					Font = Ui.Title,
					TextSize = 18,
					Text = State.text("list_title"),
					TextXAlignment = LEFT,
				}),
				progress,
			}),
			rows,
			Ui.make("Frame", {
				Size = UDim2.new(1, 0, 0, 18),
				BackgroundTransparency = 1,
				LayoutOrder = 3,
			}, {
				Ui.label({
					Size = UDim2.fromScale(0.5, 1),
					TextSize = 14,
					TextColor3 = Ui.Soft,
					Text = State.text("basket_name"),
					TextXAlignment = LEFT,
				}),
				pips,
			}),
			step,
		}
	)

	-- cate un rand pentru fiecare produs, cu modelul lui 3D
	type Row = {
		productId: string,
		frame: Frame,
		name: TextLabel,
		status: TextLabel,
		mark: TextLabel,
		edge: UIStroke,
		picture: ViewportFrame,
		camera: Camera,
	}
	local shown: { Row } = {}

	local function rebuild(list: { Types.ListEntry })
		for _, child in rows:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		shown = {}
		for index, entry in list do
			local frame: Frame = Ui.make("Frame", {
				Size = UDim2.new(1, 0, 0, 48),
				BackgroundColor3 = Ui.White,
				BackgroundTransparency = 0.45,
				BorderSizePixel = 0,
				LayoutOrder = index,
				Parent = rows,
			}, { Ui.corner(12) })
			local picture, camera = Ui.productIcon(entry.productId, {
				Position = UDim2.fromOffset(5, 3),
				Size = UDim2.fromOffset(44, 42),
				Parent = frame,
			})
			local name = Ui.label({
				Position = UDim2.fromOffset(56, 0),
				Size = UDim2.new(1, -92, 1, 0),
				Font = Ui.Title,
				TextSize = 16,
				Text = State.productName(entry.productId),
				TextXAlignment = LEFT,
				Parent = frame,
			})
			local status = Ui.label({
				Position = UDim2.fromOffset(56, 25),
				Size = UDim2.new(1, -92, 0, 17),
				TextSize = 14,
				TextXAlignment = LEFT,
				Parent = frame,
			})
			local edge = Ui.stroke(Ui.Ink, 2, 0.7)
			local mark = Ui.label({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -11, 0.5, 0),
				Size = UDim2.fromOffset(20, 20),
				Font = Ui.Title,
				TextSize = 14,
				TextColor3 = Ui.White,
				Parent = frame,
			}, { Ui.corner(10), edge })
			shown[index] = {
				productId = entry.productId,
				frame = frame,
				name = name,
				status = status,
				mark = mark,
				edge = edge,
				picture = picture,
				camera = camera,
			}
		end
	end

	-- produsele se leagana usor stanga-dreapta, ca sa le vezi forma
	task.spawn(function()
		while true do
			task.wait(1 / 20)
			if panel.Visible then
				for index, row in shown do
					Ui.orbit(row.camera, math.sin(os.clock() * 1.3 + index) * 0.7)
				end
			end
		end
	end)

	local function refresh()
		local role = State.role
		panel.Visible = role.role == "thief" and State.isPlaying()
		local same = #shown == #role.list
		for index, entry in role.list do
			same = same and shown[index] ~= nil and shown[index].productId == entry.productId
		end
		if not same then
			rebuild(role.list)
		end
		local hidden, carrying = 0, false
		for index, entry in role.list do
			local row = shown[index]
			local stashed, inBasket = entry.state == "stashed", entry.state == "basket"
			hidden += if stashed then 1 else 0
			carrying = carrying or inBasket
			local waiting = not stashed and not inBasket
			row.name.Position = UDim2.fromOffset(56, if waiting then 0 else 6)
			row.name.Size = UDim2.new(1, -92, if waiting then 1 else 0, if waiting then 0 else 20)
			row.status.Text = if stashed
				then State.text("item_hidden")
				elseif inBasket then State.text("item_basket")
				else ""
			row.status.TextColor3 = if stashed then Ui.Green else Ui.Amber
			row.mark.Text = if stashed then "✓" else ""
			row.mark.BackgroundTransparency = if waiting then 1 else 0
			row.mark.BackgroundColor3 = if stashed then Ui.Green else Ui.Yellow
			row.edge.Transparency = if waiting then 0.7 else 1
			row.frame.BackgroundTransparency = if stashed then 0.75 else 0.45
			row.picture.ImageTransparency = if stashed then 0.5 else 0
		end
		local done = #role.list > 0 and hidden == #role.list
		progress.Text = `{hidden}/{#role.list}`
		setBasket(role.basketCount, Config.Shopper.BasketCapacity)
		step.Text = State.text(if done then "list_done" elseif carrying then "next_hide" else "next_find")
		step.TextColor3 = if done then Ui.Green elseif carrying then Ui.Amber else Ui.Ink
	end
	State.roleChanged.connect(refresh)
	State.roundChanged.connect(refresh)
end

-- Mesajele scurte apar sub ceas, unde te uiti oricum
local function buildToasts(gui: ScreenGui)
	local stack = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 86),
		Size = UDim2.fromOffset(400, 200),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Ui.make("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}),
	})
	local order = 0
	Net.listen("Toast", function(key: string, args: Types.TextArgs, style: Types.ToastStyle)
		order += 1
		local scale = Ui.make("UIScale", { Scale = 0.7 })
		local toast = Ui.glass({
			Name = "Toast",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order,
			Parent = stack,
		}, 14, { scale, Ui.make("UISizeConstraint", { MinSize = Vector2.new(0, 44) }) })
		-- mesajele despre un produs au poza lui; celelalte un punct colorat
		local product = args and args.product
		local id = if typeof(product) == "string" and string.sub(product, 1, 1) == "@"
			then string.sub(product, 2)
			else ""
		local pictured = Products.byId[id] ~= nil
		if pictured then
			Ui.productIcon(id, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 10, 0.5, 0),
				Size = UDim2.fromOffset(42, 38),
				Parent = toast,
			})
		else
			Ui.make("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 18, 0.5, 0),
				Size = UDim2.fromOffset(12, 12),
				BackgroundColor3 = if style == "good"
					then Ui.Green
					elseif style == "bad" then Ui.Red
					else Ui.Yellow,
				BorderSizePixel = 0,
				Parent = toast,
			}, { Ui.corner(6) })
		end
		local words = Ui.label({
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Font = Ui.Title,
			TextSize = 16,
			TextColor3 = if style == "good" then Ui.Green elseif style == "bad" then Ui.Red else Ui.Ink,
			TextXAlignment = LEFT,
			Text = State.text(key, args),
			Parent = toast,
		})
		local padding = Ui.padding(14, 13)
		padding.PaddingLeft = UDim.new(0, if pictured then 62 else 42)
		padding.Parent = words
		Ui.tween(scale, Ui.Pop, { Scale = 1 })
		Ui.sound(if style == "bad" then Sounds.alert else Sounds.click, 0.35)

		local toasts: { Frame } = {}
		for _, child in stack:GetChildren() do
			if child:IsA("Frame") then
				table.insert(toasts, child)
			end
		end
		if #toasts > MAX_TOASTS then
			table.sort(toasts, function(a: Frame, b: Frame)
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
	local title = Ui.label({ Size = UDim2.new(1, 0, 0, 50), Font = Ui.Title, TextSize = 46, LayoutOrder = 2 })
	local hint = Ui.label({
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = 19,
		LayoutOrder = 3,
	})
	local scale = Ui.make("UIScale", { Scale = 0 })
	local above = Ui.label({
		Size = UDim2.new(1, 0, 0, 20),
		TextSize = 17,
		TextColor3 = Ui.Soft,
		Text = State.text("you_are"),
		LayoutOrder = 1,
	})
	local card = Ui.glass(
		{
			Name = "RoleCard",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromOffset(500, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Visible = false,
			Parent = gui,
		},
		24,
		{
			scale,
			Ui.padding(30, 24),
			Ui.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }),
			above,
			title,
			hint,
		}
	)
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
		above.Visible = role ~= "escaped" -- acolo titlul spune deja totul
		title.Text = State.text("role_" .. role)
		title.TextColor3 = if role == "shopkeeper"
			then Color3.fromRGB(26, 84, 168)
			elseif role == "escaped" then Ui.Green
			else Ui.Red
		hint.Text = State.text(`role_{role}_hint`)
		card.Visible = true
		scale.Scale = 0.6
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
	local function key(name: string, pad: string): { string }?
		return if touch then nil else { name, pad }
	end
	local column = Ui.make("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = if touch then UDim2.new(1, -16, 1, -150) else UDim2.new(1, -16, 1, -20),
		Size = UDim2.fromOffset(200, 220),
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

	local charges, setCharges = Ui.pips({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 0),
		Size = UDim2.new(0, 64, 1, 0),
	}, 18)
	local taser = Ui.glass({ Size = UDim2.new(1, 0, 0, 46), LayoutOrder = 1, Parent = column }, 12, {
		Ui.label({
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(0.5, 0, 1, 0),
			Font = Ui.Title,
			TextSize = 18,
			Text = State.text("taser_name"),
			TextXAlignment = LEFT,
		}),
		charges,
	})
	local cameras = Ui.action(
		{ Name = "Cameras", Size = size, LayoutOrder = 2, Parent = column },
		State.text("action_cameras"),
		key("C", "D↑"),
		Cctv.toggle
	)
	local sprint, setRunning = Ui.action(
		{ Size = size, LayoutOrder = 3, Parent = column },
		State.text("action_sprint"),
		key("Shift", "L3"),
		Movement.toggleSprint
	)
	Movement.sprintChanged.connect(function(running)
		setRunning(running)
	end)
	local stash, setReady = Ui.action(
		{ Size = UDim2.new(1, 0, 0, 64), TextSize = 22, LayoutOrder = 4, Parent = column },
		State.text("action_stash"),
		key("F", "Y"),
		Hud.stash
	)

	local crosshair = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = Ui.White,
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
		setReady(ready, ready)
		sprint.Visible = thief
		taser.Visible = keeper
		crosshair.Visible = keeper
		cameras.Visible = round ~= nil
			and round.phase == "round"
			and (role == "shopkeeper" or role == "escaped" or role == "lobby")
	end
	State.roleChanged.connect(refresh)
	State.roundChanged.connect(refresh)
	refresh()

	Net.listen("Taser", setCharges)
end

function Hud.stash()
	local role = State.role.role
	if State.isPlaying() and (role == "thief" or role == "decoy") then
		Net.request("Stash")
	end
end

function Hud.init()
	local gui = Ui.screen("Hud", 1)
	buildStatus(gui)
	buildList(gui)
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
