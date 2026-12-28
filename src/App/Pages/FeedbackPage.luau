--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)
local PropertyRow = require(script.Parent.Parent.Components.PropertyRow)
local Select = require(script.Parent.Parent.Components.Select)
local TextInput = require(script.Parent.Parent.Components.TextInput)
local Button = require(script.Parent.Parent.Components.Button)
local Feedback = require(script.Parent.Parent.Modules.Feedback)
local Analytics = require(script.Parent.Parent.Modules.Analytics)

local Children = Fusion.Children
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local ROW_HEIGHT = 32
local MESSAGE_HEIGHT = 140

local function FeedbackPage(scope: Scope)
	local alive = true
	table.insert(scope, function()
		alive = false
	end)

	local category = scope:Value(nil :: string?)
	local message = scope:Value("")
	local sending = scope:Value(false)
	local status = scope:Value("")
	local failed = scope:Value(false)

	local function heading(order: number, text: string)
		return scope:New "TextLabel" {
			Name = "Heading",
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 16),
			BackgroundTransparency = 1,
			Font = Theme.Typography.FontBold,
			Text = text,
			TextSize = Theme.Typography.SizeMD,
			TextColor3 = Theme.Colors.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
		}
	end

	local function hint(order: number, text: string)
		return scope:New "TextLabel" {
			Name = "Hint",
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Theme.Typography.Font,
			Text = text,
			TextSize = Theme.Typography.SizeMD,
			TextColor3 = Theme.Colors.Muted,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
		}
	end

	local canSubmit = scope:Computed(function(use)
		if use(sending) then
			return false
		end
		return Feedback.validate(use(message), use(category))
	end)

	local function submit()
		if peek(sending) then
			return
		end
		local currentCategory = peek(category)
		local currentMessage = peek(message)
		local valid, reason = Feedback.validate(currentMessage, currentCategory)
		if not valid then
			failed:set(true)
			status:set(reason or "Couldn't send feedback.")
			return
		end
		if currentCategory ~= "bug" and currentCategory ~= "feature" then
			return
		end

		sending:set(true)
		failed:set(false)
		status:set("Sending...")
		task.spawn(function()
			local ok, err = Feedback.submit(currentMessage, currentCategory)
			if not alive then
				return
			end
			sending:set(false)
			if ok then
				local trimmed = (string.gsub(currentMessage, "^%s+", ""):gsub("%s+$", ""))
				Analytics.feedbackSubmitted(trimmed, currentCategory)
				failed:set(false)
				status:set("Thanks. Your feedback was sent.")
				message:set("")
				category:set(nil)
				return
			end
			failed:set(true)
			status:set(err or "Couldn't send feedback. Try again.")
		end)
	end

	return scope:New "Frame" {
		Name = "FeedbackPage",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = {
			Layout.List(scope, { Gap = Theme.Spacing.SM }),
			Layout.Pad(scope, { All = Theme.Spacing.MD }),

			heading(1, "Feedback"),
			hint(2, "Tell us about a bug or an idea. Your feedback helps improve TowerLab. No Roblox account information is collected."),

			PropertyRow(scope, {
				LayoutOrder = 3,
				Label = "Category",
				Control = Select(scope, {
					Value = category,
					Placeholder = "Select",
					Options = {
						{ Value = "feature", Label = "Feature" },
						{ Value = "bug", Label = "Bug" },
					},
					Disabled = sending,
					OnChange = function(value)
						if value ~= "bug" and value ~= "feature" then
							return
						end
						category:set(value)
					end,
				}),
			}),

			scope:New "Frame" {
				Name = "MessageSlot",
				LayoutOrder = 4,
				Size = UDim2.new(1, 0, 0, MESSAGE_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					TextInput(scope, {
						Value = message,
						Placeholder = "What happened, or what should we add?",
						MultiLine = true,
						Disabled = sending,
					}),
				},
			},

			scope:New "Frame" {
				Name = "SubmitSlot",
				LayoutOrder = 5,
				Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					Button(scope, {
						Text = "Submit",
						Variant = "Solid",
						Color = "Primary",
						Fill = true,
						Disabled = scope:Computed(function(use)
							return not use(canSubmit)
						end),
						OnClick = submit,
					}),
				},
			},

			scope:New "TextLabel" {
				Name = "Status",
				LayoutOrder = 6,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Font = Theme.Typography.Font,
				Text = status,
				TextSize = Theme.Typography.SizeMD,
				TextColor3 = scope:Computed(function(use)
					if use(failed) then
						return use(Theme.Colors.Accent)
					end
					return use(Theme.Colors.Muted)
				end),
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Visible = scope:Computed(function(use)
					return use(status) ~= ""
				end),
			},
		},
	}
end

return FeedbackPage