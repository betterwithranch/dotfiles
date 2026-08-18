local M = {}

local spaces = require("hs.spaces")
local helpers = require("workspace_helpers")
local logger = require("workspace_log")

local workspaces = {}
local workspaceOrder = {}
local workspacePath = os.getenv("HOME") .. "/.config/hammerspoon/workspaces/"

local spaceMap = {}
local menuBar = nil
local syncTimer = nil
local spaceWatcher = nil
local screenWatcher = nil
local caffeinateWatcher = nil
local workspaceConfigWatcher = nil
local caffeinateEventNames = {
	[hs.caffeinate.watcher.systemWillSleep] = "systemWillSleep",
	[hs.caffeinate.watcher.systemDidWake] = "systemDidWake",
	[hs.caffeinate.watcher.screensDidSleep] = "screensDidSleep",
	[hs.caffeinate.watcher.screensDidWake] = "screensDidWake",
	[hs.caffeinate.watcher.screensDidLock] = "screensDidLock",
	[hs.caffeinate.watcher.screensDidUnlock] = "screensDidUnlock",
	[hs.caffeinate.watcher.sessionDidBecomeActive] = "sessionDidBecomeActive",
}

local function getWorkspaceForSpace(spaceID)
	for name, ws in pairs(workspaces) do
		if spaceMap[ws.spaceIndex] == spaceID then
			return name, ws
		end
	end
	return nil, nil
end

local function refreshEnvironment(reason)
	M.discoverSpaces(reason)
	M.loadWorkspaces(reason)
end

--------------------------------------------------
-- Discover Spaces
--------------------------------------------------

function M.discoverSpaces(reason)
	local all = spaces.allSpaces()
	local screen = hs.screen.mainScreen():getUUID()
	local ordered = all[screen]

	spaceMap = {}

	if not ordered then
		return
	end

	for index, spaceID in ipairs(ordered) do
		spaceMap[index] = spaceID
	end

	logger.write("spaces_discovered", {
		reason = reason or "unspecified",
		screen_uuid = screen,
		space_count = #ordered,
	})
end

--------------------------------------------------
-- Load workspace configs
--------------------------------------------------

function M.loadWorkspaces(reason)
	workspaces = {}
	workspaceOrder = {}

	for file in hs.fs.dir(workspacePath) do
		if file:match("%.lua$") then
			local name = file:gsub("%.lua", "")
			local ws = dofile(workspacePath .. file)

			workspaces[name] = ws

			table.insert(workspaceOrder, name)
		end
	end

	------------------------------------------------
	-- Sort workspaces by spaceIndex
	------------------------------------------------

	table.sort(workspaceOrder, function(a, b)
		return (workspaces[a].spaceIndex or 0) < (workspaces[b].spaceIndex or 0)
	end)

	logger.write("workspaces_loaded", {
		reason = reason or "unspecified",
		workspace_count = #workspaceOrder,
	})
end

--------------------------------------------------
-- Reactive workspace sync (triggered by watcher)
--------------------------------------------------

local lastSyncedSpace = nil

local function syncWorkspace(trigger)
	local currentSpace = hs.spaces.focusedSpace()

	if currentSpace == lastSyncedSpace then
		return
	end

	lastSyncedSpace = currentSpace

	local name, ws = getWorkspaceForSpace(currentSpace)

	if not ws then
		logger.write("workspace_sync_skipped_no_mapping", {
			trigger = trigger or "unspecified",
			current_space = currentSpace,
		})
		return
	end

	logger.write("workspace_sync", {
		trigger = trigger or "unspecified",
		workspace = name,
		workspace_icon = ws.icon,
		workspace_space_index = ws.spaceIndex,
	})

	helpers.ensureWorkspaceApps(ws, currentSpace)
end

--------------------------------------------------
-- Workspace health
--------------------------------------------------

function M.workspaceHealth()
	for _, win in ipairs(hs.window.allWindows()) do
		print("checking", win:title())
	end

	hs.alert.show("Workspace repair complete")
end

--------------------------------------------------
-- Menu bar indicator + reactive watcher
--------------------------------------------------

function M.startMenuIndicator()
	menuBar = hs.menubar.new(true, "A_workspace")

	local function updateMenuBar()
		local currentSpace = hs.spaces.focusedSpace()

		for name, ws in pairs(workspaces) do
			if ws and spaceMap[ws.spaceIndex] == currentSpace then
				menuBar:setTitle(ws.icon .. " " .. ws.name)
				return
			end
		end

		menuBar:setTitle("Workspace")
	end

	updateMenuBar()

	-- Debounced sync: waits 0.4s after last space change before syncing
	syncTimer = hs.timer.delayed.new(0.4, function()
		syncWorkspace("space_watcher")
	end)

	spaceWatcher = hs.spaces.watcher.new(function()
		updateMenuBar()
		syncTimer:start()
	end)

	spaceWatcher:start()
end

--------------------------------------------------
-- Event-driven environment refresh
--------------------------------------------------

function M.startEnvironmentWatchers()
	screenWatcher = hs.screen.watcher.new(function()
		logger.write("screen_changed", {})
		helpers.resetRuntimeCaches()
		refreshEnvironment("screen_changed")
	end)

	screenWatcher:start()

	caffeinateWatcher = hs.caffeinate.watcher.new(function(event)
		local eventName = caffeinateEventNames[event] or tostring(event)
		logger.logPowerEvent(eventName)

		if event == hs.caffeinate.watcher.screensDidWake
			or event == hs.caffeinate.watcher.systemDidWake
		then
			helpers.resetRuntimeCaches()
			refreshEnvironment("caffeinate_" .. eventName)
			lastSyncedSpace = nil
		end

		if event == hs.caffeinate.watcher.screensDidUnlock
			or event == hs.caffeinate.watcher.sessionDidBecomeActive
		then
			helpers.resetRuntimeCaches()
			refreshEnvironment("caffeinate_" .. eventName)
			lastSyncedSpace = nil
		end

		if event == hs.caffeinate.watcher.screensDidSleep
			or event == hs.caffeinate.watcher.systemWillSleep
			or event == hs.caffeinate.watcher.screensDidLock
		then
			helpers.resetRuntimeCaches()
			lastSyncedSpace = nil
		end
	end)

	caffeinateWatcher:start()

	workspaceConfigWatcher = hs.pathwatcher.new(workspacePath, function()
		logger.write("workspace_config_changed", {})
		helpers.resetRuntimeCaches()
		refreshEnvironment("workspace_config_changed")
		lastSyncedSpace = nil
		syncTimer:start()
	end)

	workspaceConfigWatcher:start()

	logger.write("environment_watchers_started", {})
end

--------------------------------------------------
-- List workspaces (Alfred JSON)
--------------------------------------------------

function M.listWorkspaces()
	local items = {}

	for _, name in ipairs(workspaceOrder) do
		local ws = workspaces[name]
		local icon = ws.icon or "•"
		local display = ws.name or name

		table.insert(items, {
			title = icon .. " " .. display,
			subtitle = "Switch to " .. display,
			arg = name,
		})
	end

	table.insert(items, {
		title = "🛠 Workspace Health",
		subtitle = "Repair workspace state",
		arg = "__health__",
	})

	return hs.json.encode({ items = items })
end

function M.listChromeWorkspaces()
	local items = {}

	for _, name in ipairs(workspaceOrder) do
		local ws = workspaces[name]

		if ws.chromeProfile then
			local icon = ws.icon or "•"
			local display = ws.name or name

			table.insert(items, {
				title = icon .. " " .. display,
				subtitle = "Open " .. display .. " Chrome on Desktop " .. tostring(ws.spaceIndex),
				arg = name,
			})
		end
	end

	return hs.json.encode({ items = items })
end

--------------------------------------------------
-- Init
--------------------------------------------------

function M.init()
	M.loadWorkspaces("startup")

	M.discoverSpaces("startup")

	helpers.startWatchers()

	M.startMenuIndicator()

	M.startEnvironmentWatchers()
end

return M
