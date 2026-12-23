--!strict
-- Intrarea pe server. Intai init() la toate sistemele, apoi start().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)

type System = { init: (() -> ())?, start: (() -> ())? }

Net.setup()

local systems: { System } = {}
for _, child in script.Systems:GetChildren() do
	if child:IsA("ModuleScript") then
		table.insert(systems, (require)(child) :: System)
	end
end
for _, system in systems do
	if system.init then
		system.init()
	end
end
for _, system in systems do
	if system.start then
		task.spawn(system.start)
	end
end
