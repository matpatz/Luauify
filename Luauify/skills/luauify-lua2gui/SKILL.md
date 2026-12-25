---
name: luauify-lua2gui
description: Write Luau scripts that the Luauify v1.2.4 lua2gui tab converts into Roblox Studio UI.
---

# Author Luau for Luauify v1.2.4 lua2gui

Use this skill when asked to create UI through the lua2gui tab in Luauify v1.2.4, or to write Luauify input that rebuilds UI in Studio.

lua2gui parses the script and creates instances with `Instance.new`. It does not run the script. Emit a flat list of factory calls, not a program that builds UI at runtime.

Original Luauify by [@Tipol2122](https://create.roblox.com/store/asset/75681702263615/Luauify-Gui2Lua).

Read `Luauify/docs/lua2gui.md` in the [Luauify repository](https://github.com/matpatz/Luauify) when it is available. It is the source of truth for this format.

## Output shape

Start with a factory-name marker. Use the same name for every factory call.

```lua
--@ > FUNCTION_NAME = build

local Root = build("Frame", {
	Parent = game.StarterGui,
	Name = "Root",
	Size = UDim2.new(0, 240, 0, 96),
}) :: Frame

build("TextLabel", {
	Parent = Root,
	Name = "Title",
	Text = "Hello",
})
```

The helper function in full Luauify output is optional for lua2gui. A factory-name marker plus factory calls is enough. If you include a helper, put it before any other function.

## Factory name rules

lua2gui picks the factory name in this order:

1. The value in the first `--@ > FUNCTION_NAME = <name>` header line.
2. Otherwise, the first `function <name>` declaration in the script.
3. Otherwise, `create`.

The Function Name setting only changes what Luauify writes when it generates a script. lua2gui does not read that setting. Keep the custom name that is already in existing Luauify output. For new code, prefer `create` or use a valid identifier such as `build` and keep it consistent.

## Required rules

- Use one root instance first. For UI, set its `Parent = game.StarterGui`.
- Bind every instance that will be a later Parent: `local Panel = create("Frame", { ... })`.
- Use a unique valid identifier for each binding.
- Put every call after the call that creates its Parent.
- Give each instance an explicit `Name` and only writable properties for its class.
- Use only literal values, table constructors, enum paths, and the supported constructors below.
- Line comments (`--`) and block comments (`--[[ ... ]]`, `--[==[ ... ]==]`) are both accepted and ignored. Long bracket strings (`[[ ... ]]`, `[==[ ... ]==]`) are supported as string values.
- Use bare table keys: `Size = ...`, not `["Size"] = ...`.
- Type annotations such as `:: Frame` are optional and ignored.

## Supported values

- Numbers (decimal, scientific, and hex such as `0xFF` or `-0x10`), booleans, quoted strings, long bracket strings, and `nil`
- `Enum.EnumType.Item`, for example `Enum.AutomaticSize.Y`
- `Color3.fromRGB(r, g, b)`
- `UDim.new(scale, offset)`
- `UDim2.new(scaleX, offsetX, scaleY, offsetY)`
- `UDim2.fromScale(scaleX, scaleY)`
- `UDim2.fromOffset(offsetX, offsetY)`
- `Vector2.new(x, y)`, `Vector3.new(x, y, z)`, `Vector2int16.new(x, y)`
- `Font.new("rbxassetid://12187365364", Enum.FontWeight.Medium, Enum.FontStyle.Normal)`
- `Content.fromUri("rbxassetid://98795997584051")`
- `ColorSequence.new({ ColorSequenceKeypoint.new(time, color), ... })`
- `NumberSequence.new({ NumberSequenceKeypoint.new(time, value), ... })`
- `NumberRange.new(min, max)`
- `CFrame.new(0, 0, 0)`
- `Rect.new(Vector2.new(0, 0), Vector2.new(100, 100))`
- `PhysicalProperties.new(density, friction, elasticity, frictionWeight, elasticityWeight)`
- `Axes.new(Enum.Axis.X, Enum.Axis.Z)`
- `Instance.new("Frame")`

`ColorSequence.new{ ... }` and `NumberSequence.new{ ... }` without parentheses are also accepted.

Available constructor globals: `Axes`, `CFrame`, `Color3`, `ColorSequence`, `ColorSequenceKeypoint`, `Content`, `Enum`, `Font`, `Instance`, `NumberRange`, `NumberSequence`, `NumberSequenceKeypoint`, `PhysicalProperties`, `Rect`, `UDim`, `UDim2`, `Vector2`, `Vector2int16`, `Vector3`.

Abbreviations from Luauify's Abbreviate Properties setting are accepted too. Examples: `RGB(...)`, `UD2(...)`, `UFO(...)`, `UFS(...)`, `UD(...)`, `V2(...)`, `FN(...)`, `FW.Medium`, `FS.Normal`, `CSK(...)`, `CS{ ... }`. New code should use the full names above. Leave abbreviations intact in existing Luauify output.

## Parent references

`Parent` may be:

- `game.StarterGui`
- another path starting with `game`, for example `game.Workspace.MyFolder`
- a variable bound earlier with `local VariableName = create(...)`
- omitted, which leaves the instance unparented

Use bracket string indexing for a name containing spaces, for example `game.Workspace["My Folder"].Target`.

## Limits

lua2gui does not evaluate arithmetic, string concatenation, conditions, loops, user-defined functions, `require`, events, waits, or other runtime code. Do not use variables for non-instance values. Only calls to the factory function are turned into instances.

The first created instance is selected after success. Conversion stops at the first error and does not roll back instances already created. Keep the script within the supported format to avoid partial results.

## Checklist

1. Pick the class, name, parent, and properties for every instance.
2. Put the function-name marker first.
3. Emit the root call first.
4. Bind a variable for every instance used as a Parent later.
5. Use only supported literal values and constructors.
6. Keep all calls in parent-before-child order.
