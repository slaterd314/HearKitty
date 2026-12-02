local function read(Path)
	local File = assert(io.open(Path, "rb"))
	local Text = File:read("*a")
	File:close()
	return (Text:gsub("^\239\187\191", ""))
end

local function loadInEnvironment(Path, Environment)
	local Source = read(Path)
	if _VERSION == "Lua 5.1" then
		local Chunk = assert(loadstring(Source, "@" .. Path))
		return setfenv(Chunk, Environment)
	end
	return assert(load(Source, "@" .. Path, "t", Environment))
end

return { read = read, load = loadInEnvironment }
