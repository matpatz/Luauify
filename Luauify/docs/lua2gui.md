# lua2gui input reference

`lua2gui` is the reverse direction of Luauify's Convert buttons. It accepts a Luau script, reads the instance factory calls in that script, and creates the described instances in the open Studio place. It does not execute the script.

This page documents the input format for Luauify v1.2.4, including the custom function name setting.

Original Luauify by [@Tipol2122](https://create.roblox.com/store/asset/75681702263615/Luauify-Gui2Lua)

Repository: [github.com/matpatz/Luauify](https://github.com/matpatz/Luauify)

## Factory function name

An instance factory call has this shape:

```lua
<factory>("ClassName", { Property = value })
```

The factory name is chosen from the pasted script, in this order:

1. The value in the first header line matching `--@ > FUNCTION_NAME = <name>`.
2. Otherwise, the first function declaration in the script (`function <name>`).
3. Otherwise, `create`.

Luauify always writes the header line when it generates output, including the helper function below it. That means generated output keeps working if you change the Function Name setting after generating it.

The Function Name setting affects what Luauify writes during conversion. `lua2gui` does not read the current setting. It reads the name that is already in the pasted script, and every factory call in that script must use the same name.

A custom name must be a valid Luau identifier, for example `build`, `makeUI`, or `createUI_2`. The name is case sensitive.

You can write a minimal input for lua2gui without the helper body:

```lua
--@ > FUNCTION_NAME = build

local Root = build("Frame", {
	Parent = game.StarterGui,
	Name = "Example",
	Size = UDim2.new(0, 160, 0, 80),
})
```

The helper function is never called by lua2gui. It is optional unless you need the first-function-declaration fallback. Do not put another function before the factory helper if you rely on that fallback.

## Conversion behavior

- Calls are processed in script order. Each factory call creates one instance with `Instance.new`.
- `local Name = <factory>(...)` binds the created instance to `Name`. Later calls can use `Parent = Name`. Use a unique valid identifier for each binding.
- A factory call without `local Name =` is still created. Use that form only for instances that no later call needs to reference.
- `Parent` can be a variable bound by an earlier call, a path starting with `game` such as `game.StarterGui` or `game.Workspace.MyFolder`, or it can be omitted. Use bracket string indexing for names with spaces, for example `game.Workspace["My Folder"].Target`.
- Every call is created even if there are several top-level calls. The first created instance is selected in Studio after a successful conversion.
- A successful conversion is recorded with `ChangeHistoryService` and can be undone with Studio's Undo.
- Conversion stops at the first parse error or failed property assignment and reports `Luauify: ...` as a warning. Instances already created earlier in that attempt are not rolled back. Check the Output window after a conversion.

## Accepted script shape

```lua
--@ > FUNCTION_NAME = create

local Root = create("Frame", {
	Parent = game.StarterGui,
	Name = "Root",
	Size = UDim2.new(0, 240, 0, 96),
}) :: Frame

local Corner = create("UICorner", {
	Parent = Root,
	Name = "Corner",
	CornerRadius = UDim.new(0, 8),
})

create("TextLabel", {
	Parent = Root,
	Name = "Title",
	Text = "Hello",
})
```

The rules below describe what the parser accepts:

- The first argument to a factory call must be a quoted class name. The optional second argument must be a table constructor.
- Property keys in the table are bare identifiers, for example `Size = ...`. Bracket string keys such as `["Size"] = ...` are not accepted.
- Commas and semicolons between table entries are accepted. Trailing commas are accepted.
- String literals use single or double quotes, or long brackets (`[[ ... ]]`, `[==[ ... ]==]`). A newline immediately after the opening long bracket is trimmed, as in Luau.
- Line comments (`--`) and block comments (`--[[ ... ]]`, `--[==[ ... ]==]`) are both accepted and ignored.
- Type annotations such as `:: Frame` are optional and ignored. They may appear after a factory call.
- Only the expressions listed under Supported values are evaluated. Arithmetic, string concatenation, conditionals, loops, user-defined functions, `require`, events, and other runtime code are not executed.

## Supported values

Values are limited to literals, table constructors, field access, calls on the globals listed below, and references to instances bound by earlier factory calls.

### Literals

- Numbers: `42`, `-12.5`, `1e3`, and hex `0xFF`, `-0x10`
- Booleans: `true`, `false`
- Strings: `"Hello"`, `'Hello'`, with standard backslash escapes, and long bracket strings `[[Hello]]`, `[==[Hello]]`
- `nil`

### Enums

```lua
Enum.AutomaticSize.Y
Enum.FontWeight.Medium
Enum.TextXAlignment.Left
```

### GUI and instance values

| Type | Syntax to emit |
| --- | --- |
| Color3 | `Color3.fromRGB(255, 128, 0)` |
| UDim | `UDim.new(0, 8)` |
| UDim2 | `UDim2.new(0.5, 0, 0, 100)`, `UDim2.fromScale(1, 1)`, `UDim2.fromOffset(16, 16)` |
| Vector2 | `Vector2.new(0.5, 0)` |
| Vector3 | `Vector3.new(0, 10, 0)` |
| Vector2int16 | `Vector2int16.new(2, 2)` |
| Font | `Font.new("rbxassetid://12187365364", Enum.FontWeight.Medium, Enum.FontStyle.Normal)` |
| Content | `Content.fromUri("rbxassetid://98795997584051")` |
| ColorSequence | `ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 0, 0)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)) })` |
| NumberSequence | `NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })` |
| NumberRange | `NumberRange.new(0, 1)` |
| CFrame | `CFrame.new(0, 0, 0)` |
| Rect | `Rect.new(Vector2.new(0, 0), Vector2.new(100, 100))` |
| PhysicalProperties | `PhysicalProperties.new(0.7, 0.3, 0.5, 1, 1)` |
| Axes | `Axes.new(Enum.Axis.X, Enum.Axis.Z)` |
| Instance | `Instance.new("Frame")` |

The call `ColorSequence.new{ ... }` without parentheses is also accepted because Luauify emits that form. `NumberSequence.new{ ... }` works the same way.

The following globals are available: `Axes`, `CFrame`, `Color3`, `ColorSequence`, `ColorSequenceKeypoint`, `Content`, `Enum`, `Font`, `Instance`, `NumberRange`, `NumberSequence`, `NumberSequenceKeypoint`, `PhysicalProperties`, `Rect`, `UDim`, `UDim2`, `Vector2`, `Vector2int16`, and `Vector3`. Calls to constructors on these globals work when their arguments are supported values.

### Bound instance values

`Parent = VariableName` refers to an instance that was bound with `local VariableName = <factory>(...)` earlier in the same script. `Parent = game.StarterGui` creates the instance directly under `StarterGui`. A root instance can be a `ScreenGui`, `Frame`, or another class accepted by `Instance.new`.

### Abbreviations

Luauify can generate abbreviated output when Abbreviate Properties is enabled. lua2gui resolves the abbreviations in `Luauify/src/Modules/Properties.luau`. For example, it accepts `RGB(255, 128, 0)` for `Color3.fromRGB(255, 128, 0)`, `UD2(0, 0, 0, 100)` for `UDim2.new(0, 0, 0, 100)`, `UFO(16, 16)` for `UDim2.fromOffset(16, 16)`, `UFS(1, 1)` for `UDim2.fromScale(1, 1)`, `UD(0, 8)` for `UDim.new(0, 8)`, `V2(0.5, 0)` for `Vector2.new(0.5, 0)`, `FN("rbxassetid://12187365364", FW.Medium, FS.Normal)` for `Font.new(...)`, and `FW.Medium` for `Enum.FontWeight.Medium`.

When writing new input for lua2gui, use the full names in the table above. Leave existing Luauify output abbreviations unchanged when pasting it back in.

## Recommended example for generated UI

```lua
--@ generated using Luauify
--@ generation settions:
--@ > ADD_COMMENTS = false
--@ > FUNCTION_NAME = build
--@ > USE_COMPRESSION = false
--@ > ABBREVIATE_PROPERTIES = false

local function build(class: string, properties: {}?): Instance | boolean
	local success, instance = pcall(Instance.new, class)

	if not success then
		return false
	end

	if properties then
		for key, value in next, properties do
			local succ, err = pcall(function()
				(instance :: any)[key] = value
			end)

			if not succ then
				warn(err)
				return false
			end
		end
	end

	return instance
end

local ExampleGui = build("ScreenGui", {
	Parent = game.StarterGui,
	Name = "Lua2GuiExample",
	Enabled = true,
}) :: ScreenGui

local Card = build("Frame", {
	Parent = ExampleGui,
	Name = "Card",
	Size = UDim2.new(0, 240, 0, 96),
	Position = UDim2.fromOffset(24, 24),
	BackgroundColor3 = Color3.fromRGB(24, 24, 28),
	BorderSizePixel = 0,
}) :: Frame

local Corner = build("UICorner", {
	Parent = Card,
	Name = "Corner",
	CornerRadius = UDim.new(0, 8),
})

build("TextLabel", {
	Parent = Card,
	Name = "Title",
	Size = UDim2.new(1, -24, 0, 20),
	Position = UDim2.fromOffset(12, 12),
	BackgroundTransparency = 1,
	FontFace = Font.new("rbxassetid://12187365364", Enum.FontWeight.Medium, Enum.FontStyle.Normal),
	Text = "Built from lua2gui input",
	TextColor3 = Color3.fromRGB(240, 240, 240),
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Left,
})
```

## Checklist for agents

1. Decide the class and parent for every instance.
2. Start with `--@ > FUNCTION_NAME = <name>` and use that same `<name>` for every factory call. Use `create` unless there is a reason to choose another valid identifier.
3. Emit the root first and parent it to `game.StarterGui` for UI that should live in StarterGui.
4. Bind a local variable for every instance that a later call will use as a Parent.
5. Emit only literal values and the constructors listed above. Do not write runtime logic.
6. Give every instance an explicit `Name` and set only writable properties for its class.
7. Keep the script flat and ordered from parent to children.
