--!strict
-- Fila clasamentului: alegi topul din stanga, vezi primii 10 si, mereu, locul tau jos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local RankingLogic = require(ReplicatedStorage.Shared.RankingLogic)
local Types = require(ReplicatedStorage.Shared.Types)
local Menu = require(script.Parent.Menu)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local RankingMenu = {}

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local MEDALS = {
	Color3.fromRGB(255, 200, 40),
	Color3.fromRGB(196, 204, 216),
	Color3.fromRGB(224, 158, 104),
}

type RowView = { frame: Frame, name: TextLabel, score: TextLabel }

local function untilReset(seconds: number): string
	local hours = math.max(1, math.ceil(seconds / 3600))
	return if hours > 24
		then State.text("rank_reset_days", { count = math.ceil(hours / 24) })
		else State.text("rank_reset_hours", { count = hours })
end

function RankingMenu.init()
	local page = Menu.page("ranking", 3, State.text("action_ranking"))
	local view: Types.RankingView? = nil
	local board, scope = RankingLogic.Boards[1], RankingLogic.Scopes[1]
	local refresh: () -> ()

	-- stanga: ce clasament
	local choices: { [string]: { button: TextButton, edge: UIStroke } } = {}
	for index, id in RankingLogic.Boards do
		local button = Ui.button({
			Name = id,
			Position = UDim2.fromOffset(0, (index - 1) * 74),
			Size = UDim2.fromOffset(204, 66),
			BackgroundColor3 = Ui.White,
			Text = "",
			Parent = page,
		}, function()
			board = id
			refresh()
		end)
		local edge = Ui.stroke(Ui.Ink, 2)
		edge.Parent = button
		Ui.label({
			Position = UDim2.fromOffset(14, 10),
			Size = UDim2.new(1, -20, 0, 24),
			Font = Ui.Title,
			TextSize = 17,
			Text = State.text("rank_" .. id),
			TextXAlignment = LEFT,
			Parent = button,
		})
		Ui.label({
			Position = UDim2.fromOffset(14, 35),
			Size = UDim2.new(1, -20, 0, 20),
			TextSize = 14,
			TextColor3 = Ui.Soft,
			Text = State.text(`rank_{id}_unit`),
			TextXAlignment = LEFT,
			Parent = button,
		})
		choices[id] = { button = button, edge = edge }
	end
	Ui.label({
		Position = UDim2.fromOffset(0, 228),
		Size = UDim2.fromOffset(204, 86),
		TextSize = 14,
		TextColor3 = Ui.Soft,
		Text = State.text("rank_rule"),
		TextXAlignment = LEFT,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = page,
	})

	-- dreapta: saptamana / dintotdeauna, lista si locul tau
	local side = Ui.make("Frame", {
		Position = UDim2.fromOffset(220, 0),
		Size = UDim2.new(1, -220, 1, 0),
		BackgroundTransparency = 1,
		Parent = page,
	})
	local strip = Ui.make("Frame", {
		Size = UDim2.fromOffset(250, 38),
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		Parent = side,
	}, { Ui.corner(12) })
	local scopes: { [string]: TextButton } = {}
	for index, id in RankingLogic.Scopes do
		scopes[id] = Ui.button({
			Name = id,
			Position = UDim2.new((index - 1) * 0.5, 4, 0, 4),
			Size = UDim2.new(0.5, -8, 1, -8),
			BackgroundColor3 = Ui.White,
			Text = State.text("rank_scope_" .. id),
			TextSize = 15,
			Parent = strip,
		}, function()
			scope = id
			refresh()
		end)
	end
	local reset = Ui.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(230, 38),
		TextSize = 14,
		TextColor3 = Ui.Soft,
		TextXAlignment = RIGHT,
		Parent = side,
	})
	local empty = Ui.label({
		Position = UDim2.fromOffset(40, 46),
		Size = UDim2.new(1, -80, 0, 214),
		TextSize = 17,
		TextColor3 = Ui.Soft,
		Parent = side,
	})

	-- doua coloane de cate 5: toti cei 10 incap fara derulare
	local rows: { RowView } = {}
	for index = 1, RankingLogic.Shown do
		local column, line = (index - 1) // 5, (index - 1) % 5
		local frame: Frame = Ui.make("Frame", {
			Position = UDim2.new(column * 0.5, column * 4, 0, 48 + line * 43),
			Size = UDim2.new(0.5, -4, 0, 38),
			BackgroundColor3 = Ui.White,
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			Visible = false,
			Parent = side,
		}, { Ui.corner(11) })
		local medal = MEDALS[index]
		Ui.label({
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 7, 0.5, 0),
			Size = UDim2.fromOffset(26, 26),
			BackgroundTransparency = if medal then 0 else 1,
			BackgroundColor3 = medal or Ui.White,
			Font = Ui.Title,
			TextSize = 14,
			TextColor3 = if medal then Ui.Ink else Ui.Soft,
			Text = tostring(index),
			Parent = frame,
		}, { Ui.corner(13) })
		rows[index] = {
			frame = frame,
			name = Ui.label({
				Position = UDim2.fromOffset(42, 0),
				Size = UDim2.new(1, -100, 1, 0),
				Font = Ui.Title,
				TextSize = 15,
				TextWrapped = false,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = LEFT,
				Parent = frame,
			}),
			score = Ui.label({
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -12, 0, 0),
				Size = UDim2.new(0, 48, 1, 0),
				Font = Ui.Title,
				TextSize = 15,
				TextXAlignment = RIGHT,
				Parent = frame,
			}),
		}
	end

	local mine = Ui.make("Frame", {
		Name = "You",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundColor3 = Ui.Yellow,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Parent = side,
	}, { Ui.corner(12) })
	local place = Ui.label({
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(0.42, -14, 1, 0),
		Font = Ui.Title,
		TextSize = 17,
		TextXAlignment = LEFT,
		Parent = mine,
	})
	local goal = Ui.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 0),
		Size = UDim2.new(0.58, -10, 1, 0),
		TextSize = 15,
		TextXAlignment = RIGHT,
		Parent = mine,
	})

	refresh = function()
		for id, choice in choices do
			choice.edge.Enabled = id == board
			choice.button.BackgroundTransparency = if id == board then 0.1 else 0.45
		end
		for id, button in scopes do
			button.BackgroundTransparency = if id == scope then 0 else 1
			button.TextColor3 = if id == scope then Ui.Ink else Ui.Soft
		end
		local current = if view then view.boards[`{board}/{scope}`] else nil
		reset.Text = if view and scope == "week" then untilReset(view.resetsIn) else ""
		local list = if current then current.rows else {}
		for index, row in rows do
			local entry = list[index]
			row.frame.Visible = entry ~= nil
			if entry then
				local me = current ~= nil and current.you.rank == index
				row.name.Text = entry.name
				row.score.Text = tostring(entry.score)
				row.frame.BackgroundColor3 = if me then Ui.Yellow else Ui.White
				row.frame.BackgroundTransparency = if me then 0.2 else 0.45
			end
		end
		empty.Visible = #list == 0
		empty.Text = State.text(if view then "rank_empty" else "rank_loading")
		mine.Visible = current ~= nil
		if current then
			local you = current.you
			place.Text = if you.rank
				then State.text("rank_you", { rank = you.rank, score = you.score })
				else State.text("rank_you_out", { score = you.score })
			goal.Text = if you.rank == 1
				then State.text("rank_first")
				elseif you.ahead and you.gap then State.text(
					"rank_pass",
					{ count = you.gap, name = you.ahead }
				)
				elseif you.gap then State.text("rank_enter", { count = you.gap })
				else ""
		end
	end
	refresh()
	Net.listen("Ranking", function(fresh: Types.RankingView)
		view = fresh
		refresh()
	end)
	page:GetPropertyChangedSignal("Visible"):Connect(function()
		if page.Visible then
			Net.request("AskRanking")
		end
	end)
end

return RankingMenu
