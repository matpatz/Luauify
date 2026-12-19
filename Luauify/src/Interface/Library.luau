--[[_

            |\      _,,,---,,_
      ZZZzz /,`.-'`'    -.  ;-;;,_
           |,4-  ) )-,_. ,\ (  `'-'
          '---''(_/--'  `-'\_)

--_]]

--\\ beginning
local Library = { POverrides = {}, PVOverrides = {}, Active = {} }
Library.__index = Library

--\\ dependencies
local TweenService = game:GetService("TweenService")
local Instances = script.Parent.Components

--\\ functions
local function Overwrite<T>(to_overwrite: T, overwrite_with: {}): T
	for index, value in next, overwrite_with do
		if type(value) == "table" and type(to_overwrite[index]) == "table" then
			Overwrite(to_overwrite[index], value)
		else
			to_overwrite[index] = value
		end
	end
	return to_overwrite
end

local function Tween(instance: Instance, propertyTable: { [string]: any }, play: boolean?)
	local T = TweenService:Create(
		instance,
		TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
		propertyTable
	)

	T:Play()
	return T
end

--\\ components
local Components = {}
Components.__index = Components

export type Checkbox = { Name: string?, State: boolean?, Callback: any? }
function Components:Checkbox(propertyTable: Checkbox)
	local props = Overwrite({
		Name = "",
		State = false,
		Callback = function(v)
			print(v)
		end,
	}, propertyTable or {})

	local Checkbox = Instances.CheckboxFrame:Clone() :: Frame
	Checkbox:WaitForChild("Title").Text = props.Name
	Checkbox.Parent = self.__container

	local BHolder = Checkbox.ButtonHolder
	function props:Set(state: boolean)
		props.State = state

		Tween(BHolder.Button.InnerIcon, { ImageTransparency = state and 0 or 1 })
		Tween(BHolder.Button, { BackgroundTransparency = state and 0 or 1 })
		Tween(Checkbox.Title, { TextTransparency = state and 0 or 0.5 })
		Tween(BHolder.SideIcon, { ImageTransparency = state and 0 or 0.5 })

		props.Callback(state)
	end

	BHolder.Button.MouseButton1Click:Connect(function()
		props:Set(not props.State)
	end)

	props:Set(props.State)
	return props
end

export type Input = { Name: string?, Text: string?, Placeholder: string?, Callback: any? }
function Components:Input(propertyTable: Input)
	local props = Overwrite({
		Name = "",
		Text = "",
		Placeholder = "",
		Callback = function(v)
			print(v)
		end,
	}, propertyTable or {})

	local InputFrame = Instances.InputFrame:Clone() :: Frame
	InputFrame.Parent = self.__container
	local Input = InputFrame.Content.Input :: TextBox

	InputFrame:WaitForChild("Title").Text = props.Name
	Input.Text = props.Text
	Input.PlaceholderText = props.Placeholder

	Input:GetPropertyChangedSignal("Text"):Connect(function()
		props.Text = Input.Text
		props.Callback(props.Text)
	end)

	Input.Focused:Connect(function()
		Tween(InputFrame.Title, { TextTransparency = 0 })
		Tween(Input, { TextTransparency = 0 })
		Tween(InputFrame.Content.ImageLabel, { ImageTransparency = 0 })
	end)

	Input.FocusLost:Connect(function()
		Tween(InputFrame.Title, { TextTransparency = 0.5 })
		Tween(Input, { TextTransparency = 0.5 })
		Tween(InputFrame.Content.ImageLabel, { ImageTransparency = 0.5 })
	end)

	return props
end

export type CodeInput = { Name: string?, Text: string?, Placeholder: string?, Height: number?, Callback: any? }
function Components:CodeInput(propertyTable: CodeInput)
	local props = Overwrite({
		Name = "",
		Text = "",
		Placeholder = "",
		Height = 120,
		Callback = function(v)
			print(v)
		end,
	}, propertyTable or {})

	local InputFrame = Instances.InputFrame:Clone() :: Frame
	InputFrame.Name = "CodeInput"
	InputFrame.Parent = self.__container
	InputFrame.Size = UDim2.new(1, 0, 0, props.Height)
	InputFrame.AutomaticSize = Enum.AutomaticSize.None

	local Layout = InputFrame:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	Layout.FillDirection = Enum.FillDirection.Vertical
	Layout.Padding = UDim.new(0, 5)
	Layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	Layout.VerticalAlignment = Enum.VerticalAlignment.Top
	Layout.HorizontalFlex = Enum.UIFlexAlignment.None

	local Title = InputFrame:WaitForChild("Title") :: TextLabel
	Title.Text = props.Name
	Title.TextXAlignment = Enum.TextXAlignment.Left

	local Content = InputFrame.Content :: Frame
	Content.AutomaticSize = Enum.AutomaticSize.None
	Content.Size = UDim2.new(1, 0, 1, -20)

	local ImageLabel = Content:FindFirstChild("ImageLabel")
	if ImageLabel then
		ImageLabel:Destroy()
	end

	local Input = Content.Input :: TextBox
	Input.AutomaticSize = Enum.AutomaticSize.None
	Input.Size = UDim2.new(1, 0, 1, 0)
	Input.Text = props.Text
	Input.PlaceholderText = props.Placeholder
	Input.MultiLine = true
	Input.TextWrapped = true
	Input.TextXAlignment = Enum.TextXAlignment.Left
	Input.TextYAlignment = Enum.TextYAlignment.Top
	Input.TextTransparency = 0.5

	Input:GetPropertyChangedSignal("Text"):Connect(function()
		props.Text = Input.Text
		props.Callback(props.Text)
	end)

	Input.Focused:Connect(function()
		Tween(Title, { TextTransparency = 0 })
		Tween(Input, { TextTransparency = 0 })
	end)

	Input.FocusLost:Connect(function()
		Tween(Title, { TextTransparency = 0.5 })
		Tween(Input, { TextTransparency = 0.5 })
	end)

	return props
end

export type Button = { Name: string?, Callback: any? }
function Components:Button(propertyTable: Button)
	local props = Overwrite({
		Name = "",
		Callback = function()
			print("clicked")
		end,
	}, propertyTable or {})

	local Button = script.Parent.Container.Buttons.ConvertSingle:Clone() :: TextButton
	Button.Name = "Button"
	Button.Text = props.Name
	Button.AnchorPoint = Vector2.new(0, 0)
	Button.Position = UDim2.new(0, 0, 0, 0)
	Button.LayoutOrder = 1
	Button.Parent = self.__container

	Button.MouseEnter:Connect(function()
		Tween(Button, { BackgroundColor3 = Color3.fromRGB(29, 29, 29), TextColor3 = Color3.fromRGB(225, 225, 225) })
	end)

	Button.MouseLeave:Connect(function()
		Tween(Button, { BackgroundColor3 = Color3.fromRGB(10, 10, 10), TextColor3 = Color3.fromRGB(225, 225, 225) })
	end)

	Button.MouseButton1Down:Connect(function()
		Tween(Button, { BackgroundColor3 = Color3.fromRGB(255, 255, 255), TextColor3 = Color3.fromRGB(0, 0, 0) })
	end)

	Button.MouseButton1Up:Connect(function()
		Tween(Button, { BackgroundColor3 = Color3.fromRGB(29, 29, 29), TextColor3 = Color3.fromRGB(225, 225, 225) })
	end)

	Button.MouseButton1Click:Connect(function()
		props.Callback()
	end)

	return props
end

export type List = { Name: string? }
export type ListItem = { LeftText: string?, RightText: string? }
function Components:List(propertyTable: List)
	local props = Overwrite({
		Name = "",
		Table = nil
	}, propertyTable or {})
	local Table = props.Table

	local Container = Instances.ListFrame:Clone()
	local TopContent = Container.TopContent :: Frame
	local Content = Container.ListContent :: Frame
	local Item = Content.Item :: Frame

	TopContent:WaitForChild("Title").Text = props.Name
	Container.Parent = self.__container

	local AddItem = TopContent.ButtonHolder.AddItem :: ImageButton
	AddItem.MouseButton1Click:Connect(function()
		props:Item()
	end)

	--\\ animations
	do
		AddItem.MouseEnter:Connect(function()
			Tween(AddItem, { ImageTransparency = 0.3 })
		end)

		AddItem.MouseLeave:Connect(function()
			Tween(AddItem, { ImageTransparency = 0.5 })
		end)

		AddItem.MouseButton1Down:Connect(function()
			Tween(AddItem, { ImageTransparency = 0 })
		end)

		AddItem.MouseButton1Up:Connect(function()
			Tween(AddItem, { ImageTransparency = 0.5 })
		end)
	end

	function props:Item(propertyTable: ListItem)
		local itemProps = Overwrite({
			LeftText = "",
			RightText = "",
		}, propertyTable or {})

		local Item = Item:Clone()
		local RemoveItem = Item.MiddleIcon :: ImageButton
		Item.Parent = Content
		Item.Visible = true

		local LeftInput = Item.LeftInput :: TextBox
		local RightInput = Item.RightInput :: TextBox
		LeftInput.Text = itemProps.LeftText
		RightInput.Text = itemProps.RightText

		RemoveItem.MouseEnter:Connect(function()
			Tween(RemoveItem, { ImageColor3 = Color3.fromRGB(255,0,0) })
		end)

		RemoveItem.MouseLeave:Connect(function()
			Tween(RemoveItem, { ImageColor3 = Color3.fromRGB(255,255,255) })
		end)

		local LastInput = LeftInput.Text
		local function update()
			local LatestInput = LeftInput.Text

			if LatestInput ~= LastInput then
				props.Table[LastInput] = nil
			end

			props.Table[LatestInput] = RightInput.Text
			LastInput = LatestInput
		end

		LeftInput:GetPropertyChangedSignal("Text"):Connect(update)
		RightInput:GetPropertyChangedSignal("Text"):Connect(update)

		RemoveItem.MouseButton1Click:Connect(function()
			if LastInput and props.Table[LastInput] then
				props.Table[LastInput] = nil
			end
			Item:Destroy()
		end)

		update()
		return itemProps
	end

	return props
end

export type Changelog = { Name: string, Text: string }
function Components:Changelog(propertyTable: Changelog)
	local props = Overwrite({
		Name = "",
		Text = ""
	}, propertyTable or {})

	local Container = Instances.Changelog:Clone() :: Frame
	Container.Parent = self.__container

	Container.TextLabel.Text = props.Name
	Container.Frame.TextLabel.Text = props.Text

	if props.Name == "" then
		Container.TextLabel.Visible = false
		Container.Frame.Position = UDim2.new(0, 0, 0, 0)
	end

	return props
end

--\\ interface
function Library:Window(propertyTable: {})
	local props = Overwrite({
		ConvertAll = nil :: TextButton,
		ConvertSingle = nil :: TextButton,
		Container = nil :: Frame,
		Information = nil :: Frame,
	}, {})

	local Container = script.Parent.Container:Clone()
	Library.Container = Container

	local TabButtons = Container.TabButtons :: Frame
	local TabHolder = Container.Tabs :: Frame
	local ConvertAll = Container.Buttons.ConvertAll :: TextButton
	local ConvertSingle = Container.Buttons.ConvertSingle

	props.ConvertAll = ConvertAll
	props.ConvertSingle = ConvertSingle
	props.Container = Container
	props.Information = Container.Information

	--\\ animations
	do
		ConvertAll.MouseEnter:Connect(function()
			Tween(
				ConvertAll,
				{ BackgroundColor3 = Color3.fromRGB(29, 29, 29), TextColor3 = Color3.fromRGB(225, 225, 225) }
			)
		end)
		ConvertAll.MouseLeave:Connect(function()
			Tween(
				ConvertAll,
				{ BackgroundColor3 = Color3.fromRGB(10, 10, 10), TextColor3 = Color3.fromRGB(225, 225, 225) }
			)
		end)
		ConvertAll.MouseButton1Down:Connect(function()
			Tween(ConvertAll, { BackgroundColor3 = Color3.fromRGB(255, 255, 255), TextColor3 = Color3.fromRGB(0, 0, 0) })
		end)
		ConvertAll.MouseButton1Up:Connect(function()
			Tween(
				ConvertAll,
				{ BackgroundColor3 = Color3.fromRGB(29, 29, 29), TextColor3 = Color3.fromRGB(225, 225, 225) }
			)
		end)
		
		--@ single
		ConvertSingle.MouseEnter:Connect(function()
			Tween(
				ConvertSingle,
				{ BackgroundColor3 = Color3.fromRGB(29, 29, 29), TextColor3 = Color3.fromRGB(225, 225, 225) }
			)
		end)
		ConvertSingle.MouseLeave:Connect(function()
			Tween(
				ConvertSingle,
				{ BackgroundColor3 = Color3.fromRGB(10, 10, 10), TextColor3 = Color3.fromRGB(225, 225, 225) }
			)
		end)
		ConvertSingle.MouseButton1Down:Connect(function()
			Tween(ConvertSingle, { BackgroundColor3 = Color3.fromRGB(255, 255, 255), TextColor3 = Color3.fromRGB(0, 0, 0) })
		end)
		ConvertSingle.MouseButton1Up:Connect(function()
			Tween(
				ConvertSingle,
				{ BackgroundColor3 = Color3.fromRGB(29, 29, 29), TextColor3 = Color3.fromRGB(225, 225, 225) }
			)
		end)
	end

	export type Tab = { Name: string? }
	function props:Tab(propertyTable: Tab)
		local props = Overwrite({
			Name = "",
		}, propertyTable or {})
		setmetatable(props, Components)

		local Container = Instances.TabFrame:Clone()
		local Button = Instances.TabButton:Clone()
		Container.Parent = TabHolder
		Button.Parent = TabButtons
		Button.Text = props.Name

		function props:Select()
			if Library.Active[1] and Library.Active[1] ~= Container then
				Library.Active[1].Visible = false
				Tween(Library.Active[2], { TextTransparency = 0.5, BackgroundTransparency = 1 })
			end
			Library.Active[1] = Container
			Library.Active[2] = Button
			Container.Visible = true
			Tween(Button, { TextTransparency = 0, BackgroundTransparency = 0 })
		end

		Button.MouseButton1Click:Connect(function()
			props:Select()
		end)

		--\\ animations
		do
			Button.MouseEnter:Connect(function()
				if Library.Active[2] == Button then
					return
				end
				Tween(Button, { TextTransparency = 0 })
			end)
			Button.MouseLeave:Connect(function()
				if Library.Active[2] == Button then
					return
				end
				Tween(Button, { TextTransparency = 0.5 })
			end)
		end

		props.__container = Container
		return props
	end

	return props
end

return Library
