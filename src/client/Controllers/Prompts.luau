--!strict
-- Butonul E de la rafturi si case apare doar pentru cine are cos.

local CollectionService = game:GetService("CollectionService")

local State = require(script.Parent.State)

local Prompts = {}

local TAGS = { "SlotPrompt", "PayPrompt", "CabinPrompt" }

local function refreshOne(prompt: Instance)
	if not prompt:IsA("ProximityPrompt") then
		return
	end
	local role = State.role
	prompt.Enabled = State.isPlaying() and (role.role == "thief" or role.role == "decoy")
	local product = prompt:GetAttribute("Product")
	if typeof(product) == "string" then
		local wanted = false
		for _, entry in role.list do
			wanted = wanted or (entry.productId == product and entry.state == "missing")
		end
		prompt.ObjectText = State.productName(product)
		prompt.ActionText = if wanted then State.text("action_take") .. "  ★" else State.text("action_take")
	else
		prompt.ObjectText = ""
		prompt.ActionText = State.text(if prompt:GetAttribute("Cabin") then "action_change" else "action_pay")
	end
end

local function refresh()
	for _, tag in TAGS do
		for _, prompt in CollectionService:GetTagged(tag) do
			refreshOne(prompt)
		end
	end
end

function Prompts.init()
	for _, tag in TAGS do
		CollectionService:GetInstanceAddedSignal(tag):Connect(refreshOne)
	end
	State.roleChanged.connect(refresh)
	local wasPlaying = false
	State.roundChanged.connect(function()
		if State.isPlaying() ~= wasPlaying then
			wasPlaying = State.isPlaying()
			refresh()
		end
	end)
	refresh()
end

return Prompts
