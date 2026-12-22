--- Returns name of the current session.
---@return string sessionName
local function GetSessionName() return tostring(date("%y-%m-%d")) end

--- Create a new session.
---@return banker.Session
local function InitSession() return { total_diff = 0, diff = {} } end

--- Update diff of the current character in the current session in the set category.
---@param ctx table<string, any>
---@param db banker.Database
---@param diff number
---@param category banker.GoldCategory
local function UpdateGoldDiff(ctx, db, diff, category)
    category = category or BankerGoldCategory.Other

    local fullName = JLibUtil.GetCharFullName()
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

--- Return sign and absolute value of a number, return red or green color depending on the sign.
---@param amount number of money to format
---@return string sign
---@return number abs_amount
---@return banker.Color amount_col
local function formatMoney(amount)
    local sign = amount < 0 and "-" or "+"
    local diff_col = amount < 0 and Colors[ColorNames.red] or Colors[ColorNames.green]
    local abs_diff = math.abs(amount)

    return sign, abs_diff, diff_col
end

BankerUtil = {
    GoldCategoryOrder = {
        BankerGoldCategory.ClassTrainer,
        BankerGoldCategory.ProfTrainer,
        BankerGoldCategory.ProfSupply,
        BankerGoldCategory.Auction,
        BankerGoldCategory.Taxi,
        BankerGoldCategory.Vendor,
        BankerGoldCategory.Mail,
        BankerGoldCategory.Trade,
        BankerGoldCategory.Quests,
        BankerGoldCategory.Loot,
        BankerGoldCategory.Other,
    },
}

BankerUtil.InitSession = InitSession
BankerUtil.GetSessionName = GetSessionName
BankerUtil.FormatMoney = formatMoney
BankerUtil.UpdateGoldDiff = UpdateGoldDiff
