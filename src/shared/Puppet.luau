--!strict
-- Misca un personaj fix piesa cu piesa, dupa unghiurile dintr-un emote.
-- Calculam singuri unde ajunge fiecare membru, deci arata la fel pe scena si in meniu.

local Emotes = require("./Emotes")

type Link = { name: string, parent: BasePart, child: BasePart, before: CFrame, after: CFrame }
export type Puppet = {
	model: Model,
	pose: (base: CFrame, emote: Emotes.Emote, t: number) -> (),
}

local Puppet = {}

-- Citeste incheieturile si le scoate: de aici inainte noi asezam piesele
function Puppet.new(model: Model): Puppet
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local pending: { Link } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("Weld") then
			local joint = item :: JointInstance
			local parent, child = joint.Part0, joint.Part1
			if parent and child then
				table.insert(pending, {
					name = joint.Name,
					parent = parent,
					child = child,
					before = joint.C0,
					after = joint.C1:Inverse(),
				})
			end
		elseif item:IsA("AnimationConstraint") then
			local from, to = item.Attachment0, item.Attachment1
			if from and to then
				table.insert(pending, {
					name = item.Name,
					parent = from.Parent :: BasePart,
					child = to.Parent :: BasePart,
					before = from.CFrame,
					after = to.CFrame:Inverse(),
				})
			end
		end
	end

	-- de la trunchi spre maini: fiecare piesa dupa cea de care tine
	local links: { Link } = {}
	local reached: { [BasePart]: boolean } = { [root] = true }
	local progress = true
	while progress do
		progress = false
		for index = #pending, 1, -1 do
			local link = pending[index]
			if reached[link.parent] and not reached[link.child] then
				reached[link.child] = true
				table.insert(links, link)
				table.remove(pending, index)
				progress = true
			end
		end
	end

	for _, item in model:GetDescendants() do
		if
			item:IsA("JointInstance")
			or item:IsA("AnimationConstraint")
			or item:IsA("BallSocketConstraint")
		then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
		end
	end

	return {
		model = model,
		pose = function(base: CFrame, emote: Emotes.Emote, t: number)
			local pose = emote.pose(t)
			local frames: { [BasePart]: CFrame } = {}
			local frame = base
				* CFrame.new(pose.shift or 0, pose.lift or 0, 0)
				* CFrame.Angles(math.rad(pose.flip or 0), math.rad(pose.spin or 0), 0)
			frames[root] = frame
			root.CFrame = frame
			for _, link in links do
				local at = frames[link.parent] * link.before
				local angles = pose.joints[link.name]
				if angles then
					at *= CFrame.Angles(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
				end
				at *= link.after
				frames[link.child] = at
				link.child.CFrame = at
			end
		end,
	}
end

return Puppet
