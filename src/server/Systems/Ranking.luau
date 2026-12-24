--!strict
-- Clasamentul: cele mai multe evadari, hoti prinsi si victorii, pe saptamana si dintotdeauna.
-- Conteaza doar rundele cu adversari adevarati, altfel cineva ar urca jucand singur cu botii.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local RankingLogic = require(ReplicatedStorage.Shared.RankingLogic)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local PlayerData = require(script.Parent.PlayerData)
local Store = require(script.Parent.Store)

local Ranking = {}

type Row = RankingLogic.Row
type Lists = { [string]: { Row } }

local ON_WALL = 5 -- cate locuri se vad pe panourile din lobby

local lists: Lists = {} -- "thieves/week" -> primii 100
local scores: { [number]: { [string]: number } } = {} -- scorul fiecarui jucator de pe server
local names: { [number]: string } = {}
local stores: { [string]: OrderedDataStore } = {}
local walls: { [string]: { TextLabel } } = {}
local week = 0
local champions: { [number]: number } = {} -- cine a fost in primii 3 saptamana trecuta si pe ce loc
local championsWeek = -1
local broken = false -- fara acces la date (de exemplu in Studio): clasamentul ramane gol

local function text(key: string): string
	return Strings.get(Config.Language, key)
end

local function listKey(board: string, scope: string): string
	return `{board}/{scope}`
end

local function storeFor(board: string, scope: string): OrderedDataStore?
	local period = if scope == "week" then `w{week}` elseif scope == "last" then `w{week - 1}` else "all"
	local name = `{Config.Ranking.StoreName}_{board}_{period}`
	if not stores[name] and not broken then
		local ok, result = pcall(function()
			return DataStoreService:GetOrderedDataStore(name)
		end)
		if ok then
			stores[name] = result
		else
			broken = true
			warn("[Ranking] fara clasament: " .. tostring(result))
		end
	end
	return stores[name]
end

-- Luni la miezul noptii topul saptamanii o ia de la zero
local function checkWeek()
	local current = RankingLogic.week(os.time())
	if current == week then
		return
	end
	week = current
	for _, board in RankingLogic.Boards do
		local key = listKey(board, "week")
		lists[key] = {}
		for _, mine in scores do
			mine[key] = nil
		end
	end
end

local function learnNames(rows: { Row })
	local unknown: { number } = {}
	for _, row in rows do
		if not names[row.id] then
			table.insert(unknown, row.id)
		end
	end
	if #unknown > 0 then
		local ok, infos = pcall(function()
			return UserService:GetUserInfosByUserIdsAsync(unknown)
		end)
		if ok then
			for _, info in infos do
				names[info.Id] = info.DisplayName
			end
		end
	end
	for _, row in rows do
		row.name = names[row.id] or "?"
	end
end

local function drawWall(board: string)
	local labels = walls[board]
	if not labels then
		return
	end
	local rows = lists[listKey(board, "week")] or {}
	for index, label in labels do
		local row = rows[index]
		label.Text = if row
			then `{index}.  {row.name}  ·  {row.score}`
			elseif index == 1 then text("rank_empty_wall")
			else ""
	end
end

local function refresh(board: string, scope: string)
	local store = storeFor(board, scope)
	if not store then
		return
	end
	local mine = week
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, RankingLogic.Limit):GetCurrentPage()
	end)
	if not ok then
		warn("[Ranking] citire: " .. tostring(page))
		return
	end
	local rows: { Row } = {}
	for _, item in page :: { any } do
		local id = tonumber(item.key)
		if id then
			table.insert(rows, { id = id, name = "?", score = item.value })
		end
	end
	learnNames(rows)
	if mine ~= week then
		return -- s-a schimbat saptamana cat citeam
	end
	-- ce stim deja despre jucatorii de aici poate fi mai nou decat ce am citit
	local key = listKey(board, scope)
	for id, known in scores do
		local score = known[key]
		if score then
			local listed = 0
			for _, row in rows do
				listed = if row.id == id then row.score else listed
			end
			if score > listed then
				rows = RankingLogic.merge(rows, { id = id, name = names[id] or "?", score = score })
			end
		end
	end
	lists[key] = rows
	if scope == "week" then
		drawWall(board)
	end
end

local function add(userId: number, board: string, amount: number)
	for _, scope in RankingLogic.Scopes do
		local store = storeFor(board, scope)
		if not store then
			return
		end
		local mine = week
		local ok, value = pcall(function()
			return store:IncrementAsync(tostring(userId), amount)
		end)
		if not ok then
			-- nu reincercam: poate s-a scris totusi, si nu vrem sa numaram de doua ori
			warn("[Ranking] scriere: " .. tostring(value))
		elseif mine == week and typeof(value) == "number" then
			local key = listKey(board, scope)
			if scores[userId] then
				scores[userId][key] = value
			end
			local row = { id = userId, name = names[userId] or "?", score = value }
			lists[key] = RankingLogic.merge(lists[key] or {}, row)
			if scope == "week" then
				drawWall(board)
			end
		end
	end
end

-- Dupa runda. Cine apeleaza a verificat deja ca au fost adversari adevarati.
function Ranking.record(player: Player, gained: { [string]: number })
	checkWeek()
	local id = player.UserId
	for board, amount in gained do
		if amount > 0 then
			task.spawn(add, id, board, amount)
		end
	end
end

-- Scorul meu, si cand nu sunt in primii 100
local function myScore(player: Player, board: string, scope: string): number
	local known = scores[player.UserId]
	local key = listKey(board, scope)
	if known and known[key] then
		return known[key]
	end
	local store = storeFor(board, scope)
	if not store then
		return 0
	end
	local mine = week
	local ok, value = pcall(function()
		return store:GetAsync(tostring(player.UserId))
	end)
	if not ok then
		return 0
	end
	local score = if typeof(value) == "number" then value else 0
	if known and mine == week and not known[key] then
		known[key] = score
	end
	return score
end

local function answer(player: Player)
	checkWeek()
	local view: Types.RankingView = { resetsIn = RankingLogic.untilReset(os.time()), boards = {} }
	for _, board in RankingLogic.Boards do
		for _, scope in RankingLogic.Scopes do
			local key = listKey(board, scope)
			local score = myScore(player, board, scope)
			local rows = lists[key] or {}
			view.boards[key] = {
				rows = table.move(rows, 1, math.min(#rows, RankingLogic.Shown), 1, {}),
				you = RankingLogic.you(rows, player.UserId, score),
			}
		end
	end
	if player.Parent then
		Net.toPlayer(player, "Ranking", view)
	end
end

-- Coroana se vede doar in lobby. In magazin ar spune tuturor "aici e un jucator!"
local MEDALS = {
	Color3.fromRGB(255, 200, 40),
	Color3.fromRGB(206, 212, 222),
	Color3.fromRGB(216, 146, 92),
}
local function crown(player: Player, character: Model)
	local place = champions[player.UserId]
	if not place or character.Name ~= player.Name or character:FindFirstChild("Crown") then
		return -- personajele din magazin nu poarta numele jucatorului
	end
	local head = character:WaitForChild("Head", 10)
	if not head or not head:IsA("BasePart") or champions[player.UserId] ~= place then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Crown"
	local function piece(size: Vector3, offset: CFrame, shape: Enum.PartType)
		local item = Instance.new("Part")
		item.Shape = shape
		item.Size = size
		item.Color = MEDALS[place]
		item.Material = Enum.Material.Metal
		item.CanCollide, item.CanQuery, item.CanTouch, item.Massless = false, false, false, true
		item.CFrame = head.CFrame * offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = head, item
		weld.Parent = item
		item.Parent = model
	end
	local top = head.Size.Y / 2 + 0.35
	piece(
		Vector3.new(0.4, 1.3, 1.3),
		CFrame.new(0, top, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Enum.PartType.Cylinder
	)
	for index = 0, 4 do
		local turn = CFrame.Angles(0, index * math.pi * 0.4, 0)
		piece(
			Vector3.new(0.24, 0.5, 0.24),
			CFrame.new(0, top + 0.35, 0) * turn * CFrame.new(0, 0, -0.5),
			Enum.PartType.Block
		)
		piece(
			Vector3.one * 0.28,
			CFrame.new(0, top + 0.68, 0) * turn * CFrame.new(0, 0, -0.5),
			Enum.PartType.Ball
		)
	end
	model.Parent = character
end

-- Primii 3 de saptamana trecuta: monede, o singura data, si coroana toata saptamana
local function reward(player: Player)
	local place = champions[player.UserId]
	if not place then
		return
	end
	local coins = Config.Ranking.Prizes[place]
	if PlayerData.claimPrize(player, week - 1, coins) then
		Net.toPlayer(player, "Toast", "toast_prize", { place = place, count = coins }, "good")
	end
	if player.Character then
		task.spawn(crown, player, player.Character)
	end
end

local function findChampions()
	if championsWeek == week then
		return
	end
	local mine = week
	local found: { [number]: number } = {}
	for _, board in RankingLogic.Boards do
		local store = storeFor(board, "last")
		if not store then
			return
		end
		local ok, page = pcall(function()
			return store:GetSortedAsync(false, #Config.Ranking.Prizes):GetCurrentPage()
		end)
		if not ok then
			return -- mai incercam la urmatoarea citire
		end
		for place, item in page :: { any } do
			local id = tonumber(item.key)
			if id then
				found[id] = math.min(found[id] or place, place) -- doar cel mai bun loc
			end
		end
	end
	if mine == week then
		champions, championsWeek = found, week
		for _, player in Players:GetPlayers() do
			reward(player)
		end
	end
end

-- Doua panouri pe fatada din lobby: primii 5 ai saptamanii
local function buildWalls()
	local folder = Instance.new("Folder")
	folder.Name = "RankingBoards"
	for side, board in { [-1] = "thieves", [1] = "keepers" } do
		local plate = Instance.new("Part")
		plate.Name = "RankingBoard"
		plate.Anchored = true
		plate.CanCollide = false
		plate.Material = Enum.Material.SmoothPlastic
		plate.Size = Vector3.new(23, 12.4, 0.6)
		plate.Position = Store.LobbyCenter + Vector3.new(side * 42.6, 15, -37.7)
		plate.Color = Color3.fromRGB(246, 249, 255)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0.2
		local labels: { TextLabel } = {}
		for index = 0, ON_WALL do
			local label = Instance.new("TextLabel")
			label.Position = UDim2.fromScale(0.05, if index == 0 then 0.03 else 0.08 + index * 0.15)
			label.Size = UDim2.fromScale(0.9, if index == 0 then 0.17 else 0.13)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.GothamBold
			label.TextScaled = true
			label.TextXAlignment = if index == 0 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
			label.TextColor3 = if index == 0
				then (if side < 0 then Color3.fromRGB(200, 38, 48) else Color3.fromRGB(26, 84, 168))
				else Color3.fromRGB(22, 28, 40)
			label.Text = if index == 0 then text("rank_wall_" .. board) else ""
			label.Parent = gui
			if index > 0 then
				labels[index] = label
			end
		end
		gui.Parent = plate
		plate.Parent = folder
		walls[board] = labels
		drawWall(board)
	end
	folder.Parent = workspace
end

function Ranking.init()
	checkWeek()
	Net.on("AskRanking", 0.5, 4, answer)
end

function Ranking.start()
	buildWalls()
	local function join(player: Player)
		names[player.UserId] = player.DisplayName
		scores[player.UserId] = scores[player.UserId] or {}
		player.CharacterAdded:Connect(function(character)
			crown(player, character)
		end)
	end
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(function(player)
		scores[player.UserId] = nil
	end)
	for _, player in Players:GetPlayers() do
		join(player)
	end
	PlayerData.loaded.connect(reward)
	while true do
		checkWeek()
		findChampions()
		for _, board in RankingLogic.Boards do
			for _, scope in RankingLogic.Scopes do
				refresh(board, scope)
				task.wait(1)
			end
		end
		task.wait(Config.Ranking.RefreshSeconds)
	end
end

return Ranking
