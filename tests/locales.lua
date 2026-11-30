local function read(Path)
	local File = assert(io.open(Path, "rb"))
	local Text = File:read("*a")
	File:close()
	return (Text:gsub("^\239\187\191", ""))
end

local function loadLocalFile(Path, Environment)
	local Chunk = assert(loadstring(read(Path), "@" .. Path))
	setfenv(Chunk, Environment)()
end

local Expected = {
	enUS = "Localization.lua", itIT = "Localization.lua", koKR = "Localization.lua",
	zhCN = "Localization.lua", zhTW = "Localization.lua", deDE = "Localization.deDE.lua",
	esES = "Localization.es.lua", esMX = "Localization.es.lua", frFR = "Localization.frFR.lua",
	ptBR = "Localization.ptBR.lua", ruRU = "Localization.ruRU.lua",
}
local Positions, Locales = {}, {}
local Position = 0
for Line in read("HearKitty.toc"):gmatch("[^\r\n]+") do
	local Path = Line:match("^([^#%s]+%.[%a]+)")
	if Path then
		Position = Position + 1
		Positions[Path] = Position
		local Tokens = Line:match("%[AllowLoadTextLocale (.-)%]")
		if Tokens then
			for Locale in Tokens:gmatch("%a+") do
				assert(not Locales[Locale], "duplicate TOC locale " .. Locale)
				Locales[Locale] = Path
			end
		end
	end
end

assert(Positions["UIStrings.lua"] < Positions["HearKitty.lua"])
assert(Positions["HearKittyCompat.lua"] < Positions["HearKitty.lua"])
assert(Positions["HearKittyOptions.lua"] < Positions["HearKittyOptions.xml"])
for Locale, ExpectedPath in pairs(Expected) do
	local Path = assert(Locales[Locale], "missing TOC locale " .. Locale)
	assert(Path == ExpectedPath and Positions[Path] < Positions["UIStrings.lua"])
	local Environment = setmetatable({ format = string.format, PETITION_CREATOR = "By %s" }, { __index = _G })
	loadLocalFile(Path, Environment)
	loadLocalFile("UIStrings.lua", Environment)
	assert(type(Environment.KittyLocal.DefaultSoundPackName) == "string")
	assert(type(Environment.KittyLocal.EnabledCommand) == "string")
	assert(type(Environment.KittyUIFrame_AboutVersionLabel_Text) == "string")
	assert(type(Environment.KittyUIFrame_EnableSoundsCheck_Text) == "string")
end
print("TOC load order and 11 locale mappings passed")
