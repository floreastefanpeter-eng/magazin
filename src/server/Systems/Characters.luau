--!strict
-- Fabrica de personaje. NPC-urile si jucatorii ies din ACELASI sablon, cu aceleasi
-- piese si acelasi grup de coliziune: nu exista nicio diferenta de vazut intre ei.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Outfits = require(ReplicatedStorage.Shared.Outfits)

local Characters = {}

local GROUP = "Shoppers"
local template: Model? = nil

local function rgb(color: Outfits.Color): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function getTemplate(): Model
	local existing = template
	if existing then
		return existing
	end
	local built: Model? = nil
	repeat
		local ok, result = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(
				Instance.new("HumanoidDescription"),
				Enum.HumanoidRigType.R15
			)
		end)
		if ok then
			built = result
		else
			warn("[Characters] reincerc sablonul: " .. tostring(result))
			task.wait(2)
		end
	until built
	local model = built :: Model
	for _, item in model:GetDescendants() do
		-- Animate/Health si culorile standard: le inlocuim cu ale noastre, la fel pentru toti
		if
			item:IsA("LuaSourceContainer")
			or item:IsA("BodyColors")
			or item:IsA("Accessory")
			or item:IsA("Clothing")
		then
			item:Destroy()
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CollisionGroup = GROUP
		end
	end
	model.PrimaryPart = model:FindFirstChild("HumanoidRootPart") :: BasePart -- PivotTo se ia dupa el
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0
	template = model
	return model
end

local function attach(
	model: Model,
	limbName: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	shape: Enum.PartType?
): BasePart?
	local limb = model:FindFirstChild(limbName)
	if not limb or not limb:IsA("BasePart") then
		return nil
	end
	local item = Instance.new("Part")
	item.Name = "Extra"
	item.Shape = shape or Enum.PartType.Block
	item.Size = size
	item.Color = color
	item.Material = Enum.Material.SmoothPlastic
	item.CanCollide = false
	item.CanQuery = false
	item.CanTouch = false
	item.Massless = true
	item.CFrame = limb.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0 = limb
	weld.Part1 = item
	weld.C0 = offset
	weld.Parent = item
	item.Parent = model
	return item
end
Characters.attach = attach

local function dress(model: Model, outfit: Outfits.Outfit)
	local skin, top, bottom, shoes = rgb(outfit.skin), rgb(outfit.top), rgb(outfit.bottom), rgb(outfit.shoes)
	local lowerArm = if outfit.sleeves == "long" then top else skin
	local lowerLeg = if outfit.shorts then skin else bottom
	local colors: { [string]: Color3 } = {
		Head = skin,
		UpperTorso = top,
		LowerTorso = bottom,
	}
	for _, side in { "Left", "Right" } do
		colors[side .. "UpperArm"] = top
		colors[side .. "LowerArm"] = lowerArm
		colors[side .. "Hand"] = skin
		colors[side .. "UpperLeg"] = bottom
		colors[side .. "LowerLeg"] = lowerLeg
		colors[side .. "Foot"] = shoes
	end
	for name, color in colors do
		local limb = model:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			limb.Color = color
		end
	end

	local function head(size: Vector3, x: number, y: number, z: number, color: Color3, shape: Enum.PartType?)
		attach(model, "Head", size, CFrame.new(x, y, z), color, shape)
	end
	local hair = rgb(outfit.hairColor)
	if outfit.hair ~= "none" then
		head(Vector3.new(1.32, 0.4, 1.32), 0, 0.5, 0.03, hair)
		head(Vector3.new(1.32, 0.75, 0.3), 0, 0.15, 0.55, hair)
	end
	if outfit.hair == "long" then
		head(Vector3.new(1.36, 1.3, 0.35), 0, -0.35, 0.55, hair)
		head(Vector3.new(0.18, 1.1, 0.8), -0.64, -0.15, 0.2, hair)
		head(Vector3.new(0.18, 1.1, 0.8), 0.64, -0.15, 0.2, hair)
	elseif outfit.hair == "bun" then
		head(Vector3.one * 0.7, 0, 0.75, 0.5, hair, Enum.PartType.Ball)
	end

	local hat, hatColor = outfit.hat, rgb(outfit.hatColor or { 60, 60, 60 })
	if hat == "cap" then
		head(Vector3.new(1.34, 0.42, 1.34), 0, 0.55, 0.02, hatColor)
		head(Vector3.new(1.2, 0.12, 0.7), 0, 0.4, -0.9, hatColor)
	elseif hat == "beanie" then
		head(Vector3.new(1.36, 0.6, 1.36), 0, 0.52, 0, hatColor)
		head(Vector3.one * 0.4, 0, 0.95, 0, hatColor, Enum.PartType.Ball)
	elseif hat == "scarf" then
		head(Vector3.new(1.36, 0.45, 1.36), 0, 0.5, 0.02, hatColor)
		head(Vector3.new(1.4, 1.1, 0.4), 0, 0.05, 0.52, hatColor)
		head(Vector3.new(0.16, 1, 0.9), -0.66, 0, 0.15, hatColor)
		head(Vector3.new(0.16, 1, 0.9), 0.66, 0, 0.15, hatColor)
	elseif hat == "straw" then
		head(Vector3.new(2.2, 0.1, 2.2), 0, 0.45, 0, hatColor)
		head(Vector3.new(1.3, 0.5, 1.3), 0, 0.7, 0, hatColor)
	end

	local extraColor = rgb(outfit.extraColor or { 90, 90, 95 })
	for _, extra in outfit.extras or {} do
		if extra == "glasses" then
			head(Vector3.new(0.45, 0.32, 0.08), -0.28, 0.12, -0.62, Color3.fromRGB(35, 35, 40))
			head(Vector3.new(0.45, 0.32, 0.08), 0.28, 0.12, -0.62, Color3.fromRGB(35, 35, 40))
		elseif extra == "moustache" then
			head(Vector3.new(0.7, 0.16, 0.12), 0, -0.14, -0.62, hair)
		elseif extra == "beard" then
			head(Vector3.new(1.05, 0.45, 0.3), 0, -0.42, -0.5, hair)
		elseif extra == "backpack" then
			attach(model, "UpperTorso", Vector3.new(1.5, 1.6, 0.7), CFrame.new(0, 0, 0.82), extraColor)
		elseif extra == "vest" then
			attach(model, "UpperTorso", Vector3.new(2.06, 1.4, 1.1), CFrame.new(0, 0, 0), extraColor)
		elseif extra == "apron" then
			attach(model, "UpperTorso", Vector3.new(1.5, 1.5, 0.1), CFrame.new(0, -0.1, -0.54), extraColor)
			attach(model, "LowerTorso", Vector3.new(1.7, 1.1, 0.1), CFrame.new(0, -0.4, -0.56), extraColor)
		elseif extra == "tie" then
			attach(model, "UpperTorso", Vector3.new(0.28, 1.2, 0.08), CFrame.new(0, 0.05, -0.54), extraColor)
		end
	end
end

-- Cosul de cumparaturi din mana stanga
local function giveBasket(model: Model)
	local color = Color3.fromRGB(205, 50, 50)
	local function side(size: Vector3, x: number, y: number, z: number)
		local item = attach(model, "LeftHand", size, CFrame.new(x, y, z), color)
		if item then
			item.Name = "Basket" -- ramane cand se schimba tinuta
		end
	end
	side(Vector3.new(1.3, 0.1, 1.9), 0, -1.35, 0)
	side(Vector3.new(0.1, 0.8, 1.9), -0.65, -1, 0)
	side(Vector3.new(0.1, 0.8, 1.9), 0.65, -1, 0)
	side(Vector3.new(1.3, 0.8, 0.1), 0, -1, -0.95)
	side(Vector3.new(1.3, 0.8, 0.1), 0, -1, 0.95)
	side(Vector3.new(0.1, 0.6, 0.1), -0.6, -0.35, 0)
	side(Vector3.new(0.1, 0.6, 0.1), 0.6, -0.35, 0)
	side(Vector3.new(1.3, 0.1, 0.1), 0, -0.08, 0)
end

-- Pozitia produsului cu numarul `index` in cos, fata de mana stanga
function Characters.basketSpot(index: number): CFrame
	local column = (index - 1) % 2
	local row = math.floor((index - 1) / 2)
	return CFrame.new(-0.3 + column * 0.6, -1.28, -0.6 + row * 0.6)
end

function Characters.create(
	outfit: Outfits.Outfit,
	position: Vector3,
	lookAt: Vector3,
	withBasket: boolean
): Model
	local model = getTemplate():Clone()
	model.Name = "Shopper" -- niciodata numele jucatorului
	dress(model, outfit)
	if withBasket then
		giveBasket(model)
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.WalkSpeed = Config.Shopper.WalkSpeed
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local height = humanoid.HipHeight + root.Size.Y / 2
	local flat = Vector3.new(lookAt.X, position.Y, lookAt.Z)
	local at = position + Vector3.new(0, height, 0)
	local facing = if (flat - position).Magnitude > 0.01
		then CFrame.lookAt(at, flat + Vector3.new(0, height, 0))
		else CFrame.new(at)
	model:PivotTo(facing)
	return model
end

-- Schimba tinuta pe loc: parul, palaria si restul pleaca, cosul ramane
function Characters.redress(model: Model, outfit: Outfits.Outfit)
	for _, item in model:GetChildren() do
		if item.Name == "Extra" then
			item:Destroy()
		end
	end
	dress(model, outfit)
end

-- Pune jucatorul in personajul dat si sterge ce avea inainte
function Characters.possess(player: Player, model: Model)
	local old = player.Character
	player.Character = model
	if old and old ~= model then
		old:Destroy()
	end
end

function Characters.init()
	PhysicsService:RegisterCollisionGroup(GROUP)
	-- Clientii trec unii prin altii: fara blocaje, si nimeni nu poate "impinge" ca sa testeze
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
end

function Characters.start()
	getTemplate() -- pregatit din timp, nu la prima runda
end

return Characters
