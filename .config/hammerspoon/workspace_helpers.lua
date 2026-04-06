local H = {}

--------------------------------------------------
-- Ghostty / tmux
--------------------------------------------------

function H.ensureGhosttySession(sessionName)
	for _, win in ipairs(hs.window.allWindows()) do
		local app = win:application()
		if app and app:name() == "Ghostty" then
			if win:title():lower():find(sessionName:lower()) then
				return
			end
		end
	end

	hs.task
		.new("/opt/homebrew/bin/ghostty", nil, {
			"--title",
			sessionName,
			"-e",
			"tmux attach -t " .. sessionName .. " || tmux new -s " .. sessionName,
		})
		:start()
end

--------------------------------------------------
-- Chrome profile resolver
--------------------------------------------------

local chromeProfiles = nil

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

local function listChromeProcesses()
	local output = hs.execute("ps -Ao pid=,args= 2>/dev/null") or ""
	local processes = {}

	for line in output:gmatch("[^\r\n]+") do
		local pid, args = line:match("^%s*(%d+)%s+(.+)$")
		if pid and args and args:find("Google Chrome", 1, true) then
			table.insert(processes, {
				pid = tonumber(pid),
				args = args,
			})
		end
	end

	return processes
end

local function chromeProfilePIDs(profileDir)
	local pids = {}

	if profileDir == "Default" then
		-- Default profile runs without --profile-directory flag
		for _, proc in ipairs(listChromeProcesses()) do
			if not proc.args:find("profile%-directory=", 1, false)
				and proc.args:find("Google Chrome", 1, true)
				and not proc.args:find("Helper", 1, true) then
				table.insert(pids, proc.pid)
			end
		end
	else
		local wanted = "profile-directory=" .. profileDir
		for _, proc in ipairs(listChromeProcesses()) do
			if proc.args:find(wanted, 1, true) then
				table.insert(pids, proc.pid)
			end
		end
	end

	return pids
end

local function launchChromeProfile(profileDir)
	return hs.execute(
		"open -na 'Google Chrome' --args --profile-directory="
			.. shellQuote(profileDir)
	)
end

--------------------------------------------------
-- Chrome profile detection
--------------------------------------------------

function H.isChromeProfileRunning(profileDir)
	return #chromeProfilePIDs(profileDir) > 0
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

function H.ensureWorkspaceApps(ws)
	if ws.tmuxSession then
		H.ensureGhosttySession(ws.tmuxSession)
	end

	if ws.chromeProfile then
		H.ensureChromeProfile(ws.chromeProfile)
	end
end

return H
