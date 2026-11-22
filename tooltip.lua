local DIVIDER = "|TInterface\\Common\\UI-TooltipDivider-Transparent:8:200:0:0:8:8:0:200:0:8|t"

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

--- Attach gold tooltip to a frame
---@param moneyFrame any UI frame
---@param account banker.Account user account
---@param session banker.Session current user session
---@param session_name string name of the current user sesion
function AttachGoldTooltip(moneyFrame, account, session, session_name)
    if not moneyFrame or moneyFrame.goldTooltipHooked then return end
    moneyFrame.goldTooltipHooked = true

    moneyFrame:EnableMouse(true)

    moneyFrame:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT")
        GameTooltip:ClearLines()

        GameTooltip:AddLine("Gold", 1, 0.82, 0)

        GameTooltip:AddLine(DIVIDER)

        GameTooltip:AddLine("Total", 1, 0.82, 0)

        local sum = 0
        local diff_sum = 0

        for name, char in pairs(account.characters) do
            local gold = GetMoneyString(char.wallet[BankerCurrency.Gold])
            GameTooltip:AddDoubleLine(name, gold, 1, 1, 1, 1, 1, 1)

            local session_diff = 0

            if char.sessions[session_name] then session_diff = char.sessions[session_name].total_diff end

            sum = sum + char.wallet[BankerCurrency.Gold]
            diff_sum = diff_sum + session_diff
        end

        GameTooltip:AddDoubleLine("Sum", GetMoneyString(sum), 1, 0.82, 0, 1, 0.82, 0)

        GameTooltip:AddLine(DIVIDER)

        GameTooltip:AddLine("Session", 1, 0.82, 0)

        local sign, abs_diff, diff_col = formatMoney(session.total_diff)

        GameTooltip:AddDoubleLine(
            "Current character",
            sign .. GetMoneyString(abs_diff),
            1,
            1,
            1,
            diff_col.r,
            diff_col.g,
            diff_col.b
        )

        local sum_sign, abs_sum, sum_diff_col = formatMoney(diff_sum)

        GameTooltip:AddDoubleLine(
            "Total diff",
            sum_sign .. GetMoneyString(abs_sum),
            1,
            0.82,
            0,
            sum_diff_col.r,
            sum_diff_col.g,
            sum_diff_col.b
        )

        GameTooltip:AddLine(DIVIDER)

        GameTooltip:AddLine("Session by category", 1, 0.82, 0)

        for category, diff in pairs(session.diff) do
            sign, abs_diff, diff_col = formatMoney(diff)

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

        GameTooltip:Show()
    end)

    moneyFrame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end
