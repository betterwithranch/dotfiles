require("hs.ipc")

hs.autoLaunch(true)

local logger = require("workspace_log")
local workspace = require("workspace_manager")

logger.init()
workspace.init()

hs.hotkey.bind({ "ctrl", "alt", "cmd", "shift" }, "r", function()
	hs.reload()
end)

hs.alert.show("Workspace OS loaded")
