local colors = require("colors")
local icons = require("icons")
local settings = require("settings")
local app_icons = require("helpers.app_icons")

local spaces, brackets = {}, {}

for i = 1, 10, 1 do
	local display = (i >= 8) and 2 or 1
	local space = sbar.add("item", "space." .. i, {
		display = display,
		icon = {
			font = { family = settings.font.numbers },
			string = i,
			padding_left = 15,
			padding_right = 8,
			color = colors.white,
			highlight_color = colors.red,
		},
		label = {
			padding_right = 20,
			color = colors.grey,
			highlight_color = colors.white,
			font = "sketchybar-app-font:Regular:16.0",
			y_offset = -1,
		},
		padding_right = 1,
		padding_left = 1,
		background = {
			color = colors.bg1,
			border_width = 1,
			height = 26,
			border_color = colors.black,
		},
		popup = { background = { border_width = 5, border_color = colors.black } },
	})

	spaces[i] = space

	-- Single item bracket for space items to achieve double border on highlight
	brackets[i] = sbar.add("bracket", { space.name }, {
		background = {
			color = colors.transparent,
			border_color = colors.bg2,
			height = 28,
			border_width = 2,
		},
	})

	-- Padding space
	sbar.add("item", "space.padding." .. i, {
		display = display,
		script = "",
		width = settings.group_paddings,
	})

	local space_popup = sbar.add("item", {
		position = "popup." .. space.name,
		padding_left = 5,
		padding_right = 0,
		background = {
			drawing = true,
			image = {
				corner_radius = 9,
				scale = 0.2,
			},
		},
	})

	space:subscribe("mouse.clicked", function(env)
		if env.BUTTON == "other" then
			space_popup:set({ background = { image = "space." .. i } })
			space:set({ popup = { drawing = "toggle" } })
		elseif env.BUTTON ~= "right" then
			sbar.exec("aerospace workspace " .. i)
		end
	end)

	space:subscribe("mouse.exited", function(_)
		space:set({ popup = { drawing = false } })
	end)
end

-- Native window events can miss changes on a hidden workspace. Reconcile once a minute.
local observer = sbar.add("item", "aerospace.observer", {
	drawing = false,
	updates = true,
	update_freq = 60,
})

local spaces_indicator = sbar.add("item", {
	padding_left = -3,
	padding_right = 0,
	icon = {
		padding_left = 8,
		padding_right = 9,
		color = colors.grey,
		string = icons.switch.on,
	},
	label = {
		width = 0,
		padding_left = 0,
		padding_right = 8,
		string = "Spaces",
		color = colors.bg1,
	},
	background = {
		color = colors.with_alpha(colors.grey, 0.0),
		border_color = colors.with_alpha(colors.bg1, 0.0),
	},
})

local focused
local function highlight(i, selected)
	if not spaces[i] then
		return
	end
	spaces[i]:set({
		icon = { highlight = selected },
		label = { highlight = selected },
		background = { border_color = selected and colors.black or colors.bg2 },
	})
	brackets[i]:set({ background = { border_color = selected and colors.grey or colors.bg2 } })
end

local function set_focus(i)
	if i and focused ~= i then
		highlight(focused, false)
		highlight(i, true)
		focused = i
	end
end

local labels = {}
local function update_labels(output)
	local next_labels, seen = {}, {}
	for i = 1, #spaces do
		next_labels[i], seen[i] = "", {}
	end
	for line in output:gmatch("[^\r\n]+") do
		local workspace, app = line:match("^(%d+)|(.+)$")
		local i = tonumber(workspace)
		if spaces[i] and not seen[i][app] then
			seen[i][app] = true
			next_labels[i] = next_labels[i] .. (app_icons[app] or app_icons.Default)
		end
	end
	for i, label in ipairs(next_labels) do
		if label == "" then
			label = "—"
		end
		if labels[i] ~= label then
			spaces[i]:set({ label = label })
			labels[i] = label
		end
	end
end

-- Coalesce bursts and keep at most one window snapshot in flight.
local pending, busy, dirty = false, false, false
local function refresh()
	if busy then
		dirty = true
		return
	end
	if pending then
		return
	end
	pending = true
	sbar.delay(0.15, function()
		pending, busy = false, true
		sbar.exec("aerospace list-windows --all --format '%{workspace}|%{app-name}'", function(output, code)
			busy = false
			if code == 0 then
				update_labels(output)
			end
			if dirty then
				dirty = false
				refresh()
			end
		end)
	end)
end

-- A focused workspace may be empty, so recover focus separately at startup and on wake.
local focus_version = 0
local function reconcile()
	local version = focus_version
	sbar.exec("aerospace list-workspaces --focused", function(output, code)
		if code == 0 and version == focus_version then
			set_focus(tonumber(output))
		end
	end)
	refresh()
end

observer:subscribe("aerospace_workspace_change", function(env)
	focus_version = focus_version + 1
	set_focus(tonumber(env.FOCUSED_WORKSPACE))
	refresh()
end)
observer:subscribe({ "space_windows_change", "front_app_switched" }, refresh)
observer:subscribe({ "routine", "system_woke", "display_change" }, reconcile)
reconcile()

spaces_indicator:subscribe("swap_menus_and_spaces", function(env)
	local currently_on = spaces_indicator:query().icon.value == icons.switch.on
	spaces_indicator:set({
		icon = currently_on and icons.switch.off or icons.switch.on,
	})
end)

spaces_indicator:subscribe("mouse.entered", function(env)
	sbar.animate("tanh", 30, function()
		spaces_indicator:set({
			background = {
				color = { alpha = 1.0 },
				border_color = { alpha = 1.0 },
			},
			icon = { color = colors.bg1 },
			label = { width = "dynamic" },
		})
	end)
end)

spaces_indicator:subscribe("mouse.exited", function(env)
	sbar.animate("tanh", 30, function()
		spaces_indicator:set({
			background = {
				color = { alpha = 0.0 },
				border_color = { alpha = 0.0 },
			},
			icon = { color = colors.grey },
			label = { width = 0 },
		})
	end)
end)

spaces_indicator:subscribe("mouse.clicked", function(env)
	sbar.trigger("swap_menus_and_spaces")
end)
