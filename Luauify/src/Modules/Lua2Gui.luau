local Lua2Gui = {}

--@ dependencies
local Abbreviations = require(script.Parent.Properties)

--@ tokenizer
local Escapes = {
	["a"] = "\a",
	["b"] = "\b",
	["f"] = "\f",
	["n"] = "\n",
	["r"] = "\r",
	["t"] = "\t",
	["v"] = "\v",
	["\\"] = "\\",
	["\""] = "\"",
	["'"] = "'",
}

local function ReadString(Source: string, Start: number): (string, number)
	local Quote = string.sub(Source, Start, Start)
	local Index = Start + 1
	local Length = #Source
	local Parts = {}

	while Index <= Length do
		local Char = string.sub(Source, Index, Index)

		if Char == Quote then
			return table.concat(Parts), Index + 1
		end

		if Char == "\\" then
			Index += 1
			local Escape = string.sub(Source, Index, Index)

			if Escape == "\n" then
				table.insert(Parts, "\n")
				Index += 1
			elseif Escape == "\r" then
				table.insert(Parts, "\n")
				Index += string.sub(Source, Index + 1, Index + 1) == "\n" and 2 or 1
			elseif Escape == "x" then
				local Hex = string.sub(Source, Index + 1, Index + 2)
				table.insert(Parts, string.char(tonumber(Hex, 16) or 0))
				Index += 3
			elseif Escape == "u" and string.sub(Source, Index + 1, Index + 1) == "{" then
				local Close = string.find(Source, "}", Index + 2, true)
				if not Close then
					error("Lua2Gui: unfinished unicode escape", 0)
				end
				local Code = tonumber(string.sub(Source, Index + 2, Close - 1), 16) or 0
				table.insert(Parts, utf8.char(Code))
				Index = Close + 1
			elseif Escape == "z" then
				Index += 1
				while Index <= Length and string.match(string.sub(Source, Index, Index), "%s") do
					Index += 1
				end
			elseif string.match(Escape, "%d") then
				local Digits = string.match(string.sub(Source, Index, Index + 2), "^%d%d?%d?")
				table.insert(Parts, string.char(tonumber(Digits) or 0))
				Index += #Digits
			elseif Escape == "" then
				break
			else
				table.insert(Parts, Escapes[Escape] or Escape)
				Index += 1
			end
		else
			table.insert(Parts, Char)
			Index += 1
		end
	end

	error("Lua2Gui: unfinished string literal", 0)
end

-- Returns the number of "=" in a long bracket opened at Start ("["), or nil
-- when the characters at Start are not the start of a long bracket ("[=*[").
local function LongBracketLevel(Source: string, Start: number): number?
	if string.sub(Source, Start, Start) ~= "[" then
		return nil
	end

	local Equals = 0
	local Cursor = Start + 1
	while string.sub(Source, Cursor, Cursor) == "=" do
		Equals += 1
		Cursor += 1
	end

	if string.sub(Source, Cursor, Cursor) ~= "[" then
		return nil
	end

	return Equals
end

local function ReadLongString(Source: string, Start: number): (string, number)
	-- Start points at the opening "[" of a long bracket.
	local Equals = assert(LongBracketLevel(Source, Start)) :: number
	local Cursor = Start + 1 + Equals

	local ContentStart = Cursor + 1
	-- A newline immediately after the opening bracket is not part of the value.
	if string.sub(Source, ContentStart, ContentStart) == "\r" then
		ContentStart += 1
		if string.sub(Source, ContentStart, ContentStart) == "\n" then
			ContentStart += 1
		end
	elseif string.sub(Source, ContentStart, ContentStart) == "\n" then
		ContentStart += 1
	end

	local Closing = "]" .. string.rep("=", Equals) .. "]"
	local CloseIndex = string.find(Source, Closing, ContentStart, true)
	if not CloseIndex then
		error("Lua2Gui: unfinished long string", 0)
	end

	return string.sub(Source, ContentStart, CloseIndex - 1), CloseIndex + #Closing
end

local function Tokenize(Source: string)
	local Tokens = {}
	local Index = 1
	local Length = #Source

	while Index <= Length do
		local Char = string.sub(Source, Index, Index)

		if string.match(Char, "%s") then
			Index += 1
		elseif Char == "-" and string.sub(Source, Index + 1, Index + 1) == "-" then
			if LongBracketLevel(Source, Index + 2) ~= nil then
				--[[ block comment ]]
				local _, NextIndex = ReadLongString(Source, Index + 2)
				Index = NextIndex
			else
				-- line comment
				local Newline = string.find(Source, "\n", Index + 2, true)
				Index = Newline and Newline + 1 or Length + 1
			end
		elseif Char == "[" and LongBracketLevel(Source, Index) ~= nil then
			--[[ long string ]]
			local Value, NextIndex = ReadLongString(Source, Index)
			table.insert(Tokens, { Kind = "string", Value = Value, Position = Index })
			Index = NextIndex
		elseif Char == "\"" or Char == "'" then
			local Value, NextIndex = ReadString(Source, Index)
			table.insert(Tokens, { Kind = "string", Value = Value, Position = Index })
			Index = NextIndex
		elseif
			string.match(Char, "%d")
			or (Char == "." and string.match(string.sub(Source, Index + 1, Index + 1), "%d"))
			or (Char == "-" and string.match(string.sub(Source, Index + 1, Index + 1), "%d"))
		then
			local End = Index
			if string.sub(Source, End, End) == "-" then
				End += 1
			end

			-- Hexadecimal number (0x... / 0X...)
			local Marker = string.sub(Source, End, End)
			local AfterMarker = string.sub(Source, End + 1, End + 1)
			if Marker == "0" and (AfterMarker == "x" or AfterMarker == "X") then
				local HexStart = End + 2
				End = HexStart
				while End <= Length and string.match(string.sub(Source, End, End), "%x") do
					End += 1
				end
				if End == HexStart then
					error(`Lua2Gui: invalid number "{string.sub(Source, Index, End - 1)}"`, 0)
				end
				local HexText = string.sub(Source, Index, End - 1)
				local HexNumber = tonumber(HexText)
				if HexNumber == nil then
					error(`Lua2Gui: invalid number "{HexText}"`, 0)
				end
				table.insert(Tokens, { Kind = "number", Value = HexNumber, Position = Index })
				Index = End
				continue
			end

			while End <= Length and string.match(string.sub(Source, End, End), "%d") do
				End += 1
			end
			if string.sub(Source, End, End) == "." then
				End += 1
				while End <= Length and string.match(string.sub(Source, End, End), "%d") do
					End += 1
				end
			end
			local Exponent = string.sub(Source, End, End)
			if Exponent == "e" or Exponent == "E" then
				local NextPosition = End + 1
				local Sign = string.sub(Source, NextPosition, NextPosition)
				if Sign == "+" or Sign == "-" then
					NextPosition += 1
				end
				if string.match(string.sub(Source, NextPosition, NextPosition), "%d") then
					End = NextPosition
					while End <= Length and string.match(string.sub(Source, End, End), "%d") do
						End += 1
					end
				end
			end
			local Text = string.sub(Source, Index, End - 1)
			local Number = tonumber(Text)
			if Number == nil then
				error(`Lua2Gui: invalid number "{Text}"`, 0)
			end
			table.insert(Tokens, { Kind = "number", Value = Number, Position = Index })
			Index = End
		elseif string.match(Char, "[%a_]") then
			local End = Index + 1
			while End <= Length and string.match(string.sub(Source, End, End), "[%w_]") do
				End += 1
			end
			table.insert(Tokens, { Kind = "name", Value = string.sub(Source, Index, End - 1), Position = Index })
			Index = End
		else
			table.insert(Tokens, { Kind = "symbol", Value = Char, Position = Index })
			Index += 1
		end
	end

	return Tokens
end

--@ parser
local Parser = {}
Parser.__index = Parser

local function NewParser(Tokens: { any }, Index: number)
	return setmetatable({ Tokens = Tokens, Index = Index }, Parser)
end

function Parser:Peek(Offset: number?)
	return self.Tokens[self.Index + (Offset or 0)]
end

function Parser:Fail(Message: string)
	local Token = self:Peek()
	local Position = Token and Token.Position or #self.Tokens
	error(`Lua2Gui: {Message} (token {self.Index}, near position {Position})`, 0)
end

function Parser:ExpectSymbol(Symbol: string)
	local Token = self:Peek()
	if not Token or Token.Kind ~= "symbol" or Token.Value ~= Symbol then
		self:Fail(`expected "{Symbol}"`)
	end
	self.Index += 1
end

function Parser:ParsePrimary()
	local Token = self:Peek()
	if not Token then
		self:Fail("expected a value")
	end

	if Token.Kind == "number" or Token.Kind == "string" then
		self.Index += 1
		return { Kind = Token.Kind, Value = Token.Value }
	end

	if Token.Kind == "symbol" then
		if Token.Value == "(" then
			self.Index += 1
			local Expression = self:ParseExpression()
			self:ExpectSymbol(")")
			return Expression
		elseif Token.Value == "{" then
			return self:ParseTable()
		elseif Token.Value == "-" then
			self.Index += 1
			return { Kind = "negate", Value = self:ParsePrimary() }
		end
	elseif Token.Kind == "name" then
		self.Index += 1
		if Token.Value == "true" or Token.Value == "false" then
			return { Kind = "boolean", Value = Token.Value == "true" }
		elseif Token.Value == "nil" then
			return { Kind = "nil" }
		end
		return { Kind = "name", Value = Token.Value }
	end

	self:Fail(`unexpected token "{tostring(Token.Value)}"`)
end

function Parser:ParseExpression()
	local Expression = self:ParsePrimary()

	while true do
		local Token = self:Peek()
		if not Token then
			break
		end

		if Token.Kind == "symbol" and Token.Value == "." then
			self.Index += 1
			local Name = self:Peek()
			if not Name or Name.Kind ~= "name" then
				self:Fail("expected a field name")
			end
			self.Index += 1
			Expression = { Kind = "field", Base = Expression, Name = Name.Value }
		elseif Token.Kind == "symbol" and Token.Value == "[" then
			self.Index += 1
			local Key = self:ParseExpression()
			self:ExpectSymbol("]")
			Expression = { Kind = "index", Base = Expression, Key = Key }
		elseif Token.Kind == "symbol" and Token.Value == "(" then
			self.Index += 1
			local Arguments = {}
			local NextToken = self:Peek()
			if not (NextToken and NextToken.Kind == "symbol" and NextToken.Value == ")") then
				while true do
					table.insert(Arguments, self:ParseExpression())
					local Separator = self:Peek()
					if Separator and Separator.Kind == "symbol" and Separator.Value == "," then
						self.Index += 1
					else
						break
					end
				end
			end
			self:ExpectSymbol(")")
			Expression = { Kind = "call", Callee = Expression, Arguments = Arguments }
		elseif Token.Kind == "symbol" and Token.Value == "{" then
			Expression = { Kind = "call", Callee = Expression, Arguments = { self:ParseTable() } }
		else
			break
		end
	end

	return Expression
end

function Parser:ParseTable()
	self:ExpectSymbol("{")
	local Entries = {}

	while true do
		local Token = self:Peek()
		if not Token then
			self:Fail("unfinished table")
		end
		if Token.Kind == "symbol" and Token.Value == "}" then
			self.Index += 1
			break
		end
		if Token.Kind == "symbol" and (Token.Value == "," or Token.Value == ";") then
			self.Index += 1
			continue
		end

		local Key = nil
		local NextToken = self:Peek(1)
		if Token.Kind == "name" and NextToken and NextToken.Kind == "symbol" and NextToken.Value == "=" then
			Key = Token.Value
			self.Index += 2
		end

		local Value = self:ParseExpression()
		table.insert(Entries, { Key = Key, Value = Value })

		local Separator = self:Peek()
		if Separator and Separator.Kind == "symbol" and (Separator.Value == "," or Separator.Value == ";") then
			self.Index += 1
		end
	end

	return { Kind = "table", Entries = Entries }
end

--@ evaluator
local Globals = {
	Axes = Axes,
	CFrame = CFrame,
	Color3 = Color3,
	ColorSequence = ColorSequence,
	ColorSequenceKeypoint = ColorSequenceKeypoint,
	Content = Content,
	Enum = Enum,
	Font = Font,
	Instance = Instance,
	NumberRange = NumberRange,
	NumberSequence = NumberSequence,
	NumberSequenceKeypoint = NumberSequenceKeypoint,
	PhysicalProperties = PhysicalProperties,
	Rect = Rect,
	UDim = UDim,
	UDim2 = UDim2,
	Vector2 = Vector2,
	Vector2int16 = Vector2int16,
	Vector3 = Vector3,
}

local function ResolvePath(Path: string)
	local Value: any = nil

	for Part in string.gmatch(Path, "[^%.]+") do
		if Value == nil then
			Value = Globals[Part]
		else
			Value = Value[Part]
		end

		if Value == nil then
			return nil
		end
	end

	return Value
end

local function Evaluate(Expression: {}, Environment: { [string]: any }): any
	local Kind = Expression.Kind

	if Kind == "number" or Kind == "string" or Kind == "boolean" then
		return Expression.Value
	elseif Kind == "nil" then
		return nil
	elseif Kind == "name" then
		local Name = Expression.Value
		local Local = Environment[Name]

		if Local ~= nil then
			return Local
		elseif Name == "game" then
			return game
		end

		local Global = Globals[Name]
		if Global ~= nil then
			return Global
		end

		local Abbreviation = Abbreviations[Name]
		if Abbreviation ~= nil then
			local Resolved = ResolvePath(Abbreviation)
			if Resolved ~= nil then
				return Resolved
			end
		end

		error(`Lua2Gui: unknown identifier "{Name}"`, 0)
	elseif Kind == "negate" then
		return -Evaluate(Expression.Value, Environment)
	elseif Kind == "field" then
		local Base = Evaluate(Expression.Base, Environment)

		if Base == game then
			local ServiceSuccess, Service = pcall(function()
				return game:GetService(Expression.Name)
			end)
			if ServiceSuccess then
				return Service
			end
		end

		local Success, Value = pcall(function()
			return (Base :: any)[Expression.Name]
		end)
		if not Success then
			error(`Lua2Gui: could not read field "{Expression.Name}": {Value}`, 0)
		end
		return Value
	elseif Kind == "index" then
		local Base = Evaluate(Expression.Base, Environment)
		local Key = Evaluate(Expression.Key, Environment)
		local Success, Value = pcall(function()
			return (Base :: any)[Key]
		end)
		if not Success then
			error(`Lua2Gui: could not index value: {Value}`, 0)
		end
		return Value
	elseif Kind == "call" then
		local Callable = Evaluate(Expression.Callee, Environment)
		if type(Callable) ~= "function" then
			error("Lua2Gui: attempted to call a value that is not a function", 0)
		end

		local Arguments = {}
		for Index, Argument in Expression.Arguments do
			Arguments[Index] = Evaluate(Argument, Environment)
		end

		return Callable(table.unpack(Arguments))
	elseif Kind == "table" then
		local Result = {}
		for _, Entry in Expression.Entries do
			local Value = Evaluate(Entry.Value, Environment)
			if Entry.Key ~= nil then
				Result[Entry.Key] = Value
			else
				table.insert(Result, Value)
			end
		end
		return Result
	end

	error(`Lua2Gui: unknown expression kind "{tostring(Kind)}"`, 0)
end

--@ converter
function Lua2Gui.Convert(Source: string): Instance?
	local Tokens = Tokenize(Source)

	local FunctionName = string.match(Source, "%-%-@ > FUNCTION_NAME = ([%w_]+)")
	if not FunctionName then
		FunctionName = "create"
		for Index, Token in Tokens do
			if Token.Kind == "name" and Token.Value == "function" then
				local Name = Tokens[Index + 1]
				if Name and Name.Kind == "name" then
					FunctionName = Name.Value
					break
				end
			end
		end
	end

	local Nodes = {}
	local Index = 1

	while Index <= #Tokens do
		local Token = Tokens[Index]
		local Open = Tokens[Index + 1]
		local Class = Tokens[Index + 2]

		if
			Token.Kind == "name"
			and Token.Value == FunctionName
			and Open
			and Open.Kind == "symbol"
			and Open.Value == "("
			and Class
			and Class.Kind == "string"
		then
			local Variable = nil
			local Assign = Tokens[Index - 1]
			local Identifier = Tokens[Index - 2]
			local LocalToken = Tokens[Index - 3]

			if
				Assign
				and Assign.Kind == "symbol"
				and Assign.Value == "="
				and Identifier
				and Identifier.Kind == "name"
				and LocalToken
				and LocalToken.Kind == "name"
				and LocalToken.Value == "local"
			then
				Variable = Identifier.Value
			end

			local NodeParser = NewParser(Tokens, Index + 3)
			local Properties = nil
			local NextToken = NodeParser:Peek()

			if NextToken and NextToken.Kind == "symbol" and NextToken.Value == "," then
				NodeParser.Index += 1
				Properties = NodeParser:ParseTable()
			end

			NodeParser:ExpectSymbol(")")
			table.insert(Nodes, {
				ClassName = Class.Value,
				Properties = Properties,
				Variable = Variable,
			})
			Index = NodeParser.Index
		else
			Index += 1
		end
	end

	if #Nodes == 0 then
		error("Lua2Gui: no Luauify instance calls were found in the script", 0)
	end

	local Environment = {}
	local Root: Instance? = nil

	for _, Node in Nodes do
		local Created, InstanceOrError = pcall(Instance.new, Node.ClassName)
		if not Created then
			error(`Lua2Gui: could not create "{Node.ClassName}": {InstanceOrError}`, 0)
		end

		local NewInstance = InstanceOrError :: Instance

		if Node.Properties then
			for _, Entry in Node.Properties.Entries do
				if Entry.Key == nil then
					error(`Lua2Gui: expected a property name in "{Node.ClassName}"`, 0)
				end

				local Evaluated, Value = pcall(Evaluate, Entry.Value, Environment)
				if not Evaluated then
					error(`Lua2Gui: {Node.ClassName}.{Entry.Key}: {Value}`, 0)
				end

				local Assigned, AssignmentError = pcall(function()
					(NewInstance :: any)[Entry.Key] = Value
				end)
				if not Assigned then
					error(`Lua2Gui: could not set {Node.ClassName}.{Entry.Key}: {AssignmentError}`, 0)
				end
			end
		end

		if Node.Variable ~= nil then
			Environment[Node.Variable] = NewInstance
		end

		if Root == nil then
			Root = NewInstance
		end
	end

	return Root
end

return Lua2Gui
