-- Un Roblox de jucarie: atat cat sa ruleze TOT codul serverului si al clientului fara Studio.
-- Timpul e virtual, deci o runda de 5 minute se simuleaza in cateva secunde.
-- Nu simuleaza fizica: personajele merg drept spre MoveTo, cu WalkSpeed.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

-- Citit totul de la inceput: in Lune citirea de fisiere cedeaza firul de executie,
-- ceea ce ar strica planificatorul nostru cu timp virtual.
local sources, listings = {}, {}
for _, folder in { "src/shared", "src/server/Systems", "src/client/Controllers" } do
	listings[folder] = fs.readDir(folder)
	table.sort(listings[folder])
	for _, file in listings[folder] do
		sources[folder .. "/" .. file] = fs.readFile(folder .. "/" .. file)
	end
end
for _, path in { "src/server/init.server.luau", "src/client/init.client.luau" } do
	sources[path] = fs.readFile(path)
end

local Mock = {}

function Mock.new(options)
	local world = { time = 0, errors = {}, warnings = {}, sent = {}, isServer = true, isStudio = false }
	local queue, sequence = {}, 0
	local ENV = {}

	-- planificator --------------------------------------------------------
	local function fail(message)
		table.insert(world.errors, `t={string.format("%.1f", world.time)} {message}`)
	end
	local function resume(thread, ...)
		coroutine.resume(thread, ...)
	end
	local function newThread(target)
		return coroutine.create(function(...)
			xpcall(target, function(message)
				fail(tostring(message) .. "\n" .. debug.traceback())
			end, ...)
		end)
	end
	local function schedule(at, thread, args)
		sequence += 1
		local item = { at = at, order = sequence, thread = thread, args = args }
		-- inserare in heap binar
		local i = #queue + 1
		queue[i] = item
		while i > 1 do
			local parent = i // 2
			local p = queue[parent]
			if p.at < item.at or (p.at == item.at and p.order < item.order) then
				break
			end
			queue[i], queue[parent] = p, item
			i = parent
		end
	end
	local function pop()
		local top, last = queue[1], table.remove(queue)
		if #queue > 0 then
			queue[1] = last
			local i = 1
			while true do
				local best = i
				for _, child in { i * 2, i * 2 + 1 } do
					local a, b = queue[child], queue[best]
					if a and (a.at < b.at or (a.at == b.at and a.order < b.order)) then
						best = child
					end
				end
				if best == i then
					break
				end
				queue[i], queue[best] = queue[best], queue[i]
				i = best
			end
		end
		return top
	end
	local task = {}
	function task.spawn(target, ...)
		local thread = if type(target) == "thread" then target else newThread(target)
		resume(thread, ...)
		return thread
	end
	function task.delay(seconds, target, ...)
		local thread = newThread(target)
		schedule(world.time + math.max(seconds, 1 / 60), thread, table.pack(...))
		return thread
	end
	function task.defer(target, ...)
		return task.delay(0, target, ...)
	end
	function task.wait(seconds)
		local started = world.time
		schedule(world.time + math.max(seconds or 0, 1 / 60), coroutine.running(), table.pack())
		coroutine.yield()
		return world.time - started
	end

	-- semnale -------------------------------------------------------------
	local function newSignal()
		local handlers = {}
		local signal = {}
		function signal.Connect(_, handler)
			table.insert(handlers, handler)
			return {
				Disconnect = function()
					local index = table.find(handlers, handler)
					if index then
						table.remove(handlers, index)
					end
				end,
			}
		end
		function signal.Fire(_, ...)
			for _, handler in table.clone(handlers) do
				task.spawn(handler, ...)
			end
		end
		return signal
	end

	-- instante ------------------------------------------------------------
	local PARENTS = {
		Part = "BasePart",
		MeshPart = "BasePart",
		SpawnLocation = "BasePart",
		LocalScript = "LuaSourceContainer",
		Script = "LuaSourceContainer",
		ModuleScript = "LuaSourceContainer",
		Shirt = "Clothing",
		Pants = "Clothing",
		Motor6D = "JointInstance",
		Weld = "JointInstance",
	}
	local EVENTS = {
		ChildAdded = true,
		ChildRemoved = true,
		Destroying = true,
		RenderStepped = true,
		Died = true,
		Triggered = true,
		Activated = true,
		OnServerEvent = true,
		OnClientEvent = true,
		PlayerAdded = true,
		PlayerRemoving = true,
		CharacterAdded = true,
		InputBegan = true,
		InputEnded = true,
		LastInputTypeChanged = true,
	}
	local methods = {}
	local meta = {}
	local tagged, tagAdded, tagRemoved = {}, {}, {}

	local function create(class, props)
		local data = {
			ClassName = class,
			Name = class,
			children = {},
			attributes = {},
			tags = {},
			signals = {},
			changed = {},
			props = props or {},
		}
		return setmetatable({ _ = data }, meta)
	end
	world.create = create
	local DEFAULTS = {
		BasePart = {
			Transparency = 0,
			CanCollide = true,
			CanQuery = true,
			Anchored = false,
			AssemblyMass = 12,
			CastShadow = true,
		},
		Humanoid = { WalkSpeed = 16, HipHeight = 2, PlatformStand = false, Health = 100 },
		Sound = { IsPlaying = false },
		Weld = { C0 = CFrame.new(), C1 = CFrame.new() },
		Motor6D = { C0 = CFrame.new(), C1 = CFrame.new() },
		GuiObject = {},
	}
	meta.__index = function(self, key)
		local data = rawget(self, "_")
		if key == "ClassName" or key == "Name" then
			return data[key]
		elseif key == "Parent" then
			return data.Parent
		elseif methods[key] then
			return methods[key]
		elseif EVENTS[key] then
			data.signals[key] = data.signals[key] or newSignal()
			return data.signals[key]
		end
		local value = data.props[key]
		if value ~= nil then
			return value
		end
		if PARENTS[data.ClassName] == "BasePart" then
			if key == "Position" then
				return self.CFrame.Position
			elseif key == "CFrame" then
				return CFrame.new()
			elseif key == "AssemblyLinearVelocity" or key == "AssemblyAngularVelocity" then
				return Vector3.zero
			end
			value = DEFAULTS.BasePart[key]
		elseif DEFAULTS[data.ClassName] then
			value = DEFAULTS[data.ClassName][key]
		end
		if value ~= nil then
			return value
		end
		for _, child in data.children do
			if child.Name == key then
				return child
			end
		end
		if
			key == "Character"
			or key == "Adornee"
			or key == "PrimaryPart"
			or key == "Attachment0"
			or key == "Part0"
			or key == "Part1"
		then
			return nil
		end
		if key == "AbsoluteSize" then
			return roblox.Vector2.new(1180, 660)
		end
		error(`{key} nu exista pe {data.ClassName} "{data.Name}"`, 2)
	end
	local function setParent(self, parent)
		local data = self._
		local old = data.Parent
		if old == parent then
			return
		end
		if data.destroyed and parent then
			error("Parent blocat: instanta a fost distrusa", 3)
		end
		if old then
			local index = table.find(old._.children, self)
			if index then
				table.remove(old._.children, index)
			end
			data.Parent = nil
			old.ChildRemoved:Fire(self)
		end
		data.Parent = parent
		if parent then
			table.insert(parent._.children, self)
			parent.ChildAdded:Fire(self)
			-- etichetele se anunta cand ajunge in joc
			local top = parent
			while top.Parent do
				top = top.Parent
			end
			if top == world.game then
				local function announce(item)
					for tag in item._.tags do
						if not tagged[tag] or not tagged[tag][item] then
							tagged[tag] = tagged[tag] or {}
							tagged[tag][item] = true
							if tagAdded[tag] then
								tagAdded[tag]:Fire(item)
							end
						end
					end
					for _, child in item._.children do
						announce(child)
					end
				end
				announce(self)
			end
		end
	end
	meta.__newindex = function(self, key, value)
		local data = rawget(self, "_")
		if key == "Name" then
			data.Name = value
		elseif key == "Parent" then
			setParent(self, value)
		elseif key == "Position" and PARENTS[data.ClassName] == "BasePart" then
			data.props.CFrame = CFrame.new(value) * (self.CFrame - self.CFrame.Position)
		elseif key == "Playing" then
			data.props.IsPlaying = value
		elseif key == "Character" then
			data.props.Character = value
			if value then
				self.CharacterAdded:Fire(value)
			end
		else
			data.props[key] = value
			world.boxesStale = world.boxesStale or key == "CanQuery"
		end
		if data.changed[key] then
			data.changed[key]:Fire()
		end
	end
	meta.__tostring = function(self)
		return self._.Name
	end

	function methods.IsA(self, class)
		local mine = self.ClassName
		if mine == class or class == "Instance" or PARENTS[mine] == class then
			return true
		end
		return false
	end
	function methods.GetChildren(self)
		return table.clone(self._.children)
	end
	function methods.GetDescendants(self)
		local result = {}
		local function walk(item)
			for _, child in item._.children do
				table.insert(result, child)
				walk(child)
			end
		end
		walk(self)
		return result
	end
	function methods.FindFirstChild(self, name)
		for _, child in self._.children do
			if child.Name == name then
				return child
			end
		end
		return nil
	end
	function methods.WaitForChild(self, name, timeout)
		local finish = world.time + (timeout or 5)
		while true do
			local found = self:FindFirstChild(name)
			if found then
				return found
			end
			if world.time >= finish then
				if timeout then
					return nil
				end
				error(`WaitForChild: {name} lipseste din {self.Name}`, 2)
			end
			task.wait(0.1)
		end
	end
	function methods.FindFirstChildOfClass(self, class)
		for _, child in self._.children do
			if child.ClassName == class then
				return child
			end
		end
		return nil
	end
	function methods.IsDescendantOf(self, other)
		local item = self.Parent
		while item do
			if item == other then
				return true
			end
			item = item.Parent
		end
		return false
	end
	function methods.ClearAllChildren(self)
		for _, child in self:GetChildren() do
			child:Destroy()
		end
	end
	function methods.Destroy(self)
		if self._.destroyed then
			return
		end
		self.Destroying:Fire()
		for _, child in self:GetChildren() do
			child:Destroy()
		end
		self.Parent = nil
		self._.destroyed = true
		for tag in self._.tags do
			if tagged[tag] then
				tagged[tag][self] = nil
				if tagRemoved[tag] then
					tagRemoved[tag]:Fire(self)
				end
			end
		end
	end
	function methods.Clone(self)
		local map = {}
		local function copy(item)
			local twin = create(item.ClassName, table.clone(item._.props))
			twin.Name = item.Name
			twin._.attributes = table.clone(item._.attributes)
			map[item] = twin
			for _, child in item._.children do
				copy(child).Parent = twin
			end
			return twin
		end
		local result = copy(self)
		for _, twin in map do
			for key, value in twin._.props do
				if type(value) == "table" and map[value] then
					twin._.props[key] = map[value] -- Part0/Part1 arata spre piesele din copie
				end
			end
		end
		return result
	end
	function methods.SetAttribute(self, name, value)
		self._.attributes[name] = value
		if self._.changed["@" .. name] then
			self._.changed["@" .. name]:Fire()
		end
	end
	function methods.GetAttribute(self, name)
		return self._.attributes[name]
	end
	function methods.GetPropertyChangedSignal(self, name)
		self._.changed[name] = self._.changed[name] or newSignal()
		return self._.changed[name]
	end
	function methods.GetAttributeChangedSignal(self, name)
		self._.changed["@" .. name] = self._.changed["@" .. name] or newSignal()
		return self._.changed["@" .. name]
	end
	function methods.GetPivot(self)
		return self._.props.WorldPivot
	end
	-- fizica de jucarie
	function methods.PivotTo(self, cframe)
		local root = self:FindFirstChild("HumanoidRootPart")
		if root then
			root.CFrame = cframe
		else
			self._.props.WorldPivot = cframe
		end
	end
	function methods.SetNetworkOwner(self, owner)
		if not self:IsDescendantOf(world.workspace) then
			error("SetNetworkOwner pe o piesa din afara workspace-ului", 2)
		end
		self._.owner = owner
	end
	function methods.ApplyImpulse() end
	function methods.ApplyAngularImpulse() end
	function methods.MoveTo(self, target)
		self._.target = target
	end
	function methods.ChangeState() end
	function methods.EquipTool(self, tool)
		tool.Parent = self.Parent
	end
	function methods.LoadAnimation(self, animation)
		return create("AnimationTrack", { Animation = animation })
	end
	for _, name in { "Play", "Stop", "AdjustSpeed" } do
		methods[name] = function(self)
			if self.ClassName == "Sound" then
				self._.props.IsPlaying = name == "Play"
			end
		end
	end
	-- mesaje
	function methods.FireClient(self, player, ...)
		table.insert(
			world.sent,
			{ name = self.Name, player = player, args = table.pack(...), time = world.time }
		)
		if world.onSend then
			world.onSend(self.Name, player, ...)
		end
	end
	function methods.FireAllClients(self, ...)
		for _, player in world.players:GetPlayers() do
			self:FireClient(player, ...)
		end
	end
	function methods.FireServer(self, ...)
		if world.onRequest then
			world.onRequest(self.Name, ...)
		end
	end
	-- raza contra cutii drepte
	function methods.Raycast(_, origin, direction, params)
		local boxes = world.boxes(params.FilterDescendantsInstances[1])
		local o = { origin.X, origin.Y, origin.Z }
		local d = { direction.X, direction.Y, direction.Z }
		for _, box in boxes do
			local low, high = 0, 1
			for axis = 1, 3 do
				if math.abs(d[axis]) < 1e-9 then
					if o[axis] < box[axis] or o[axis] > box[axis + 3] then
						low, high = 1, 0
						break
					end
				else
					local a, b = (box[axis] - o[axis]) / d[axis], (box[axis + 3] - o[axis]) / d[axis]
					low, high = math.max(low, math.min(a, b)), math.min(high, math.max(a, b))
				end
			end
			if low < high then
				return { Distance = low }
			end
		end
		return nil
	end
	local boxCache, boxModel, boxCount = {}, nil, -1
	function world.boxes(model)
		if world.boxesStale or boxModel ~= model or boxCount ~= #model._.children then
			world.boxesStale = false
			boxModel, boxCount, boxCache = model, #model._.children, {}
			for _, item in model:GetChildren() do
				if item:IsA("BasePart") and item.CanQuery then
					local p, s = item.Position, item.Size / 2
					table.insert(
						boxCache,
						{ p.X - s.X, p.Y - s.Y, p.Z - s.Z, p.X + s.X, p.Y + s.Y, p.Z + s.Z }
					)
				end
			end
		end
		return boxCache
	end

	-- servicii ------------------------------------------------------------
	local game = create("DataModel", { JobId = "test" })
	world.game = game
	local services = {}
	local function service(name, extra)
		local item = create(name)
		item.Name = name
		for key, value in extra or {} do
			rawset(item, key, value)
		end
		item.Parent = game
		services[name] = item
		return item
	end
	world.workspace = service("Workspace", {
		GetServerTimeNow = function()
			return 1000 + world.time
		end,
	})
	world.workspace.CurrentCamera = create("Camera", { CFrame = CFrame.new() })
	rawset(game, "GetService", function(_, name)
		return services[name] or service(name)
	end)
	rawset(game, "BindToClose", function(_, handler)
		world.onClose = handler
	end)

	local roster = {}
	-- Proportiile corpului R15 cu blocuri: centrul si marimea fiecarei piese, fata de trunchi
	local LIMBS = {
		HumanoidRootPart = { { 0, 0, 0 }, { 2, 2, 1 } },
		LowerTorso = { { 0, -0.8, 0 }, { 2, 0.4, 1 } },
		UpperTorso = { { 0, 0.2, 0 }, { 2, 1.6, 1 } },
		Head = { { 0, 1.6, 0 }, { 1.2, 1.2, 1.2 } },
	}
	local JOINTS = {
		Root = { "HumanoidRootPart", "LowerTorso", { 0, -1, 0 } },
		Waist = { "LowerTorso", "UpperTorso", { 0, -0.6, 0 } },
		Neck = { "UpperTorso", "Head", { 0, 1, 0 } },
	}
	for name, side in { Right = 1, Left = -1 } do
		LIMBS[name .. "UpperArm"] = { { side * 1.5, 0.37, 0 }, { 1, 1.17, 1 } }
		LIMBS[name .. "LowerArm"] = { { side * 1.5, -0.35, 0 }, { 1, 1.05, 1 } }
		LIMBS[name .. "Hand"] = { { side * 1.5, -0.95, 0 }, { 1, 0.3, 1 } }
		LIMBS[name .. "UpperLeg"] = { { side * 0.5, -1.35, 0 }, { 1, 1.2, 1 } }
		LIMBS[name .. "LowerLeg"] = { { side * 0.5, -2.1, 0 }, { 1, 1.2, 1 } }
		LIMBS[name .. "Foot"] = { { side * 0.5, -2.85, 0 }, { 1, 0.3, 1 } }
		JOINTS[name .. "Shoulder"] = { "UpperTorso", name .. "UpperArm", { side * 1, 0.76, 0 } }
		JOINTS[name .. "Elbow"] = { name .. "UpperArm", name .. "LowerArm", { side * 1.5, 0, 0 } }
		JOINTS[name .. "Wrist"] = { name .. "LowerArm", name .. "Hand", { side * 1.5, -0.85, 0 } }
		JOINTS[name .. "Hip"] = { "LowerTorso", name .. "UpperLeg", { side * 0.5, -1, 0 } }
		JOINTS[name .. "Knee"] = { name .. "UpperLeg", name .. "LowerLeg", { side * 0.5, -1.7, 0 } }
		JOINTS[name .. "Ankle"] = { name .. "LowerLeg", name .. "Foot", { side * 0.5, -2.7, 0 } }
	end
	local function buildRig()
		local model = create("Model")
		for name, limb in LIMBS do
			local item = create("MeshPart", {
				Size = Vector3.new(limb[2][1], limb[2][2], limb[2][3]),
				CFrame = CFrame.new(limb[1][1], limb[1][2], limb[1][3]),
			})
			item.Name = name
			item.Parent = model
		end
		for name, link in JOINTS do
			local parent, child = LIMBS[link[1]][1], LIMBS[link[2]][1]
			local at = link[3]
			local joint = create("Motor6D", {
				C0 = CFrame.new(at[1] - parent[1], at[2] - parent[2], at[3] - parent[3]),
				C1 = CFrame.new(at[1] - child[1], at[2] - child[2], at[3] - child[3]),
			})
			joint.Name = name
			joint.Part0 = model[link[1]]
			joint.Part1 = model[link[2]]
			joint.Parent = model[link[2]]
		end
		create("BodyColors").Parent = model
		create("LocalScript").Parent = model
		create("Humanoid").Parent = model
		return model
	end
	world.players = service("Players", {
		GetPlayers = function()
			return table.clone(roster)
		end,
		CreateHumanoidModelFromDescriptionAsync = function()
			task.wait(0.3)
			return buildRig()
		end,
	})
	function world.join(name, id)
		local player = create("Player", { UserId = id, DisplayName = name })
		player.Name = name
		create("PlayerGui").Parent = player
		create("Backpack").Parent = player
		rawset(player, "LoadCharacterAsync", function(self)
			task.wait(0.2)
			if not self.Parent then
				error("jucatorul a plecat")
			end
			if self.Character then
				self.Character:Destroy()
			end
			local rig = buildRig()
			rig.Name = self.Name
			rig.HumanoidRootPart.CFrame = CFrame.new(0, 3, -260)
			rig.Parent = world.workspace
			self.Character = rig
		end)
		player.Parent = world.players
		table.insert(roster, player)
		world.players.PlayerAdded:Fire(player)
		return player
	end
	function world.leave(player)
		world.players.PlayerRemoving:Fire(player)
		table.remove(roster, table.find(roster, player))
		if player.Character then
			player.Character:Destroy()
		end
		player.Parent = nil
	end

	service("RunService", {
		IsServer = function()
			return world.isServer
		end,
		IsStudio = function()
			return world.isStudio
		end,
	})
	service("CollectionService", {
		AddTag = function(_, item, tag)
			item._.tags[tag] = true
		end,
		GetTagged = function(_, tag)
			local result = {}
			for item in tagged[tag] or {} do
				table.insert(result, item)
			end
			return result
		end,
		GetInstanceRemovedSignal = function(_, tag)
			tagRemoved[tag] = tagRemoved[tag] or newSignal()
			return tagRemoved[tag]
		end,
		GetInstanceAddedSignal = function(_, tag)
			tagAdded[tag] = tagAdded[tag] or newSignal()
			return tagAdded[tag]
		end,
	})
	service(
		"PhysicsService",
		{ RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end }
	)
	service("TweenService", {
		Create = function(_, item, info, goal)
			return {
				Play = function()
					for key, value in goal do
						item[key] = value
					end
				end,
			}
		end,
	})
	world.saved = {}
	world.dataFails = options and options.dataFails or false
	service("UserService", {
		GetUserInfosByUserIdsAsync = function(_, ids)
			task.wait(0.1)
			local infos = {}
			for _, id in ids do
				table.insert(infos, { Id = id, DisplayName = `Jucator{id}`, Username = `jucator{id}` })
			end
			return infos
		end,
	})
	world.ordered = {}
	service("DataStoreService", {
		GetOrderedDataStore = function(_, name)
			local data = world.ordered[name] or {}
			world.ordered[name] = data
			local function work()
				task.wait(0.1)
				if world.dataFails then
					error("OrderedDataStore picat (test)")
				end
			end
			return {
				IncrementAsync = function(_, key, amount)
					work()
					data[key] = (data[key] or 0) + amount
					return data[key]
				end,
				GetAsync = function(_, key)
					work()
					return data[key]
				end,
				GetSortedAsync = function(_, ascending, size)
					work()
					assert(ascending == false and size <= 100)
					local rows = {}
					for key, value in data do
						table.insert(rows, { key = key, value = value })
					end
					table.sort(rows, function(a, b)
						return a.value > b.value
					end)
					return {
						GetCurrentPage = function()
							return table.move(rows, 1, math.min(#rows, size), 1, {})
						end,
					}
				end,
			}
		end,
		GetDataStore = function()
			return {
				UpdateAsync = function(_, key, transform)
					task.wait(0.1)
					if world.dataFails then
						error("DataStore picat (test)")
					end
					local value = transform(world.saved[key])
					if value ~= nil then
						world.saved[key] = value
					end
				end,
			}
		end,
	})
	service("Debris", {
		AddItem = function(_, item, seconds)
			task.delay(seconds, function()
				item:Destroy()
			end)
		end,
	})
	service("StarterGui", { SetCoreGuiEnabled = function() end, SetCore = function() end })
	service("UserInputService").TouchEnabled = false
	rawset(services.UserInputService, "GetLastInputType", function()
		return world.lastInput or { Name = "Keyboard" }
	end)
	service("GuiService")
	world.analytics = {}
	local function log(kind)
		return function(_, player, ...)
			table.insert(world.analytics, { kind = kind, player = player, args = { ... } })
		end
	end
	service("AnalyticsService", {
		LogOnboardingFunnelStepEvent = log("step"),
		LogCustomEvent = log("event"),
		LogEconomyEvent = log("coins"),
	})
	world.badges = {}
	service("BadgeService", {
		UserHasBadgeAsync = function(_, user, id)
			return world.badges[`{user}/{id}`] == true
		end,
		AwardBadgeAsync = function(_, user, id)
			world.badges[`{user}/{id}`] = true
		end,
	})
	service("LocalizationService").RobloxLocaleId = "ro-ro"
	service("Lighting")
	services.Lighting.Ambient = roblox.Color3.new()
	services.Lighting.OutdoorAmbient = roblox.Color3.new()
	services.Lighting.Brightness = 2
	service("TextChatService")
	service("SoundService")
	local replicated = service("ReplicatedStorage")

	-- incarcarea codului ---------------------------------------------------
	local cache = {}
	local function moduleFor(path, name)
		local item = create("ModuleScript")
		item.Name = name
		item._.path = path
		return item
	end
	local function loadFile(path, scriptInstance)
		if cache[path] then
			return cache[path][1]
		end
		local env = table.clone(ENV)
		env.script = scriptInstance
		env.require = function(target)
			if type(target) == "string" then
				local folder = string.match(path, "^(.*)/[^/]+$")
				return loadFile(folder .. "/" .. string.sub(target, 3) .. ".luau", nil)
			end
			return loadFile(target._.path, target)
		end
		local chunk = luau.load(sources[path], { debugName = path, environment = env, injectGlobals = true })
		cache[path] = { nil }
		local result = chunk()
		cache[path] = { result }
		return result
	end
	world.load = loadFile

	local function folderOf(path, name, parent)
		local folder = create("Folder")
		folder.Name = name
		for _, file in listings[path] do
			local module = string.match(file, "^([%w_]+)%.luau$")
			if module then
				moduleFor(path .. "/" .. file, module).Parent = folder
			end
		end
		folder.Parent = parent
		return folder
	end
	folderOf("src/shared", "Shared", replicated)

	function world.startServer()
		local entry = create("Script")
		entry.Name = "Server"
		folderOf("src/server/Systems", "Systems", entry)
		entry.Parent = game
		task.spawn(function()
			loadFile("src/server/init.server.luau", entry)
		end)
	end
	function world.startClient(player)
		rawset(world.players, "LocalPlayer", player)
		local entry = create("LocalScript")
		entry.Name = "Client"
		folderOf("src/client/Controllers", "Controllers", entry)
		entry.Parent = game
		task.spawn(function()
			loadFile("src/client/init.client.luau", entry)
		end)
	end

	-- timpul ---------------------------------------------------------------
	local lastPhysics = 0
	local function physics(elapsed)
		for _, model in world.workspace._.children do
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local root = humanoid and model:FindFirstChild("HumanoidRootPart")
			local target = humanoid and humanoid._.target
			if root then
				local velocity = Vector3.zero
				if target and humanoid.WalkSpeed > 0 and not humanoid.PlatformStand then
					local offset = (target - root.Position) * Vector3.new(1, 0, 1)
					if offset.Magnitude > 0.05 then
						local stride = math.min(offset.Magnitude, humanoid.WalkSpeed * elapsed)
						velocity = offset.Unit * humanoid.WalkSpeed
						local position = root.Position + offset.Unit * stride
						root.CFrame = CFrame.lookAt(position, position + offset)
						if world.onMove then
							world.onMove(model, position)
						end
					else
						humanoid._.target = nil
					end
				end
				root._.props.AssemblyLinearVelocity = velocity
			end
		end
	end
	function world.run(seconds, until_)
		local finish = world.time + seconds
		while world.time < finish do
			local nextPhysics = lastPhysics + 0.05
			if queue[1] and queue[1].at <= nextPhysics then
				local item = pop()
				world.time = math.max(world.time, item.at)
				if coroutine.status(item.thread) == "suspended" then
					resume(item.thread, table.unpack(item.args, 1, item.args.n))
				end
			else
				world.time = nextPhysics
				lastPhysics = nextPhysics
				physics(0.05)
				services.RunService.RenderStepped:Fire(0.05)
				if until_ and until_() then
					return true
				end
			end
		end
		return false
	end

	-- mediul in care ruleaza codul jocului ----------------------------------
	for _, name in
		{
			"Vector3",
			"Vector2",
			"CFrame",
			"Color3",
			"UDim",
			"UDim2",
			"Enum",
			"NumberSequence",
			"ColorSequence",
			"NumberRange",
		}
	do
		ENV[name] = roblox[name]
	end
	ENV.TweenInfo = {
		new = function(...)
			return table.pack(...)
		end,
	}
	ENV.RaycastParams = {
		new = function()
			return {}
		end,
	}
	ENV.Instance = {
		new = function(class)
			return create(class)
		end,
	}
	ENV.game = game
	ENV.workspace = world.workspace
	ENV.task = task
	ENV.os = {
		clock = function()
			return world.time
		end,
		time = function()
			return 1798000000 + math.floor(world.time)
		end,
	}
	ENV.warn = function(...)
		table.insert(world.warnings, table.concat({ tostring(...) }, " "))
	end
	ENV.typeof = function(value)
		if type(value) == "table" and getmetatable(value) == meta then
			return "Instance"
		end
		return roblox and typeof(value) or type(value)
	end
	world.task = task
	world.Signal = newSignal
	return world
end

return Mock
