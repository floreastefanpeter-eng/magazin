--!strict
-- Piesele de interfata. Tema: sticla. Prin panouri se vede magazinul, iar sticla prinde putin din
-- culoarea hartii (setTint). O singura regula de culoare: galben = butonul pe care il apesi acum.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local ProductModels = require(ReplicatedStorage.Shared.ProductModels)

local Ui = {
	Yellow = Color3.fromRGB(255, 208, 48),
	Ink = Color3.fromRGB(22, 28, 40),
	Soft = Color3.fromRGB(66, 76, 94), -- text secundar, tot usor de citit pe sticla
	White = Color3.new(1, 1, 1),
	Red = Color3.fromRGB(200, 38, 48),
	Green = Color3.fromRGB(18, 124, 74),
	Amber = Color3.fromRGB(158, 88, 0),
	Sky = Color3.fromRGB(96, 160, 232),
	Fast = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Pop = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Title = Enum.Font.GothamBold,
	Body = Enum.Font.GothamMedium,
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

function Ui.stroke(color: Color3, thickness: number, transparency: number?): UIStroke
	return Ui.make("UIStroke", {
		Color = color,
		Thickness = thickness,
		Transparency = transparency or 0,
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

-- Sticla: alb translucid, mai plin sus si mai limpede jos, cu o muchie fina
local GLASS = 0.12
local tint = Ui.Sky
local panes: { [GuiObject]: boolean } = {}

local function glaze(pane: GuiObject)
	pane.BackgroundColor3 = Ui.White:Lerp(tint, 0.1)
end

function Ui.glaze(pane: GuiObject, radius: number)
	pane.BackgroundTransparency = GLASS
	pane.BorderSizePixel = 0
	Ui.corner(radius).Parent = pane
	Ui.stroke(Ui.Ink, 1, 0.84).Parent = pane
	Ui.make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new(0, 0.12),
		Parent = pane,
	})
	panes[pane] = true
	pane.Destroying:Connect(function()
		panes[pane] = nil
	end)
	glaze(pane)
end

function Ui.glass(props: Props, radius: number, children: { Instance }?): Frame
	local pane: Frame = Ui.make("Frame", props, children)
	Ui.glaze(pane, radius)
	return pane
end

-- Toata sticla ia o urma din culoarea magazinului in care esti
function Ui.setTint(color: Color3)
	if color == tint then
		return
	end
	tint = color
	for pane in panes do
		glaze(pane)
	end
end

-- Tasta, desenata mic langa numele butonului. Pe controller arata butonul lui.
type Cap = { label: TextLabel, key: string, pad: string }
local caps: { [TextLabel]: Cap } = {}
local padInHand = false

local function drawCap(cap: Cap)
	local text = if padInHand then cap.pad else cap.key
	cap.label.Text = text
	cap.label.Visible = text ~= ""
	cap.label.Size = UDim2.fromOffset(if #text > 3 then 52 elseif #text > 1 then 36 else 28, 26)
end

function Ui.keycap(key: string, pad: string, props: Props): TextLabel
	local all: Props = {
		BackgroundTransparency = 0.88,
		BackgroundColor3 = Ui.Ink,
		Font = Ui.Title,
		TextSize = 14,
	}
	for name, value in props do
		all[name] = value
	end
	local label = Ui.label(all, { Ui.corner(7) })
	local cap = { label = label, key = key, pad = pad }
	caps[label] = cap
	label.Destroying:Connect(function()
		caps[label] = nil
	end)
	drawCap(cap)
	return label
end

function Ui.usesPad(): boolean
	return padInHand
end

-- Muta selectia controllerului; nil = inapoi la joc. Cu mouse sau degetul nu face nimic.
function Ui.focus(item: GuiObject?)
	if padInHand or item == nil then
		GuiService.SelectedObject = item
	end
end

function Ui.setPad(on: boolean)
	if on == padInHand then
		return
	end
	padInHand = on
	if not on then
		GuiService.SelectedObject = nil
	end
	for _, cap in caps do
		drawCap(cap)
	end
end

-- Puncte pline si goale: cat e in cos, cate incarcaturi are taserul
function Ui.pips(props: Props, size: number): (Frame, (count: number, max: number) -> ())
	local all: Props = { BackgroundTransparency = 1 }
	for name, value in props do
		all[name] = value
	end
	local row: Frame = Ui.make("Frame", all, {
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 5),
		}),
	})
	local dots: { Frame } = {}
	return row,
		function(count: number, max: number)
			for index = #dots + 1, max do
				dots[index] = Ui.make("Frame", {
					Size = UDim2.fromOffset(size, size),
					BorderSizePixel = 0,
					LayoutOrder = index,
					Parent = row,
				}, { Ui.corner(size) })
			end
			for index, dot in dots do
				dot.Visible = index <= max
				dot.BackgroundColor3 = if index <= count then Ui.Yellow else Ui.Ink
				dot.BackgroundTransparency = if index <= count then 0 else 0.84
			end
		end
end

-- Ecranul se scaleaza ca un intreg. Pe telefon nu coboram sub 0.75, altfel textul nu se mai citeste.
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
			scale.Scale = math.clamp(math.min(size.X / 1180, size.Y / 660), 0.75, 1.5)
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
	local button: TextButton = Ui.make("TextButton", all, { scale, Ui.corner(12) })
	button.Activated:Connect(function()
		scale.Scale = 0.92
		Ui.tween(scale, Ui.Pop, { Scale = 1 })
		onPress()
	end)
	return button
end

-- Buton de sticla: pentru tot ce nu e actiunea principala
function Ui.glassButton(props: Props, onPress: () -> ()): TextButton
	local button = Ui.button(props, onPress)
	local corner = button:FindFirstChildOfClass("UICorner")
	if corner then
		corner:Destroy()
	end
	Ui.glaze(button, 12)
	return button
end

-- Buton de actiune: numele la stanga, tasta la dreapta. setReady(true) il face galben.
function Ui.action(
	props: Props,
	text: string,
	key: { string }?, -- { tastatura, controller }; nil pe telefon
	onPress: () -> ()
): (TextButton, (ready: boolean, enabled: boolean?) -> ())
	props.Text = ""
	local button = Ui.button(props, onPress)
	Ui.stroke(Ui.Ink, 1, 0.84).Parent = button
	local label = Ui.label({
		Position = UDim2.fromOffset(if key then 16 else 0, 0),
		Size = UDim2.new(1, if key then -80 else 0, 1, 0),
		Font = Ui.Title,
		TextSize = props.TextSize or 18,
		Text = text,
		TextXAlignment = if key then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		Parent = button,
	})
	if key then
		Ui.keycap(key[1], key[2], {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Parent = button,
		})
	end
	local function setReady(ready: boolean, enabled: boolean?)
		button.BackgroundColor3 = if ready then Ui.Yellow else Ui.White
		button.BackgroundTransparency = if ready then 0 else GLASS
		label.TextTransparency = if enabled == false then 0.5 else 0
	end
	setReady(false)
	return button, setReady
end

return Ui
