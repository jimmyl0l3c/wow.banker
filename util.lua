--- Parse CoinText to numerical value.
---@param text string CoinText, e.g. "1 Silver, 23 Copper"
---@return number total Numerical value of the CoinText, e.g. 123
function ParseCoinText(text)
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

--- Returns current character's full name.
---@return string fullName
function GetCharFullName()
    local charName, realm = UnitFullName("player")
    return string.join(" ", charName, realm)
end

--- Returns name of the current session.
---@return string sessionName
function GetSessionName() return tostring(date("%y-%m-%d")) end

--- Create a new session.
---@return banker.Session
function InitSession() return { total_diff = 0, diff = {} } end

--- Update diff of the current character in the current session in the set category.
---@param ctx table<string, any>
---@param db banker.Database
---@param diff number
---@param category banker.GoldCategory
function UpdateGoldDiff(ctx, db, diff, category)
    category = category or BankerGoldCategory.Unknown

    local fullName = GetCharFullName()
    local sessionName = GetSessionName()

    if not db.account.characters[fullName].sessions[sessionName] then
        db.account.characters[fullName].sessions[sessionName] = InitSession()
        JLibLog:Debug(ctx, "Initialized new session: %s", sessionName)
    end

    local session = db.account.characters[fullName].sessions[sessionName]

    session.total_diff = session.total_diff + diff

    session.diff[category] = (session.diff[category] or 0) + diff

    if session.diff[category] == 0 then
        session.diff[category] = nil
        JLibLog:Debug(ctx, "Removed category from session: %s", category)
    end

    JLibLog:Info(
        ctx,
        "money diff updated: %s (%s, total: %s)",
        tostring(category),
        tostring(diff),
        tostring(session.total_diff)
    )
end
