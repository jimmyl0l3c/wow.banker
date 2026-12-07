local DIVIDER = "|TInterface\\Common\\UI-TooltipDivider-Transparent:8:200:0:0:8:8:0:200:0:8|t"

local GoldCategoryOrder = {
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
    BankerGoldCategory.Unknown,
}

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

--- Attach gold tooltip to a frame.
---@param moneyFrame any UI frame
---@param account banker.Account user account
---@param session banker.Session current user session
---@param session_name string name of the current user sesion
---@param anonymize_names boolean if true, replaces character names with random names
function AttachGoldTooltip(moneyFrame, account, session, session_name, anonymize_names)
    if not moneyFrame or moneyFrame.goldTooltipHooked then return end
    moneyFrame.goldTooltipHooked = true

    moneyFrame:EnableMouse(true)

    moneyFrame:HookScript("OnEnter", function(self)
        local settings = JLibDB.db and JLibDB.db.settings
        local showSessionByChar = settings and settings.showSessionByChar
        local globalSessionCategory = settings and settings.globalSessionCategory

        GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT")
        GameTooltip:ClearLines()

        GameTooltip:AddLine("Gold", 1, 0.82, 0)

        GameTooltip:AddLine(DIVIDER)

        GameTooltip:AddLine("Total", 1, 0.82, 0)

        local sum = 0

        if anonymize_names then ResetNameCounter() end

        local globalSession = {}

        for name, char in pairs(account.characters) do
            local gold = GetMoneyString(char.wallet[BankerCurrency.Gold])
            sum = sum + char.wallet[BankerCurrency.Gold]

            if anonymize_names then name = AnonymizeName() end

            GameTooltip:AddDoubleLine(name, gold, 1, 1, 1, 1, 1, 1)

            if globalSessionCategory and char.sessions[session_name] then
                for key, value in pairs(char.sessions[session_name].diff) do
                    globalSession[key] = (globalSession[key] or 0) + value
                end
            end
        end

        GameTooltip:AddDoubleLine("Sum", GetMoneyString(sum), 1, 0.82, 0, 1, 0.82, 0)

        GameTooltip:AddLine(DIVIDER)

        if showSessionByChar then
            GameTooltip:AddLine("Session", 1, 0.82, 0)

            local diff_sum = 0

            if anonymize_names then ResetNameCounter() end

            for name, char in pairs(account.characters) do
                local session_diff = 0

                if char.sessions[session_name] then
                    session_diff = char.sessions[session_name].total_diff

                    local sign, abs_diff, diff_col = formatMoney(session_diff)

                    if anonymize_names then name = AnonymizeName() end

                    GameTooltip:AddDoubleLine(
                        name,
                        sign .. GetMoneyString(abs_diff),
                        1,
                        1,
                        1,
                        diff_col.r,
                        diff_col.g,
                        diff_col.b
                    )
                end

                diff_sum = diff_sum + session_diff
            end

            local sum_sign, abs_sum, sum_diff_col = formatMoney(diff_sum)

            GameTooltip:AddDoubleLine(
                "Sum",
                sum_sign .. GetMoneyString(abs_sum),
                1,
                0.82,
                0,
                sum_diff_col.r,
                sum_diff_col.g,
                sum_diff_col.b
            )

            GameTooltip:AddLine(DIVIDER)
        end

        GameTooltip:AddLine("Session by category", 1, 0.82, 0)

        local total_diff = 0

        for _, category in ipairs(GoldCategoryOrder) do
            local d = globalSessionCategory and globalSession[category] or session.diff[category]

            if d and d ~= 0 then
                local sign, abs_diff, diff_col = formatMoney(d)
                total_diff = total_diff + d

                GameTooltip:AddDoubleLine(
                    category,
                    sign .. GetMoneyString(abs_diff),
                    1,
                    1,
                    1,
                    diff_col.r,
                    diff_col.g,
                    diff_col.b
                )
            end
        end

        local sign, abs_diff, diff_col = formatMoney(total_diff)

        GameTooltip:AddDoubleLine(
            "Sum",
            sign .. GetMoneyString(abs_diff),
            1,
            0.82,
            0,
            diff_col.r,
            diff_col.g,
            diff_col.b
        )

        GameTooltip:Show()
    end)

    moneyFrame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end
