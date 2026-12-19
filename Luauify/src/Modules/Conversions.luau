local Conversions = {}

local Plugin
local Data = {}

local HttpService = game:GetService("HttpService")
const DEFAULTS = {
	useCompression = false,
	addComments = false,
	abbreviateProperties = false,
	removeTypes = false,
	functionName = "create",
	outputLocation = "game.StarterGui",
	propertyOverrides = {},
	propertyValueOverrides = {},
}

function Conversions.Init(pluginRef)
	Plugin = pluginRef

	local raw = Plugin:GetSetting("Luauify")

	if typeof(raw) == "table" then
		Data = table.clone(DEFAULTS)

		for k, v in pairs(raw) do
			Data[k] = v
		end

	elseif typeof(raw) == "string" and raw ~= "" then
		local success, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)

		if success and typeof(decoded) == "table" then
			Data = table.clone(DEFAULTS)

			for k, v in pairs(decoded) do
				Data[k] = v
			end
		else
			Data = table.clone(DEFAULTS)
		end

	else
		Data = table.clone(DEFAULTS)
	end
end

function Conversions.Get(key)
	if key then
		return Data[key]
	end

	return Data
end

function Conversions.Set(keyOrTable, value)
	if typeof(keyOrTable) == "table" then
		for k, v in pairs(keyOrTable) do
			Data[k] = v
		end
	else
		Data[keyOrTable] = value
	end

	Conversions.Save()
end

function Conversions.Save()
	Plugin:SetSetting("Luauify", Data)
end

return Conversions