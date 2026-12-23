--!strict
-- Uneltele de construit: cutii, semne, forme, chipuri vesele. Folosite de Store si Decor.

local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local Build = {}

function Build.rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

-- Curcubeul magazinului: fiecare culoar are culoarea lui
local PALETTE = {
	Color3.fromRGB(255, 82, 82),
	Color3.fromRGB(255, 159, 28),
	Color3.fromRGB(255, 214, 10),
	Color3.fromRGB(56, 193, 96),
	Color3.fromRGB(38, 169, 240),
	Color3.fromRGB(126, 87, 235),
	Color3.fromRGB(255, 105, 180),
}
Build.PALETTE = PALETTE

function Build.rainbow(index: number): Color3
	return PALETTE[(index - 1) % #PALETTE + 1]
end

function Build.part(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	local item = Instance.new("Part")
	item.Name = name
	item.Anchored = true
	item.Size = size
	item.Position = position
	item.Color = color
	item.Material = material or Enum.Material.SmoothPlastic
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Parent = parent
	return item
end

-- Decor pur: nu te lovesti de el si nu opreste taserul
function Build.soft(item: BasePart)
	item.CanCollide = false
	item.CanQuery = false
	item.CanTouch = false
	item.CastShadow = false
end

-- Un bloc care acopera un dreptunghi din plan
function Build.block(
	parent: Instance,
	name: string,
	r: Layout.Rect,
	bottom: number,
	top: number,
	color: Color3,
	material: Enum.Material?
): Part
	return Build.part(
		parent,
		name,
		Vector3.new(r.x1 - r.x0, top - bottom, r.z1 - r.z0),
		Vector3.new((r.x0 + r.x1) / 2, (bottom + top) / 2, (r.z0 + r.z1) / 2),
		color,
		material
	)
end

-- Cilindru drept (in picioare), cu baza la `base`
function Build.tube(
	parent: Instance,
	name: string,
	base: Vector3,
	diameter: number,
	height: number,
	color: Color3
): Part
	local item = Build.part(parent, name, Vector3.new(height, diameter, diameter), Vector3.zero, color, nil)
	item.Shape = Enum.PartType.Cylinder
	item.CFrame = CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	return item
end

-- Sfera turtita sau alungita
function Build.egg(parent: Instance, name: string, frame: CFrame, size: Vector3, color: Color3): Part
	local item = Build.part(parent, name, size, Vector3.zero, color, nil)
	item.CFrame = frame
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = item
	Build.soft(item)
	return item
end

-- Ochi, obraji si zambet. `frame` e in centrul fetei, cu -Z spre cine se uita.
function Build.smile(parent: Instance, frame: CFrame, scale: number)
	local black, white = Color3.fromRGB(35, 30, 40), Color3.new(1, 1, 1)
	local function bit(x: number, y: number, z: number, size: Vector3, color: Color3, tilt: number?)
		local at = frame
			* CFrame.new(x * scale, y * scale, z * scale)
			* CFrame.Angles(0, 0, math.rad(tilt or 0))
		Build.egg(parent, "Smile", at, size * scale, color)
	end
	for _, side in { -1, 1 } do
		bit(side * 0.3, 0.14, 0, Vector3.new(0.17, 0.26, 0.08), black)
		bit(side * 0.3 + 0.04, 0.2, -0.04, Vector3.new(0.07, 0.08, 0.04), white)
		bit(side * 0.48, -0.08, 0, Vector3.new(0.2, 0.12, 0.05), Color3.fromRGB(255, 120, 150))
		bit(side * 0.12, -0.12, 0, Vector3.new(0.18, 0.08, 0.07), black, side * 38)
	end
	bit(0, -0.17, 0, Vector3.new(0.18, 0.08, 0.07), black)
end

function Build.sign(
	target: BasePart,
	face: Enum.NormalId,
	text: string,
	background: Color3,
	foreground: Color3,
	maxDistance: number?,
	font: Enum.Font?
)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.3
	if maxDistance then
		gui.MaxDistance = maxDistance
	end
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = background
	label.BorderSizePixel = 0
	label.Text = text
	label.TextColor3 = foreground
	label.TextScaled = true
	label.TextWrapped = true
	label.Font = font or Enum.Font.GothamBlack
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.12, 0)
	padding.PaddingBottom = UDim.new(0.12, 0)
	padding.PaddingLeft = UDim.new(0.04, 0)
	padding.PaddingRight = UDim.new(0.04, 0)
	padding.Parent = label
	label.Parent = gui
	gui.Parent = target
end

return Build
