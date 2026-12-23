--!strict
-- Misca decorul: ce are eticheta "Spin" se roteste, ce are "Bob" pluteste. Doar pe client.

local CollectionService = game:GetService("CollectionService")

local Toys = {}

local REACH = 130 -- ce e mai departe de atat sta pe loc

type Toy = { model: Model, home: CFrame, phase: number }

local function track(tag: string): { [Instance]: Toy }
	local toys: { [Instance]: Toy } = {}
	local count = 0
	local function add(item: Instance)
		if not item:IsA("Model") then
			return
		end
		task.wait(1.5) -- piesele pot ajunge dupa model; altfel unele ar ramane pe loc
		if item:IsDescendantOf(workspace) then
			count += 1
			toys[item] = { model = item, home = item:GetPivot(), phase = count * 0.7 }
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(item)
		toys[item] = nil
	end)
	for _, item in CollectionService:GetTagged(tag) do
		task.spawn(add, item)
	end
	return toys
end

function Toys.start()
	local spinning, bobbing = track("Spin"), track("Bob")
	while true do
		task.wait(1 / 30)
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		local now = os.clock()
		for _, toy in spinning do
			if (toy.home.Position - eye).Magnitude < REACH then
				toy.model:PivotTo(toy.home * CFrame.Angles(0, now * 0.7 + toy.phase, 0))
			end
		end
		for _, toy in bobbing do
			if (toy.home.Position - eye).Magnitude < REACH then
				local lift = math.sin(now * 1.4 + toy.phase) * 0.25
				toy.model:PivotTo(toy.home * CFrame.new(0, lift, 0) * CFrame.Angles(0, 0, lift * 0.25))
			end
		end
	end
end

return Toys
