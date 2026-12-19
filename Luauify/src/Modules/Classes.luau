local Classes = {}

function Classes.string(value: string)
	return string.format("%q", value)
end

function Classes.Content(value: Content)
	return `Content.fromUri({string.format("%q", value.Uri)})`
end

function Classes.Color3(value: Color3)
	return `Color3.fromRGB({math.round(value.R * 255)}, {math.round(value.G * 255)}, {math.round(value.B * 255)})`
end

function Classes.ColorSequenceKeypoint(value: ColorSequenceKeypoint)
	local t = math.round(value.Time * 1000) / 1000
	return `ColorSequenceKeypoint.new({t}, {Classes.Color3(value.Value)})`
end

function Classes.ColorSequence(value: ColorSequence)
	local lines = {}

	for i, keypoint in value.Keypoints do
		lines[i] = `\t{Classes.ColorSequenceKeypoint(keypoint)}`
	end

	return `ColorSequence.new\{\n{table.concat(lines, ",\n")}\n}`
end

function Classes.NumberSequenceKeypoint(value: NumberSequenceKeypoint)
	return `NumberSequenceKeypoint.new({math.round(value.Time * 1000) / 1000}, {value.Value})`
end

function Classes.NumberSequence(value: NumberSequence)
	local lines = {}

	for i, keypoint in value.Keypoints do
		lines[i] = `\t{Classes.NumberSequenceKeypoint(keypoint)}`
	end

	return `NumberSequence.new\{\n{table.concat(lines, ",\n")}\n}`
end

function Classes.EnumItem(value: EnumItem)
	return `Enum.{value.EnumType}.{value.Name}`
end

function Classes.Font(value: Font)
	return `Font.new("{value.Family}", Enum.FontWeight.{value.Weight.Name}, Enum.FontStyle.{value.Style.Name})`
end

function Classes.Instance(value: Instance)
	if value == game then
		return "game"
	elseif value.Parent == nil then
		return `Instance.new("{value.ClassName}")`
	else
		local path = `game.{value:GetFullName()}`
		local names = path:split(".")

		for i, name in names do
			if name:find(" ") then
				names[i] = `["{name}"]`
			else
				names[i] = `.{name}`
			end
		end

		return table.concat(names):sub(2)
	end
end

function Classes.NumberRange(value: NumberRange)
	return `NumberRange.new({value.Min}, {value.Max})`
end

function Classes.UDim2(value: UDim2)
	if value.X.Offset == 0 and value.Y.Offset == 0 then
		return `UDim2.fromScale({value.X.Scale}, {value.Y.Scale})`
	elseif value.X.Scale == 0 and value.Y.Scale == 0 then
		return `UDim2.fromOffset({value.X.Offset}, {value.Y.Offset})`
	end

	return `UDim2.new({value.X.Scale}, {value.X.Offset}, {value.Y.Scale}, {value.Y.Offset})`
end


function Classes.UDim(value: UDim)
	return `UDim.new({value.Scale}, {value.Offset})`
end


function Classes.Vector2(value: Vector2)
	return `Vector2.new({value.X}, {value.Y})`
end

function Classes.Vector3(value: Vector3)
	return `Vector3.new({value.X}, {value.Y}, {value.Z})`
end

function Classes.CFrame(value: CFrame)
	return `CFrame.new({value})`
end

function Classes.Vector2int16(value: Vector2int16)
	return `Vector2int16.new({value.X}, {value.Y})`
end

function Classes.PhysicalProperties(value: PhysicalProperties)
	return `PhysicalProperties.new({value.Density}, {value.Friction}, {value.Elasticity}, {value.FrictionWeight}, {value.ElasticityWeight})`
end

function Classes.Axes(value: Axes)
	local axes = {}
	if value.X then axes[#axes+1] = "Enum.Axis.X" end
	if value.Y then axes[#axes+1] = "Enum.Axis.Y" end
	if value.Z then axes[#axes+1] = "Enum.Axis.Z" end
	return `Axes.new({table.concat(axes, ", ")})`
end

function Classes.Rect(value: Rect)
	return `Rect.new({Classes.Vector2(value.Min)}, {Classes.Vector2(value.Max)})`
end

return Classes
