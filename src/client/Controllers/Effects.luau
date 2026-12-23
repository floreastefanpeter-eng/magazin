--!strict
-- Fulgerul taserului, sunetele, pasii (la fel pentru TOTI), pana de curent, conturul coechipierilor.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local Cctv = require(script.Parent.Cctv)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Effects = {}

local player = Players.LocalPlayer

local function soundAt(position: Vector3, id: string, volume: number)
	local holder: Part = Ui.make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		Transparency = 1,
		Size = Vector3.one * 0.2,
		Position = position,
		Parent = workspace,
	})
	local sound: Sound = Ui.make("Sound", {
		SoundId = id,
		Volume = volume,
		PlaybackSpeed = 0.93 + math.random() * 0.14,
		RollOffMaxDistance = 90,
		Parent = holder,
	})
	sound:Play()
	Debris:AddItem(holder, 3)
end

local function bolt(from: Vector3, to: Vector3)
	local previous = from
	local pieces = math.clamp(math.floor((to - from).Magnitude / 3), 2, 14)
	for index = 1, pieces do
		local point = from:Lerp(to, index / pieces)
		if index < pieces then
			point += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.9
		end
		local part: Part = Ui.make("Part", {
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(130, 220, 255),
			Size = Vector3.new(0.09, 0.09, (point - previous).Magnitude),
			CFrame = CFrame.lookAt(previous:Lerp(point, 0.5), point),
			Parent = workspace,
		})
		Ui.tween(part, TweenInfo.new(0.25), { Transparency = 1 })
		Debris:AddItem(part, 0.3)
		previous = point
	end
end

local function watchTools(character: Model)
	local function wire(child: Instance)
		if child:IsA("Tool") and not child:GetAttribute("Wired") then
			child:SetAttribute("Wired", true)
			child.Activated:Connect(function()
				local camera = workspace.CurrentCamera
				if camera and not Cctv.isActive() then
					Net.request("Swing", child.Name, camera.CFrame.LookVector)
				end
			end)
		end
	end
	character.ChildAdded:Connect(wire)
	for _, child in character:GetChildren() do
		wire(child) -- matura poate fi deja in mana cand ajunge personajul la noi
	end
end

local function blackout(seconds: number)
	local ambient, outdoor, brightness = Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness
	local function lights(on: boolean)
		for _, panel in CollectionService:GetTagged("CeilingLight") do
			if panel:IsA("BasePart") then
				panel.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
				panel.Color = if on then Color3.fromRGB(255, 252, 240) else Color3.fromRGB(70, 72, 78)
				local lamp = panel:FindFirstChildOfClass("SurfaceLight")
				if lamp then
					lamp.Enabled = on
				end
			end
		end
		Lighting.Ambient = if on then ambient else Color3.fromRGB(24, 26, 38)
		Lighting.OutdoorAmbient = if on then outdoor else Color3.fromRGB(24, 26, 38)
		Lighting.Brightness = if on then brightness else 0.3
	end
	-- clipeste o singura data, rar: fara stroboscop, din cauza epilepsiei fotosensibile
	lights(false)
	task.wait(0.5)
	lights(true)
	task.wait(0.5)
	lights(false)
	task.wait(math.max(0, seconds - 1))
	lights(true)
end

local function outlineTeammates()
	local folder: Folder =
		Ui.make("Folder", { Name = "Teammates", Parent = player:WaitForChild("PlayerGui") })
	local function refresh()
		folder:ClearAllChildren()
		if State.role.role ~= "thief" then
			return
		end
		for _, model in State.role.teammates do
			if typeof(model) == "Instance" then
				Ui.make("Highlight", {
					Adornee = model,
					FillTransparency = 1,
					OutlineColor = Ui.Yellow,
					OutlineTransparency = 0.25,
					Parent = folder,
				})
			end
		end
	end
	State.roleChanged.connect(refresh)
end

-- Pasii se calculeaza din pozitie, identic pentru NPC si jucatori
local function footsteps()
	type Walker = { root: BasePart, sound: Sound, last: Vector3 }
	local walkers: { [Model]: Walker } = {}
	local function add(model: Instance)
		if model:IsA("Model") and (model.Name == "Shopper" or model.Name == "Shopkeeper") then
			local root = model:WaitForChild("HumanoidRootPart", 5)
			if root and root:IsA("BasePart") then
				local sound: Sound = Ui.make("Sound", {
					SoundId = Sounds.step,
					Looped = true,
					Volume = 0.35,
					RollOffMaxDistance = 45,
					Parent = root,
				})
				walkers[model] = { root = root, sound = sound, last = root.Position }
			end
		end
	end
	workspace.ChildAdded:Connect(add)
	workspace.ChildRemoved:Connect(function(child)
		walkers[child :: any] = nil
	end)
	for _, child in workspace:GetChildren() do
		task.spawn(add, child)
	end
	while true do
		local elapsed = task.wait(0.15)
		for _, walker in walkers do
			local position = walker.root.Position
			local moved = position - walker.last
			walker.last = position
			local speed = Vector3.new(moved.X, 0, moved.Z).Magnitude / elapsed
			local walking = speed > 2
			if walking then
				walker.sound.PlaybackSpeed = math.clamp(speed / 9, 0.7, 1.9)
			end
			if walking ~= walker.sound.IsPlaying then
				walker.sound.Playing = walking
			end
		end
	end
end

function Effects.init()
	Net.listen("Fx", function(kind: string, keeper: Model?, from: Vector3, to: Vector3, hit: boolean)
		if kind == "taser" then
			local start = from
			local tool = if keeper then keeper:FindFirstChildOfClass("Tool") else nil
			local handle = if tool then tool:FindFirstChild("Handle") else nil
			if handle and handle:IsA("BasePart") then
				start = handle.Position
			end
			bolt(start, to)
			soundAt(from, Sounds.taser, 0.9)
		else
			soundAt(from, Sounds.broom, 0.6)
		end
		if hit then
			soundAt(to, Sounds.hit, 0.9)
		end
	end)
	Net.listen("Blackout", blackout)
	player.CharacterAdded:Connect(watchTools)
	if player.Character then
		watchTools(player.Character)
	end
	outlineTeammates()
end

function Effects.start()
	footsteps()
end

return Effects
