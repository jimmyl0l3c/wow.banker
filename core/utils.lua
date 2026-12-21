JLibUtil = JLibUtil or {}

local function RunAsync(frame, func, budgetMs, onDone)
    budgetMs = budgetMs or 5
    local co = coroutine.create(func)

    frame:SetScript("OnUpdate", function(self)
        local start = debugprofilestop()
        while coroutine.status(co) ~= "dead" and (debugprofilestop() - start) < budgetMs do
            local ok, err = coroutine.resume(co)
            if not ok then
                self:SetScript("OnUpdate", nil)
                geterrorhandler()(err)
                return
            end
        end
        if coroutine.status(co) == "dead" then
            self:SetScript("OnUpdate", nil)
            if onDone then onDone() end
        end
    end)
end

--- Check if table is an array.
---@param tbl table
---@return boolean
local function IsArray(tbl)
    local i = 0
    for _ in pairs(tbl) do
        i = i + 1
        if tbl[i] == nil then return false end
    end
    return true
end

--- Create a shallow copy of a table.
---@param tbl table<string, any>
---@return table<string, any>
local function ShallowCopy(tbl)
    local cp = {}

    for key, value in pairs(tbl) do
        cp[key] = value
    end

    return cp
end

--- Create a deep copy of a table.
---@generic T
---@param orig T
---@return T
local function DeepCopy(orig)
    if orig == nil then
        return nil
    elseif type(orig) ~= "table" then
        return orig
    end

    local cp = {}

    for key, value in pairs(orig) do
        cp[DeepCopy(key)] = DeepCopy(value)
    end

    return cp
end

--- Add keys from defaults to tbl, if missing.
---@param tbl table
---@param defaults table
---@param nocopy boolean?
local function MergeTables(tbl, defaults, nocopy)
    if defaults == nil then return tbl end

    local def = nocopy and defaults or DeepCopy(defaults)

    if tbl == nil then return def end

    for key, default in pairs(def) do
        local orig = tbl[key]
        if type(orig) == "table" and type(default) == "table" then
            tbl[key] = MergeTables(orig, default, true)
        elseif orig == nil then
            tbl[key] = default
        end
    end

    return tbl
end

--- Rename field in a table (replace old with new, remove old).
---@param tbl table table to update
---@param old_name string old/current name of the field
---@param new_name string new name of the field
local function RenameField(tbl, old_name, new_name)
    if not tbl[old_name] then return end

    tbl[new_name] = tbl[old_name]
    tbl[old_name] = nil
end

--- Returns current character's full name.
---@return string fullName
local function GetCharFullName()
    local charName, realm = UnitFullName("player")
    return string.join(" ", charName, realm)
end

--- Parse CoinText to numerical value.
---@param text string CoinText, e.g. "1 Silver, 23 Copper"
---@return number total Numerical value of the CoinText, e.g. 123
local function ParseCoinText(text)
    local total = 0

    for part in string.gmatch(text, "%d+ %a+") do
        local n, orderName = string.split(" ", part, 2)
        local order = JLibEnum.MoneyOrderOfMagnitude[orderName]

        if order ~= nil then
            total = total + tonumber(n) * order
        else
            JLibLog:Error({}, "Unknown coin order name: %s", orderName)
        end
    end

    return total
end

local function SplitVersion(ver)
    local major, minor, patch = string.split(".", ver)
    return { tonumber(major), tonumber(minor), tonumber(patch) }
end

--- Returns true, when b is newer than a.
---@param a string
---@param b string
---@return boolean
local function IsVersionNewer(a, b)
    local majorA, minorA, patchA = SplitVersion(a)
    local majorB, minorB, patchB = SplitVersion(b)

    if majorA ~= majorB then return majorA < majorB end
    if minorA ~= minorB then return minorA < minorB end
    return patchA < patchB
end

JLibUtil.RunAsync = RunAsync

JLibUtil.IsArray = IsArray
JLibUtil.ShallowCopy = ShallowCopy
JLibUtil.DeepCopy = DeepCopy
JLibUtil.MergeTable = MergeTables
JLibUtil.RenameField = RenameField

JLibUtil.GetCharFullName = GetCharFullName
JLibUtil.ParseCoinText = ParseCoinText

JLibUtil.IsVersionNewer = IsVersionNewer
