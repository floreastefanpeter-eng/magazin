--!strict
-- Tutorialul: cateva sfaturi scurte in prima runda ca hot si in prima runda ca shopkeeper.
-- Fiecare pas se bifeaza singur cand faci lucrul respectiv. Serverul tine minte ca l-ai terminat.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.Net)
local Cctv = require(script.Parent.Cctv)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Coach = {}

type Step = {
	text: string,
	done: (elapsed: number) -> boolean,
	target: (() -> BasePart?)?, -- unde arata sageata
}

local player = Players.LocalPlayer

local function has(state: string): boolean
	for _, entry in State.role.list do
		if entry.state == state then
			return true
		end
	end
	return false
end

local function allHidden(): boolean
	return #State.role.list > 0 and not has("missing") and not has("basket")
end

-- Cel mai apropiat raft pe care se gaseste ceva ce ne lipseste
local function nearestShelf(): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local wanted: { [string]: boolean } = {}
	for _, entry in State.role.list do
		wanted[entry.productId] = entry.state == "missing"
	end
	local best: BasePart?, distance = nil, math.huge
	for _, anchor in CollectionService:GetTagged("SlotAnchor") do
		local product, stock = anchor:GetAttribute("Product"), anchor:GetAttribute("Stock")
		if
			anchor:IsA("BasePart")
			and typeof(product) == "string"
			and wanted[product]
			and typeof(stock) == "number"
			and stock > 0
		then
			local away = (anchor.Position - root.Position).Magnitude
			if away < distance then
				best, distance = anchor, away
			end
		end
	end
	return best
end

local function exitSign(): BasePart?
	local sign = CollectionService:GetTagged("ExitSign")[1]
	return if sign and sign:IsA("BasePart") then sign else nil
end

local STEPS: { [string]: { Step } } = {
	thief = {
		{
			text = "coach_thief_1",
			done = function(elapsed)
				return elapsed > 7 or has("basket") or has("stashed")
			end,
		},
		{
			text = "coach_thief_2",
			done = function()
				return has("basket") or has("stashed")
			end,
			target = nearestShelf,
		},
		{
			text = "coach_thief_3",
			done = function()
				return has("stashed")
			end,
		},
		{ text = "coach_thief_4", done = allHidden, target = nearestShelf },
		{
			text = "coach_thief_5",
			done = function()
				return State.role.role == "escaped"
			end,
			target = exitSign,
		},
	},
	shopkeeper = {
		{
			text = "coach_keeper_1",
			done = function()
				local round = State.round
				return round ~= nil and round.phase == "round"
			end,
		},
		{
			text = "coach_keeper_2",
			done = function(elapsed)
				return elapsed > 12
			end,
		},
		{
			text = "coach_keeper_3",
			done = function(elapsed)
				return elapsed > 14
			end,
		},
		{
			text = "coach_keeper_4",
			done = function(elapsed)
				return Cctv.isActive() or elapsed > 20
			end,
		},
	},
}
local FLAGS = { thief = "taughtThief", shopkeeper = "taughtKeeper" }

function Coach.init()
	local gui = Ui.screen("Coach", 1)
	local card = Ui.glass({
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(500, 66),
		Visible = false,
		Parent = gui,
	}, 18)
	local number = Ui.label({
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, 0),
		Size = UDim2.fromOffset(46, 34),
		BackgroundTransparency = 0,
		BackgroundColor3 = Ui.Yellow,
		Font = Ui.Title,
		TextSize = 16,
		Parent = card,
	}, { Ui.corner(17) })
	local words = Ui.label({
		Position = UDim2.fromOffset(74, 0),
		Size = UDim2.new(1, -134, 1, 0),
		Font = Ui.Title,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	local pointer: BillboardGui = Ui.make("BillboardGui", {
		Name = "CoachPointer",
		Size = UDim2.fromOffset(64, 64),
		StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	}, {
		Ui.label({
			Size = UDim2.fromScale(1, 1),
			Font = Ui.Title,
			TextSize = 46,
			TextColor3 = Ui.Yellow,
			Text = "▼",
		}, {
			Ui.make("UIStroke", {
				Color = Ui.Ink,
				Thickness = 3,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			}),
		}),
	})

	local lesson: string? = nil
	local index, since = 1, 0
	local skipped = false

	local function finish(name: string)
		State.profile.flags[FLAGS[name]] = true
		Net.request("Remember", FLAGS[name], true)
	end
	Ui.button({
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -11, 0.5, 0),
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 0.9,
		Text = "✕",
		TextSize = 18,
		Parent = card,
	}, function()
		skipped = true
	end)

	local function hide()
		card.Visible = false
		pointer.Enabled = false
	end

	local function tick()
		local role = State.role.role
		-- cine tocmai a scapat mai bifeaza ultimul pas
		local name = if role == "escaped" and lesson == "thief" then "thief" else role
		local steps = STEPS[name]
		if not steps or not State.isPlaying() or State.profile.flags[FLAGS[name]] then
			lesson = nil
			hide()
			return
		end
		if lesson ~= name then
			lesson, index, since, skipped = name, 1, os.clock(), false
		end
		if skipped then
			finish(name)
			return
		end
		local step = steps[index]
		if step.done(os.clock() - since) then
			index += 1
			since = os.clock()
			-- a ascuns ceva: a inteles jocul, chiar daca nu ajunge pana la usa
			if name == "thief" and index == 4 then
				Net.request("Remember", FLAGS.thief, true)
			end
			if index > #steps then
				finish(name)
			end
			return
		end
		card.Position = UDim2.new(0.5, 0, 1, if name == "shopkeeper" then -92 else -20) -- deasupra uneltelor
		card.Visible = not Cctv.isActive()
		number.Text = `{index}/{#steps}`
		words.Text = State.text(step.text)
		local target = if step.target then step.target() else nil
		if target then
			pointer.Adornee = target
		end
		pointer.Enabled = target ~= nil
		pointer.StudsOffsetWorldSpace = Vector3.new(0, 3.2 + math.sin(os.clock() * 5) * 0.4, 0)
	end
	task.spawn(function()
		while true do
			tick()
			task.wait(if pointer.Enabled then 1 / 30 else 0.2)
		end
	end)
	if UserInputService.TouchEnabled then
		words.TextSize = 17
	end
end

return Coach
