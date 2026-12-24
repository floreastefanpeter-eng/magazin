--!strict
-- Fila de uniforme: hainele pe care le porti cand esti shopkeeper.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Outfits = require(ReplicatedStorage.Shared.Outfits)
local Menu = require(script.Parent.Menu)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Wardrobe = {}

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

function Wardrobe.init()
	local page = Menu.page("uniforms", 2, State.text("action_wardrobe"))
	Ui.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(233, 152),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = page,
	})

	type Card = { button: TextButton, edge: UIStroke, status: TextLabel, price: Frame, amount: TextLabel }
	local cards: { [string]: Card } = {}
	for index, uniform in Outfits.uniforms do
		local button = Ui.button({
			Text = "",
			BackgroundColor3 = Ui.White,
			LayoutOrder = index,
			Parent = page,
		}, function()
			Net.request("Uniform", uniform.id)
		end)
		local edge = Ui.stroke(Ui.Green, 3)
		edge.Parent = button
		-- mostra: bluza cu maneci si sortul uniformei
		local shirt = rgb(uniform.outfit.top)
		local sample = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 14),
			Size = UDim2.fromOffset(96, 64),
			BackgroundTransparency = 1,
			Parent = button,
		})
		for _, side in { -1, 1 } do
			Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, side * 36, 0, 2),
				Size = UDim2.fromOffset(22, 34),
				Rotation = side * -14,
				BackgroundColor3 = shirt:Lerp(Ui.Ink, 0.14),
				BorderSizePixel = 0,
				Parent = sample,
			}, { Ui.corner(7) })
		end
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(60, 64),
			BackgroundColor3 = shirt,
			BorderSizePixel = 0,
			Parent = sample,
		}, {
			Ui.corner(10),
			Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.fromScale(0.64, 0.74),
				BackgroundColor3 = rgb(uniform.outfit.extraColor or uniform.outfit.top),
				BorderSizePixel = 0,
			}, { Ui.corner(6) }),
		})
		Ui.label({
			Position = UDim2.fromOffset(8, 86),
			Size = UDim2.new(1, -16, 0, 24),
			Font = Ui.Title,
			TextSize = 17,
			Text = State.pick(uniform),
			Parent = button,
		})
		local price, amount = Menu.coins({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 114),
			Size = UDim2.fromOffset(72, 24),
			Parent = button,
		}, 16)
		amount.Text = tostring(uniform.price)
		cards[uniform.id] = {
			button = button,
			edge = edge,
			price = price,
			amount = amount,
			status = Ui.label({
				Position = UDim2.fromOffset(8, 114),
				Size = UDim2.new(1, -16, 0, 24),
				TextSize = 16,
				Parent = button,
			}),
		}
	end

	local function refresh()
		local profile = State.profile
		for _, uniform in Outfits.uniforms do
			local card = cards[uniform.id]
			local wearing, owned = profile.uniform == uniform.id, profile.owned[uniform.id] == true
			card.edge.Enabled = wearing
			card.button.BackgroundTransparency = if wearing then 0.1 else 0.45
			card.price.Visible = not owned and not wearing
			-- ce nu iti permiti inca e mai sters
			card.amount.TextColor3 = if profile.coins >= uniform.price then Ui.Ink else Ui.Soft
			card.status.Visible = owned or wearing
			card.status.Text = if wearing then "✓ " .. State.text("equipped") else State.text("owned")
			card.status.TextColor3 = if wearing then Ui.Green else Ui.Ink
		end
	end
	State.profileChanged.connect(refresh)
	refresh()
end

return Wardrobe
