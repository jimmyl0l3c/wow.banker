local DIVIDER = "|TInterface\\Common\\UI-TooltipDivider-Transparent:8:200:0:0:8:8:0:200:0:8|t"

--- Attach gold tooltip to a frame
---@param moneyFrame any UI frame
---@param account banker.Account user account
---@param session banker.Session current user session
function AttachGoldTooltip(moneyFrame, account, session)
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

        for name, char in pairs(account.characters) do
            local gold = GetMoneyString(char.wallet[BankerCurrency.Gold])
            GameTooltip:AddDoubleLine(name, gold, 1, 1, 1, 1, 1, 1)
            sum = sum + char.wallet[BankerCurrency.Gold]
        end

        GameTooltip:AddDoubleLine("Sum", GetMoneyString(sum), 1, 0.82, 0, 1, 0.82, 0)

        GameTooltip:AddLine(DIVIDER)

        GameTooltip:AddLine("Session", 1, 0.82, 0)

        local sign = session.session_diff < 0 and "-" or "+"
        local diff_col = session.session_diff < 0 and Colors[ColorNames.red] or Colors[ColorNames.green]
        local abs_diff = math.abs(session.session_diff)

        GameTooltip:AddDoubleLine(
            sign,
            GetMoneyString(abs_diff),
            diff_col.r,
            diff_col.g,
            diff_col.b,
            diff_col.r,
            diff_col.g,
            diff_col.b
        )

        GameTooltip:Show()
    end)

    moneyFrame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end
