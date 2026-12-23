--!strict
-- Mintea NPC-urilor si a hotilor-boti: urmeaza planul din Shared/ShopperPlan.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local ShopperPlan = require(ReplicatedStorage.Shared.ShopperPlan)
local Cabins = require(script.Parent.Cabins)
local Mover = require(script.Parent.Mover)
local Shoppers = require(script.Parent.Shoppers)
local Shopkeepers = require(script.Parent.Shopkeepers)
local Store = require(script.Parent.Store)

type Brain = {
	shopper: Shoppers.Shopper,
	steps: { ShopperPlan.Step },
	urgent: ShopperPlan.Step?,
	fleeing: boolean,
}

local Brains = {}

local brains: { [Shoppers.Shopper]: Brain } = {}
local queues: { [number]: { Shoppers.Shopper } } = {}
local generation = 0 -- creste la fiecare runda; mintile vechi se opresc singure
local population = 0

local function world(point: Layout.Point): Vector3
	return Vector3.new(point.x, 0, point.z)
end

local function isAwake(brain: Brain): boolean
	return brain.shopper.alive and not brain.shopper.caught
end

-- Asteapta, dar se trezeste imediat daca apare ceva urgent
local function wait(brain: Brain, seconds: number): boolean
	local finish = os.clock() + seconds
	while os.clock() < finish do
		if not isAwake(brain) or brain.urgent or brain.fleeing then
			return false
		end
		task.wait(0.1)
	end
	return isAwake(brain)
end

local function walk(brain: Brain, layout: Layout.Layout, to: Layout.Point, stubborn: boolean): boolean
	local shopper = brain.shopper
	for _ = 1, 5 do
		local arrived = Mover.walk(shopper.humanoid, shopper.root, layout, to, function()
			return not isAwake(brain)
				or Shoppers.isStunned(shopper)
				or (not stubborn and (brain.urgent ~= nil or brain.fleeing))
		end)
		if arrived then
			return true
		end
		if not isAwake(brain) or (not stubborn and (brain.urgent ~= nil or brain.fleeing)) then
			return false
		end
		while isAwake(brain) and Shoppers.isStunned(shopper) do
			task.wait(0.1)
		end
		task.wait(0.2)
	end
	return false
end

local function waitUntilFree(brain: Brain)
	while isAwake(brain) and not Shoppers.canAct(brain.shopper) do
		task.wait(0.1)
	end
end

local function isWatched(shopper: Shoppers.Shopper): boolean
	for _, keeper in Shopkeepers.all() do
		local offset = shopper.root.Position - keeper.root.Position
		if offset.Magnitude < 30 and Store.canSee(keeper.root.Position, shopper.root.Position) then
			return true
		end
	end
	return false
end

local function browse(
	brain: Brain,
	layout: Layout.Layout,
	slot: Layout.Slot,
	look: number,
	take: boolean,
	putBack: boolean
)
	local shopper = brain.shopper
	local along = (math.random() - 0.5) * 3
	local spot = {
		x = slot.stand.x + math.abs(slot.normal.z) * along,
		z = slot.stand.z + math.abs(slot.normal.x) * along,
	}
	if not walk(brain, layout, spot, false) then
		return
	end
	Mover.stop(shopper.humanoid, shopper.root)
	Mover.face(shopper.model, shopper.root, {
		x = slot.face.x + math.abs(slot.normal.z) * along,
		z = slot.face.z + math.abs(slot.normal.x) * along,
	})
	if not wait(brain, look) or not take then
		return
	end
	Shoppers.take(shopper, slot)
	waitUntilFree(brain)
	if putBack and wait(brain, 1 + math.random() * 2) then
		Shoppers.putBack(shopper)
		waitUntilFree(brain)
	end
	wait(brain, 0.3 + math.random())
end

local function checkout(brain: Brain, layout: Layout.Layout)
	local shopper = brain.shopper
	if #shopper.basket == 0 then
		return
	end
	local best = layout.registers[1]
	for _, register in layout.registers do
		if #(queues[register.id] or {}) < #(queues[best.id] or {}) then
			best = register
		end
	end
	local queue = queues[best.id]
	if not queue then
		queue = {}
		queues[best.id] = queue
	end
	table.insert(queue, shopper)
	local standing = 0
	while isAwake(brain) and not brain.fleeing do
		local index = table.find(queue, shopper) or 1
		if index == 1 then
			if walk(brain, layout, best.pay, true) then
				Mover.stop(shopper.humanoid, shopper.root)
				Mover.face(shopper.model, shopper.root, { x = best.counter.x1, z = best.pay.z })
				if wait(brain, 1 + math.random() * 2) and Shoppers.pay(shopper) then
					waitUntilFree(brain)
					if shopper.kind == "npc" then
						Shopkeepers.changeReputation(Config.Shopkeeper.ReputationPerPayingCustomer)
					end
				end
			end
			break
		elseif index ~= standing then
			standing = index
			local spot = { x = best.pay.x, z = math.min(18 + index * 2.6, 29) }
			walk(brain, layout, spot, true)
			Mover.stop(shopper.humanoid, shopper.root)
			Mover.face(shopper.model, shopper.root, best.pay)
		end
		task.wait(0.2)
	end
	local index = table.find(queue, shopper)
	if index then
		table.remove(queue, index)
	end
	brain.urgent = nil -- a prins reducerea la coada: nu se mai intoarce
end

local function stash(brain: Brain)
	local shopper = brain.shopper
	local patience = os.clock() + 7
	while isWatched(shopper) and os.clock() < patience do
		if not wait(brain, 0.4) then
			break
		end
	end
	waitUntilFree(brain)
	Shoppers.stash(shopper)
	waitUntilFree(brain)
end

-- La cabina: daca toate sunt ocupate, renunta; nimeni nu sta la coada pentru o caciula
local function change(brain: Brain, layout: Layout.Layout)
	local shopper = brain.shopper
	local free: { Layout.Cabin } = {}
	for _, cabin in layout.cabins do
		if Cabins.isFree(cabin.id) then
			table.insert(free, cabin)
		end
	end
	if #free == 0 or Cabins.waitTime(shopper) > 0 then
		return
	end
	local cabin = free[math.random(#free)]
	if
		walk(brain, layout, cabin.front, false)
		and Cabins.isFree(cabin.id)
		and walk(brain, layout, cabin.inside, false)
	then
		Mover.stop(shopper.humanoid, shopper.root)
		if Cabins.use(shopper, cabin) == "ok" then
			waitUntilFree(brain)
		end
		walk(brain, layout, cabin.front, true)
	end
end

local function perform(brain: Brain, layout: Layout.Layout, step: ShopperPlan.Step)
	if step.kind == "browse" then
		browse(brain, layout, step.slot, step.look, step.take, step.putBack)
	elseif step.kind == "fidget" then
		Mover.stop(brain.shopper.humanoid, brain.shopper.root)
		Shoppers.fidget(brain.shopper)
		waitUntilFree(brain)
	elseif step.kind == "stash" then
		Mover.stop(brain.shopper.humanoid, brain.shopper.root)
		stash(brain)
	elseif step.kind == "change" then
		change(brain, layout)
	elseif step.kind == "pay" then
		checkout(brain, layout)
	end
end

-- Hotul-bot verifica lista inainte sa iasa: daca matura i-a scos ceva, se intoarce dupa el
local function finishList(brain: Brain, layout: Layout.Layout)
	local shopper = brain.shopper
	for _ = 1, 12 do
		if #Shoppers.missing(shopper) == 0 or not isAwake(brain) then
			return
		end
		if #shopper.basket >= Config.Shopper.BasketCapacity then
			checkout(brain, layout)
		end
		for _, step in ShopperPlan.thief(layout, Shoppers.missing(shopper), math.random) do
			if step.kind == "browse" or step.kind == "stash" then
				perform(brain, layout, step)
			end
		end
	end
end

local think: (brain: Brain, layout: Layout.Layout) -> ()

local function addCustomer(layout: Layout.Layout, inside: boolean)
	local start: Layout.Point
	if inside then
		start = layout.slots[math.random(#layout.slots)].stand
	else
		start = layout.outsideEntrance
	end
	local shopper = Shoppers.spawn({
		kind = "npc",
		name = "NPC",
		position = world(start),
		lookAt = world({ x = start.x + math.random() - 0.5, z = start.z + 1 }),
	})
	local steps = ShopperPlan.customer(layout, math.random)
	if inside then
		-- la inceput fiecare e la alt pas, altfel ar pleca toti odata
		for _ = 1, math.random(0, math.max(0, #steps - 4)) do
			table.remove(steps, 1)
		end
	end
	local brain: Brain = { shopper = shopper, steps = steps, urgent = nil, fleeing = false }
	brains[shopper] = brain
	task.spawn(think, brain, layout)
end

local function leave(brain: Brain, layout: Layout.Layout)
	local shopper = brain.shopper
	local mine = generation
	if not walk(brain, layout, layout.exit, true) or not walk(brain, layout, layout.outsideExit, true) then
		if not isAwake(brain) then
			return
		end
		Shoppers.teleport(shopper, world(layout.outsideExit)) -- blocat de tot: nu tinem runda in loc
	end
	if shopper.kind == "bot" then
		Shoppers.walkedOut.fire(shopper)
	else
		Shoppers.despawn(shopper)
		task.delay(2 + math.random() * 6, function()
			if generation == mine then
				addCustomer(layout, false)
			end
		end)
	end
end

think = function(brain: Brain, layout: Layout.Layout)
	local shopper = brain.shopper
	task.wait(math.random() * 1.5)
	while isAwake(brain) do
		waitUntilFree(brain)
		if not isAwake(brain) then
			break
		end
		if brain.fleeing then
			shopper.hurry = true
			leave(brain, layout)
			break
		end
		local urgent = brain.urgent
		if urgent then
			brain.urgent = nil
			perform(brain, layout, urgent)
			continue
		end
		local step = table.remove(brain.steps, 1)
		if not step or step.kind == "leave" then
			if shopper.kind == "bot" then
				finishList(brain, layout)
			end
			if not brain.fleeing then
				leave(brain, layout)
			end
			break
		end
		perform(brain, layout, step)
	end
	brains[shopper] = nil
end

function Brains.populate(layout: Layout.Layout, count: number)
	population = count
	for _ = 1, population do
		addCustomer(layout, true)
	end
end

function Brains.addThief(layout: Layout.Layout, name: string, list: { string }): Shoppers.Shopper
	local start = layout.slots[math.random(#layout.slots)].stand
	local shopper = Shoppers.spawn({
		kind = "bot",
		name = name,
		position = world(start),
		lookAt = world({ x = start.x, z = start.z + 1 }),
		list = list,
	})
	local brain: Brain = {
		shopper = shopper,
		steps = ShopperPlan.thief(layout, list, math.random),
		urgent = nil,
		fleeing = false,
	}
	brains[shopper] = brain
	task.spawn(think, brain, layout)
	return shopper
end

-- Reducere: o parte din NPC-uri lasa tot si alearga la raft. Acoperire buna pentru hoti.
function Brains.rushTo(slot: Layout.Slot, share: number, seconds: number)
	local mine = generation
	for shopper, brain in brains do
		if shopper.kind == "npc" and not brain.fleeing and math.random() < share then
			shopper.hurry = true
			brain.urgent = {
				kind = "browse" :: "browse",
				slot = slot,
				look = 0.5 + math.random() * 4,
				take = math.random() < 0.8,
				putBack = false,
			}
			task.delay(seconds, function()
				if generation == mine and not brain.fleeing then
					shopper.hurry = false
				end
			end)
		end
	end
end

function Brains.clear()
	generation += 1
	table.clear(brains)
	table.clear(queues)
end

function Brains.init()
	Shopkeepers.struck.connect(function(shopper, tool)
		local brain = brains[shopper]
		if brain and tool == "taser" and shopper.kind == "npc" then
			brain.fleeing = true -- client curentat: pleaca urland
		end
	end)
end

return Brains
