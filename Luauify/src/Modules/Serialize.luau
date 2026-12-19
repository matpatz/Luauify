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
				and (Property.Permits.Read or Property.Permits.Write)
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

	return instance.Parent.Name:gsub(" ", "_")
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

	local Variable = instance.Name:gsub(" ", "_")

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
		for Key, Val in next, Abbreviations do
			Chunk = Chunk:gsub("%f[%w_]" .. Val .. "%f[^%w_]", Key)
		end
	end
	
	return Chunk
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
