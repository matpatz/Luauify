local Serialize = { Passed = {}, Variables = {}, Duplicates = {} }

type SerializeData = { Passed: {}, Variables: {}, Duplicates: {}, Plugin: Plugin }
export type Serialize = setmetatable<SerializeData, typeof(Serialize)>
export type Settings = {
	addComments: boolean,
	useCompression: boolean,
	abbreviateProperties: boolean,
	removeTypes: boolean,
	functionName: string,
	outputLocation: string,
	propertyOverrides: {},
	propertyValueOverrides: {},
}


--@ dependencies
local ReflectionService = game:GetService("ReflectionService")

local Library = require(script.Parent.Parent.Interface.Library)
local Abbreviations = require(script.Parent.Properties)
local Conversions = require(script.Parent.Conversions)
local Classes = require(script.Parent.Classes)

local plugin

--@ init
function Serialize.Init(pluginRef: Plugin)
	if plugin ~= pluginRef then
		plugin = pluginRef
	end
end

function Serialize.Reset()
	Serialize.Duplicates = {}
	Serialize.Variables = {}
	Serialize.Passed = {}
end

--@ Sanitizes an instance name into a valid Luau identifier.
function Serialize.SanitizeName(Name: string): string
	local Sanitized = Name:gsub("[^%w_]", "_")
	if Sanitized == "" then
		Sanitized = "_"
	end
	if string.match(Sanitized, "^%d") then
		Sanitized = "_" .. Sanitized
	end
	return Sanitized
end

--@ functions
function Serialize.Properties(instance: Instance): ({ [string]: any }, number)
	local ReflectedProps = ReflectionService:GetPropertiesOfClass(instance.ClassName)
	local DefaultProps: Instance = Instance.new(instance.ClassName)
	local Amount = 0

	local Properties: { [string]: any } = {}
	for Index, Property in ipairs(ReflectedProps) do
		if
			not (
				Property.Serialized
				and Property.Permits.Read
				and instance[Property.Name] ~= DefaultProps[Property.Name]
			)
		then
			continue
		end

		Amount += 1
		Properties[Property.Name] = instance[Property.Name]
	end

	if instance.Parent then
		Properties.Parent = true
		Amount += 1
	end

	return Properties, Amount
end

function Serialize.Parent(instance: Instance): string
	if not Serialize.Passed[instance.Parent] then
		return Classes.Instance(instance.Parent)
	end

	if Serialize.Variables[instance.Parent] then
		return Serialize.Variables[instance.Parent]
	end

	return Serialize.SanitizeName(instance.Parent.Name)
end

function Serialize.Instance(instance: Instance): string
	local Properties, Amount = Serialize.Properties(instance)
	Serialize.Passed[instance] = true
	
	local USE_COMPRESSION: boolean = Conversions.Get("useCompression")
	local ADD_COMMENTS: boolean = Conversions.Get("addComments")
	local FUNCTION_NAME: string = Conversions.Get("functionName")
	local REMOVE_TYPES: boolean = Conversions.Get("removeTypes")

	local TAB = USE_COMPRESSION and "" or "\t"
	local NL = USE_COMPRESSION and "" or "\n"

	local ChildrenN = #instance:GetChildren()
	local Chunk = ADD_COMMENTS and `--// Name: "{instance.Name}", Class: {instance.ClassName}\n` or ""

	local Variable = Serialize.SanitizeName(instance.Name)

	Variable ..= (Serialize.Duplicates[instance.Name] and `_{Serialize.Duplicates[instance.Name]}` or "")
	Serialize.Duplicates[instance.Name] = (Serialize.Duplicates[instance.Name] or 0) + 1
	Serialize.Variables[instance] = Variable

	Chunk ..= (ChildrenN > 0 and `local {Variable} = {FUNCTION_NAME}("{instance.ClassName}"` or `{FUNCTION_NAME}("{instance.ClassName}"`) .. (Amount > 0 and (", { " .. NL) or ")")
	if instance.Parent then
		Chunk ..= `{TAB}Parent = {Serialize.Parent(instance)}, {NL}`
	end
		
	for Property, Value in next, Properties do
		if Property == "Parent" then continue end

		local Override = Library.POverrides[Property]
		if Override ~= nil then
			Value = Override
		end
		
		local Converter = Classes[typeof(Value)]
		local ValueString = Converter and Converter(Value) or tostring(Value)
		local Override = Library.PVOverrides[ValueString]
		if Override ~= nil then
			ValueString = Override 
		end
		Chunk ..= `{TAB}{Property} = {ValueString}, {NL}`
	end
	
	local TYPES = REMOVE_TYPES and "" or ` :: {instance.ClassName}`
	Chunk ..= (Amount > 0 and "})" or "") .. (ChildrenN > 0 and TYPES or "")
	if Conversions.Get("abbreviateProperties") then
		Chunk = Serialize.Abbreviate(Chunk)
	end
	
	return Chunk
end

--@ Applies the abbreviation replacements to a code segment only.
local function ReplaceAbbreviations(Segment: string): string
	for Key, Val in next, Abbreviations do
		Segment = Segment:gsub("%f[%w_]" .. Val:gsub("%.", "%%.") .. "%f[^%w_]", Key)
	end
	return Segment
end

--@ Replaces whole-word occurrences of full expressions (e.g. "Color3.fromRGB")
--@ with their abbreviations. Quoted strings and comments are passed through
--@ untouched so property values like Text = "Color3.fromRGB" stay intact.
function Serialize.Abbreviate(Chunk: string): string
	local Result = {}
	local Segment = {}
	local Index = 1
	local Length = #Chunk

	local function Flush()
		if #Segment > 0 then
			table.insert(Result, ReplaceAbbreviations(table.concat(Segment)))
			Segment = {}
		end
	end

	while Index <= Length do
		local Char = string.sub(Chunk, Index, Index)

		if Char == "-" and string.sub(Chunk, Index + 1, Index + 1) == "-" then
			Flush()
			local Newline = string.find(Chunk, "\n", Index, true)
			if not Newline then
				table.insert(Result, string.sub(Chunk, Index))
				break
			end
			table.insert(Result, string.sub(Chunk, Index, Newline))
			Index = Newline + 1
		elseif Char == "\"" or Char == "'" then
			Flush()
			local End = Index + 1
			while End <= Length do
				local Current = string.sub(Chunk, End, End)
				if Current == "\\" then
					End += 2
				elseif Current == Char then
					End += 1
					break
				else
					End += 1
				end
			end
			table.insert(Result, string.sub(Chunk, Index, End - 1))
			Index = End
		else
			table.insert(Segment, Char)
			Index += 1
		end
	end

	Flush()

	return table.concat(Result)
end

function Serialize.Tree(instance: Instance): string
	local Result = ""
	
	local USE_COMPRESSION = Conversions.Get("useCompression")

	Result ..= Serialize.Instance(instance)
	for _, Child in next, instance:GetChildren() do
		Result ..= USE_COMPRESSION and "\n" or "\n\n"
		Result ..= Serialize.Tree(Child)
	end

	return Result
end
return Serialize
