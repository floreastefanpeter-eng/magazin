--!strict
-- Camera, alergatul si tot ce ar putea da de gol un jucator (emote-uri, salt, bule de chat).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local State = require(script.Parent.State)

local Movement = {
	sprintChanged = Signal.new() :: Signal.Signal<boolean>,
}

local player = Players.LocalPlayer
local sprinting = false

local function setSprint(value: boolean)
	local role = State.role.role
	value = value and State.isPlaying() and (role == "thief" or role == "decoy")
	if value ~= sprinting then
		sprinting = value
		Net.request("Sprint", value)
		Movement.sprintChanged.fire(value)
	end
end

function Movement.toggleSprint()
	setSprint(not sprinting)
	if sprinting then
		-- serverul opreste oricum cand se termina energia; repornim butonul
		task.delay(4, function()
			setSprint(false)
		end)
	end
end

local function setZoom(low: number, high: number)
	-- minimul nu are voie sa treaca de maxim nici macar o clipa
	player.CameraMinZoomDistance = 0.5
	player.CameraMaxZoomDistance = high
	player.CameraMinZoomDistance = low
end

local function refreshCamera()
	local role, playing = State.role.role, State.isPlaying()
	if playing and role == "shopkeeper" then
		setZoom(0.5, 0.5)
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	else
		player.CameraMode = Enum.CameraMode.Classic
		-- hotii nu pot intra in first person: corpul s-ar roti dupa camera si i-ar trada
		if playing and (role == "thief" or role == "decoy") then
			setZoom(9, 16)
		else
			setZoom(6, 24)
		end
	end
end

local function refreshCoreGui()
	local keeper = State.isPlaying() and State.role.role == "shopkeeper"
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, keeper)
end

local function followCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local camera = workspace.CurrentCamera
	if humanoid and humanoid:IsA("Humanoid") and camera and player.Character == character then
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid
	end
end

function Movement.init()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	refreshCoreGui()

	local lastRole = ""
	local function refresh()
		local signature = `{State.role.role}/{State.isPlaying()}`
		if signature ~= lastRole then
			lastRole = signature
			refreshCamera()
			refreshCoreGui()
			setSprint(false)
		end
	end
	State.roleChanged.connect(refresh)
	State.roundChanged.connect(refresh)

	player.CharacterAdded:Connect(followCharacter)
	if player.Character then
		task.spawn(followCharacter, player.Character)
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
			setSprint(true)
		elseif RunService:IsStudio() then
			local commands: { [Enum.KeyCode]: string } = {
				[Enum.KeyCode.F6] = "skip",
				[Enum.KeyCode.F7] = "role",
				[Enum.KeyCode.F8] = "sale",
				[Enum.KeyCode.F10] = "blackout",
			}
			local command = commands[input.KeyCode]
			if command then
				Net.request("Cheat", command)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
			setSprint(false)
		end
	end)
end

function Movement.start()
	local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if bubbles then
		bubbles.Enabled = false -- o bula deasupra capului = "sunt jucator!"
	end
	-- SetCore da eroare pana se incarca meniul Roblox, deci incercam de cateva ori
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end

return Movement
