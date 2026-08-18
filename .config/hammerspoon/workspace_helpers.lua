local H = {}
local logger = require("workspace_log")

--------------------------------------------------
-- Ghostty / tmux
--------------------------------------------------

local chromeProfiles = nil
local chromeProfilesWatcher = nil
local openChromeProfiles = nil
local openChromeProfilesAt = 0
local openChromeProfilesTtlSeconds = 5

local function invalidateChromeProfiles()
	chromeProfiles = nil
end

local function invalidateOpenChromeProfiles()
	openChromeProfiles = nil
	openChromeProfilesAt = 0
end

function H.ensureGhosttyOnSpace(spaceID)
	local spaceWindows = hs.spaces.windowsForSpace(spaceID) or {}
	local spaceSet = {}
	for _, wid in ipairs(spaceWindows) do
		spaceSet[wid] = true
	end

	local ghosttyApp = hs.application.get("Ghostty")
	if ghosttyApp then
		for _, win in ipairs(ghosttyApp:allWindows()) do
			if spaceSet[win:id()] then
				return
			end
		end
	end

	logger.write("ghostty_launch", { space_id = spaceID })
	hs.osascript.applescript('tell application "Ghostty" to new window')
end

--------------------------------------------------
-- Chrome profile resolver
--------------------------------------------------

local function shellQuote(value)
	return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function loadChromeProfiles()
	if chromeProfiles then
		return chromeProfiles
	end

	local path = os.getenv("HOME") .. "/Library/Application Support/Google/Chrome/Local State"

	local file = io.open(path, "r")

	if not file then
		return {}
	end

	local contents = file:read("*a")
	file:close()

	local ok, json = pcall(hs.json.decode, contents)

	if not ok then
		return {}
	end

	chromeProfiles = json.profile.info_cache or {}

	return chromeProfiles
end

--------------------------------------------------
-- Find profile directory by name/email
--------------------------------------------------

local function resolveChromeProfile(search)
	local profiles = loadChromeProfiles()

	search = search:lower()

	-- First pass: exact email match on standard profile dirs (Default, Profile N)
	for dir, info in pairs(profiles) do
		local email = (info.user_name or ""):lower()
		if email == search and dir:match("^[DP]") then
			return dir
		end
	end

	-- Second pass: exact email match on any dir
	for dir, info in pairs(profiles) do
		local email = (info.user_name or ""):lower()
		if email == search then
			return dir
		end
	end

	-- Third pass: substring match
	for dir, info in pairs(profiles) do
		local email = (info.user_name or ""):lower()
		if email:find(search, 1, true) then
			return dir
		end
	end

	return search
end

H.resolveChromeProfile = resolveChromeProfile

local function getOpenChromeProfiles()
	if openChromeProfiles and (os.time() - openChromeProfilesAt) < openChromeProfilesTtlSeconds then
		return openChromeProfiles
	end

	local output = hs.execute(
		"lsof -c 'Google Chrome' 2>/dev/null | grep -oE 'Chrome/(Default|Profile [0-9]+)/' | sed 's|Chrome/||;s|/||' | sort -u"
	)
	local profiles = {}
	for line in (output or ""):gmatch("[^\n]+") do
		profiles[line] = true
	end

	openChromeProfiles = profiles
	openChromeProfilesAt = os.time()

	return openChromeProfiles
end

local function launchChromeProfile(profileDir)
	logger.write("chrome_launch", { chrome_profile_dir = profileDir })

	local output = hs.execute(
		"open -na 'Google Chrome' --args --profile-directory="
			.. shellQuote(profileDir)
	)

	openChromeProfiles = openChromeProfiles or {}
	openChromeProfiles[profileDir] = true
	openChromeProfilesAt = os.time()

	return output
end

--------------------------------------------------
-- Chrome profile detection
--------------------------------------------------

function H.isChromeProfileRunning(profileDir)
	local openProfiles = getOpenChromeProfiles()
	return openProfiles[profileDir] == true
end

function H.ensureChromeProfile(profile)
	local dir = resolveChromeProfile(profile)

	if not H.isChromeProfileRunning(dir) then
		launchChromeProfile(dir)
	end
end

--------------------------------------------------
-- Generic launcher
--------------------------------------------------

function H.ensureWorkspaceApps(ws, spaceID)
	if spaceID then
		H.ensureGhosttyOnSpace(spaceID)
	end

	if ws.chromeProfile then
		H.ensureChromeProfile(ws.chromeProfile)
	end
end

function H.startWatchers()
	if chromeProfilesWatcher then
		return
	end

	chromeProfilesWatcher = hs.pathwatcher
		.new(
			os.getenv("HOME") .. "/Library/Application Support/Google/Chrome/Local State",
			function()
				invalidateChromeProfiles()
			end
		)
		:start()

end

function H.resetRuntimeCaches()
	invalidateOpenChromeProfiles()
end

return H
