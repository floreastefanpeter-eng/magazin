--!strict
-- Piesele de interfata. Tema: raft de magazin — eticheta galbena, bon de hartie, afisaj de casa.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local ProductModels = require(ReplicatedStorage.Shared.ProductModels)

local Ui = {
	Yellow = Color3.fromRGB(255, 212, 0),
	Ink = Color3.fromRGB(26, 26, 30),
	Paper = Color3.fromRGB(252, 250, 243),
	Red = Color3.fromRGB(214, 48, 49),
	Green = Color3.fromRGB(34, 139, 84),
	Grey = Color3.fromRGB(112, 112, 118),
	Till = Color3.fromRGB(120, 255, 170),
	Fast = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Pop = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Title = Enum.Font.GothamBlack,
	Body = Enum.Font.GothamMedium,
	Mono = Enum.Font.RobotoMono,
}

type Props = { [string]: any }

function Ui.make(class: string, props: Props, children: { Instance }?): any
	local item = Instance.new(class :: any) :: any
	for name, value in props do
		if name ~= "Parent" then
			item[name] = value
		end
	end
	for _, child in children or {} do
		child.Parent = item
	end
	item.Parent = props.Parent
	return item
end

function Ui.corner(radius: number): UICorner
	return Ui.make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Ui.stroke(color: Color3, thickness: number): UIStroke
	return Ui.make("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Ui.padding(x: number, y: number): UIPadding
	return Ui.make("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
	})
end

function Ui.label(props: Props, children: { Instance }?): TextLabel
	local all: Props = {
		BackgroundTransparency = 1,
		Font = Ui.Body,
		TextSize = 16,
		TextColor3 = Ui.Ink,
		TextWrapped = true,
	}
	for name, value in props do
		all[name] = value
	end
	return Ui.make("TextLabel", all, children)
end

-- Ecranul se scaleaza ca un intreg: acelasi desen pe telefon si pe monitor
function Ui.screen(name: string, order: number): ScreenGui
	local scale = Ui.make("UIScale", {})
	local gui: ScreenGui = Ui.make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	}, { scale })
	local function refresh()
		local size = gui.AbsoluteSize
		if size.X > 0 then
			scale.Scale = math.clamp(math.min(size.X / 1180, size.Y / 660), 0.55, 1.5)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	refresh()
	return gui
end

function Ui.tween(item: Instance, info: TweenInfo, goal: Props)
	TweenService:Create(item, info, goal):Play()
end

-- Poza 3D a unui produs: exact modelul de pe raft, vazut de o camera mica
function Ui.productIcon(productId: string, props: Props): (ViewportFrame, Camera)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	local all: Props = {
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(190, 190, 195),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(0.6, -1, 0.9),
	}
	for name, value in props do
		all[name] = value
	end
	local frame: ViewportFrame = Ui.make("ViewportFrame", all)
	ProductModels.place(frame, productId, CFrame.identity, 1)
	camera.Parent = frame
	frame.CurrentCamera = camera
	Ui.orbit(camera, 0)
	return frame, camera
end

-- Pune camera in fata produsului, rasucita cu `angle` radiani
function Ui.orbit(camera: Camera, angle: number)
	local middle = Vector3.new(0, 0.58, 0)
	local eye = CFrame.Angles(0, angle, 0) * Vector3.new(0, 0.75, -2.75)
	camera.CFrame = CFrame.lookAt(middle + eye, middle)
end

function Ui.sound(id: string, volume: number, pitch: number?)
	local sound: Sound = Ui.make("Sound", {
		SoundId = id,
		Volume = volume,
		PlaybackSpeed = pitch or 1,
		Parent = SoundService,
	})
	sound:Play()
	task.delay(4, function()
		sound:Destroy()
	end)
end

function Ui.button(props: Props, onPress: () -> ()): TextButton
	local all: Props = {
		AutoButtonColor = true,
		BackgroundColor3 = Ui.Yellow,
		BorderSizePixel = 0,
		Font = Ui.Title,
		TextSize = 18,
		TextColor3 = Ui.Ink,
	}
	for name, value in props do
		all[name] = value
	end
	local scale = Ui.make("UIScale", {})
	local button: TextButton = Ui.make("TextButton", all, { scale, Ui.corner(8) })
	button.Activated:Connect(function()
		scale.Scale = 0.92
		Ui.tween(scale, Ui.Pop, { Scale = 1 })
		onPress()
	end)
	return button
end

-- Meniuri care nu stau unul peste altul: deschizi unul, se inchid celelalte
local menus: { GuiObject } = {}
function Ui.toggleMenu(panel: GuiObject)
	if not table.find(menus, panel) then
		table.insert(menus, panel)
	end
	local opening = not panel.Visible
	for _, other in menus do
		other.Visible = false
	end
	panel.Visible = opening
end

return Ui
