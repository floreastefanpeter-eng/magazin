--!strict
-- Mersul pe drumul calculat, pentru orice personaj condus de server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout)

local Mover = {}

local ARRIVE = 1.3

-- Intoarce true daca a ajuns, false daca a fost intrerupt sau s-a blocat
function Mover.walk(
	humanoid: Humanoid,
	root: BasePart,
	layout: Layout.Layout,
	to: Layout.Point,
	interrupted: () -> boolean
): boolean
	local from = { x = root.Position.X, z = root.Position.Z }
	for _, point in Layout.route(layout, from, to, math.random) do
		local target = Vector3.new(point.x, root.Position.Y, point.z)
		local budget = 4 + (target - root.Position).Magnitude / 4
		local sinceOrder = math.huge
		while true do
			if interrupted() then
				return false
			end
			local offset = Vector3.new(point.x - root.Position.X, 0, point.z - root.Position.Z)
			if offset.Magnitude < ARRIVE then
				break
			end
			if sinceOrder > 3 then
				humanoid:MoveTo(target) -- Roblox renunta singur dupa 8 secunde, deci repetam
				sinceOrder = 0
			end
			local elapsed = task.wait(0.1)
			sinceOrder += elapsed
			if humanoid.WalkSpeed > 0 then
				budget -= elapsed
			end
			if budget <= 0 then
				return false
			end
		end
	end
	return true
end

function Mover.stop(humanoid: Humanoid, root: BasePart)
	humanoid:MoveTo(root.Position)
end

-- Se intoarce lin cu fata spre un punct
function Mover.face(model: Model, root: BasePart, at: Layout.Point)
	local goal = Vector3.new(at.x, root.Position.Y, at.z)
	if (goal - root.Position).Magnitude < 0.2 then
		return
	end
	for step = 1, 4 do
		if not root.Parent then
			return
		end
		local target = CFrame.lookAt(root.Position, Vector3.new(at.x, root.Position.Y, at.z))
		model:PivotTo(root.CFrame:Lerp(target, step / 4))
		task.wait(0.05)
	end
end

return Mover
