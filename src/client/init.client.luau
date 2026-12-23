--!strict
-- Intrarea pe client. Clientul doar arata si cere; nu decide nimic.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

type Controller = { init: (() -> ())?, start: (() -> ())? }

local controllers: { Controller } = {}
for _, child in script:WaitForChild("Controllers"):GetChildren() do
	if child:IsA("ModuleScript") then
		table.insert(controllers, (require)(child) :: Controller)
	end
end
for _, controller in controllers do
	if controller.init then
		controller.init()
	end
end
for _, controller in controllers do
	if controller.start then
		task.spawn(controller.start)
	end
end
Net.request("Ready") -- abia acum: toti asculta, serverul poate trimite starea
