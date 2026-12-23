--!strict
-- Micile glume din magazine: afise, palmieri de plastic, pisica-sef, scheletul de la coada.
-- Textele sunt in Shared/Strings, la "joke_...".

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Build = require(script.Parent.Build)

local part, soft, egg, tube = Build.part, Build.soft, Build.egg, Build.tube
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(34, 36, 42)

local Jokes = {}

-- Hartie lipita pe perete, usor stramba. `frame` e pe perete, cu -Z spre incapere.
function Jokes.note(parent: Instance, frame: CFrame, size: Vector2, key: string, paper: Color3?, ink: Color3?)
	local tilt = math.rad(((#key * 7) % 7 - 3) * 0.9)
	local sheet = part(parent, "Note", Vector3.new(size.X, size.Y, 0.06), Vector3.zero, paper or WHITE, nil)
	sheet.CFrame = frame * CFrame.Angles(0, 0, tilt)
	soft(sheet)
	Build.sign(
		sheet,
		Enum.NormalId.Front,
		Strings.get(Config.Language, key),
		paper or WHITE,
		ink or INK,
		70,
		Enum.Font.PermanentMarker
	)
	for _, side in { -1, 1 } do
		local tape = part(
			parent,
			"Tape",
			Vector3.new(0.7, 0.28, 0.08),
			Vector3.zero,
			Color3.fromRGB(228, 214, 160),
			nil
		)
		tape.CFrame = sheet.CFrame
			* CFrame.new(side * size.X * 0.42, size.Y * 0.47, 0)
			* CFrame.Angles(0, 0, side * -0.6)
		soft(tape)
	end
end

-- Palmier de plastic in ghiveci. `lean` = cat e de trist.
function Jokes.palm(parent: Instance, at: Vector3, height: number, lean: number)
	tube(parent, "PalmPot", at, 1.7, 1.3, Color3.fromRGB(176, 98, 62))
	soft(tube(parent, "PalmSoil", at + Vector3.new(0, 1.3, 0), 1.5, 0.06, Color3.fromRGB(80, 56, 40)))
	local pieces = 6
	local tip = at + Vector3.new(0, 1.2, 0)
	for index = 1, pieces do
		local bend = math.rad(lean * index)
		local step = height / pieces
		local nextTip = tip + Vector3.new(math.sin(bend) * step, math.cos(bend) * step, 0)
		local trunk = part(
			parent,
			"PalmTrunk",
			Vector3.new(step + 0.12, 0.62 - index * 0.04, 0.62 - index * 0.04),
			Vector3.zero,
			if index % 2 == 0 then Color3.fromRGB(160, 116, 70) else Color3.fromRGB(142, 100, 60),
			nil
		)
		trunk.Shape = Enum.PartType.Cylinder
		trunk.CFrame = CFrame.lookAt((tip + nextTip) / 2, nextTip) * CFrame.Angles(0, math.rad(90), 0)
		soft(trunk)
		tip = nextTip
	end
	for index = 0, 7 do
		local turn = CFrame.new(tip) * CFrame.Angles(0, index * math.pi / 4 + 0.3, 0)
		local drop = 14 + (index % 2) * 16 + lean
		egg(
			parent,
			"PalmLeaf",
			turn * CFrame.Angles(math.rad(-drop), 0, 0) * CFrame.new(0, 0, -height * 0.21),
			Vector3.new(0.85, 0.12, height * 0.46),
			if index % 2 == 0 then Color3.fromRGB(58, 146, 66) else Color3.fromRGB(78, 170, 78)
		)
	end
	for index = 0, 2 do
		local angle = index * 2.1
		egg(
			parent,
			"Coconut",
			CFrame.new(tip + Vector3.new(math.cos(angle) * 0.34, -0.3, math.sin(angle) * 0.34)),
			Vector3.one * 0.46,
			Color3.fromRGB(96, 62, 38)
		)
	end
end

-- "Podea uda", cu o coaja de banana alaturi
function Jokes.wetFloor(parent: Instance, at: Vector3)
	local yellow = Color3.fromRGB(255, 206, 30)
	for _, side in { -1, 1 } do
		local board = part(parent, "WetSign", Vector3.new(1.3, 2.3, 0.08), Vector3.zero, yellow, nil)
		board.CFrame = CFrame.new(at + Vector3.new(0, 1.1, side * 0.42))
			* CFrame.Angles(math.rad(side * -20), 0, 0)
		soft(board)
		Build.sign(
			board,
			if side < 0 then Enum.NormalId.Front else Enum.NormalId.Back,
			Strings.get(Config.Language, "sign_wet"),
			yellow,
			INK,
			50
		)
	end
	for index = 0, 3 do
		local turn = CFrame.new(at + Vector3.new(1.9, 0.12, 0.5)) * CFrame.Angles(0, index * math.pi / 2, 0)
		egg(
			parent,
			"BananaPeel",
			turn * CFrame.Angles(math.rad(-10), 0, 0) * CFrame.new(0, 0, -0.42),
			Vector3.new(0.34, 0.12, 0.9),
			yellow
		)
	end
	egg(
		parent,
		"BananaPeel",
		CFrame.new(at + Vector3.new(1.9, 0.26, 0.5)),
		Vector3.new(0.3, 0.4, 0.3),
		Color3.fromRGB(226, 172, 30)
	)
end

-- Clientul care asteapta de mult la relatii clienti. Sta pe scaun, cu bonul in mana.
function Jokes.skeleton(parent: Instance, at: Vector3)
	local bone, chair = Color3.fromRGB(240, 236, 220), Color3.fromRGB(70, 92, 128)
	part(parent, "Chair", Vector3.new(2, 0.25, 1.8), at + Vector3.new(0, 1.5, 0), chair, nil)
	part(parent, "Chair", Vector3.new(2, 2.2, 0.25), at + Vector3.new(0, 2.7, -0.85), chair, nil)
	for _, x in { -0.8, 0.8 } do
		for _, z in { -0.7, 0.7 } do
			part(
				parent,
				"Chair",
				Vector3.new(0.14, 1.5, 0.14),
				at + Vector3.new(x, 0.75, z),
				Color3.fromRGB(120, 124, 130),
				nil
			)
		end
	end
	local function piece(x: number, y: number, z: number, size: Vector3, tilt: number?)
		egg(
			parent,
			"Bone",
			CFrame.new(at + Vector3.new(x, y, z)) * CFrame.Angles(math.rad(tilt or 0), 0, 0),
			size,
			bone
		)
	end
	piece(0, 4.55, -0.2, Vector3.new(1, 1.05, 1)) -- capul
	for _, side in { -1, 1 } do
		egg(
			parent,
			"BoneEye",
			CFrame.new(at + Vector3.new(side * 0.22, 4.6, 0.24)),
			Vector3.new(0.27, 0.32, 0.16),
			INK
		)
		piece(side * 0.42, 1.8, 0.45, Vector3.new(0.28, 0.28, 1.3)) -- coapse
		piece(side * 0.42, 0.95, 1.05, Vector3.new(0.26, 1.5, 0.26))
		piece(side * 0.42, 0.14, 1.25, Vector3.new(0.34, 0.24, 0.7))
		piece(side * 0.78, 3.1, 0, Vector3.new(0.24, 1.1, 0.24))
		piece(side * 0.6, 2.55, 0.5, Vector3.new(0.22, 0.22, 1))
	end
	piece(0, 2.9, -0.25, Vector3.new(0.24, 2, 0.24)) -- coloana
	for rib = 0, 3 do
		piece(0, 2.7 + rib * 0.3, -0.12, Vector3.new(1.05 - rib * 0.06, 0.15, 0.6))
	end
	local ticket =
		part(parent, "Ticket", Vector3.new(0.8, 0.6, 0.04), at + Vector3.new(0.5, 2.85, 1.05), WHITE, nil)
	soft(ticket)
	Build.sign(ticket, Enum.NormalId.Back, Strings.get(Config.Language, "sign_ticket"), WHITE, INK, 40)
end

-- Flamingo de plajă, dintr-un singur picior
function Jokes.flamingo(parent: Instance, at: Vector3)
	local pink, deep = Color3.fromRGB(255, 130, 170), Color3.fromRGB(240, 90, 140)
	soft(tube(parent, "Flamingo", at, 0.12, 2, deep))
	egg(parent, "Flamingo", CFrame.new(at + Vector3.new(0, 2.3, 0)), Vector3.new(0.9, 0.9, 1.5), pink)
	egg(
		parent,
		"Flamingo",
		CFrame.new(at + Vector3.new(0, 3, 0.75)) * CFrame.Angles(math.rad(18), 0, 0),
		Vector3.new(0.26, 1.6, 0.26),
		pink
	)
	egg(parent, "Flamingo", CFrame.new(at + Vector3.new(0, 3.8, 1)), Vector3.new(0.45, 0.45, 0.6), pink)
	egg(
		parent,
		"Flamingo",
		CFrame.new(at + Vector3.new(0, 3.7, 1.36)) * CFrame.Angles(math.rad(35), 0, 0),
		Vector3.new(0.2, 0.2, 0.44),
		INK
	)
	for _, side in { -1, 1 } do
		egg(
			parent,
			"Flamingo",
			CFrame.new(at + Vector3.new(side * 0.2, 3.88, 1.12)),
			Vector3.new(0.09, 0.12, 0.12),
			INK
		)
	end
end

-- Pisica de pe tejghea. Ea conduce magazinul.
function Jokes.cat(parent: Instance, at: Vector3)
	local fur, light = Color3.fromRGB(255, 160, 70), Color3.fromRGB(255, 236, 210)
	egg(parent, "Cat", CFrame.new(at + Vector3.new(0, 0.55, 0)), Vector3.new(1.1, 1, 1.9), fur)
	egg(parent, "Cat", CFrame.new(at + Vector3.new(0, 1.15, -0.85)), Vector3.new(1.05, 0.95, 0.95), fur)
	for side = -1, 1, 2 do
		local ear = part(
			parent,
			"CatEar",
			Vector3.new(0.12, 0.42, 0.4),
			at + Vector3.new(side * 0.32, 1.7, -0.8),
			fur,
			nil
		)
		ear.Shape = Enum.PartType.Wedge
		soft(ear)
		egg(
			parent,
			"Cat",
			CFrame.new(at + Vector3.new(side * 0.3, 0.2, -0.9)),
			Vector3.new(0.36, 0.3, 0.6),
			light
		)
	end
	Build.smile(parent, CFrame.new(at + Vector3.new(0, 1.2, -1.3)), 0.72)
	local tail = Instance.new("Model")
	tail.Name = "CatTail"
	tail.WorldPivot = CFrame.new(at + Vector3.new(0, 0.6, 0.9))
	egg(
		tail,
		"Cat",
		CFrame.new(at + Vector3.new(0.1, 1, 1.15)) * CFrame.Angles(math.rad(24), 0, 0),
		Vector3.new(0.3, 1.3, 0.3),
		fur
	)
	egg(tail, "Cat", CFrame.new(at + Vector3.new(0.1, 1.62, 1.4)), Vector3.new(0.34, 0.4, 0.34), light)
	tail.Parent = parent
	CollectionService:AddTag(tail, "Bob")
end

return Jokes
