--[[_

            |\      _,,,---,,_
      ZZZzz /,`.-'`'    -.  ;-;;,_
           |,4-  ) )-,_. ,\ (  `'-'
          '---''(_/--'  `-'\_)

--_]]

assert(plugin, "This script must be ran as a plugin in order for it to work.")

local Conversions = require(script.Parent.Modules.Conversions)
local Serialize = require(script.Parent.Modules.Serialize)
local Interface = require(script.Interface)

Conversions.Init(plugin)
Serialize.Init(plugin)
Interface.Init(plugin)

local Toolbar = plugin:CreateToolbar("Luauify v2")
local Open = Toolbar:CreateButton(
	"Open",
	"Launch Luauify v2",
	"rbxassetid://130477829457241"
); Open.ClickableWhenViewportHidden = true

local WidgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Float,
	false,
	false,
	300,
	400,
	300,
	400
)
local Widget = plugin:CreateDockWidgetPluginGuiAsync("LuauifyV2", WidgetInfo)
Widget.Title = "Luauify v1.2.4"

Interface.Create()
Interface.Frame.Parent = Widget
Open.Click:Connect(function()
	Widget.Enabled = not Widget.Enabled
end)
