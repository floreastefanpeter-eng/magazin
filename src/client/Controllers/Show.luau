--!strict
-- Finalul rundei: camera merge la scena, castigatorii isi fac emote-ul, cad confetti.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Emotes = require(ReplicatedStorage.Shared.Emotes)
local Puppet = require(ReplicatedStorage.Shared.Puppet)
local Cctv = require(script.Parent.Cctv)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Show = {}

local CONFETTI = 70
local BILLS = 9

type Act = { puppet: Puppet.Puppet, base: CFrame, emote: Emotes.Emote, start: number, bills: { Part } }

local acts: { [Instance]: Act } = {}
local confetti: { Part } = {}
local active = false

local function flake(size: Vector3, color: Color3): Part
	return Ui.make("Part", {
		Name = "Flake",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.SmoothPlastic,
		Size = size,
		Color = color,
		Parent = workspace,
	})
end

-- Cade la nesfarsit, fara fizica: pozitia depinde doar de timp si de numarul bucatii
local function drift(index: number, t: number, width: number, height: number, depth: number): CFrame
	local seed = index * 12.9898
	local speed = 3.4 + (seed % 1) * 2.4
	local y = height - (t * speed + seed * 3) % height
	local x = ((seed * 7.3) % 1 - 0.5) * width + math.sin(t * 1.7 + seed) * 0.7
	local z = ((seed * 3.1) % 1 - 0.5) * depth
	return CFrame.new(x, y, z) * CFrame.Angles(t * 2.6 + seed, t * 1.9 + seed * 2, 0)
end

local function addPerformer(model: Instance)
	if not model:IsA("Model") then
		return
	end
	-- asteptam toate piesele, altfel ar ramane o mana in urma
	local expected = model:GetAttribute("Parts")
	local deadline = os.clock() + 4
	while os.clock() < deadline do
		local count = 0
		for _, item in model:GetDescendants() do
			count += if item:IsA("BasePart") then 1 else 0
		end
		if typeof(expected) == "number" and count >= expected then
			break
		end
		task.wait(0.1)
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or not model:IsDescendantOf(workspace) then
		return
	end
	local id = model:GetAttribute("Emote")
	local emote = (if typeof(id) == "string" then Emotes.byId[id] else nil) or Emotes.byId[Emotes.default]
	local base = root.CFrame
	local bills: { Part } = {}
	if emote.money then
		for _ = 1, BILLS do
			table.insert(bills, flake(Vector3.new(0.75, 0.04, 0.38), Color3.fromRGB(96, 200, 110)))
		end
	end
	acts[model] =
		{ puppet = Puppet.new(model), base = base, emote = emote, start = os.clock(), bills = bills }
end

local function removePerformer(model: Instance)
	local act = acts[model]
	if act then
		for _, bill in act.bills do
			bill:Destroy()
		end
		acts[model] = nil
	end
end

local function stageCamera(): BasePart?
	for _, item in CollectionService:GetTagged("StageCamera") do
		if item:IsA("BasePart") then
			return item
		end
	end
	return nil
end

local function open()
	local spot = stageCamera()
	if active or not spot then
		return
	end
	active = true
	Cctv.close()
	for index = 1, CONFETTI do
		confetti[index] = flake(Vector3.new(0.34, 0.05, 0.24), Color3.fromHSV((index * 0.137) % 1, 0.75, 1))
	end
end

local function close()
	if not active then
		return
	end
	active = false
	for _, piece in confetti do
		piece:Destroy()
	end
	table.clear(confetti)
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end
end

local function render()
	local now = os.clock()
	for _, act in acts do
		act.puppet.pose(act.base, act.emote, now - act.start)
		for index, bill in act.bills do
			bill.CFrame = act.base * CFrame.new(0, -2.6, -1.4) * drift(index, now, 4.5, 6.5, 2.5)
		end
	end
	local spot = stageCamera()
	local camera = workspace.CurrentCamera
	if active and spot and camera then
		-- in fiecare cadru: aparitia in lobby ar readuce altfel camera pe jucator
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 58
		-- putini castigatori = camera mai aproape; ei raman in stanga tabelului cu rezultate
		local count = 0
		for _ in acts do
			count += 1
		end
		local closer = math.clamp(6 - count, 0, 5) * 1.5
		local sway = math.sin(now * 0.5) * 0.6
		camera.CFrame = spot.CFrame * CFrame.new(sway - closer * 0.22, closer * -0.1, -closer)
		for index, piece in confetti do
			piece.CFrame = CFrame.new(spot.Position + Vector3.new(-5, -7, -21))
				* drift(index, now, 34, 17, 12)
		end
	end
end

function Show.init()
	CollectionService:GetInstanceAddedSignal("Performer"):Connect(addPerformer)
	CollectionService:GetInstanceRemovedSignal("Performer"):Connect(removePerformer)
	for _, model in CollectionService:GetTagged("Performer") do
		task.spawn(addPerformer, model)
	end
	State.roundChanged.connect(function()
		local round = State.round
		if round and round.phase == "results" then
			open()
		else
			close()
		end
	end)
	RunService.RenderStepped:Connect(render)
end

return Show
