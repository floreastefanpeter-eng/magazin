-- Ruleaza runde intregi cu codul adevarat al serverului, intr-un Roblox simulat.
-- lune run tests/sim            (scenariile)
-- lune run tests/sim balance 20 (cine castiga, pe fiecare harta)
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Mock = require("./sim/mock")

local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local failures = 0

-- Pe GitHub acelasi noroc de fiecare data. Alta samanta: SEED=123 lune run tests/sim
math.randomseed(tonumber(process.env.SEED) or 2026)

local function check(condition, message)
	if not condition then
		failures += 1
		print("  PICAT  " .. message)
	end
end

local function shared(world, name)
	return world.load("src/shared/" .. name .. ".luau")
end
local function system(world, name)
	return world.load("src/server/Systems/" .. name .. ".luau")
end
local function fire(world, player, name, ...)
	world.game:GetService("ReplicatedStorage").Remotes[name].OnServerEvent:Fire(player, ...)
end

-- Pornesc un server si urmaresc mereu regulile de baza
local function start(options)
	local world = Mock.new(options)
	world.state = {}
	world.results = {}
	world.onSend = function(name, player, first)
		if name == "Round" then
			world.state.round = first
		elseif name == "Role" then
			world.state[player] = first
		elseif name == "Results" then
			world.results[world.state.round.endsAt] = first
			world.lastResults = first
		end
	end
	local inside = 0
	world.onMove = function(model, position)
		local layout = system(world, "Store").layout()
		if not layout then
			return
		end
		for _, r in layout.obstacles do
			if position.X > r.x0 and position.X < r.x1 and position.Z > r.z0 and position.Z < r.z1 then
				inside += 1
				if inside == 1 then
					check(false, `{model.Name} trece prin raft la {position.X}, {position.Z}`)
				end
			end
		end
	end
	world.startServer()
	return world
end

local function untilPhase(world, phase, limit)
	return world.run(limit or 400, function()
		return world.state.round and world.state.round.phase == phase
	end)
end

local function finish(world, name)
	for index, message in world.errors do
		if index <= 5 then
			check(false, `{name}: EROARE {message}`)
		end
	end
	for index, message in world.warnings do
		if index <= 5 and not world.expectWarnings then
			check(false, `{name}: avertisment {message}`)
		end
	end
	print(`{name}: gata, {math.floor(world.time)}s simulate`)
end

local function setPosition(shopper, x, z)
	shopper.root.CFrame = CFrame.new(x, 3, z)
	shopper.lastPosition = shopper.root.Position
	shopper.lastGood = -100 -- testul "teleporteaza"; anti-cheat-ul e testat separat
end

-- Un jucator-hot care joaca bine: ia, ascunde, iese
local function playThief(world, player)
	local Shoppers = system(world, "Shoppers")
	local layout = system(world, "Store").layout()
	for _ = 1, 20 do
		local shopper = Shoppers.ofPlayer(player)
		if not shopper or not shopper.alive or shopper.kind ~= "player" then
			return false
		end
		local missing = Shoppers.missing(shopper)
		if #missing == 0 then
			setPosition(shopper, layout.exit.x, -3)
			world.task.wait(0.6)
			return true
		end
		for _, slot in layout.slots do
			if slot.productId == missing[1] then
				setPosition(shopper, slot.stand.x, slot.stand.z)
				for _, prompt in world.game:GetService("CollectionService"):GetTagged("SlotPrompt") do
					if prompt:GetAttribute("Slot") == slot.id then
						prompt.Triggered:Fire(player)
					end
				end
				break
			end
		end
		world.task.wait(1.5)
		fire(world, player, "Stash")
		world.task.wait(2.2)
	end
	return false
end

-- Jocul e in engleza: niciun text romanesc pe ecran, pe firme sau in clasament
local function checkEnglish(root, where)
	local Strings = require("../src/shared/Strings")
	for _, item in root:GetDescendants() do
		local shown = if item.ClassName == "IntValue" then item.Name else item._.props.Text
		if type(shown) == "string" then
			check(not Strings.looksRomanian(shown), `{where}: text in romana: "{shown}"`)
		end
	end
end

local scenarios = {}

-- Cabinele de proba din Cloudies
function scenarios.cabine()
	local world = start()
	world.run(1)
	local player = world.join("Ana", 3)
	world.run(1)
	fire(world, player, "Vote", "hiper")
	check(untilPhase(world, "round", 100), "runda porneste")
	local Shoppers, Shopkeepers = system(world, "Shoppers"), system(world, "Shopkeepers")
	local Cabins, Store = system(world, "Cabins"), system(world, "Store")
	Shopkeepers.armed = false
	local layout = Store.layout()
	check(#layout.cabins == 3, "trei cabine")
	local shopper = Shoppers.ofPlayer(player)
	local before = shopper.outfit.id
	setPosition(shopper, layout.exit.x, 9)
	check(Cabins.use(shopper, layout.cabins[1]) == "no", "de la distanta nu merge")
	for _, slot in layout.slots do
		if slot.productId == shopper.list[1] then
			setPosition(shopper, slot.stand.x, slot.stand.z)
			Shoppers.take(shopper, slot)
			break
		end
	end
	-- o cabina libera chiar acum; NPC-urile intra si ele, deci uneori asteptam
	local cabin
	world.run(1)
	world.run(60, function()
		for _, option in layout.cabins do
			if Cabins.isFree(option.id) then
				cabin = option
			end
		end
		return cabin ~= nil
	end)
	setPosition(shopper, cabin.inside.x, cabin.inside.z)
	for _, prompt in world.game:GetService("CollectionService"):GetTagged("CabinPrompt") do
		if prompt:GetAttribute("Cabin") == cabin.id then
			prompt.Triggered:Fire(player)
		end
	end
	check(not Cabins.isFree(cabin.id), "cabina se ocupa")
	check(
		not Store.canSee(Vector3.new(cabin.front.x, 4.8, cabin.front.z), shopper.root.Position),
		"perdeaua il ascunde"
	)
	check(not Shoppers.canAct(shopper), "nu face altceva intre timp")
	check(
		world.run(4, function()
			return Cabins.isFree(cabin.id)
		end),
		"cabina se elibereaza"
	)
	check(shopper.outfit.id ~= before, "are alta tinuta")
	check(
		Store.canSee(Vector3.new(cabin.front.x, 4.8, cabin.front.z), shopper.root.Position),
		"perdeaua se deschide"
	)
	local baskets, extras = 0, 0
	for _, item in shopper.model:GetChildren() do
		baskets += if item.Name == "Basket" then 1 else 0
		extras += if item.Name == "Product" then 1 else 0
	end
	check(baskets == 8 and extras == #shopper.basket and extras == 1, "cosul si produsele raman")
	check(Cabins.use(shopper, cabin) == "wait", "nu o poate folosi la nesfarsit")
	-- si NPC-urile intra, altfel cabina ar fi o capcana pentru hoti
	local changed = { npc = 0, bot = 0 }
	Shoppers.redressed.connect(function(who)
		changed[who.kind] = (changed[who.kind] or 0) + 1
	end)
	world.run(150)
	check(changed.npc >= 3, `si NPC-urile se schimba: {changed.npc}`)
	check(untilPhase(world, "intermission", 400), "runda se termina")
	finish(world, "cabine")
end

-- Emote-urile: cumparare, scena de la final, miscari fara piese pierdute
function scenarios.emoteuri()
	local world = start()
	world.run(1)
	local player = world.join("Ana", 7)
	local track = world.onSend
	world.onSend = function(name, to, ...)
		track(name, to, ...)
		world.game:GetService("ReplicatedStorage").Remotes[name].OnClientEvent:Fire(...)
	end
	world.onRequest = function(name, ...)
		fire(world, player, name, ...)
	end
	world.startClient(player)
	world.run(3)
	local PlayerData = system(world, "PlayerData")
	check(PlayerData.emote(player) == "wave", "primul emote e gratuit")
	check(PlayerData.chooseEmote(player, "money") == "poor", "nu se da pe datorie")
	check(PlayerData.chooseEmote(player, "nu_exista") == "invalid", "emote inventat")
	PlayerData.reward(player, 350, false)
	fire(world, player, "Emote", "disco")
	world.run(0.5)
	check(PlayerData.emote(player) == "disco", "emote cumparat si ales")
	check(player.leaderstats.Coins.Value == 50, "s-au scazut exact 300")
	world.run(1)
	fire(world, player, "Emote", "wave")
	world.run(1)
	fire(world, player, "Emote", "disco")
	world.run(1)
	check(player.leaderstats.Coins.Value == 50, "nu platesti de doua ori")
	fire(world, player, "Emote", { "money" })
	fire(world, player, "Emote", 0 / 0)

	check(untilPhase(world, "round", 100), "runda porneste")
	local layout = system(world, "Store").layout()
	local Shoppers, Shopkeepers = system(world, "Shoppers"), system(world, "Shopkeepers")
	check(
		#world.game:GetService("CollectionService"):GetTagged("Performer") == 0,
		"scena e goala in timpul rundei"
	)
	Shopkeepers.armed = false
	local shopper = Shoppers.ofPlayer(player)
	local worn = shopper.outfit.id
	shopper.stash = table.clone(shopper.list)
	setPosition(shopper, layout.exit.x, -3)
	world.run(1)
	Shopkeepers.changeReputation(-100)
	check(untilPhase(world, "results", 10), "runda se termina")
	world.run(2)
	local performers = world.game:GetService("CollectionService"):GetTagged("Performer")
	check(#performers == 1, `pe scena urca doar cine a scapat: {#performers}`)
	local mine = performers[1]
	check(mine:GetAttribute("Emote") == "disco", "danseaza emote-ul cumparat")
	check(worn ~= nil, "poarta tinuta din runda")
	check(world.workspace.CurrentCamera.CameraType == roblox.Enum.CameraType.Scriptable, "camera e la scena")
	local before = mine.RightHand.CFrame
	world.run(0.4)
	check((mine.RightHand.CFrame.Position - before.Position).Magnitude > 0.05, "chiar se misca")
	check(untilPhase(world, "intermission", 40), "revine pauza")
	world.run(1)
	check(#world.game:GetService("CollectionService"):GetTagged("Performer") == 0, "scena se goleste")
	check(
		world.workspace.CurrentCamera.CameraType == roblox.Enum.CameraType.Custom,
		"camera revine la jucator"
	)
	for _, item in world.workspace:GetChildren() do
		check(item.Name ~= "Flake", "nu raman confetti")
	end

	-- fiecare emote: corpul ramane intreg si nu intra in podea
	local Emotes, Puppet = shared(world, "Emotes"), shared(world, "Puppet")
	for _, emote in Emotes.list do
		local dummy = world.game:GetService("ReplicatedStorage").EmoteDummy:Clone()
		local puppet = Puppet.new(dummy)
		local last
		for step = 0, 240 do
			puppet.pose(CFrame.new(), emote, step / 30)
			local head, foot = dummy.Head.Position, dummy.RightFoot.Position
			check(head.X == head.X, `{emote.id}: pozitie valida`)
			check((head - dummy.UpperTorso.Position).Magnitude < 1.6, `{emote.id}: capul sta pe umeri`)
			if foot.Y < -3.25 then
				check(false, `{emote.id}: piciorul intra in podea la {step / 30}s ({foot.Y})`)
				break
			end
			if last and emote.id ~= "robot" and (dummy.RightHand.Position - last).Magnitude > 2.6 then
				check(false, `{emote.id}: mana sare brusc la {step / 30}s`)
				break
			end
			last = dummy.RightHand.Position
		end
	end
	world.leave(player)
	world.run(5)
	check(world.saved.player_7.data.emotes.disco == true, "emote-ul se salveaza")
	check(world.saved.player_7.data.emote == "disco", "si alegerea")
	finish(world, "emoteuri")
end

function scenarios.solo_hot()
	local world = start()
	world.run(1)
	local player = world.join("Ana", 1)
	world.run(2)
	fire(world, player, "Ready")
	check(untilPhase(world, "prep", 60), "nu incepe pregatirea")
	local Shoppers = system(world, "Shoppers")
	check(world.state[player].role == "thief", "singur pe server: prima data e hot")
	check(#world.state[player].list == 3, "lista are 3 produse pe harta mica")
	check(world.state.round.thievesTotal == 3, "completeaza cu 2 hoti-boti")
	check(player.Character.Name == "Shopper", "numele jucatorului nu apare pe personaj")
	check(untilPhase(world, "round", 60), "nu se deschide magazinul")
	checkEnglish(world.workspace, "magazinul")
	checkEnglish(player, "clasamentul")

	-- botul paznic ar putea sa-l prinda din noroc; aici testam doar furtul
	system(world, "Shopkeepers").armed = false
	local escaped
	world.task.spawn(function()
		escaped = playThief(world, player)
	end)
	world.run(30)
	check(escaped == true, "hotul care face totul bine trebuie sa scape")
	system(world, "Shopkeepers").armed = true
	if escaped then
		check(world.state[player].role == "escaped", "rolul devine escaped")
		check(player.Character.Name ~= "Shopper", "se intoarce in lobby cu avatarul lui")
	end
	check(untilPhase(world, "results", 400), "runda nu se termina")
	check(untilPhase(world, "intermission", 60), "nu revine la pauza")
	check(#Shoppers.all() == 0, "raman NPC-uri dupa runda")
	world.run(5)
	local left = 0
	for _, item in world.workspace:GetChildren() do
		left += if item.Name == "Shopper" or item.Name == "Store" or item.Name == "Shopkeeper" then 1 else 0
	end
	check(left == 0, `raman {left} modele dupa runda`)

	-- a doua runda: rolurile se inverseaza
	check(untilPhase(world, "round", 100), "a doua runda nu porneste")
	check(world.state[player].role == "shopkeeper", "a doua oara e shopkeeper")
	check(player.Character:FindFirstChildOfClass("Tool") ~= nil, "are matura in mana")
	check(untilPhase(world, "results", 400), "a doua runda nu se termina")
	check(world.saved.player_1 == nil or world.saved.player_1.data.coins >= 0, "bani negativi")
	world.leave(player)
	world.run(5)
	check(world.saved.player_1.data.coins > 0, "banii nu s-au salvat")
	check(world.saved.player_1.lock == nil, "blocarea nu s-a eliberat")
	for name, data in world.ordered do
		check(next(data) == nil, `rundele cu boti nu intra in clasament: {name}`)
	end
	finish(world, "solo_hot")
end

function scenarios.shopkeeper()
	local world = start()
	world.run(1)
	local player = world.join("Radu", 5)
	world.run(1)
	system(world, "Round").swapSoloRole()
	untilPhase(world, "round", 100)
	local Shoppers, Shopkeepers = system(world, "Shoppers"), system(world, "Shopkeepers")
	local keeper = Shopkeepers.all()[1]
	check(keeper ~= nil and keeper.player == player, "jucatorul e shopkeeper")

	local function aim(shopper, tool, distance)
		-- mutat langa tinta, cu vedere libera
		local layout = system(world, "Store").layout()
		for angle = 0, 350, 15 do
			local offset = Vector3.new(math.cos(math.rad(angle)), 0, math.sin(math.rad(angle))) * distance
			local at = Vector3.new(shopper.root.Position.X, 3, shopper.root.Position.Z) + offset
			local clear = system(world, "Store").canSee(at + Vector3.new(0, 1.8, 0), shopper.root.Position)
			if clear and at.X > 0 and at.X < layout.width and at.Z > 0 then
				keeper.root.CFrame = CFrame.new(at.X, 3, at.Z)
				break
			end
		end
		local held = keeper.model:FindFirstChildOfClass("Tool")
		if held.Name ~= tool then
			local other = player.Backpack:FindFirstChild(tool)
			held.Parent = player.Backpack
			other.Parent = keeper.model
		end
		local eye = keeper.root.Position + Vector3.new(0, 1.8, 0)
		-- ceilalti clienti dispar o clipa din linia de tragere, ca lovitura sa fie sigur pe tinta
		local parked = {}
		for _, other in Shoppers.all() do
			if other ~= shopper then
				parked[other] = other.root.CFrame
				other.root.CFrame = CFrame.new(-500, 3, -500)
			end
		end
		fire(world, player, "Swing", tool, (shopper.root.Position - eye).Unit)
		for other, place in parked do
			other.root.CFrame = place
		end
	end
	local function find(kind)
		for _, shopper in Shoppers.all() do
			if
				shopper.kind == kind
				and not shopper.caught
				and shopper.root.Position.Z > 0
				and shopper.root.Position.X > 0
			then
				return shopper
			end
		end
		return nil
	end

	local npc = find("npc")
	aim(npc, "broom", 4)
	check(Shopkeepers.reputation == 92, `matura pe nevinovat: 92, am {Shopkeepers.reputation}`)
	check(Shoppers.isStunned(npc), "NPC-ul cade")
	world.run(2)
	check(not Shoppers.isStunned(npc), "NPC-ul se ridica")

	local bot = find("bot")
	table.clear(bot.stash)
	local before = Shopkeepers.reputation
	aim(bot, "broom", 4)
	check(Shopkeepers.reputation == before - 8, "hot fara marfa: aceeasi pedeapsa, altfel s-ar da de gol")
	world.run(2)
	table.insert(bot.stash, bot.list[1])
	local hidden = #bot.stash -- poate a mai ascuns si singur ceva intre timp
	before = Shopkeepers.reputation
	aim(bot, "broom", 4)
	check(Shopkeepers.reputation == before, "hot cu marfa: fara pedeapsa")
	check(#bot.stash == hidden - 1, "un produs cade din haina")
	world.run(2)

	local active = #Shoppers.activeThieves()
	aim(bot, "taser", 12)
	check(bot.caught, "taserul prinde hotul")
	check(#Shoppers.activeThieves() == active - 1, "un hot mai putin")
	check(keeper.charges == 2, "taserul pierde o incarcatura")
	world.run(4)
	check(not bot.alive, "hotul prins dispare")

	-- mesaje stricate de la un exploiter
	for _, garbage in
		{
			{ "taser" },
			{ "taser", 5 },
			{ 5, Vector3.xAxis },
			{ "taser", Vector3.zero },
			{ "taser", Vector3.new(0 / 0, 0, 0) },
			{ "taser", Vector3.new(math.huge, 0, 0) },
			{ nil, nil },
			{ "bomba", Vector3.xAxis },
		}
	do
		fire(world, player, "Swing", garbage[1], garbage[2])
		fire(world, player, "Vote", garbage[1])
		fire(world, player, "Uniform", garbage[2])
		fire(world, player, "Uniform", "auriu")
		fire(world, player, "Sprint", garbage[2])
		fire(world, player, "Stash", garbage[1])
		world.run(1)
	end
	check(system(world, "PlayerData").chooseUniform(player, "auriu") == "poor", "uniforma fara bani")
	check(#system(world, "Shoppers").all() > 0, "magazinul merge mai departe")

	-- concediere
	Shopkeepers.changeReputation(-100)
	world.run(1)
	check(
		world.lastResults and world.lastResults.winner == "thieves" and world.lastResults.reason == "fired",
		"concediat"
	)
	finish(world, "shopkeeper")
end

function scenarios.multi()
	local world = start()
	world.run(1)
	local players = {}
	for id = 1, 10 do
		players[id] = world.join("P" .. id, id)
		world.run(0.3)
		fire(world, players[id], "Ready")
	end
	fire(world, players[1], "Vote", "hiper")
	untilPhase(world, "round", 100)
	check(world.state.round.mapId == "hiper", "votul conteaza")
	local Shoppers, Shopkeepers = system(world, "Shoppers"), system(world, "Shopkeepers")
	check(#Shopkeepers.all() == 2, "2 shopkeeperi la 10 jucatori")
	check(world.state.round.thievesTotal == 8, "8 hoti")
	-- nicio diferenta vizibila intre modele
	local npcModel, playerModel
	for _, shopper in Shoppers.all() do
		-- cine tocmai se intinde dupa un produs are viteza 0, deci nu e comparabil
		if not Shoppers.canAct(shopper) then
			continue
		elseif shopper.kind == "npc" then
			npcModel = shopper.model
		elseif shopper.kind == "player" then
			playerModel = shopper.model
		end
	end
	check(npcModel.Name == playerModel.Name, "acelasi nume de model")
	check(
		next(npcModel._.attributes) == nil and next(playerModel._.attributes) == nil,
		"niciun atribut care tradeaza"
	)
	for _, name in { "WalkSpeed", "HipHeight" } do
		check(npcModel.Humanoid[name] == playerModel.Humanoid[name], `acelasi {name}`)
	end
	-- mesajele secrete ajung doar la hoti
	for _, player in players do
		local role = world.state[player]
		check(role.role == "thief" or #role.teammates == 0, "shopkeeper-ul nu primeste lista hotilor")
	end

	local thieves = {}
	for _, player in players do
		if world.state[player].role == "thief" then
			table.insert(thieves, player)
		end
	end
	-- unul e prins si revine ca momeala
	local victim = Shoppers.ofPlayer(thieves[1])
	victim.caught = true
	Shopkeepers.caught.fire(victim, Shopkeepers.all()[1])
	world.run(12)
	check(world.state[thieves[1]].role == "decoy", "prinsul revine ca momeala")
	local decoy = Shoppers.ofPlayer(thieves[1])
	check(decoy ~= nil and decoy.kind == "decoy", "momeala are personaj")
	setPosition(decoy, 8, -5)
	world.run(1)
	check(decoy.root.Position.Z > 0, "momeala nu poate iesi din magazin")

	-- anti-teleport
	local cheater = Shoppers.ofPlayer(thieves[2])
	local home = cheater.root.Position
	cheater.root.CFrame = CFrame.new(home.X + 60, 3, home.Z)
	world.run(3)
	check((cheater.root.Position - home).Magnitude < 5, "teleportul e anulat")

	-- fara lista completa nu iesi
	setPosition(Shoppers.ofPlayer(thieves[3]), 8, -4)
	world.run(1)
	check(Shoppers.ofPlayer(thieves[3]).root.Position.Z > 0, "fara lista completa nu iese")

	-- iese un hot, iese un shopkeeper, intra cineva la mijloc
	world.leave(thieves[4])
	local late = world.join("Tarziu", 99)
	world.run(1)
	fire(world, late, "Ready")
	world.run(1)
	check(world.state[late].role == "lobby", "cine intra tarziu asteapta")
	check(world.state.round.phase == "round", "primeste starea curenta")
	for index = 5, #thieves do
		world.task.spawn(playThief, world, thieves[index])
	end
	world.run(40)
	check(world.state.round.thievesEscaped >= 3, `scapa hotii buni: {world.state.round.thievesEscaped}`)
	for _, keeper in Shopkeepers.all() do
		world.leave(keeper.player)
	end
	world.run(2)
	check(world.lastResults and world.lastResults.reason == "left", "fara shopkeeperi runda se termina")
	world.run(2)
	local escaped, listed = world.state.round.thievesEscaped, 0
	for _, count in world.ordered["MagazinTop_v1_thieves_all"] do
		listed += count
	end
	check(escaped > 0 and listed == escaped, `evadarile intra in clasament: {listed} din {escaped}`)
	check(untilPhase(world, "round", 200), "urmatoarea runda porneste")
	for _, player in world.players:GetPlayers() do
		world.leave(player)
	end
	world.run(200)
	check(world.state.round.phase ~= nil, "serverul gol nu crapa")
	local again = world.join("Revenit", 1)
	world.run(1)
	check(untilPhase(world, "round", 100), "reporneste cand intra cineva")
	world.leave(again)
	world.run(5)
	finish(world, "multi")
end

-- Clasamentul: conteaza doar oamenii, iar fiecare isi vede locul
function scenarios.clasament()
	local world = start()
	world.run(1)
	local players = { world.join("Ana", 1), world.join("Radu", 2) }
	world.run(1)
	for _, player in players do
		fire(world, player, "Ready")
	end
	check(untilPhase(world, "round", 100), "runda porneste")
	local thief, keeper = players[1], players[2]
	if world.state[thief].role ~= "thief" then
		thief, keeper = keeper, thief
	end
	check(world.state[keeper].role == "shopkeeper", "unul e shopkeeper")
	local Shoppers, Shopkeepers = system(world, "Shoppers"), system(world, "Shopkeepers")
	local bots = {}
	for _, shopper in Shoppers.activeThieves() do
		table.insert(bots, if shopper.player then nil else shopper)
	end
	for _, shopper in { Shoppers.ofPlayer(thief), bots[1] } do
		shopper.caught = true
		Shopkeepers.caught.fire(shopper, Shopkeepers.all()[1])
	end
	check(untilPhase(world, "results", 400), "runda se termina")
	world.run(3)
	local id = tostring(keeper.UserId)
	check(world.ordered["MagazinTop_v1_keepers_all"][id] == 1, "hotul-om conteaza, botul nu")

	local view
	local track = world.onSend
	world.onSend = function(name, to, ...)
		if name == "Ranking" and to == keeper then
			view = ...
		end
		return track(name, to, ...)
	end
	fire(world, keeper, "AskRanking")
	world.run(3)
	check(view ~= nil, "serverul raspunde cu clasamentul")
	local board = view.boards["keepers/week"]
	check(board.you.rank == 1 and board.you.score == 1, "shopkeeper-ul e primul saptamana asta")
	check(board.rows[1].name == keeper.DisplayName, "cu numele lui")
	check(view.resetsIn > 0 and view.resetsIn <= 604800, "stie cand o ia de la zero")

	-- cererile repetate nu trec de limita
	view = nil
	for _ = 1, 50 do
		fire(world, keeper, "AskRanking")
	end
	world.run(200) -- intre timp se reciteste si topul intreg
	fire(world, keeper, "AskRanking")
	world.run(3)
	check(view and view.boards["keepers/all"].you.score == 1, "scorul ramane dupa recitire")
	finish(world, "clasament")
end

-- Premiile: primii 3 de saptamana trecuta iau monede o singura data si poarta coroana doar in lobby
function scenarios.premii()
	local world = start()
	shared(world, "Config").Badges.first_win = 77
	local past = { thieves = { ["1"] = 9, ["2"] = 5, ["8"] = 1 }, wins = { ["2"] = 7 } }
	for board, scores in past do
		local last = shared(world, "RankingLogic").week(1798000000) - 1
		local name = `MagazinTop_v1_{board}_w{last}`
		world.ordered[name] = world.ordered[name] or {}
		for id, score in scores do
			world.ordered[name][id] = score
		end
	end
	world.run(3)
	local first, other = world.join("Ana", 1), world.join("Ion", 3)
	world.run(8)
	check(first.leaderstats.Coins.Value == 300, `locul 1 ia 300: {first.leaderstats.Coins.Value}`)
	check(other.leaderstats.Coins.Value == 0, "ceilalti nu iau nimic")
	check(first.Character:FindFirstChild("Crown") ~= nil, "campionul are coroana in lobby")
	check(other.Character:FindFirstChild("Crown") == nil, "ceilalti nu au coroana")
	world.leave(first)
	world.run(8)
	first = world.join("Ana", 1)
	world.run(8)
	check(first.leaderstats.Coins.Value == 300, "premiul nu se da de doua ori")
	for _, player in { first, other } do
		fire(world, player, "Ready")
		fire(world, player, "Remember", "taughtThief", true)
		fire(world, player, "Remember", "coins", true) -- nu e un lucru de tinut minte
		fire(world, player, "Remember", "muted", 5)
	end
	check(untilPhase(world, "round", 100), "runda porneste")
	for _, model in world.workspace:GetChildren() do
		if model.Name == "Shopper" or model.Name == "Shopkeeper" then
			check(model:FindFirstChild("Crown") == nil, "in magazin nimeni nu are coroana")
		end
	end
	check(untilPhase(world, "results", 400), "runda se termina")
	world.run(3)
	local badges = 0
	for _ in world.badges do
		badges += 1
	end
	check(badges == 1, `castigatorul primeste insigna: {badges}`)
	world.leave(first)
	world.run(5)
	local saved = world.saved.player_1.data
	check(saved.flags.taughtThief == true, "tine minte tutorialul")
	check(saved.flags.coins == nil and saved.flags.muted == nil, "si nimic altceva")
	check(saved.rounds == 1, "numara rundele")
	-- statisticile unui jucator nou, in ordine
	local steps, names = "", {}
	for _, entry in world.analytics do
		if entry.player == other and entry.kind == "step" then
			steps ..= entry.args[1]
		elseif entry.kind == "event" then
			names[entry.args[1]] = true
		end
	end
	check(steps == "123", `pasii primei runde: {steps}`)
	check(names.RoundEnd and names.TutorialDone and names.Left, "evenimentele ajung in statistici")
	finish(world, "premii")
end

function scenarios.fara_salvari()
	local world = start({ dataFails = true })
	world.expectWarnings = true
	local player = world.join("Ghinion", 3)
	untilPhase(world, "results", 500)
	check(world.lastResults ~= nil, "jocul merge si cu DataStore picat")
	world.dataFails = false
	world.run(100)
	world.leave(player)
	world.run(20)
	check(world.saved.player_3 == nil, "profilul temporar nu suprascrie datele reale")
	finish(world, "fara_salvari")
end

function scenarios.client()
	-- clientul: porneste, primeste toate mesajele, nu da erori
	local world = Mock.new()
	world.isStudio = true
	local player = world.join("Eu", 1)
	local Net = shared(world, "Net")
	Net.setup()
	world.isServer = false
	world.startClient(player)
	world.run(1)
	local remotes = world.game:GetService("ReplicatedStorage").Remotes
	local function get(name, ...)
		remotes[name].OnClientEvent:Fire(...)
		world.run(0.5)
	end
	local round = {
		phase = "intermission",
		endsAt = 1020,
		mapId = "super",
		reputation = 100,
		thievesTotal = 3,
		thievesActive = 3,
		thievesEscaped = 0,
		votes = { super = 2 },
	}
	for _, phase in { "intermission", "prep", "round", "results", "round" } do
		round.phase = phase
		get("Round", round)
		for _, role in { "lobby", "thief", "shopkeeper", "decoy", "escaped", "thief" } do
			get("Role", {
				role = role,
				basketCount = 1,
				teammates = {},
				list = if role == "thief"
					then {
						{ productId = "lapte", state = "stashed" },
						{ productId = "ulei", state = "basket" },
						{ productId = "oua", state = "missing" },
					}
					else {},
			})
		end
	end
	for index = 1, 7 do
		get(
			"Toast",
			"toast_missing",
			{ product = "@lapte", zone = "#zone_aisle", number = 2 },
			if index % 2 == 0 then "bad" else "good"
		)
	end
	get("Results", {
		winner = "thieves",
		reason = "escaped",
		rows = {
			{ name = "Eu", role = "escaped", reward = 100, bot = false },
			{ name = "Bot", role = "shopkeeper", reward = 10, bot = true },
		},
	})
	get("Profile", {
		coins = 320,
		wins = 2,
		owned = { clasic = true, albastru = true },
		uniform = "albastru",
		emotes = { wave = true, robot = true },
		emote = "robot",
		flags = {},
	})
	local boards = {}
	for _, board in { "thieves", "keepers", "wins" } do
		boards[board .. "/week"] = {
			rows = { { id = 7, name = "Radu", score = 12 }, { id = 1, name = "Eu", score = 9 } },
			you = { score = 9, rank = 2, gap = 4, ahead = "Radu" },
		}
		boards[board .. "/all"] = { rows = {}, you = { score = 0, gap = 1 } }
	end
	get("Ranking", { resetsIn = 200000, boards = boards })
	get("Taser", 2, 3)
	get("Fx", "taser", nil, Vector3.new(0, 3, 0), Vector3.new(10, 3, 0), true)
	get("Fx", "broom", nil, Vector3.new(0, 3, 0), Vector3.new(5, 3, 0), false)
	get("Blackout", 3)
	checkEnglish(player, "interfata")

	-- tutorialul: pasii trec singuri, iar serverul afla cand e gata
	local asked = {}
	world.onRequest = function(name, ...)
		asked[name] = { ... }
	end
	local coach = player.PlayerGui.Coach.Card
	local function teach(role, state)
		get("Role", {
			role = role,
			basketCount = 0,
			teammates = {},
			list = if role == "thief" then { { productId = "lapte", state = state } } else {},
		})
		world.run(1)
	end
	round.phase = "round"
	get("Round", round)
	teach("lobby")
	get(
		"Profile",
		{ coins = 1, wins = 0, owned = {}, uniform = "clasic", emotes = {}, emote = "wave", flags = {} }
	)
	teach("thief", "missing")
	check(coach.Visible, "tutorialul apare")
	world.run(8)
	teach("thief", "basket")
	check(asked.Remember == nil, "inca nu a invatat")
	teach("thief", "stashed")
	check(asked.Remember and asked.Remember[1] == "taughtThief", "a invatat sa ascunda")
	teach("escaped")
	check(not coach.Visible, "dupa evadare tutorialul se inchide")
	teach("lobby")
	teach("thief", "missing")
	check(not coach.Visible, "a doua oara nu mai apare")

	-- controllerul: butoanele arata tastele lui
	local Ui = world.load("src/client/Controllers/Ui.luau")
	Ui.setPad(true)
	local shownKeys = {}
	for _, item in player.PlayerGui.Hud:GetDescendants() do
		if item.ClassName == "TextLabel" then
			shownKeys[item._.props.Text or ""] = true
		end
	end
	check(shownKeys.Y and shownKeys.L3 and not shownKeys.Shift, "tastele de controller")
	Ui.setPad(false)

	-- meniul: se deschide, da votul la o parte, estompeaza lumea si se inchide singur la inceputul rundei
	local menu, lobbyGui = player.PlayerGui.Menu, player.PlayerGui.Lobby
	local function press(root, name)
		for _, item in root:GetDescendants() do
			if item.ClassName == "TextButton" and item.Name == name then
				item.Activated:Fire()
				world.run(0.5)
				return
			end
		end
		check(false, "lipseste butonul " .. name)
	end
	local function voting()
		for _, item in lobbyGui:GetChildren() do
			if item:FindFirstChildOfClass("UIListLayout") and item.Name ~= "Results" then
				return item.Visible
			end
		end
		return false
	end
	local blur = world.game:GetService("Lighting"):FindFirstChild("MenuBlur")
	round.phase = "intermission"
	get("Role", { role = "lobby", basketCount = 0, teammates = {}, list = {} })
	get("Round", round)
	check(voting() and not menu.Window.Visible, "in lobby se vede votul")
	for _, id in { "emotes", "uniforms", "ranking" } do
		press(menu, id)
		check(menu.Window.Visible and menu.Window[id].Visible, `fila {id} se deschide`)
		check(blur.Enabled and not voting(), "restul se da la o parte")
	end
	check(not menu.Window.emotes.Visible, "o singura fila odata")
	round.phase = "prep"
	get("Role", { role = "thief", basketCount = 0, teammates = {}, list = {} })
	get("Round", round)
	check(not menu.Window.Visible and not blur.Enabled, "meniul se inchide cand incepe runda")
	world.run(10)
	finish(world, "client")
end

-- Produsul de pe lista, cel de pe raft si cel din cos trebuie sa fie acelasi model
function scenarios.rafturi()
	-- serverul si clientul adevarat, legati intre ei ca in joc
	local world = start()
	world.run(1)
	local player = world.join("Eu", 1)
	local track = world.onSend
	world.onSend = function(name, to, ...)
		track(name, to, ...)
		world.game:GetService("ReplicatedStorage").Remotes[name].OnClientEvent:Fire(...)
	end
	world.onRequest = function(name, ...)
		fire(world, player, name, ...)
	end
	world.startClient(player)
	check(untilPhase(world, "prep", 60), "runda porneste cu client cu tot")
	world.run(4)
	local ProductModels, Products = shared(world, "ProductModels"), shared(world, "Products")
	local Store = system(world, "Store")
	for _, product in Products.list do
		local pieces = ProductModels.pieces[product.id]
		check(pieces ~= nil and #pieces >= 4, `{product.id}: are model 3D`)
		for _, piece in pieces or {} do
			local at, size = piece.at, piece.size
			local tall = if piece.kind == "tube" then size[2] elseif #size == 3 then size[2] else size[1]
			local turn = piece.turn
			if turn and piece.kind == "egg" then
				-- elipsoid inclinat: cat ocupa pe verticala
				local x, z = math.rad(turn[1]), math.rad(turn[3])
				tall = math.sqrt(
					(math.cos(x) * math.cos(z) * size[2]) ^ 2
						+ (math.sin(x) * size[3]) ^ 2
						+ (math.sin(z) * size[1]) ^ 2
				)
			end
			check(at[2] - tall / 2 > -0.03, `{product.id}: nu intra in raft`)
			check(at[2] + tall / 2 < 1.4, `{product.id}: incape intre polite`)
			check(math.abs(at[1]) < 0.75 and math.abs(at[3]) < 0.65, `{product.id}: incape pe latime`)
		end
	end
	local slot = Store.layout().slots[1]
	local camera = world.workspace.CurrentCamera
	camera.CFrame = CFrame.new(Store.layout().width / 2, 5, Store.layout().depth / 2)
	world.run(3)
	local anchor
	for _, item in Store.model():GetDescendants() do
		if item.Name == "SlotAnchor" then
			-- unele au fost deja atinse de NPC-uri, deci intre 9 si 12 produse
			local count = #item:FindFirstChild("Products"):GetChildren()
			local most = if item:GetAttribute("Display") == "table" then 8 else 12
			check(count >= most - 3 and count <= most, `raft cu {count} copii`)
			anchor = anchor or item
		end
	end
	local holder = anchor:FindFirstChild("Products")
	local onShelf = holder:FindFirstChild("Product")
	check(#onShelf:GetChildren() == #ProductModels.pieces[slot.productId], "pe raft e modelul din lista")
	check(
		#ProductModels.handle(slot.productId, 1):GetChildren() == #onShelf:GetChildren(),
		"in cos e acelasi"
	)
	local before = #holder:GetChildren()
	Store.takeFromShelf(slot.id)
	check(#holder:GetChildren() == before - 1, "un produs luat dispare de pe raft")

	-- rafturile foarte departate de camera nu se deseneaza; cand te apropii, apar la loc
	local home = camera.CFrame
	camera.CFrame = home + Vector3.new(900, 0, 0)
	world.run(1)
	check(anchor:FindFirstChild("Products") == nil, "de departe nu mai e niciun model")
	check(anchor:FindFirstChild("Boxes") ~= nil, "dar raftul nu ramane gol")
	camera.CFrame = home
	world.run(2)
	local back = anchor:FindFirstChild("Products")
	check(back and #back:GetChildren() <= before - 1, "de aproape apar la loc, cu stocul bun")
	check(anchor:FindFirstChild("Boxes") == nil, "iar cutiile dispar")
	-- tutorialul: apare la prima runda si arata spre un raft cu un produs de pe lista
	if world.state[player].role == "thief" then
		local pointer = player.PlayerGui.CoachPointer
		world.run(8)
		check(player.PlayerGui.Coach.Card.Visible, "tutorialul apare in prima runda")
		local wanted = false
		for _, entry in world.state[player].list do
			wanted = wanted
				or (pointer.Adornee and entry.productId == pointer.Adornee:GetAttribute("Product"))
		end
		check(pointer.Enabled and wanted, "sageata arata spre un produs de pe lista")
	end

	-- lista de pe ecran arata chiar modelele produselor de furat
	local role = world.state[player]
	local pictures = 0
	for _, item in player.PlayerGui.Hud:GetDescendants() do
		pictures += if item.ClassName == "ViewportFrame" then 1 else 0
	end
	check(pictures >= #role.list and #role.list > 0, "fiecare produs din lista are poza lui 3D")

	check(untilPhase(world, "round", 100), "magazinul se deschide")
	-- camerele de supraveghere: cine nu mai joaca se uita prin ele, cu bara si iesire
	local cctv = player.PlayerGui.Cctv
	local function press(root, name)
		for _, item in root:GetDescendants() do
			if item.ClassName == "TextButton" and item.Name == name then
				item.Activated:Fire()
			end
		end
		world.run(0.5)
	end
	world.game:GetService("ReplicatedStorage").Remotes.Role.OnClientEvent:Fire({
		role = "escaped",
		basketCount = 0,
		teammates = {},
		list = {},
	})
	world.run(0.2)
	press(player.PlayerGui.Hud, "Cameras")
	check(cctv.Bar.Visible, "camerele se deschid")
	local captioned = false
	for _, item in cctv:GetDescendants() do
		captioned = captioned
			or (
				item.ClassName == "TextLabel"
				and item.Text
					== `Camera 1/{#world.game:GetService("CollectionService"):GetTagged("Cctv")}`
			)
	end
	check(captioned, "se vede pe ce camera esti")
	press(cctv, "Exit")
	check(not cctv.Bar.Visible, "butonul Exit inchide camerele")
	world.run(60)
	check(untilPhase(world, "results", 400), "runda se termina")
	check(untilPhase(world, "round", 100), "a doua runda merge si ea pe client")
	world.run(20)
	finish(world, "rafturi")
end

local function balance(rounds, only)
	for _, map in if only then { only } else { "colt", "super", "hiper" } do
		local wins = { shopkeeper = 0, thieves = 0 }
		local reasons, length, reputation = {}, 0, 0
		local caught, escapes = 0, 0
		for _ = 1, rounds do
			local world = start()
			local player = world.join("Privitor", 1)
			world.run(1)
			fire(world, player, "Vote", map)
			untilPhase(world, "round", 100)
			-- jucatorul-hot sta pe loc: vedem doar botii intre ei
			local began = world.time
			untilPhase(world, "results", 400)
			caught += world.state.round.thievesTotal - world.state.round.thievesEscaped - world.state.round.thievesActive
			escapes += world.state.round.thievesEscaped
			length += world.time - began
			reputation += world.state.round.reputation
			wins[world.lastResults.winner] += 1
			reasons[world.lastResults.reason] = (reasons[world.lastResults.reason] or 0) + 1
			for _, message in world.errors do
				check(false, message)
			end
		end
		local text = {}
		for reason, count in reasons do
			table.insert(text, `{reason}={count}`)
		end
		print(
			`{map}: shopkeeper {wins.shopkeeper} - hoti {wins.thieves} | {table.concat(text, " ")} | prinsi {caught} scapati {escapes} | durata medie {math.floor(
				length / rounds
			)}s | reputatie medie {math.floor(reputation / rounds)}`
		)
	end
end

if process.args[1] == "balance" then
	balance(tonumber(process.args[2]) or 10, process.args[3])
elseif process.args[1] and scenarios[process.args[1]] then
	scenarios[process.args[1]]()
else
	for _, name in
		{
			"client",
			"rafturi",
			"cabine",
			"emoteuri",
			"solo_hot",
			"shopkeeper",
			"multi",
			"clasament",
			"premii",
			"fara_salvari",
		}
	do
		scenarios[name]()
	end
end
print(if failures == 0 then "TOTUL E BINE" else `{failures} probleme`)
if failures > 0 then
	process.exit(1)
end
