--!strict
-- Intre runde: votul pentru harta, rezultatele si uniformele.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maps = require(ReplicatedStorage.Shared.Maps)
local Net = require(ReplicatedStorage.Shared.Net)
local Outfits = require(ReplicatedStorage.Shared.Outfits)
local Types = require(ReplicatedStorage.Shared.Types)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Lobby = {}

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function buildVote(gui: ScreenGui)
	local row = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(660, 130),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	}, {
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 12),
		}),
	})
	local counters: { [string]: TextLabel } = {}
	local outlines: { [string]: UIStroke } = {}
	local mine: string? = nil
	for index, map in Maps.list do
		local card = Ui.button({
			Size = UDim2.fromOffset(200, 126),
			BackgroundColor3 = rgb(map.accent),
			Text = "",
			LayoutOrder = index,
			Parent = row,
		}, function()
			mine = map.id
			Net.request("Vote", map.id)
			for id, outline in outlines do
				outline.Enabled = id == mine
			end
		end)
		local outline = Ui.stroke(Ui.Yellow, 5)
		outline.Enabled = false
		outline.Parent = card
		outlines[map.id] = outline
		Ui.label({
			Size = UDim2.new(1, -16, 0, 56),
			Position = UDim2.fromOffset(8, 14),
			Font = Ui.Title,
			TextSize = 25,
			TextColor3 = Color3.new(1, 1, 1),
			Text = State.pick(map),
			Parent = card,
		})
		counters[map.id] = Ui.label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -12),
			Size = UDim2.fromOffset(130, 30),
			BackgroundTransparency = 0,
			BackgroundColor3 = Ui.Yellow,
			Font = Ui.Mono,
			TextSize = 17,
			Parent = card,
		}, { Ui.corner(4) })
	end
	local function refresh()
		local round = State.round
		local open = round ~= nil and round.phase == "intermission"
		if open and not row.Visible then
			mine = nil
			for _, outline in outlines do
				outline.Enabled = false
			end
		end
		row.Visible = open
		for id, counter in counters do
			counter.Text = State.text("votes", { count = if round then round.votes[id] or 0 else 0 })
		end
	end
	State.roundChanged.connect(refresh)
	refresh()
end

local function buildResults(gui: ScreenGui)
	local title = Ui.label({ Size = UDim2.new(1, 0, 0, 40), Font = Ui.Title, TextSize = 26, LayoutOrder = 1 })
	local reason = Ui.label({ Size = UDim2.new(1, 0, 0, 24), TextColor3 = Ui.Grey, LayoutOrder = 2 })
	local list = Ui.make("ScrollingFrame", {
		Size = UDim2.new(1, 0, 0, 205),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Ui.Grey,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		LayoutOrder = 3,
	}, { Ui.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }) })
	local scale = Ui.make("UIScale", {})
	local panel = Ui.make("Frame", {
		-- in dreapta: in stanga danseaza castigatorii
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -20, 0.55, 0),
		Size = UDim2.fromOffset(400, 330),
		BackgroundColor3 = Ui.Paper,
		Visible = false,
		Parent = gui,
	}, {
		scale,
		Ui.stroke(Color3.fromRGB(205, 200, 185), 2),
		Ui.padding(22, 16),
		Ui.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }),
		title,
		reason,
		list,
	})

	Net.listen("Results", function(results: Types.Results)
		title.Text = State.text("win_" .. results.winner)
		title.TextColor3 = if results.winner == "shopkeeper" then Ui.Green else Ui.Red
		reason.Text = State.text("reason_" .. results.reason)
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		for index, row in results.rows do
			Ui.make("Frame", {
				Size = UDim2.new(1, -10, 0, 28),
				BackgroundTransparency = 1,
				LayoutOrder = index,
				Parent = list,
			}, {
				Ui.label({
					Size = UDim2.fromScale(0.4, 1),
					Font = Ui.Mono,
					TextSize = 14,
					Text = row.name,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextWrapped = false,
					TextXAlignment = Enum.TextXAlignment.Left,
				}),
				Ui.label({
					Position = UDim2.fromScale(0.4, 0),
					Size = UDim2.fromScale(0.3, 1),
					Font = Ui.Mono,
					TextSize = 14,
					TextColor3 = Ui.Grey,
					Text = State.text(
						if row.role == "lobby"
							then "phase_results"
							elseif row.role == "escaped" then "result_escaped"
							else "role_" .. row.role
					),
					TextXAlignment = Enum.TextXAlignment.Left,
				}),
				Ui.label({
					Position = UDim2.fromScale(0.7, 0),
					Size = UDim2.fromScale(0.3, 1),
					Font = Ui.Mono,
					TextSize = 14,
					Text = if row.bot then "–" else "+" .. State.text("coins", { count = row.reward }),
					TextXAlignment = Enum.TextXAlignment.Right,
				}),
			})
		end
		panel.Visible = true
		scale.Scale = 0.5
		Ui.tween(scale, Ui.Pop, { Scale = 1 })
	end)
	State.roundChanged.connect(function()
		local round = State.round
		if round and (round.phase == "intermission" or round.phase == "prep") then
			panel.Visible = false
		end
	end)
end

local function buildWardrobe(gui: ScreenGui)
	local coins = Ui.label({
		Size = UDim2.new(1, 0, 0, 30),
		Font = Ui.Title,
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local grid = Ui.make("Frame", {
		Position = UDim2.fromOffset(0, 42),
		Size = UDim2.new(1, 0, 1, -42),
		BackgroundTransparency = 1,
	}, {
		Ui.make("UIGridLayout", {
			CellSize = UDim2.fromOffset(150, 122),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local panel = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.fromOffset(510, 336),
		BackgroundColor3 = Ui.Paper,
		Visible = false,
		Parent = gui,
	}, { Ui.corner(8), Ui.stroke(Ui.Ink, 3), Ui.padding(20, 16), coins, grid })

	local open = Ui.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 14, 1, -20),
		Size = UDim2.fromOffset(160, 50),
		Text = State.text("action_wardrobe"),
		Parent = gui,
	}, function()
		Ui.toggleMenu(panel)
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

	local buttons: { [string]: TextLabel } = {}
	for index, uniform in Outfits.uniforms do
		local card = Ui.button({
			Text = "",
			BackgroundColor3 = Color3.fromRGB(235, 232, 222),
			LayoutOrder = index,
			Parent = grid,
		}, function()
			Net.request("Uniform", uniform.id)
		end)
		-- mostra: bluza + sortul uniformei
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 10),
			Size = UDim2.fromOffset(58, 46),
			BackgroundColor3 = rgb(uniform.outfit.top),
			Parent = card,
		}, {
			Ui.corner(6),
			Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.fromScale(0.62, 0.75),
				BackgroundColor3 = rgb(uniform.outfit.extraColor or uniform.outfit.top),
				BorderSizePixel = 0,
			}),
		})
		Ui.label({
			Position = UDim2.fromOffset(4, 60),
			Size = UDim2.new(1, -8, 0, 24),
			Font = Ui.Title,
			TextSize = 13,
			Text = State.pick(uniform),
			Parent = card,
		})
		buttons[uniform.id] = Ui.label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Size = UDim2.new(1, -20, 0, 24),
			BackgroundTransparency = 0,
			BackgroundColor3 = Ui.Yellow,
			Font = Ui.Mono,
			TextSize = 14,
			Parent = card,
		}, { Ui.corner(4) })
	end

	local function refresh()
		local profile = State.profile
		coins.Text = State.text("coins", { count = profile.coins })
		for _, uniform in Outfits.uniforms do
			local label = buttons[uniform.id]
			local wearing, owned = profile.uniform == uniform.id, profile.owned[uniform.id] == true
			label.Text = if wearing
				then State.text("equipped")
				elseif owned then State.text("owned")
				else State.text("coins", { count = uniform.price })
			label.BackgroundColor3 = if wearing then Ui.Till else Ui.Yellow
		end
	end
	State.profileChanged.connect(refresh)
	refresh()

	local function visibility()
		local round = State.round
		local onStage = round ~= nil and round.phase == "results" -- atunci se uita toti la scena
		local inLobby = not onStage and (State.role.role == "lobby" or not State.isPlaying())
		open.Visible = inLobby
		if not inLobby then
			panel.Visible = false
		end
	end
	State.roundChanged.connect(visibility)
	State.roleChanged.connect(visibility)
end

function Lobby.init()
	local gui = Ui.screen("Lobby", 2)
	buildVote(gui)
	buildResults(gui)
	buildWardrobe(gui)
end

return Lobby
