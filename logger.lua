---@enum banker.LogLevel
BankerLogLevel = {
    Debug = "DEBU",
    Info = "INFO",
    Warn = "WARN",
    Error = "ERRO",
    Fatal = "FATA",
}

--- Format log level.
---@param level banker.LogLevel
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

LOGGER = {}

--- Log a message using a specified log level.
---@param level banker.LogLevel
---@param msg string
---@vararg any
function LOGGER:Log(level, msg, ...)
    local flevel = formatLogLevel(level)

    if DLAPI then DLAPI.DebugLog("Banker", flevel .. ": " .. msg, ...) end

    local fmsg = string.format(msg, ...)

    -- TODO: save logs in SavedVariables with reasonable retention
    -- TODO: have logs export
end

function LOGGER:Debug(msg, ...) LOGGER:Log(BankerLogLevel.Debug, msg, ...) end
function LOGGER:Info(msg, ...) LOGGER:Log(BankerLogLevel.Info, msg, ...) end
function LOGGER:Warn(msg, ...) LOGGER:Log(BankerLogLevel.Warn, msg, ...) end
function LOGGER:Error(msg, ...) LOGGER:Log(BankerLogLevel.Error, msg, ...) end
function LOGGER:Fatal(msg, ...) LOGGER:Log(BankerLogLevel.Fatal, msg, ...) end
