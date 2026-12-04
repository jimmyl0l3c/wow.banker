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

--- Rename field in a table (replace old with new, remove old).
---@param tbl table table to update
---@param old_name string old/current name of the field
---@param new_name string new name of the field
local function RenameField(tbl, old_name, new_name)
    if not tbl[old_name] then return end

    tbl[new_name] = tbl[old_name]
    tbl[old_name] = nil
end

JLibUtil.RunAsync = RunAsync
JLibUtil.ShallowCopy = ShallowCopy
JLibUtil.RenameField = RenameField
