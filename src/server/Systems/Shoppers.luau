--!strict
-- Toti cei cu cos: NPC-uri, hoti-boti, hoti-jucatori si momeli. Aceleasi actiuni pentru toti.
-- Cine e ce se tine DOAR aici, pe server. Nimic de pe model nu il da de gol.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Outfits = require(ReplicatedStorage.Shared.Outfits)
local ProductModels = require(ReplicatedStorage.Shared.ProductModels)
local ShoppingList = require(ReplicatedStorage.Shared.ShoppingList)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Characters = require(script.Parent.Characters)
local Poses = require(script.Parent.Poses)
local Store = require(script.Parent.Store)

export type BasketItem = { productId: string, slot: Layout.Slot, part: BasePart }
export type Kind = "npc" | "bot" | "player" | "decoy"
export type Shopper = {
	id: number,
	kind: Kind,
	player: Player?,
	name: string,
	outfit: Outfits.Outfit,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	pose: Poses.Handle,
	list: { string },
	basket: { BasketItem },
	stash: { string },
	alive: boolean,
	caught: boolean,
	paid: boolean,
	hurry: boolean,
	sprinting: boolean,
	stamina: number,
	busyUntil: number,
	stunnedUntil: number,
	nextTake: number,
	nextChange: number, -- cand mai poate folosi cabina de proba
	stunCount: number,
	lastPosition: Vector3,
	lastGood: number,
	strikes: number,
}
export type SpawnOptions = {
	kind: Kind,
	player: Player?,
	name: string,
	position: Vector3,
	lookAt: Vector3,
	list: { string }?,
}

local Shoppers = {
	changed = Signal.new() :: Signal.Signal<Shopper>, -- cos, lista
	stashed = Signal.new() :: Signal.Signal<Shopper, string, Layout.Slot>, -- ce si de pe ce raft
	gestured = Signal.new() :: Signal.Signal<Shopper>, -- s-a scotocit (furat SAU nevinovat)
	redressed = Signal.new() :: Signal.Signal<Shopper>, -- a iesit din cabina cu alta tinuta
	walkedOut = Signal.new() :: Signal.Signal<Shopper>,
	lost = Signal.new() :: Signal.Signal<Shopper>, -- jucatorul a murit
}

local shoppers: { [number]: Shopper } = {}
local byPlayer: { [Player]: Shopper } = {}
local nextId = 0
local outfitBag: { Outfits.Outfit } = {}

-- Trage tinutele dintr-un sac amestecat: se repeta, dar nu apar 5 bunici deodata
local function nextOutfit(): Outfits.Outfit
	if #outfitBag == 0 then
		outfitBag = Layout.shuffle(Outfits.list, math.random)
	end
	return table.remove(outfitBag) :: Outfits.Outfit
end

function Shoppers.spawn(options: SpawnOptions): Shopper
	local outfit = nextOutfit()
	local model = Characters.create(outfit, options.position, options.lookAt, true)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	model.Parent = workspace
	nextId += 1
	local shopper: Shopper = {
		id = nextId,
		kind = options.kind,
		player = options.player,
		name = options.name,
		outfit = outfit,
		model = model,
		humanoid = humanoid,
		root = root,
		pose = Poses.attach(model),
		list = options.list or {},
		basket = {},
		stash = {},
		alive = true,
		caught = false,
		paid = false,
		hurry = false,
		sprinting = false,
		stamina = Config.Shopper.SprintSeconds,
		busyUntil = 0,
		stunnedUntil = 0,
		nextTake = 0,
		nextChange = 0,
		stunCount = 0,
		lastPosition = root.Position,
		lastGood = os.clock(),
		strikes = 0,
	}
	shoppers[shopper.id] = shopper
	local player = options.player
	if player then
		byPlayer[player] = shopper
		Characters.possess(player, model)
		root:SetNetworkOwner(player)
		humanoid.Died:Connect(function()
			if shopper.alive then
				Shoppers.lost.fire(shopper)
			end
		end)
	else
		root:SetNetworkOwner(nil)
	end
	return shopper
end

function Shoppers.despawn(shopper: Shopper)
	if not shopper.alive then
		return
	end
	shopper.alive = false
	shopper.pose.stop()
	shoppers[shopper.id] = nil
	local player = shopper.player
	if player then
		if byPlayer[player] == shopper then
			byPlayer[player] = nil
		end
		if player.Character == shopper.model then
			player.Character = nil
		end
	end
	shopper.model:Destroy()
end

function Shoppers.clear()
	for _, shopper in Shoppers.all() do
		Shoppers.despawn(shopper)
	end
end

function Shoppers.all(): { Shopper }
	local result = {}
	for _, shopper in shoppers do
		table.insert(result, shopper)
	end
	return result
end

function Shoppers.ofPlayer(player: Player): Shopper?
	return byPlayer[player]
end

function Shoppers.isThief(shopper: Shopper): boolean
	return shopper.kind == "bot" or shopper.kind == "player"
end

function Shoppers.activeThieves(): { Shopper }
	local result = {}
	for _, shopper in shoppers do
		if Shoppers.isThief(shopper) and not shopper.caught then
			table.insert(result, shopper)
		end
	end
	return result
end

function Shoppers.isStunned(shopper: Shopper): boolean
	return os.clock() < shopper.stunnedUntil
end

function Shoppers.canAct(shopper: Shopper): boolean
	local now = os.clock()
	return shopper.alive and not shopper.caught and now >= shopper.stunnedUntil and now >= shopper.busyUntil
end

function Shoppers.point(shopper: Shopper): Layout.Point
	local position = shopper.root.Position
	return { x = position.X, z = position.Z }
end

function Shoppers.missing(shopper: Shopper): { string }
	return ShoppingList.missing(shopper.list, shopper.stash)
end

local function targetSpeed(shopper: Shopper): number
	local now = os.clock()
	if now < shopper.stunnedUntil or now < shopper.busyUntil then
		return 0
	elseif shopper.sprinting then
		return Config.Shopper.SprintSpeed
	elseif shopper.hurry then
		return Config.Shopper.HurrySpeed
	end
	return Config.Shopper.WalkSpeed
end

local function refreshSpeed(shopper: Shopper)
	local speed = targetSpeed(shopper)
	if shopper.humanoid.WalkSpeed ~= speed then
		shopper.humanoid.WalkSpeed = speed
	end
end

function Shoppers.pause(shopper: Shopper, seconds: number)
	shopper.busyUntil = os.clock() + seconds
	refreshSpeed(shopper)
end

local function layBasket(shopper: Shopper)
	for index, item in shopper.basket do
		local weld = item.part:FindFirstChildOfClass("Weld")
		if weld then
			weld.C0 = Characters.basketSpot(index)
		end
	end
end

local function removeFromBasket(shopper: Shopper, index: number): BasketItem
	local item = table.remove(shopper.basket, index) :: BasketItem
	item.part:Destroy()
	layBasket(shopper)
	return item
end

function Shoppers.take(shopper: Shopper, slot: Layout.Slot): "ok" | "full" | "no"
	local now = os.clock()
	if not Shoppers.canAct(shopper) or now < shopper.nextTake then
		return "no"
	end
	local here = Shoppers.point(shopper)
	if Layout.distance(here, slot.face) > Config.Shopper.ReachDistance then
		return "no"
	end
	if #shopper.basket >= Config.Shopper.BasketCapacity then
		return "full"
	end
	shopper.nextTake = now + Config.Shopper.TakeCooldown
	shopper.pose.gesture("reach", 0.9)
	Shoppers.pause(shopper, 0.7)

	local hand = shopper.model:FindFirstChild("LeftHand") :: BasePart
	local item = ProductModels.handle(slot.productId, 0.5)
	item.Massless = true
	local weld = Instance.new("Weld")
	weld.Part0 = hand
	weld.Part1 = item
	weld.Parent = item
	table.insert(shopper.basket, { productId = slot.productId, slot = slot, part = item })
	layBasket(shopper)
	item.Parent = shopper.model
	Store.takeFromShelf(slot.id)
	Shoppers.changed.fire(shopper)
	return "ok"
end

function Shoppers.putBack(shopper: Shopper)
	if Shoppers.canAct(shopper) and #shopper.basket > 0 then
		shopper.pose.gesture("reach", 0.9)
		Shoppers.pause(shopper, 0.7)
		removeFromBasket(shopper, #shopper.basket)
		Shoppers.changed.fire(shopper)
	end
end

-- Gestul nevinovat: arata exact ca ascunsul unui produs
function Shoppers.fidget(shopper: Shopper)
	if Shoppers.canAct(shopper) then
		shopper.pose.gesture("stash", Config.Shopper.StashSeconds)
		Shoppers.pause(shopper, Config.Shopper.StashSeconds)
		Shoppers.gestured.fire(shopper)
	end
end

local function stashIndex(shopper: Shopper): number?
	local missing = Shoppers.missing(shopper)
	for index, item in shopper.basket do
		if table.find(missing, item.productId) then
			return index
		end
	end
	return nil
end

-- Ascunde in haina primul produs de pe lista aflat in cos. Momeala face doar gestul.
function Shoppers.stash(shopper: Shopper): boolean
	if not Shoppers.canAct(shopper) then
		return false
	end
	if shopper.kind == "decoy" then
		Shoppers.fidget(shopper)
		return true
	end
	if not Shoppers.isThief(shopper) or not stashIndex(shopper) then
		return false
	end
	Shoppers.fidget(shopper)
	local stuns = shopper.stunCount
	task.delay(Config.Shopper.StashSeconds, function()
		-- lovit in timpul gestului = nu a apucat sa ascunda nimic
		if not shopper.alive or shopper.stunCount ~= stuns then
			return
		end
		local index = stashIndex(shopper)
		if index then
			local item = removeFromBasket(shopper, index)
			table.insert(shopper.stash, item.productId)
			Shoppers.stashed.fire(shopper, item.productId, item.slot)
			Shoppers.changed.fire(shopper)
		end
	end)
	return true
end

-- La casa: goleste cosul (NPC-urile platesc, hotii se prefac)
function Shoppers.pay(shopper: Shopper): boolean
	if not Shoppers.canAct(shopper) or #shopper.basket == 0 then
		return false
	end
	shopper.paid = true
	shopper.pose.gesture("reach", 1.4)
	Shoppers.pause(shopper, 1.6)
	while #shopper.basket > 0 do
		removeFromBasket(shopper, #shopper.basket)
	end
	Shoppers.changed.fire(shopper)
	return true
end

-- Matura scoate la iveala ultimul produs ascuns
function Shoppers.shakeOut(shopper: Shopper): string?
	local productId = table.remove(shopper.stash)
	if productId then
		local ahead = shopper.root.Position + shopper.root.CFrame.LookVector * 2.5
		Store.dropOnFloor(productId, ahead)
		Shoppers.changed.fire(shopper)
	end
	return productId
end

-- Cade pe jos. In timpul asta serverul ii simuleaza pe TOTI, deci cad la fel.
function Shoppers.stun(shopper: Shopper, seconds: number, push: Vector3)
	if not shopper.alive then
		return
	end
	shopper.stunnedUntil = math.max(shopper.stunnedUntil, os.clock() + seconds)
	shopper.stunCount += 1
	shopper.sprinting = false
	refreshSpeed(shopper)
	local root, humanoid = shopper.root, shopper.humanoid
	root:SetNetworkOwner(nil)
	humanoid.PlatformStand = true
	root:ApplyImpulse(push * root.AssemblyMass)
	root:ApplyAngularImpulse(root.CFrame.RightVector * -6 * root.AssemblyMass)

	local count = shopper.stunCount
	task.delay(seconds, function()
		if not shopper.alive or shopper.stunCount ~= count then
			return
		end
		local position, look = root.Position, root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 0.1 then
			flat = Vector3.zAxis
		end
		local upright = Vector3.new(position.X, humanoid.HipHeight + root.Size.Y / 2 + 0.1, position.Z)
		shopper.model:PivotTo(CFrame.lookAt(upright, upright + flat))
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		shopper.lastPosition = upright
		shopper.lastGood = os.clock()
		shopper.strikes = 0
		root:SetNetworkOwner(shopper.player)
		refreshSpeed(shopper)
	end)
end

function Shoppers.setSprint(shopper: Shopper, wants: boolean)
	shopper.sprinting = wants and shopper.stamina > 0.5 and Shoppers.canAct(shopper)
	refreshSpeed(shopper)
end

function Shoppers.changeOutfit(shopper: Shopper)
	local outfit = nextOutfit()
	if outfit.id == shopper.outfit.id then
		outfit = nextOutfit()
	end
	shopper.outfit = outfit
	Characters.redress(shopper.model, outfit)
	Shoppers.redressed.fire(shopper)
end

function Shoppers.turn(shopper: Shopper, toward: Vector3)
	local at = shopper.root.Position
	local goal = Vector3.new(toward.X, at.Y, toward.Z)
	if (goal - at).Magnitude > 0.1 then
		shopper.model:PivotTo(CFrame.lookAt(at, goal))
	end
end

function Shoppers.teleport(shopper: Shopper, position: Vector3)
	local height = shopper.humanoid.HipHeight + shopper.root.Size.Y / 2
	local at = Vector3.new(position.X, position.Y + height, position.Z)
	shopper.model:PivotTo(CFrame.new(at) * shopper.root.CFrame.Rotation)
	shopper.lastPosition = at
	shopper.lastGood = os.clock()
	shopper.strikes = 0
end

-- Un jucator care se misca mai repede decat e posibil e trimis inapoi. Comparam cu timpul
-- trecut de la ultima pozitie buna, deci o sacadare de internet nu e pedepsita.
local function checkSpeed(shopper: Shopper)
	local now, position = os.clock(), shopper.root.Position
	local moved = ((position - shopper.lastPosition) * Vector3.new(1, 0, 1)).Magnitude
	local allowed = Config.Shopper.SprintSpeed * (now - shopper.lastGood) * 1.5 + 5
	if moved <= allowed or Shoppers.isStunned(shopper) then
		shopper.lastPosition, shopper.lastGood = position, now
		shopper.strikes = 0
		return
	end
	shopper.strikes += 1
	if shopper.strikes >= 3 then
		shopper.model:PivotTo(CFrame.new(shopper.lastPosition) * shopper.root.CFrame.Rotation)
		shopper.strikes = 0
	end
end

function Shoppers.start()
	Players.PlayerRemoving:Connect(function(player)
		local shopper = byPlayer[player]
		if shopper then
			Shoppers.lost.fire(shopper)
			Shoppers.despawn(shopper)
		end
	end)
	local sinceCheck = 0
	while true do
		local elapsed = task.wait(0.1)
		sinceCheck += elapsed
		for _, shopper in Shoppers.all() do
			if shopper.sprinting then
				shopper.stamina -= elapsed
				if shopper.stamina <= 0 then
					shopper.sprinting = false
				end
			else
				shopper.stamina = math.min(
					Config.Shopper.SprintSeconds,
					shopper.stamina
						+ elapsed * Config.Shopper.SprintSeconds / Config.Shopper.SprintRecoverySeconds
				)
			end
			refreshSpeed(shopper)
			local velocity = shopper.root.AssemblyLinearVelocity
			local moving = if Shoppers.isStunned(shopper)
				then 0
				else Vector3.new(velocity.X, 0, velocity.Z).Magnitude
			shopper.pose.update(moving)
			if shopper.player and sinceCheck >= 0.5 then
				checkSpeed(shopper)
			end
		end
		if sinceCheck >= 0.5 then
			sinceCheck = 0
		end
	end
end

return Shoppers
