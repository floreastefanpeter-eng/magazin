--!strict
-- Animatia: mersul standard Roblox + gesturi facute din incheieturi, fara animatii incarcate.
-- Ruleaza DOAR pe server si la fel pentru toti. Daca jucatorii s-ar anima singuri pe
-- calculatorul lor, miscarile lor ar arata usor altfel decat ale NPC-urilor.

local TweenService = game:GetService("TweenService")

export type Gesture = "reach" | "stash" | "swing"
type Joint = { target: any, property: string, rest: CFrame }
type Pose = { [string]: { number } } -- grade: { x, y }

export type Handle = {
	update: (speed: number) -> (),
	gesture: (gesture: Gesture, seconds: number) -> (),
	hold: (holding: boolean) -> (),
	stop: () -> (),
}

local IDLE_ID = "rbxassetid://507766388"
local WALK_ID = "rbxassetid://507777826"
local RUN_ID = "rbxassetid://507767714"

local REACH: Pose = { RightShoulder = { 95, 0 }, RightElbow = { 12, 0 } }
local STASH_A: Pose = {
	RightShoulder = { 38, 38 },
	RightElbow = { 95, 0 },
	LeftShoulder = { 30, 0 },
	Waist = { -14, 0 },
	Neck = { -16, 0 },
}
local STASH_B: Pose = {
	RightShoulder = { 24, 46 },
	RightElbow = { 112, 0 },
	LeftShoulder = { 34, 0 },
	Waist = { -18, 0 },
	Neck = { -12, 0 },
}
local HOLD: Pose = { RightShoulder = { 78, 0 }, RightElbow = { 8, 0 } }
local SWING_UP: Pose = { RightShoulder = { 150, 0 }, RightElbow = { 30, 0 } }
local SWING_DOWN: Pose = { RightShoulder = { 45, 25 }, RightElbow = { 5, 0 } }

local Poses = {}

local function findJoints(model: Model): { [string]: Joint }
	local joints: { [string]: Joint } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") then
			joints[item.Name] = { target = item, property = "C0", rest = item.C0 }
		elseif item:IsA("AnimationConstraint") then
			-- corpurile Roblox mai noi folosesc constrangeri in loc de Motor6D
			local attachment = item.Attachment0
			if attachment then
				joints[item.Name] = { target = attachment, property = "CFrame", rest = attachment.CFrame }
			end
		end
	end
	return joints
end

function Poses.attach(model: Model): Handle
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local function load(id: string, priority: Enum.AnimationPriority): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local track = (animator :: Animator):LoadAnimation(animation)
		track.Priority = priority
		track.Looped = true
		return track
	end
	local idle = load(IDLE_ID, Enum.AnimationPriority.Core)
	local walk = load(WALK_ID, Enum.AnimationPriority.Movement)
	local run = load(RUN_ID, Enum.AnimationPriority.Movement)
	idle:Play()

	local joints = findJoints(model)
	local current: "idle" | "walk" | "run" = "idle"
	local token = 0
	local holding = false
	local stopped = false

	local function apply(pose: Pose, seconds: number)
		local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		for name, joint in joints do
			local angles = pose[name]
			local goal = joint.rest
			if angles then
				goal *= CFrame.Angles(0, math.rad(angles[2]), 0) * CFrame.Angles(math.rad(angles[1]), 0, 0)
			end
			if joint.target[joint.property] ~= goal then
				TweenService:Create(joint.target, info, { [joint.property] = goal }):Play()
			end
		end
	end
	local function rest(seconds: number)
		apply(if holding then HOLD else {}, seconds)
	end

	return {
		update = function(speed: number)
			local wanted: "idle" | "walk" | "run" = if speed < 0.6
				then "idle"
				elseif speed < 11 then "walk"
				else "run"
			if wanted ~= current then
				current = wanted
				walk:Stop(0.15)
				run:Stop(0.15)
				if wanted == "walk" then
					walk:Play(0.15)
				elseif wanted == "run" then
					run:Play(0.15)
				end
			end
			if wanted == "walk" then
				walk:AdjustSpeed(speed / 7)
			elseif wanted == "run" then
				run:AdjustSpeed(speed / 14)
			end
		end,
		gesture = function(gesture: Gesture, seconds: number)
			token += 1
			local mine = token
			task.spawn(function()
				if gesture == "reach" then
					apply(REACH, seconds * 0.4)
					task.wait(seconds * 0.6)
				elseif gesture == "swing" then
					apply(SWING_UP, seconds * 0.25)
					task.wait(seconds * 0.25)
					if token ~= mine or stopped then
						return
					end
					apply(SWING_DOWN, seconds * 0.2)
					task.wait(seconds * 0.4)
				else
					local finish = os.clock() + seconds - 0.25
					local first = true
					while os.clock() < finish and token == mine and not stopped do
						apply(if first then STASH_A else STASH_B, 0.22)
						first = not first
						task.wait(0.25)
					end
				end
				if token == mine and not stopped then
					rest(0.25)
				end
			end)
		end,
		hold = function(value: boolean)
			holding = value
			token += 1
			rest(0.15)
		end,
		stop = function()
			stopped = true
			token += 1
			idle:Stop(0)
			walk:Stop(0)
			run:Stop(0)
		end,
	}
end

return Poses
