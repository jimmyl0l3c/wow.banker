local addonName, _ = ...

local logExportActionName = "jliblogsexport"

JLibLog = {
    dbName = "BankerLogs",
    retention = 60 * 60 * 24 * 2,
    ready = false,
    ctx = {},
    exportFrame = nil,
    exportTaskFrame = nil,
    ctxColor = "6e6a86",
    reportErrorLogs = true,
}

---@enum jlib.Log.Level
JLibLog.Level = {
    Debug = "DEBU",
    Info = "INFO",
    Warn = "WARN",
    Error = "ERRO",
    Fatal = "FATA",
}

--- Format log level.
---@param level jlib.Log.Level
---@return string
local function formatLogLevel(level)
    local color = nil

    if level == JLibLog.Level.Error then
        color = "eb6f92"
    elseif level == JLibLog.Level.Fatal then
        color = "c4a7e7"
    elseif level == JLibLog.Level.Warn then
        color = "f6c177"
    elseif level == JLibLog.Level.Info then
        color = "31748f"
    elseif level == JLibLog.Level.Debug then
        color = "908caa"
    end

    if color then return string.format("|cff%s%s|r", color, level) end
    return level
end

--- Create a Hyperlink.
---@param action string action name
---@param text string link text
---@param color string?
---@return string
local function makeChatHyperlink(action, text, color)
    local col = color or "9ccfd8"
    return string.format("|cff%s|Haddon:%s:%s|h[%s]|h|r", col, addonName, action, text)
end

--- Log using DLAPI
---@param record jlib.Log.Record
local function logUsingDLAPI(sessionName, record)
    if not DLAPI then return end

    DLAPI.DebugLog(
        JLibLog:AddonName() .. " - " .. sessionName,
        "[%s] [%s]: %s |cff%s%s|r",
        record.timestamp,
        formatLogLevel(record.level),
        record.message,
        JLibLog.ctxColor,
        JLibEncoder.SerializeValue(record.ctx, true)
    )
end

--- Get the addon name.
---@return string
function JLibLog:AddonName() return JLibLog.ctx.addonName or addonName or "JLibLog" end

function JLibLog:Init()
    if not _G[self.dbName] then
        ---@type jlib.Log.DB
        _G[self.dbName] = { logs = {} }
    end

    ---@type jlib.Log.DB
    local db = _G[self.dbName]

    if not db.logs then db.logs = {} end

    local buildVersion, buildNumber, _, interfaceVersion = GetBuildInfo()

    self.ctx.addon = addonName
    self.ctx.wBuild = string.format("%s.%s", buildVersion or "nil", buildNumber or "nil")
    self.ctx.wIV = interfaceVersion
    self.ctx.wChar = JLibUtil.GetCharFullName()

    EventRegistry:RegisterCallback("SetItemRef", function(_, link, text, button, chatFrame)
        local linkType, addon, action, arg = strsplit(":", link)
        if linkType ~= "addon" or addon ~= addonName then return end

        if action == logExportActionName then JLibLog:ExportLogs() end
    end, JLibLog)

    self.ready = true

    JLibLog:CleanLogs()

    if DLAPI then
        for key, records in pairs(db.logs) do
            for _, record in ipairs(records) do
                logUsingDLAPI(key, record)
            end
        end
    end
end

function JLibLog:CleanLogs()
    local now = time()

    ---@type jlib.Log.DB
    local db = _G[self.dbName]

    for key in pairs(db.logs) do
        local yearStr, monthStr, dayStr = string.split("-", key)

        local year, month, day = tonumber(yearStr), tonumber(monthStr), tonumber(dayStr)

        if year and month and day then
            local t = time({ year = 2000 + year, month = month, day = day })

            if difftime(now, t) > self.retention then db.logs[key] = nil end
        end
    end
end

--- Log a message using a specified log level.
---@param level jlib.Log.Level
---@param ctx table<string, string|number|boolean|nil>
---@param msg string
---@vararg any
function JLibLog:Log(level, ctx, msg, ...)
    local timestamp = time()
    local sessionName = tostring(date("%y-%m-%d", timestamp))

    ---@type jlib.Log.Record
    local record = {
        timestamp = tostring(date("%y-%m-%d %H:%M:%S", timestamp)),
        level = level,
        message = string.format(msg, ...),
        ctx = JLibUtil.MergeTable(JLibUtil.ShallowCopy(ctx), self.ctx),
    }

    logUsingDLAPI(sessionName, record)

    if not self.ready then
        self:Printf("%s %s", formatLogLevel(record.level), record.message)
        return
    end

    ---@type jlib.Log.DB
    local db = _G[self.dbName]

    if not db.logs[sessionName] then db.logs[sessionName] = {} end

    table.insert(db.logs[sessionName], record)

    if (level == JLibLog.Level.Error or level == JLibLog.Level.Fatal) and self.reportErrorLogs then
        local errColor = "eb6f92"
        local cmdColor = "c4a7e7"

        self:Printf(
            "|cff%sAn error occurred, would you kindy report your logs?\n"
                .. "You can export logs by clicking on the following link: %s\n"
                .. "|cff%sSimply press |cff%sCTRL+A|cff%s and |cff%sCTRL+C|cff%s to copy it.",
            errColor,
            makeChatHyperlink(logExportActionName, "Export logs", cmdColor),
            errColor,
            cmdColor,
            errColor,
            cmdColor,
            errColor
        )
    end
end

--- Log a message using DEBUG log level.
---@param ctx table<string, string|number|boolean|nil>
---@param msg string
---@vararg any
function JLibLog:Debug(ctx, msg, ...) self:Log(JLibLog.Level.Debug, ctx, msg, ...) end
--- Log a message using DEBUG log level.
---@param ctx table<string, string|number|boolean|nil>
---@param msg string
---@vararg any
function JLibLog:Info(ctx, msg, ...) self:Log(JLibLog.Level.Info, ctx, msg, ...) end
--- Log a message using DEBUG log level.
---@param ctx table<string, string|number|boolean|nil>
---@param msg string
---@vararg any
function JLibLog:Warn(ctx, msg, ...) self:Log(JLibLog.Level.Warn, ctx, msg, ...) end
--- Log a message using DEBUG log level.
---@param ctx table<string, string|number|boolean|nil>
---@param msg string
---@vararg any
function JLibLog:Error(ctx, msg, ...) self:Log(JLibLog.Level.Error, ctx, msg, ...) end
--- Log a message using DEBUG log level.
---@param ctx table<string, string|number|boolean|nil>
---@param msg string
---@vararg any
function JLibLog:Fatal(ctx, msg, ...) self:Log(JLibLog.Level.Fatal, ctx, msg, ...) end

--- Print a message to chat window.
---@param msg string
---@vararg any
function JLibLog:Printf(msg, ...) print(string.format("|cff%s%s:|r " .. msg, "9ccfd8", self:AddonName(), ...)) end

function JLibLog:ExportLogs()
    self:Printf("|cff%s%s|r", "908caa", "Preparing data for export...")

    if not JLibLog.exportFrame then
        local frame = CreateFrame("Frame", "JLibLogExportBox", UIParent, "BasicFrameTemplateWithInset")
        frame:SetSize(640, 420)
        frame:SetPoint("CENTER")
        frame:SetMovable(true)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", frame.StartMoving)
        frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
        frame:Hide()
        table.insert(UISpecialFrames, "JLibLogExportBox")

        local title = frame.TitleText or (frame.TitleContainer and frame.TitleContainer.TitleText)
        if title then
            title:SetText("JLibLog - export")
            title:SetPoint("LEFT", 6, 0)
        end

        local scroll = CreateFrame("ScrollFrame", nil, frame, "InputScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", frame.InsetBg, "TOPLEFT", 8, -8)
        scroll:SetPoint("BOTTOMRIGHT", frame.InsetBg, "BOTTOMRIGHT", -8, 8)
        scroll.EditBox:SetFontObject(ChatFontNormal)
        scroll.EditBox:SetMaxLetters(0)
        scroll.EditBox:SetAutoFocus(false)
        scroll.EditBox:SetWidth(scroll:GetWidth())
        scroll:SetScript("OnSizeChanged", function(self, w) self.EditBox:SetWidth(w) end)

        JLibLog.exportFrame = { frame = frame, editBox = scroll.EditBox }
    end

    if not JLibLog.exportTaskFrame then JLibLog.exportTaskFrame = CreateFrame("Frame") end

    JLibUtil.RunAsync(JLibLog.exportTaskFrame, function()
        local serialized = JLibEncoder.SerializeValue(_G[JLibLog.dbName])

        coroutine.yield()

        local gzip = JLibEncoder.gzip(serialized, coroutine.yield)

        local result = JLibEncoder.b64Encode(gzip)

        self:Printf("|cff%s%s|r", "908caa", "Export data prepared.\nThank you for helping make the addon better.")

        JLibLog.exportFrame.editBox:SetText(result)
        JLibLog.exportFrame.frame:Show()
    end)
end

function JLibLog:SetErrorReporting(enabled) self.reportErrorLogs = enabled end

SLASH_JLIBEXPORTLOGS1 = "/" .. logExportActionName
SlashCmdList["JLIBEXPORTLOGS"] = function() JLibLog:ExportLogs() end
