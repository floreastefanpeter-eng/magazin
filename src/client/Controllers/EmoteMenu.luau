--!strict
-- Meniul de emote-uri: alegi din dreapta, vezi in stanga cum danseaza, apoi cumperi.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Emotes = require(ReplicatedStorage.Shared.Emotes)
local Net = require(ReplicatedStorage.Shared.Net)
local Puppet = require(ReplicatedStorage.Shared.Puppet)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local EmoteMenu = {}

function EmoteMenu.init()
	local gui = Ui.screen("Emotes", 3)
	local selected = Emotes.byId[Emotes.default]
	local puppet: Puppet.Puppet? = nil

	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(Vector3.new(1.8, 1.8, -14), Vector3.new(0, 0.8, 0))
	local preview: ViewportFrame = Ui.make("ViewportFrame", {
		Size = UDim2.new(0, 230, 1, -62),
		BackgroundColor3 = Color3.fromRGB(126, 87, 235),
		Ambient = Color3.fromRGB(190, 190, 195),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(0.6, -1, 0.9),
	}, { Ui.corner(8), camera })
	preview.CurrentCamera = camera

	local coins = Ui.label({
		Position = UDim2.fromOffset(246, 0),
		Size = UDim2.fromOffset(200, 32),
		Font = Ui.Title,
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local hint = Ui.label({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 246, 1, 0),
		Size = UDim2.new(1, -246, 0, 40),
		TextSize = 14,
		TextColor3 = Ui.Grey,
		Text = State.text("emote_hint"),
	})
	local grid = Ui.make("Frame", {
		Position = UDim2.fromOffset(246, 42),
		Size = UDim2.new(1, -246, 1, -90),
		BackgroundTransparency = 1,
	}, {
		Ui.make("UIGridLayout", {
			CellSize = UDim2.fromOffset(172, 58),
			CellPadding = UDim2.fromOffset(10, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local panel: Frame = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.43),
		Size = UDim2.fromOffset(644, 392),
		BackgroundColor3 = Ui.Paper,
		Visible = false,
		Parent = gui,
	}, { Ui.corner(8), Ui.stroke(Ui.Ink, 3), Ui.padding(20, 16), preview, coins, hint, grid })

	local action = Ui.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromOffset(230, 50),
		Parent = panel,
	}, function()
		Net.request("Emote", selected.id)
	end)
	Ui.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(110, 32),
		Text = State.text("action_close"),
		TextSize = 15,
		Parent = panel,
	}, function()
		panel.Visible = false
	end)
	local open = Ui.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 14, 1, -80),
		Size = UDim2.fromOffset(160, 50),
		BackgroundColor3 = Color3.fromRGB(255, 130, 190),
		Text = State.text("action_emotes"),
		Parent = gui,
	}, function()
		Ui.toggleMenu(panel)
	end)

	local tags: { [string]: TextLabel } = {}
	local outlines: { [string]: UIStroke } = {}

	local function refresh()
		local profile = State.profile
		coins.Text = State.text("coins", { count = profile.coins })
		for _, emote in Emotes.list do
			local owned = profile.emotes[emote.id] == true
			local using = profile.emote == emote.id
			local tag = tags[emote.id]
			tag.Text = if using
				then State.text("emote_using")
				elseif owned then State.text("emote_owned")
				elseif emote.price == 0 then State.text("emote_free")
				else State.text("coins", { count = emote.price })
			tag.TextColor3 = if using then Ui.Green else Ui.Grey
			outlines[emote.id].Enabled = selected == emote
		end
		local owned = profile.emotes[selected.id] == true
		local using = profile.emote == selected.id
		local affordable = profile.coins >= selected.price
		action.Text = if using
			then State.text("emote_using")
			elseif owned then State.text("emote_use")
			else State.text("emote_buy", { count = selected.price })
		action.BackgroundColor3 = if using
			then Ui.Till
			elseif owned or affordable then Ui.Yellow
			else Color3.fromRGB(200, 198, 190)
	end

	for index, emote in Emotes.list do
		local card = Ui.button({
			Text = "",
			BackgroundColor3 = Color3.fromRGB(235, 232, 222),
			LayoutOrder = index,
			Parent = grid,
		}, function()
			selected = emote
			refresh()
		end)
		local outline = Ui.stroke(Color3.fromRGB(126, 87, 235), 4)
		outline.Enabled = false
		outline.Parent = card
		outlines[emote.id] = outline
		Ui.label({
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.new(1, -16, 0, 24),
			Font = Ui.Title,
			TextSize = 15,
			Text = State.pick(emote),
			Parent = card,
		})
		tags[emote.id] = Ui.label({
			Position = UDim2.fromOffset(8, 34),
			Size = UDim2.new(1, -16, 0, 20),
			Font = Ui.Mono,
			TextSize = 14,
			Parent = card,
		})
	end
	refresh()
	State.profileChanged.connect(refresh)

	local function visibility()
		local round = State.round
		local free = not State.isPlaying() or State.role.role == "lobby"
		open.Visible = free and round ~= nil and round.phase ~= "results"
		if not open.Visible then
			panel.Visible = false
		end
	end
	State.roundChanged.connect(visibility)
	State.roleChanged.connect(visibility)
	visibility()

	RunService.RenderStepped:Connect(function()
		if panel.Visible and puppet then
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
