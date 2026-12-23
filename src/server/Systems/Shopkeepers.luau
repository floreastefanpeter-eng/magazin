--!strict
-- Shopkeeper-ul: taserul, matura si reputatia.
-- Clientul trimite doar "am dat cu X in directia Y". Cine e lovit decide serverul.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Net = require(ReplicatedStorage.Shared.Net)
local Outfits = require(ReplicatedStorage.Shared.Outfits)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Types = require(ReplicatedStorage.Shared.Types)
local Characters = require(script.Parent.Characters)
local Poses = require(script.Parent.Poses)
local Shoppers = require(script.Parent.Shoppers)
local Store = require(script.Parent.Store)

export type ToolName = "taser" | "broom"
export type Keeper = {
	player: Player?,
	name: string,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	pose: Poses.Handle,
	tool: ToolName?,
	charges: number,
	rechargeAt: number,
	readyAt: number,
	catches: number,
	alive: boolean,
}

local Shopkeepers = {
	reputation = Config.Shopkeeper.ReputationStart,
	armed = false, -- uneltele merg doar cat e magazinul deschis
	reputationChanged = Signal.new() :: Signal.Signal<>,
	caught = Signal.new() :: Signal.Signal<Shoppers.Shopper, Keeper>,
	evidence = Signal.new() :: Signal.Signal<Shoppers.Shopper>,
	struck = Signal.new() :: Signal.Signal<Shoppers.Shopper, ToolName>,
	left = Signal.new() :: Signal.Signal<Keeper>,
}

local keepers: { Keeper } = {}

local function toastKeepers(key: string, args: Types.TextArgs, style: Types.ToastStyle)
	for _, keeper in keepers do
		if keeper.player then
			Net.toPlayer(keeper.player, "Toast", key, args, style)
		end
	end
end
Shopkeepers.toast = toastKeepers

local function sendCharges(keeper: Keeper)
	if keeper.player then
		Net.toPlayer(keeper.player, "Taser", keeper.charges, Config.Shopkeeper.Taser.Charges)
	end
end

local function makeTool(name: ToolName): Tool
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.CanCollide = false
	handle.Massless = true
	local function piece(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?)
		local item = Instance.new("Part")
		item.Name = "Piece"
		item.Size = size
		item.Color = color
		item.Material = material or Enum.Material.SmoothPlastic
		item.CanCollide = false
		item.CanQuery = false
		item.Massless = true
		local weld = Instance.new("Weld")
		weld.Part0 = handle
		weld.Part1 = item
		weld.C0 = offset
		weld.Parent = item
		item.Parent = tool
	end
	if name == "taser" then
		handle.Size = Vector3.new(0.3, 0.8, 0.4)
		handle.Color = Color3.fromRGB(35, 36, 40)
		tool.Grip = CFrame.new(0, -0.1, 0)
		piece(Vector3.new(0.36, 0.42, 1.3), CFrame.new(0, 0.5, -0.35), Color3.fromRGB(250, 205, 40))
		piece(
			Vector3.new(0.1, 0.1, 0.15),
			CFrame.new(-0.1, 0.55, -1.05),
			Color3.fromRGB(120, 220, 255),
			Enum.Material.Neon
		)
		piece(
			Vector3.new(0.1, 0.1, 0.15),
			CFrame.new(0.1, 0.55, -1.05),
			Color3.fromRGB(120, 220, 255),
			Enum.Material.Neon
		)
	else
		handle.Size = Vector3.new(0.22, 0.22, 4.6)
		handle.Color = Color3.fromRGB(176, 124, 74)
		handle.Material = Enum.Material.Wood
		tool.Grip = CFrame.new(0, 0, 1.2)
		piece(Vector3.new(1.5, 0.3, 0.35), CFrame.new(0, 0, -2.3), Color3.fromRGB(190, 45, 45))
		piece(
			Vector3.new(1.7, 0.35, 1),
			CFrame.new(0, 0, -2.95),
			Color3.fromRGB(226, 194, 110),
			Enum.Material.Fabric
		)
	end
	handle.Parent = tool
	return tool
end

function Shopkeepers.spawn(
	player: Player?,
	name: string,
	outfit: Outfits.Outfit,
	position: Vector3,
	lookAt: Vector3
): Keeper
	local model = Characters.create(outfit, position, lookAt, false)
	model.Name = "Shopkeeper"
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	model.Parent = workspace
	local keeper: Keeper = {
		player = player,
		name = name,
		model = model,
		humanoid = humanoid,
		root = root,
		pose = Poses.attach(model),
		tool = nil,
		charges = Config.Shopkeeper.Taser.Charges,
		rechargeAt = 0,
		readyAt = 0,
		catches = 0,
		alive = true,
	}
	table.insert(keepers, keeper)

	local function trackTool()
		local held = model:FindFirstChildOfClass("Tool")
		keeper.tool = if held then held.Name :: ToolName else nil
		keeper.pose.hold(held ~= nil)
	end
	model.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			trackTool()
		end
	end)
	model.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") and keeper.alive then
			trackTool()
		end
	end)

	local broom, taser = makeTool("broom"), makeTool("taser")
	if player then
		Characters.possess(player, model)
		root:SetNetworkOwner(player)
		local backpack: Instance = player:FindFirstChildOfClass("Backpack") or Instance.new("Backpack")
		backpack.Parent = player
		backpack:ClearAllChildren()
		broom.Parent = backpack
		taser.Parent = backpack
		humanoid:EquipTool(broom)
		humanoid.Died:Connect(function()
			if keeper.alive then
				Shopkeepers.left.fire(keeper)
			end
		end)
	else
		root:SetNetworkOwner(nil)
		taser:Destroy()
		broom.Parent = model
	end
	sendCharges(keeper)
	return keeper
end

function Shopkeepers.all(): { Keeper }
	return table.clone(keepers)
end

function Shopkeepers.despawn(keeper: Keeper)
	if not keeper.alive then
		return
	end
	keeper.alive = false
	keeper.pose.stop()
	local index = table.find(keepers, keeper)
	if index then
		table.remove(keepers, index)
	end
	local player = keeper.player
	if player then
		local backpack = player:FindFirstChildOfClass("Backpack")
		if backpack then
			backpack:ClearAllChildren()
		end
		if player.Character == keeper.model then
			player.Character = nil
		end
	end
	keeper.model:Destroy()
end

function Shopkeepers.reset()
	for _, keeper in table.clone(keepers) do
		Shopkeepers.despawn(keeper)
	end
	Shopkeepers.armed = false
	Shopkeepers.reputation = Config.Shopkeeper.ReputationStart
end

function Shopkeepers.changeReputation(delta: number)
	if Shopkeepers.reputation <= 0 then
		return -- concediat: un client care plateste exact acum nu-l mai salveaza
	end
	local value = math.clamp(Shopkeepers.reputation + delta, 0, Config.Shopkeeper.ReputationStart)
	if value ~= Shopkeepers.reputation then
		Shopkeepers.reputation = value
		Shopkeepers.reputationChanged.fire()
	end
end

-- Cat de departe de tinta e omul, in grade. Se ia cel mai apropiat punct al corpului.
local function aimError(eye: Vector3, direction: Vector3, root: BasePart): number
	local best = math.huge
	for _, height in { 1.6, 0, -1.6 } do
		local to = root.Position + Vector3.new(0, height, 0) - eye
		if to.Magnitude > 0.01 then
			best = math.min(best, math.deg(math.acos(math.clamp(to.Unit:Dot(direction), -1, 1))))
		end
	end
	return best
end

local function findTarget(
	eye: Vector3,
	direction: Vector3,
	range: number,
	degrees: number,
	flat: boolean
): Shoppers.Shopper?
	if flat then
		local level = Vector3.new(direction.X, 0, direction.Z)
		if level.Magnitude < 0.05 then
			return nil
		end
		direction = level.Unit
	end
	local best: Shoppers.Shopper?, bestScore = nil, math.huge
	for _, shopper in Shoppers.all() do
		local offset = shopper.root.Position - eye
		if not shopper.caught and offset.Magnitude <= range then
			local off = aimError(eye, direction, shopper.root)
			-- de aproape tinta e mai iertatoare, altfel ratezi pe cineva lipit de tine
			local allowed = math.max(degrees, math.deg(math.atan(1.1 / math.max(offset.Magnitude, 0.5))))
			local score = off + offset.Magnitude * 0.3
			if off <= allowed and score < bestScore and Store.canSee(eye, shopper.root.Position) then
				best, bestScore = shopper, score
			end
		end
	end
	return best
end

local function punish(penalty: number)
	Shopkeepers.changeReputation(-penalty)
	toastKeepers("toast_wrong", { penalty = penalty }, "bad")
end

local function broomHit(shopper: Shoppers.Shopper, direction: Vector3)
	local rules = Config.Shopkeeper.Broom
	local productId = if Shoppers.isThief(shopper) then Shoppers.shakeOut(shopper) else nil
	Shoppers.stun(shopper, rules.StunSeconds, direction * 22 + Vector3.new(0, 14, 0))
	if productId then
		toastKeepers("toast_evidence", { product = "@" .. productId }, "good")
		if shopper.player then
			Net.toPlayer(shopper.player, "Toast", "toast_dropped", { product = "@" .. productId }, "bad")
		end
		Shopkeepers.evidence.fire(shopper)
	else
		-- Aceeasi pedeapsa si pentru un hot fara nimic in haina: altfel lipsa ei l-ar trada
		punish(rules.WrongTargetPenalty)
	end
end

local function taserHit(keeper: Keeper, shopper: Shoppers.Shopper, direction: Vector3)
	local rules = Config.Shopkeeper.Taser
	Shoppers.stun(shopper, rules.StunSeconds, direction * 8 + Vector3.new(0, 6, 0))
	if Shoppers.isThief(shopper) then
		shopper.caught = true
		keeper.catches += 1
		Shopkeepers.caught.fire(shopper, keeper)
	else
		punish(rules.WrongTargetPenalty)
	end
end

function Shopkeepers.swing(keeper: Keeper, tool: ToolName, direction: Vector3)
	local now = os.clock()
	if not Shopkeepers.armed or not keeper.alive or keeper.tool ~= tool or now < keeper.readyAt then
		return
	end
	local eye = keeper.root.Position + Vector3.new(0, 1.8, 0)
	local rules = if tool == "taser" then Config.Shopkeeper.Taser else Config.Shopkeeper.Broom
	if tool == "taser" then
		if keeper.charges <= 0 then
			if keeper.player then
				Net.toPlayer(keeper.player, "Toast", "taser_empty", {}, "bad")
			end
			return
		end
		if keeper.charges == Config.Shopkeeper.Taser.Charges then
			keeper.rechargeAt = now + Config.Shopkeeper.Taser.RechargeSeconds
		end
		keeper.charges -= 1
		sendCharges(keeper)
	end
	keeper.readyAt = now + rules.Cooldown
	if tool == "broom" then
		keeper.pose.gesture("swing", 0.7)
	end

	local target = findTarget(eye, direction, rules.Range, rules.AimDegrees, tool == "broom")
	local finish = if target then target.root.Position else eye + direction * rules.Range * 0.8
	Net.toAll("Fx", tool, keeper.model, eye, finish, target ~= nil)
	if not target then
		return
	end
	local push = Vector3.new(direction.X, 0, direction.Z)
	push = if push.Magnitude > 0.01 then push.Unit else Vector3.zAxis
	if tool == "taser" then
		taserHit(keeper, target, push)
	else
		broomHit(target, push)
	end
	Shopkeepers.struck.fire(target, tool)
end

local function isFinite(vector: Vector3): boolean
	local size = vector.Magnitude
	return size == size and size < math.huge
end

function Shopkeepers.init()
	Net.on("Swing", 4, 6, function(player, tool, direction)
		if tool ~= "taser" and tool ~= "broom" then
			return
		end
		if typeof(direction) ~= "Vector3" or not isFinite(direction) or direction.Magnitude < 0.1 then
			return
		end
		for _, keeper in keepers do
			if keeper.player == player then
				Shopkeepers.swing(keeper, tool :: ToolName, direction.Unit)
				return
			end
		end
	end)

	Shoppers.stashed.connect(function(_, productId, slot)
		task.wait(Config.Shopkeeper.MissingItemDelay)
		if Shopkeepers.armed then
			local layout = Store.layout()
			local aisle = if layout then Layout.aisleOf(layout, slot) else 0
			local key = if aisle == 0 then "toast_missing_cold" else "toast_missing"
			toastKeepers(key, { product = "@" .. productId, aisle = aisle }, "info")
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		for _, keeper in table.clone(keepers) do
			if keeper.player == player then
				Shopkeepers.left.fire(keeper)
				Shopkeepers.despawn(keeper)
			end
		end
	end)
end

function Shopkeepers.start()
	while true do
		task.wait(0.1)
		local now = os.clock()
		for _, keeper in keepers do
			local velocity = keeper.root.AssemblyLinearVelocity
			keeper.pose.update(Vector3.new(velocity.X, 0, velocity.Z).Magnitude)
			if keeper.charges < Config.Shopkeeper.Taser.Charges and now >= keeper.rechargeAt then
				keeper.charges += 1
				keeper.rechargeAt = now + Config.Shopkeeper.Taser.RechargeSeconds
				sendCharges(keeper)
			end
		end
	end
end

return Shopkeepers
