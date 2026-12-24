--!strict
-- Intre runde: votul pentru harta si rezultatele.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Maps = require(ReplicatedStorage.Shared.Maps)
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)
local Menu = require(script.Parent.Menu)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Lobby = {}

-- produsul care reprezinta fiecare magazin pe cartonasul de vot
local MAP_ICON = { colt = "conserva", super = "ursulet", hiper = "consola" }
local LEFT = Enum.TextXAlignment.Left

local function buildVote(gui: ScreenGui)
	local row = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = UDim2.fromOffset(700, 124),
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
	type Card = { button: TextButton, edge: UIStroke, votes: TextLabel, fill: Frame }
	local cards: { [string]: Card } = {}
	local mine: string? = nil

	local function refresh()
		local round = State.round
		local open = round ~= nil and round.phase == "intermission"
		if not open then
			mine = nil
		end
		row.Visible = open and not Menu.isOpen()
		local key = gui:FindFirstChild("VoteKey")
		if key and key:IsA("Frame") then
			key.Visible = row.Visible
		end
		local total = 0
		for id in cards do
			total += if round then round.votes[id] or 0 else 0
		end
		for id, card in cards do
			local count = if round then round.votes[id] or 0 else 0
			local chosen = id == mine
			card.edge.Enabled = chosen
			card.votes.Text = if chosen
				then `✓ {State.text("your_vote")} · {count}`
				else State.text("votes", { count = count })
			card.votes.TextColor3 = if chosen then Ui.Green else Ui.Soft
			card.votes.Font = if chosen then Ui.Title else Ui.Body
			Ui.tween(card.fill, Ui.Fast, { Size = UDim2.fromScale(count / math.max(total, 1), 1) })
		end
	end

	for index, map in Maps.list do
		local accent = Color3.fromRGB(map.accent[1], map.accent[2], map.accent[3])
		local button = Ui.glassButton({
			Size = UDim2.fromOffset(224, 120),
			Text = "",
			LayoutOrder = index,
			Parent = row,
		}, function()
			mine = map.id
			Ui.focus(nil)
			Net.request("Vote", map.id)
			refresh()
		end)
		local edge = Ui.stroke(Ui.Yellow, 4)
		edge.Parent = button
		Ui.make("Frame", {
			Position = UDim2.fromOffset(12, 12),
			Size = UDim2.fromOffset(58, 58),
			BackgroundColor3 = accent,
			BackgroundTransparency = 0.72,
			BorderSizePixel = 0,
			Parent = button,
		}, { Ui.corner(16) })
		Ui.productIcon(MAP_ICON[map.id] or "minge", {
			Position = UDim2.fromOffset(13, 13),
			Size = UDim2.fromOffset(56, 56),
			Parent = button,
		})
		Ui.label({
			Position = UDim2.fromOffset(80, 12),
			Size = UDim2.new(1, -88, 0, 24),
			Font = Ui.Title,
			TextSize = 19,
			Text = State.pick(map),
			TextXAlignment = LEFT,
			Parent = button,
		})
		Ui.label({
			Position = UDim2.fromOffset(80, 36),
			Size = UDim2.new(1, -88, 0, 34),
			TextSize = 14,
			TextColor3 = Ui.Soft,
			Text = State.text("map_" .. map.id),
			TextXAlignment = LEFT,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = button,
		})
		local votes = Ui.label({
			Position = UDim2.fromOffset(14, 78),
			Size = UDim2.new(1, -28, 0, 18),
			TextSize = 14,
			TextXAlignment = LEFT,
			Parent = button,
		})
		local fill = Ui.make(
			"Frame",
			{ Size = UDim2.fromScale(0, 1), BackgroundColor3 = accent, BorderSizePixel = 0 },
			{ Ui.corner(4) }
		)
		Ui.make("Frame", {
			Position = UDim2.new(0, 14, 1, -18),
			Size = UDim2.new(1, -28, 0, 7),
			BackgroundColor3 = Ui.Ink,
			BackgroundTransparency = 0.86,
			BorderSizePixel = 0,
			Parent = button,
		}, { Ui.corner(4), fill })
		cards[map.id] = { button = button, edge = edge, votes = votes, fill = fill }
	end
	-- pe controller: Y te duce la vot, A alege, B te intoarce la joc
	Ui.keycap("", "Y", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -152),
		BackgroundTransparency = 0.1,
		BackgroundColor3 = Ui.White,
		Parent = Ui.make(
			"Frame",
			{ Name = "VoteKey", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui }
		),
	})
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonY and row.Visible then
			Ui.focus(cards[mine or Maps.list[1].id].button)
		elseif input.KeyCode == Enum.KeyCode.ButtonB and row.Visible then
			Ui.focus(nil)
		end
	end)
	State.roundChanged.connect(refresh)
	Menu.openChanged.connect(refresh)
	refresh()
end

local function buildResults(gui: ScreenGui)
	local player = Players.LocalPlayer
	local title = Ui.label({
		Size = UDim2.new(1, 0, 0, 34),
		Font = Ui.Title,
		TextSize = 28,
		TextXAlignment = LEFT,
		LayoutOrder = 1,
	})
	local reason = Ui.label({
		Size = UDim2.new(1, 0, 0, 24),
		TextColor3 = Ui.Soft,
		TextXAlignment = LEFT,
		LayoutOrder = 2,
	})
	local list = Ui.make("ScrollingFrame", {
		Size = UDim2.new(1, 0, 0, 234),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Ui.Soft,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		LayoutOrder = 3,
	}, { Ui.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }) })
	local scale = Ui.make("UIScale", {})
	local panel = Ui.glass(
		{
			-- in dreapta: in stanga danseaza castigatorii
			Name = "Results",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -20, 0.5, 30),
			Size = UDim2.fromOffset(420, 356),
			Visible = false,
			Parent = gui,
		},
		24,
		{
			scale,
			Ui.padding(22, 20),
			Ui.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }),
			title,
			reason,
			list,
		}
	)

	Net.listen("Results", function(results: Types.Results)
		title.Text = State.text("win_" .. results.winner)
		title.TextColor3 = if results.winner == "shopkeeper" then Color3.fromRGB(26, 84, 168) else Ui.Red
		reason.Text = State.text("reason_" .. results.reason)
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		for index, row in results.rows do
			-- randul tau e galben, ca sa te gasesti dintr-o privire
			local me = not row.bot and row.name == player.DisplayName
			local reward, amount = Menu.coins({
				Position = UDim2.fromScale(0.77, 0),
				Size = UDim2.new(0.23, -8, 1, 0),
				Visible = not row.bot,
			}, 16)
			amount.Text = `+{row.reward}`
			Ui.make("Frame", {
				Size = UDim2.new(1, -10, 0, 40),
				BackgroundColor3 = if me then Ui.Yellow else Ui.White,
				BackgroundTransparency = if me then 0.25 else 0.45,
				BorderSizePixel = 0,
				LayoutOrder = index,
				Parent = list,
			}, {
				Ui.corner(12),
				Ui.label({
					Position = UDim2.fromOffset(14, 0),
					Size = UDim2.new(0.42, -14, 1, 0),
					Font = Ui.Title,
					TextSize = 16,
					Text = row.name,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextWrapped = false,
					TextXAlignment = LEFT,
				}),
				Ui.label({
					Position = UDim2.fromScale(0.42, 0),
					Size = UDim2.fromScale(0.33, 1),
					TextSize = 14,
					TextColor3 = Ui.Soft,
					Text = State.text(
						if row.role == "lobby"
							then "phase_results"
							elseif row.role == "escaped" then "result_escaped"
							else "role_" .. row.role
					),
					TextXAlignment = LEFT,
				}),
				reward,
			})
		end
		panel.Visible = true
		scale.Scale = 0.8
		Ui.tween(scale, Ui.Pop, { Scale = 1 })
	end)
	State.roundChanged.connect(function()
		local round = State.round
		if round and (round.phase == "intermission" or round.phase == "prep") then
			panel.Visible = false
		end
	end)
end

function Lobby.init()
	local gui = Ui.screen("Lobby", 2)
	buildVote(gui)
	buildResults(gui)
end

return Lobby
