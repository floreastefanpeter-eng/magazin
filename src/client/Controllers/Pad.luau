--!strict
-- Controllerul: cat timp il folosesti, butoanele arata tastele lui si te poti misca prin meniuri.

local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent.Ui)

local Pad = {}

local function refresh()
	local kind = UserInputService:GetLastInputType()
	if string.sub(kind.Name, 1, 7) == "Gamepad" then
		Ui.setPad(true)
	elseif
		kind == Enum.UserInputType.Keyboard
		or kind == Enum.UserInputType.Touch
		or kind.Name == "MouseButton1"
	then
		Ui.setPad(false)
	end
end

function Pad.init()
	UserInputService.LastInputTypeChanged:Connect(refresh)
	refresh()
end

return Pad
