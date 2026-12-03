---@class banker.Log.DB
---@field logs table<string, banker.Log.Record[]>

---@class banker.Log.Record
---@field timestamp string
---@field level banker.Log.Level
---@field message string
---@field ctx table<string, string|number|boolean>

---@enum banker.Log.Level
BankerLogLevel = {
    Debug = "DEBU",
    Info = "INFO",
    Warn = "WARN",
    Error = "ERRO",
    Fatal = "FATA",
}

--- Format log level.
---@param level banker.Log.Level
---@return string
local function formatLogLevel(level)
    local color = nil

    if level == BankerLogLevel.Error then
        color = "eb6f92"
    elseif level == BankerLogLevel.Fatal then
        color = "c4a7e7"
    elseif level == BankerLogLevel.Warn then
        color = "f6c177"
    elseif level == BankerLogLevel.Info then
        color = "31748f"
    elseif level == BankerLogLevel.Debug then
        color = "908caa"
    end

    if color then return string.format("|cff%s%s|r", color, level) end
    return level
end

--- Create a shallow copy of a table.
---@param tbl table<string, any>
---@return table<string, any>
local function shallowCopy(tbl)
    local cp = {}

    for key, value in pairs(tbl) do
        cp[key] = value
    end

    return cp
end

--- Log using DLAPI
---@param record banker.Log.Record
local function logUsingDLAPI(sessionName, record)
    if not DLAPI then return end

    local flevel = formatLogLevel(record.level)

    DLAPI.DebugLog("Banker - " .. sessionName, flevel .. ": " .. record.message)
end

-- TODO: have logs export

LOGGER = {
    ctx = {},
    retention = 60 * 60 * 24 * 3,
    ready = false,
}

function LOGGER:Init()
    if not BankerLogs then
        ---@type banker.Log.DB
        BankerLogs = { logs = {} }
    end

    if not BankerLogs.logs then BankerLogs.logs = {} end

    self.ready = true

    LOGGER:CleanLogs()

    if DLAPI then
        for key, records in pairs(BankerLogs.logs) do
            for _, record in ipairs(records) do
                logUsingDLAPI(key, record)
            end
        end
    end
end

function LOGGER:CleanLogs()
    local now = time()

    for key in pairs(BankerLogs.logs) do
        local yearStr, monthStr, dayStr = string.split("-", key)

        local year, month, day = tonumber(yearStr), tonumber(monthStr), tonumber(dayStr)

        if year and month and day then
            local t = time({ year = 2000 + year, month = month, day = day })

            if difftime(now, t) > self.retention then BankerLogs.logs[key] = nil end
        end
    end
end

--- Log a message using a specified log level.
---@param level banker.Log.Level
---@param msg string
---@vararg any
function LOGGER:Log(level, msg, ...)
    local timestamp = time()
    local sessionName = tostring(date("%y-%m-%d", timestamp))

    ---@type banker.Log.Record
    local record = {
        timestamp = tostring(date("%y-%m-%d %H:%M:%S", timestamp)),
        level = level,
        message = string.format(msg, ...),
        ctx = shallowCopy(self.ctx),
    }

    logUsingDLAPI(sessionName, record)

    if not self.ready then
        print(string.format("Banker: [%s] %s", formatLogLevel(BankerLogLevel.Fatal), record.message))
        return
    end

    if not BankerLogs.logs[sessionName] then BankerLogs.logs[sessionName] = {} end

    table.insert(BankerLogs.logs[sessionName], record)
end

function LOGGER:Debug(msg, ...) self:Log(BankerLogLevel.Debug, msg, ...) end
function LOGGER:Info(msg, ...) self:Log(BankerLogLevel.Info, msg, ...) end
function LOGGER:Warn(msg, ...) self:Log(BankerLogLevel.Warn, msg, ...) end
function LOGGER:Error(msg, ...) self:Log(BankerLogLevel.Error, msg, ...) end
function LOGGER:Fatal(msg, ...) self:Log(BankerLogLevel.Fatal, msg, ...) end
