--!strict
-- Dirijorul: pauza cu vot -> pregatire -> magazin deschis -> rezultate, la infinit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Emotes = require(ReplicatedStorage.Shared.Emotes)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Net = require(ReplicatedStorage.Shared.Net)
local Outfits = require(ReplicatedStorage.Shared.Outfits)
local RoundLogic = require(ReplicatedStorage.Shared.RoundLogic)
local ShoppingList = require(ReplicatedStorage.Shared.ShoppingList)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Badges = require(script.Parent.Badges)
local Brains = require(script.Parent.Brains)
local Cabins = require(script.Parent.Cabins)
local GuardBot = require(script.Parent.GuardBot)
local PlayerData = require(script.Parent.PlayerData)
local Ranking = require(script.Parent.Ranking)
local Shopkeepers = require(script.Parent.Shopkeepers)
local Shoppers = require(script.Parent.Shoppers)
local Stage = require(script.Parent.Stage)
local Stats = require(script.Parent.Stats)
local Store = require(script.Parent.Store)
local StoreEvents = require(script.Parent.StoreEvents)

type Entry = {
	name: string,
	player: Player?,
	side: Types.Side,
	role: Types.Role,
	stashed: number,
	catches: number,
	caughtPlayers: number, -- fara boti; doar astia conteaza in clasament
	outfit: Outfits.Outfit?, -- cu ce era imbracat, pentru scena de la final
}

local Round = {}

local BOT_NAMES = { "Benny", "Rosie", "Max", "Tina", "Oscar", "Lola" }

local phase: Types.Phase = "intermission"
local endsAt = 0
local mapId = Maps.list[1].id
local votes: { [Player]: string } = {}
local entries: { Entry } = {}
local thievesTotal, thievesEscaped = 0, 0
local lastTurn: { [number]: number } = {}
local roundNumber = 0
local soloAsThief = true
local skipPhase = false

local function now(): number
	return workspace:GetServerTimeNow()
end

local function countVotes(): { [string]: number }
	local result: { [string]: number } = {}
	for player, id in votes do
		if player.Parent then
			result[id] = (result[id] or 0) + 1
		end
	end
	return result
end

local function snapshot(): Types.RoundState
	return {
		phase = phase,
		endsAt = endsAt,
		mapId = mapId,
		reputation = Shopkeepers.reputation,
		thievesTotal = thievesTotal,
		thievesActive = #Shoppers.activeThieves(),
		thievesEscaped = thievesEscaped,
		votes = countVotes(),
	}
end

local function broadcast()
	Net.toAll("Round", snapshot())
end

local function entryOf(player: Player): Entry?
	for _, entry in entries do
		if entry.player == player then
			return entry
		end
	end
	return nil
end

local function entryOfShopper(shopper: Shoppers.Shopper): Entry?
	for _, entry in entries do
		if entry.side == "thieves" and entry.name == shopper.name and entry.player == shopper.player then
			return entry
		end
	end
	return nil
end

local function sendRole(player: Player)
	local entry = entryOf(player)
	local state: Types.RoleState = {
		role = if entry then entry.role else "lobby",
		list = {},
		basketCount = 0,
		teammates = {},
	}
	local shopper = Shoppers.ofPlayer(player)
	if shopper then
		state.basketCount = #shopper.basket
		local inBasket: { [string]: number } = {}
		for _, item in shopper.basket do
			inBasket[item.productId] = (inBasket[item.productId] or 0) + 1
		end
		local missing = Shoppers.missing(shopper)
		for _, productId in shopper.list do
			local entryState: "missing" | "basket" | "stashed" = "stashed"
			if table.find(missing, productId) then
				entryState = if (inBasket[productId] or 0) > 0 then "basket" else "missing"
			end
			table.insert(state.list, { productId = productId, state = entryState })
		end
		-- doar hotii activi isi stiu coechipierii
		if shopper.kind == "player" then
			for _, other in Shoppers.activeThieves() do
				if other ~= shopper then
					table.insert(state.teammates, other.model)
				end
			end
		end
	end
	Net.toPlayer(player, "Role", state)
end

local function sendThiefRoles()
	for _, entry in entries do
		if entry.player and entry.player.Parent and entry.side == "thieves" then
			sendRole(entry.player)
		end
	end
end

local function toLobby(player: Player)
	if player.Parent then
		task.spawn(function()
			local ok, message = pcall(function()
				player:LoadCharacterAsync()
			end)
			if not ok and player.Parent then
				warn("[Round] personajul de lobby: " .. tostring(message))
			end
		end)
	end
end

local function setPhase(newPhase: Types.Phase, seconds: number)
	phase = newPhase
	endsAt = now() + seconds
	skipPhase = false
	broadcast()
end

local function waitPhase()
	while now() < endsAt and not skipPhase do
		task.wait(0.2)
	end
end

local function randomStand(layout: Layout.Layout): Vector3
	local stand = layout.slots[math.random(#layout.slots)].stand
	return Vector3.new(stand.x, 0, stand.z)
end

local function escape(shopper: Shoppers.Shopper)
	if not shopper.alive or shopper.caught then
		return
	end
	thievesEscaped += 1
	local entry = entryOfShopper(shopper)
	if entry then
		entry.role = "escaped"
	end
	Net.toAll("Toast", "toast_escaped", { name = shopper.name }, "info")
	Shoppers.despawn(shopper)
	if shopper.player then
		toLobby(shopper.player)
	end
	sendThiefRoles()
	broadcast()
end

-- Prins: se intoarce ca momeala, cu alta tinuta. Asa nimeni nu sta pe bara.
local function returnAsDecoy(player: Player, number: number)
	task.wait(Config.Decoy.RespawnDelay)
	local layout, entry = Store.layout(), entryOf(player)
	if not layout or not entry or phase ~= "round" or roundNumber ~= number or not player.Parent then
		return
	end
	local start = layout.outsideEntrance
	entry.role = "decoy"
	Shoppers.spawn({
		kind = "decoy",
		player = player,
		name = player.DisplayName,
		position = Vector3.new(start.x, 0, layout.entrance.z),
		lookAt = Vector3.new(start.x, 0, 20),
	})
	sendRole(player)
end

local function onCaught(shopper: Shoppers.Shopper, keeper: Shopkeepers.Keeper)
	for _, entry in entries do
		if entry.side == "shopkeeper" and entry.name == keeper.name and entry.player == keeper.player then
			entry.catches += 1
			entry.caughtPlayers += if shopper.player then 1 else 0
		end
	end
	Net.toAll("Toast", "toast_caught", { name = shopper.name }, "good")
	broadcast()
	sendThiefRoles()
	local number = roundNumber
	task.wait(Config.Shopkeeper.Taser.StunSeconds)
	if roundNumber ~= number or not shopper.alive then
		return
	end
	local player = shopper.player
	Shoppers.despawn(shopper)
	if player then
		returnAsDecoy(player, number)
	end
end

local function addBotEntry(name: string, side: Types.Side, role: Types.Role, outfit: Outfits.Outfit)
	table.insert(entries, {
		name = name,
		player = nil,
		side = side,
		role = role,
		stashed = 0,
		catches = 0,
		caughtPlayers = 0,
		outfit = outfit,
	})
end

local function assignRoles(layout: Layout.Layout)
	entries = {}
	thievesEscaped = 0
	local present = Players:GetPlayers()
	local roster = RoundLogic.roster(#present, soloAsThief)
	soloAsThief = not soloAsThief

	local candidates: { RoundLogic.Candidate } = {}
	for _, player in present do
		table.insert(candidates, { id = player.UserId, lastTurn = lastTurn[player.UserId] or 0 })
	end
	local chosen = RoundLogic.pickShopkeepers(candidates, roster.shopkeepers, math.random)

	local deskX = layout.width / 2
	local desk = Vector3.new(deskX, 0, layout.depth + 7)
	local door = Vector3.new(deskX, 0, layout.depth)
	local keeperCount = 0

	for _, player in present do
		local isKeeper = chosen[player.UserId] == true
		local entry: Entry = {
			name = player.DisplayName,
			player = player,
			side = if isKeeper then "shopkeeper" else "thieves",
			role = if isKeeper then "shopkeeper" else "thief",
			stashed = 0,
			catches = 0,
			caughtPlayers = 0,
		}
		table.insert(entries, entry)
		if isKeeper then
			lastTurn[player.UserId] = roundNumber
			keeperCount += 1
			local spot = desk + Vector3.new((keeperCount - 1) * 4, 0, 0)
			local outfit = PlayerData.uniform(player)
			entry.outfit = outfit
			Shopkeepers.spawn(player, entry.name, outfit, spot, door)
		else
			local spot = randomStand(layout)
			local shopper = Shoppers.spawn({
				kind = "player",
				player = player,
				name = entry.name,
				position = spot,
				lookAt = spot + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5),
				list = ShoppingList.generate(layout, layout.spec.listSize, math.random),
			})
			entry.outfit = shopper.outfit
		end
	end

	local names = Layout.shuffle(BOT_NAMES, math.random)
	for index = 1, roster.botThieves do
		local name = `{names[(index - 1) % #names + 1]} (bot)`
		local list = ShoppingList.generate(layout, layout.spec.listSize, math.random)
		local shopper = Brains.addThief(layout, name, list)
		addBotEntry(name, "thieves", "thief", shopper.outfit)
	end
	if roster.botShopkeeper then
		local name = Strings.get(Config.Language, "bot_shopkeeper")
		local outfit = Outfits.uniforms[1].outfit
		addBotEntry(name, "shopkeeper", "shopkeeper", outfit)
		local keeper = Shopkeepers.spawn(nil, name, outfit, desk, door)
		GuardBot.run(keeper, layout)
	end
	thievesTotal = #Shoppers.activeThieves()
	for _, player in present do
		sendRole(player)
		local finished = PlayerData.rounds(player)
		if finished and finished < 2 then
			Stats.step(player, if finished == 0 then 2 else 4)
		end
	end
end

-- Jucatorii ies pe usa doar cu lista completa
local function checkDoors(layout: Layout.Layout)
	for _, shopper in Shoppers.all() do
		local player = shopper.player
		if player and not shopper.caught then
			local position = shopper.root.Position
			if position.Y < -20 then
				Shoppers.teleport(shopper, randomStand(layout))
			elseif position.Z < -1.5 and not Shoppers.isStunned(shopper) then
				local left = #Shoppers.missing(shopper)
				if shopper.kind == "player" and left == 0 then
					escape(shopper)
				else
					Shoppers.teleport(shopper, Vector3.new(position.X, 0, 4))
					if shopper.kind == "player" then
						Net.toPlayer(player, "Toast", "toast_need_more", { count = left }, "bad")
					end
				end
			end
		end
	end
end

-- Pe scena urca echipa castigatoare: hotii scapati (sau toti, daca shopkeeper-ul a fost concediat)
local function applaud(winner: Types.Side)
	local anyEscaped = thievesEscaped > 0
	local performers: { Stage.Performer } = {}
	for _, entry in entries do
		local present = not entry.player or entry.player.Parent ~= nil
		local deserves = entry.side == winner
			and (winner == "shopkeeper" or not anyEscaped or entry.role == "escaped")
		local outfit = entry.outfit
		if present and deserves and outfit then
			local emote = if entry.player
				then PlayerData.emote(entry.player)
				else Emotes.list[math.random(#Emotes.list)].id
			local performer = { name = entry.name, outfit = outfit, emote = emote }
			-- jucatorii in fata botilor, ca sa prinda loc
			table.insert(performers, if entry.player then 1 else #performers + 1, performer)
		end
	end
	Stage.show(performers)
end

local function finish(winner: Types.Side, reason: string)
	local rows: { Types.ResultRow } = {}
	-- clasamentul creste doar din runde cu oameni de partea cealalta
	local realOpponents: { [string]: boolean } = {}
	for _, entry in entries do
		if entry.player then
			realOpponents[if entry.side == "thieves" then "shopkeeper" else "thieves"] = true
		end
	end
	for _, entry in entries do
		local won = entry.side == winner
		local rewards = Config.Rewards
		local reward = rewards.Played
			+ (if won then rewards.Win else 0)
			+ (if entry.role == "escaped" then rewards.Escape else 0)
			+ entry.stashed * rewards.StashedItem
			+ entry.catches * rewards.Caught
		if entry.player and entry.player.Parent then
			PlayerData.reward(entry.player, reward, won)
			Stats.event(
				entry.player,
				"RoundEnd",
				mapId,
				`{entry.side} {if won then "won" else "lost"}`,
				reason
			)
			if entry.role == "escaped" then
				Badges.give(entry.player, "first_escape")
			end
			if entry.catches > 0 then
				Badges.give(entry.player, "first_catch")
			end
			if won then
				Badges.give(entry.player, "first_win")
			end
			if PlayerData.wins(entry.player) >= 10 then
				Badges.give(entry.player, "ten_wins")
			end
			if realOpponents[entry.side] then
				Ranking.record(entry.player, {
					thieves = if entry.role == "escaped" then 1 else 0,
					keepers = entry.caughtPlayers,
					wins = if won then 1 else 0,
				})
			end
		end
		if not entry.player or entry.player.Parent then
			table.insert(
				rows,
				{ name = entry.name, role = entry.role, reward = reward, bot = entry.player == nil }
			)
		end
	end
	local results: Types.Results = { winner = winner, reason = reason, rows = rows }
	applaud(winner)
	Net.toAll("Results", results)
end

local function cleanUp()
	Shopkeepers.armed = false
	Stage.clear()
	Brains.clear()
	Shoppers.clear()
	Shopkeepers.reset()
	Cabins.clear()
	Store.destroy()
	entries = {}
	thievesTotal, thievesEscaped = 0, 0
	for _, player in Players:GetPlayers() do
		toLobby(player)
		sendRole(player)
	end
end

local function playRound()
	roundNumber += 1
	local ids: { string } = {}
	for _, map in Maps.list do
		table.insert(ids, map.id)
	end
	mapId = RoundLogic.pickMap(countVotes(), ids, #Players:GetPlayers(), math.random)
	local layout = Layout.build(Maps.byId[mapId], math.random)
	Store.build(layout)
	assignRoles(layout)
	Brains.populate(layout, layout.spec.npcs)

	setPhase("prep", Config.Round.Prep)
	waitPhase()

	Store.openOffice()
	Shopkeepers.armed = true
	Net.toAll("Toast", "toast_opening", {}, "info")
	setPhase("round", Config.Round.Duration)
	local number = roundNumber
	task.spawn(StoreEvents.run, layout, function()
		return phase == "round" and roundNumber == number
	end)

	local winner: Types.Side?, reason = nil, ""
	while not winner do
		task.wait(0.2)
		if #Players:GetPlayers() == 0 then
			return -- a plecat toata lumea
		end
		checkDoors(layout)
		winner, reason = RoundLogic.outcome({
			timeLeft = if skipPhase then 0 else endsAt - now(),
			reputation = Shopkeepers.reputation,
			total = thievesTotal,
			active = #Shoppers.activeThieves(),
			escaped = thievesEscaped,
		})
		-- a plecat singurul shopkeeper: hotii castiga
		if not winner and #Shopkeepers.all() == 0 then
			winner, reason = "thieves", "left"
		end
	end

	Shopkeepers.armed = false
	finish(winner :: Types.Side, reason)
	setPhase("results", Config.Round.Results)
	waitPhase()
end

function Round.forceSkip()
	skipPhase = true
end

function Round.swapSoloRole()
	soloAsThief = not soloAsThief
end

function Round.isOpen(): boolean
	return phase == "round"
end

function Round.init()
	Net.on("Ready", 1, 2, function(player)
		Net.toPlayer(player, "Round", snapshot())
		sendRole(player)
		PlayerData.publish(player)
		if phase ~= "intermission" and not entryOf(player) then
			Net.toPlayer(player, "Toast", "toast_waiting", {}, "info")
		end
	end)
	Net.on("Vote", 3, 5, function(player, id)
		if phase == "intermission" and typeof(id) == "string" and Maps.byId[id] then
			votes[player] = id
			broadcast()
		end
	end)
	Net.on("Stash", 3, 4, function(player)
		local shopper = Shoppers.ofPlayer(player)
		if shopper and (phase == "round" or phase == "prep") then
			Shoppers.stash(shopper)
		end
	end)
	Net.on("Sprint", 8, 12, function(player, wants)
		local shopper = Shoppers.ofPlayer(player)
		if shopper and typeof(wants) == "boolean" then
			Shoppers.setSprint(shopper, wants)
		end
	end)

	Shoppers.changed.connect(function(shopper)
		if shopper.player then
			sendRole(shopper.player)
		end
	end)
	Shoppers.stashed.connect(function(shopper, productId)
		local entry = entryOfShopper(shopper)
		if entry then
			-- nu se aduna la infinit daca matura le tot scoate
			entry.stashed = math.max(entry.stashed, #shopper.stash)
		end
		if shopper.player then
			Net.toPlayer(shopper.player, "Toast", "toast_stashed", { product = "@" .. productId }, "good")
		end
	end)
	Shoppers.redressed.connect(function(shopper)
		local entry = entryOfShopper(shopper)
		if entry then
			entry.outfit = shopper.outfit -- pe scena apare cu ultima tinuta
		end
	end)
	Shoppers.walkedOut.connect(escape)
	Shoppers.lost.connect(function(shopper)
		if Shoppers.isThief(shopper) and not shopper.caught then
			shopper.caught = true
			Net.toAll("Toast", "toast_left", {}, "info")
			sendThiefRoles()
			broadcast()
		end
		local player = shopper.player
		if player and player.Parent then
			-- a murit (cazut din harta, reset): iese din runda
			local entry = entryOf(player)
			if entry then
				entry.role = "lobby"
			end
			Shoppers.despawn(shopper)
			toLobby(player)
			sendRole(player)
		end
	end)
	Shopkeepers.caught.connect(onCaught)
	Shopkeepers.reputationChanged.connect(broadcast)
	Shopkeepers.left.connect(function(keeper)
		Shopkeepers.despawn(keeper)
		if keeper.player then
			toLobby(keeper.player)
		end
	end)
end

function Round.start()
	Players.PlayerAdded:Connect(toLobby)
	Players.PlayerRemoving:Connect(function(player)
		votes[player] = nil
		local entry = entryOf(player)
		Stats.event(player, "Left", phase, if entry then entry.role else "lobby", mapId)
	end)
	for _, player in Players:GetPlayers() do
		toLobby(player)
	end
	while true do
		votes = {}
		setPhase("intermission", Config.Round.Intermission)
		while #Players:GetPlayers() == 0 do
			task.wait(0.5)
			endsAt = now() + Config.Round.Intermission
		end
		broadcast()
		waitPhase()
		if #Players:GetPlayers() > 0 then
			-- o runda stricata nu are voie sa opreasca serverul
			xpcall(playRound, function(message)
				warn("[Round] " .. debug.traceback(tostring(message)))
			end)
			cleanUp()
		end
	end
end

return Round
