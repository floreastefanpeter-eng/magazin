--!strict
-- Infatisarea fiecarui magazin. "fun" = vesel (Sneakies), "real" = hipermarket adevarat (Cloudies),
-- "plain" = magazin de colt cat se poate de banal. Schimbi culori aici, nu prin tot codul.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maps = require(ReplicatedStorage.Shared.Maps)
local Build = require(script.Parent.Build)

export type Look = {
	height: number, -- pana la tavan
	ceiling: Color3,
	floor: Enum.Material,
	shine: number,
	lamp: Vector3, -- marimea unei lampi
	lampDrop: number, -- cat atarna sub tavan
	lampRange: number,
	shelf: (index: number) -> Color3, -- rafturi, mese, case, cabine
	sign: (index: number) -> Color3, -- panourile agatate
	label: (product: Color3) -> (Color3, Color3), -- eticheta de pret: fundal, text
	cabin: Color3,
	storeSign: { width: number, bottom: number, top: number },
}

local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(34, 36, 42)

local function always(color: Color3): (number) -> Color3
	return function()
		return color
	end
end

local LOOKS: { [Maps.Style]: Look } = {
	fun = {
		height = 14,
		ceiling = Color3.fromRGB(245, 245, 245),
		floor = Enum.Material.Marble,
		shine = 0,
		lamp = Vector3.new(5, 0.2, 2),
		lampDrop = 0.1,
		lampRange = 22,
		shelf = Build.rainbow,
		sign = Build.rainbow,
		label = function(product)
			return product, WHITE
		end,
		cabin = Color3.fromRGB(255, 226, 240),
		storeSign = { width = 28, bottom = 9.6, top = 13.4 },
	},
	real = {
		height = 20,
		ceiling = Color3.fromRGB(64, 68, 74), -- tavan industrial, cu grinzi la vedere
		floor = Enum.Material.SmoothPlastic,
		shine = 0.07,
		lamp = Vector3.new(9, 0.25, 0.8),
		lampDrop = 2.6,
		lampRange = 34,
		shelf = always(Color3.fromRGB(196, 200, 206)),
		sign = always(Color3.fromRGB(30, 84, 150)),
		label = function()
			return Color3.fromRGB(250, 250, 248), INK
		end,
		cabin = Color3.fromRGB(214, 214, 210),
		storeSign = { width = 40, bottom = 11, top = 17.5 },
	},
	plain = {
		height = 11.4,
		ceiling = Color3.fromRGB(232, 230, 222),
		floor = Enum.Material.CeramicTiles,
		shine = 0,
		lamp = Vector3.new(4, 0.15, 2),
		lampDrop = 0.08,
		lampRange = 20,
		shelf = always(Color3.fromRGB(222, 220, 212)),
		sign = always(Color3.fromRGB(246, 244, 236)),
		label = function()
			return Color3.fromRGB(252, 250, 240), INK
		end,
		cabin = Color3.fromRGB(214, 214, 210),
		storeSign = { width = 20, bottom = 9.2, top = 11.2 },
	},
}

local Looks = {}

function Looks.of(spec: Maps.MapSpec): Look
	return LOOKS[spec.style]
end

-- Text citet pe orice fundal
function Looks.ink(background: Color3): Color3
	local light = background.R * 0.3 + background.G * 0.6 + background.B * 0.1
	return if light > 0.75 then INK else WHITE
end

-- Loc pe un perete care priveste spre `facing` (fata piesei, -Z, vine spre incapere)
function Looks.onWall(x: number, y: number, z: number, facing: Vector3): CFrame
	local at = Vector3.new(x, y, z)
	return CFrame.lookAt(at, at + facing)
end

-- Panou cu text pe o fata, prins de perete sau agatat
function Looks.board(
	parent: Instance,
	frame: CFrame,
	width: number,
	height: number,
	words: string,
	color: Color3
): Part
	local plate = Build.part(parent, "Board", Vector3.new(width, height, 0.2), Vector3.zero, color, nil)
	plate.CFrame = frame
	Build.soft(plate)
	Build.sign(plate, Enum.NormalId.Front, words, color, Looks.ink(color))
	return plate
end

return Looks
