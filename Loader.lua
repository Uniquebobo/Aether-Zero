local BASE = "https://raw.githubusercontent.com/MeneSkidButBetterThanYou/AetherZero/refs/heads/main/"

local GAMES = {
    { file = "VBL.lua", ids = { 6931042565 }, has = { "ReplicatedFirst/Controllers/GameController", "ReplicatedStorage/Tools/TiltJoint" } },
    { file = "VD.lua", ids = { 6739698191 }, has = { "ReplicatedStorage/Killers" } },
    { file = "BladeBall.lua", ids = { 4777817887 }, has = { "ReplicatedStorage/Shared/UseBall2", "ReplicatedStorage/Remotes/ParrySuccess" } },
}

local function exists(path)
    local node
    for part in path:gmatch("[^/]+") do
        if node then
            node = node:FindFirstChild(part)
        else
            local ok, service = pcall(game.GetService, game, part)
            node = ok and service or nil
        end
        if not node then
            return false
        end
    end
    return true
end

local function detect()
    for _, entry in ipairs(GAMES) do
        if table.find(entry.ids, game.GameId) then
            return entry
        end
    end
    for _, entry in ipairs(GAMES) do
        local all = true
        for _, path in ipairs(entry.has) do
            if not exists(path) then
                all = false
                break
            end
        end
        if all then
            return entry
        end
    end
    return nil
end

local function httpGet(url)
    local ok, body = pcall(game.HttpGet, game, url)
    if ok and type(body) == "string" and body ~= "" then
        return body
    end
    local req = (type(request) == "function" and request)
        or (type(http_request) == "function" and http_request)
        or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
        or (type(http) == "table" and type(http.request) == "function" and http.request)
    if req then
        local okReq, res = pcall(req, { Url = url, Method = "GET" })
        if okReq and type(res) == "table" and type(res.Body) == "string" and res.Body ~= "" then
            local code = tonumber(res.StatusCode)
            if not code or (code >= 200 and code < 300) then
                return res.Body
            end
            return nil, "HTTP " .. tostring(code)
        end
    end
    return nil, ok and "empty response" or tostring(body)
end

local function download(file)
    local problem
    for attempt = 1, 3 do
        local body, err = httpGet(BASE .. file)
        if body then
            body = body:gsub("^\239\187\191", "")
            if body:match("^%s*404") then
                error("[Aether loader] " .. file .. " was not found (404)", 0)
            end
            if not body:sub(1, 256):lower():match("^%s*<") then
                return body
            end
            err = "got a web page instead of the script"
        end
        problem = err
        if attempt < 3 then
            task.wait(attempt)
        end
    end
    error("[Aether loader] Could not download " .. file .. ": " .. tostring(problem) .. ". Try again.", 0)
end

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local entry = detect()
local deadline = os.clock() + 8
while not entry and os.clock() < deadline do
    task.wait(0.1)
    entry = detect()
end
if not entry then
    error(("[Aether loader] This game is not supported (PlaceId %d)"):format(game.PlaceId), 0)
end
if type(loadstring) ~= "function" then
    error("[Aether loader] Your executor has no loadstring.", 0)
end
local chunk, problem = loadstring(download(entry.file), "Aether/" .. entry.file)
if not chunk then
    error("[Aether loader] Could not compile " .. entry.file .. ": " .. tostring(problem), 0)
end
return chunk()
