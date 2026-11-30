local newWorld = dofile("tests/fixture.lua")
local Passed = 0

local function test(Name, Check)
	local Success, Detail = xpcall(Check, debug.traceback)
	if not Success then error(Name .. "\n" .. Detail, 0) end
	Passed = Passed + 1
	print("PASS " .. Name)
end

test("Lua 5.1 event and playback fixture", function()
	local World = newWorld("retail")
	assert(World.Events.ADDON_LOADED == 1 and not World.Events.UNIT_POWER_UPDATE)
	World:Load()
	World:Enter()
	assert(World.Events.UNIT_POWER_UPDATE == 1)
	World:Power(1)
	assert(World.Notes[1] == "1.ogg:Master")
	World:Advance(1)
	assert(not World.Scripts.OnUpdate)
end)

print(Passed .. " regression cases passed")
