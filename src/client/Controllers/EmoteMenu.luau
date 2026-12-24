--!strict
-- Fila de emote-uri: alegi din dreapta, vezi in stanga cum danseaza, apoi cumperi.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Emotes = require(ReplicatedStorage.Shared.Emotes)
local Net = require(ReplicatedStorage.Shared.Net)
local Puppet = require(ReplicatedStorage.Shared.Puppet)
local Menu = require(script.Parent.Menu)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local EmoteMenu = {}

function EmoteMenu.init()
	local page = Menu.page("emotes", 1, State.text("action_emotes"))
	local selected = Emotes.byId[Emotes.default]
	local puppet: Puppet.Puppet? = nil

	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(Vector3.new(1.8, 1.8, -14), Vector3.new(0, 0.8, 0))
	local preview: ViewportFrame = Ui.make("ViewportFrame", {
		Size = UDim2.new(0, 244, 1, -64),
		BackgroundColor3 = Ui.White,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Ambient = Color3.fromRGB(190, 190, 195),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(0.6, -1, 0.9),
		Parent = page,
	}, { Ui.corner(16), camera })
	preview.CurrentCamera = camera

	Ui.label({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 260, 1, 0),
		Size = UDim2.new(1, -260, 0, 20),
		TextSize = 15,
		TextColor3 = Ui.Soft,
		Text = State.text("emote_hint"),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = page,
	})
	local grid = Ui.make("Frame", {
		Position = UDim2.fromOffset(260, 0),
		Size = UDim2.new(1, -260, 1, -30),
		BackgroundTransparency = 1,
		Parent = page,
	}, {
		Ui.make("UIGridLayout", {
			CellSize = UDim2.fromOffset(225, 64),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local action = Ui.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromOffset(244, 54),
		Parent = page,
	}, function()
		Net.request("Emote", selected.id)
	end)

	type Card = { button: TextButton, edge: UIStroke, status: TextLabel, price: Frame }
	local cards: { [string]: Card } = {}

	local function refresh()
		local profile = State.profile
		for _, emote in Emotes.list do
			local owned = profile.emotes[emote.id] == true or emote.price == 0
			local using = profile.emote == emote.id
			local card = cards[emote.id]
			card.price.Visible = not owned
			card.status.Visible = owned
			card.status.Text = if using
				then "✓ " .. State.text("emote_using")
				else State.text("emote_owned")
			card.status.TextColor3 = if using then Ui.Green else Ui.Soft
			card.edge.Enabled = selected == emote
			card.button.BackgroundTransparency = if selected == emote then 0.1 else 0.45
		end
		local owned = profile.emotes[selected.id] == true
		local using = profile.emote == selected.id
		local affordable = profile.coins >= selected.price
		action.Text = if using
			then "✓ " .. State.text("emote_using")
			elseif owned then State.text("emote_use")
			else State.text("emote_buy", { count = selected.price })
		local active = not using and (owned or affordable)
		action.BackgroundColor3 = if active then Ui.Yellow else Ui.White
		action.BackgroundTransparency = if active then 0 else 0.45
		action.TextColor3 = if using then Ui.Green elseif active then Ui.Ink else Ui.Soft
	end

	for index, emote in Emotes.list do
		local button = Ui.button({
			Text = "",
			BackgroundColor3 = Ui.White,
			LayoutOrder = index,
			Parent = grid,
		}, function()
			selected = emote
			refresh()
		end)
		local edge = Ui.stroke(Ui.Ink, 2)
		edge.Parent = button
		Ui.label({
			Position = UDim2.fromOffset(14, 9),
			Size = UDim2.new(1, -28, 0, 24),
			Font = Ui.Title,
			TextSize = 17,
			Text = State.pick(emote),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = button,
		})
		local price, amount = Menu.coins({
			Position = UDim2.fromOffset(14, 34),
			Size = UDim2.new(1, -28, 0, 20),
			Parent = button,
		}, 15)
		amount.Text = tostring(emote.price)
		cards[emote.id] = {
			button = button,
			edge = edge,
			price = price,
			status = Ui.label({
				Position = UDim2.fromOffset(14, 34),
				Size = UDim2.new(1, -28, 0, 20),
				TextSize = 15,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = button,
			}),
		}
	end
	refresh()
	State.profileChanged.connect(refresh)

	RunService.RenderStepped:Connect(function()
		if page.Visible and Menu.isOpen() and puppet then
			puppet.pose(CFrame.identity, selected, os.clock())
		end
	end)

	-- manechinul vine de la server; il asteptam fara sa blocam restul interfetei
	task.spawn(function()
		local source = ReplicatedStorage:WaitForChild("EmoteDummy", 60)
		if source and source:IsA("Model") then
			source:WaitForChild("HumanoidRootPart", 10)
			task.wait(1)
			local dummy = source:Clone()
			dummy.Parent = preview
			puppet = Puppet.new(dummy)
		end
	end)
end

return EmoteMenu
