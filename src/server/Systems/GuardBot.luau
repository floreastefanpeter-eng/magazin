--!strict
-- Shopkeeper condus de calculator, cand esti singur pe server si esti hot.
-- Nu triseaza: strange banuieli doar din ce "vede", deci poate lovi si nevinovati.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Mover = require(script.Parent.Mover)
local Shopkeepers = require(script.Parent.Shopkeepers)
local Shoppers = require(script.Parent.Shoppers)
local Store = require(script.Parent.Store)

local GuardBot = {}

local SIGHT = 42
local NOTICE = 0.75 -- cat de des observa ca s-a golit cosul
local CHECK_AT = 40 -- de aici merge sa verifice cu matura
local ARREST_AT = 120 -- de aici scoate taserul

local suspicion: { [Shoppers.Shopper]: number } = {}
local checkedAtDoor: { [Shoppers.Shopper]: boolean } = {}
local alertShelf: Layout.Point? = nil -- raftul de la care tocmai a aflat ca lipseste ceva

local function add(shopper: Shoppers.Shopper, amount: number)
	suspicion[shopper] = math.clamp((suspicion[shopper] or 0) + amount, -80, 200)
end

local function sees(keeper: Shopkeepers.Keeper, shopper: Shoppers.Shopper): boolean
	local offset = shopper.root.Position - keeper.root.Position
	if offset.Magnitude > SIGHT then
		return false
	end
	if offset.Magnitude > 6 and offset.Unit:Dot(keeper.root.CFrame.LookVector) < 0.25 then
		return false
	end
	return Store.canSee(keeper.root.Position + Vector3.new(0, 1.8, 0), shopper.root.Position)
end

local function swing(keeper: Shopkeepers.Keeper, tool: Shopkeepers.ToolName, shopper: Shoppers.Shopper)
	keeper.tool = tool
	local eye = keeper.root.Position + Vector3.new(0, 1.8, 0)
	Shopkeepers.swing(keeper, tool, (shopper.root.Position - eye).Unit)
end

local function mostSuspicious(): (Shoppers.Shopper?, number)
	local best: Shoppers.Shopper?, score = nil, CHECK_AT
	for shopper, value in suspicion do
		if not shopper.alive or shopper.caught then
			suspicion[shopper] = nil
		elseif value >= score then
			best, score = shopper, value
		end
	end
	return best, score
end

local function chase(keeper: Shopkeepers.Keeper, layout: Layout.Layout, shopper: Shoppers.Shopper)
	local giveUp = os.clock() + 12
	while keeper.alive and shopper.alive and not shopper.caught and os.clock() < giveUp do
		local level = suspicion[shopper] or 0
		local distance = (shopper.root.Position - keeper.root.Position).Magnitude
		local visible = Store.canSee(keeper.root.Position + Vector3.new(0, 1.8, 0), shopper.root.Position)
		if level >= ARREST_AT and visible and distance < 28 and keeper.charges > 0 then
			Mover.stop(keeper.humanoid, keeper.root)
			Mover.face(keeper.model, keeper.root, Shoppers.point(shopper))
			task.wait(0.35)
			if shopper.alive then
				swing(keeper, "taser", shopper)
			end
			task.wait(0.8)
			return
		end
		if level < ARREST_AT and visible and distance < Config.Shopkeeper.Broom.Range - 2 then
			Mover.face(keeper.model, keeper.root, Shoppers.point(shopper))
			suspicion[shopper] = -60 -- il socoteste curat; dovada de la matura rescrie asta
			swing(keeper, "broom", shopper)
			task.wait(0.8)
			if (suspicion[shopper] or 0) < ARREST_AT then
				return
			end
		end
		local stopAt = os.clock() + 0.6
		Mover.walk(keeper.humanoid, keeper.root, layout, Shoppers.point(shopper), function()
			return not keeper.alive or not shopper.alive or os.clock() > stopAt
		end)
		task.wait()
	end
	suspicion[shopper] = 0
end

-- Se opreste si se uita in jur, nu merge cu privirea fixa inainte
local function lookAround(keeper: Shopkeepers.Keeper, bonus: number)
	Mover.stop(keeper.humanoid, keeper.root)
	local at = keeper.root.Position
	for _ = 1, 3 do
		local angle = math.random() * math.pi * 2
		Mover.face(
			keeper.model,
			keeper.root,
			{ x = at.X + math.cos(angle) * 5, z = at.Z + math.sin(angle) * 5 }
		)
		for _, shopper in Shoppers.all() do
			if bonus > 0 and sees(keeper, shopper) then
				add(shopper, math.random() * bonus)
			end
		end
		task.wait(0.5)
		if not keeper.alive or mostSuspicious() then
			return
		end
	end
end

local function patrolPoint(layout: Layout.Layout): Layout.Point
	if math.random() < 0.3 then
		return { x = layout.exit.x + 4, z = 9 } -- trece des pe la iesire
	end
	return layout.slots[math.random(#layout.slots)].stand
end

function GuardBot.run(keeper: Shopkeepers.Keeper, layout: Layout.Layout)
	table.clear(suspicion)
	table.clear(checkedAtDoor)
	alertShelf = nil
	-- ochii
	task.spawn(function()
		while keeper.alive do
			local elapsed = task.wait(0.3)
			for _, shopper in Shoppers.all() do
				local value = suspicion[shopper]
				if value and value > 0 and value < ARREST_AT then
					suspicion[shopper] = math.max(0, value - elapsed * 1.2)
				end
				if shopper.sprinting and sees(keeper, shopper) then
					add(shopper, elapsed * 45)
				end
				-- trece de case spre iesire fara sa fi platit
				local at = Shoppers.point(shopper)
				if
					at.z > 0
					and at.z < 11
					and at.x < layout.exit.x + 10
					and not shopper.paid
					and not checkedAtDoor[shopper]
					and sees(keeper, shopper)
				then
					checkedAtDoor[shopper] = true
					add(shopper, 50)
				end
			end
		end
	end)
	-- picioarele
	task.spawn(function()
		while keeper.alive and not Shopkeepers.armed do
			task.wait(0.2)
		end
		while keeper.alive do
			local target = mostSuspicious()
			if target then
				chase(keeper, layout, target)
			else
				local alert = alertShelf
				alertShelf = nil
				local arrived = Mover.walk(
					keeper.humanoid,
					keeper.root,
					layout,
					alert or patrolPoint(layout),
					function()
						return not keeper.alive
							or mostSuspicious() ~= nil
							or (alert == nil and alertShelf ~= nil)
					end
				)
				if keeper.alive and arrived then
					lookAround(keeper, if alert then 48 else 0)
				end
				task.wait()
			end
		end
	end)
end

function GuardBot.init()
	local function eachBot(action: (Shopkeepers.Keeper) -> ())
		for _, keeper in Shopkeepers.all() do
			if not keeper.player then
				action(keeper)
			end
		end
	end
	Shoppers.gestured.connect(function(shopper)
		local before = #shopper.basket
		local watching = {}
		eachBot(function(keeper)
			if sees(keeper, shopper) then
				table.insert(watching, keeper)
				add(shopper, 26 + math.random() * 20)
			end
		end)
		-- Indiciul adevarat, la vedere si pentru un om: dupa scotocit lipseste ceva din cos
		task.wait(Config.Shopper.StashSeconds + 0.2)
		for _, keeper in watching do
			if
				keeper.alive
				and shopper.alive
				and #shopper.basket < before
				and math.random() < NOTICE
				and sees(keeper, shopper)
			then
				add(shopper, 60)
			end
		end
	end)
	-- Primeste acelasi anunt ca un om: "lipseste X", cu aceeasi intarziere
	Shoppers.stashed.connect(function(_, _, slot)
		task.wait(Config.Shopkeeper.MissingItemDelay)
		alertShelf = slot.stand
	end)
	-- alta tinuta: il pierde din ochi, ca un om
	Shoppers.redressed.connect(function(shopper)
		suspicion[shopper] = nil
		checkedAtDoor[shopper] = nil
	end)
	Shopkeepers.evidence.connect(function(shopper)
		add(shopper, 400)
	end)
end

return GuardBot
