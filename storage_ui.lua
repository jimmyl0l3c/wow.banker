local ROW_HEIGHT = 22
local FRAME_NAME = "BankerStorageList"

---@class banker.State.StorageUI
---@field db banker.Database?
---@field settings banker.Settings?
---@field data (banker.StorageUI.Item|banker.StorageUI.ItemSource)[]
---@field frame any
---@field view any
local StorageStateUI = {
    db = nil,
    settings = nil,
    data = {},
    frame = nil,
    view = nil,
}

--- Create new data provider with updated data.
---@param data (banker.StorageUI.Item|banker.StorageUI.ItemSource)[]
local function PopulateNewDataProvider(data)
    if not StorageStateUI.view then return end

    local provider = CreateDataProvider(data)
    StorageStateUI.view:SetDataProvider(provider)
end

--- Initialize StorageUI.
---@param db banker.Database
---@param settings banker.Settings
function InitStorageUI(db, settings)
    StorageStateUI.db = db
    StorageStateUI.settings = settings

    local frame = CreateFrame("Frame", FRAME_NAME, UIParent, "BasicFrameTemplateWithInset")
    frame:SetSize(320, 420)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    table.insert(UISpecialFrames, FRAME_NAME)

    local title = frame.TitleText or (frame.TitleContainer and frame.TitleContainer.TitleText)
    if title then
        title:SetText("Banker - storage")
        title:SetPoint("LEFT", 6, 0)
    end

    local scrollBox = CreateFrame("Frame", nil, frame, "WowScrollBoxList")
    scrollBox:SetPoint("TOPLEFT", 10, -32)
    scrollBox:SetPoint("BOTTOMRIGHT", -26, 12)

    local scrollBar = CreateFrame("EventFrame", nil, frame, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 6, 0)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 6, 0)

    --- Init row
    ---@param data banker.StorageUI.Item|banker.StorageUI.ItemSource
    local function InitRow(button, data)
        if not button.icon then
            local hl = button:CreateTexture(nil, "HIGHLIGHT")
            hl:SetAllPoints()
            hl:SetColorTexture(1, 1, 1, 0.1)

            button.icon = button:CreateTexture(nil, "ARTWORK")
            button.icon:SetSize(ROW_HEIGHT - 2, ROW_HEIGHT - 2)
            button.icon:SetPoint("LEFT", 4, 0)

            button.count = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            button.count:SetPoint("RIGHT", -6, 0)

            button.name = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            button.name:SetPoint("LEFT", button.icon, "RIGHT", 6, 0)
            button.name:SetPoint("RIGHT", button.count, "LEFT", -6, 0)
            button.name:SetJustifyH("LEFT")
            button.name:SetWordWrap(false)

            button:SetScript("OnClick", function(self)
                if self.data and self.data.ref then
                    JLibLog:Debug({}, "item ref: %s", self.data.ref)
                    -- DevTools_Dump(self.data.ref)

                    if IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.data.ref) end
                end
            end)
        end

        button.data = data

        if data.ref and not data.char then
            local ref = data.ref
            local name = C_Item.GetItemInfo(ref) or "Loading..."
            local icon = select(5, C_Item.GetItemInfoInstant(ref))

            button.icon:Show()
            button.icon:SetTexture(icon or 134400)
            button.name:SetText(name)
            button.count:SetText("x" .. (data.count or 0))
        elseif data.char then
            button.icon:Hide()
            button.name:SetText(data.char .. " - " .. data.type)
            button.count:SetText("x" .. (data.count or 0))
        end
    end

    local view = CreateScrollBoxListLinearView()
    view:SetElementFactory(function(factory, data) factory("Button", InitRow) end)
    view:SetElementExtentCalculator(function(dataIndex, data) return ROW_HEIGHT end)
    view:SetPadding(0, 0, 0, 0, 0) -- top, bottom, left, right, spacing

    ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)

    -- view:SetElementResetter(function(frame, data)
    --     -- Insert reset code here
    -- end)

    local dataProvider = CreateDataProvider()
    view:SetDataProvider(dataProvider)

    StorageStateUI.frame = frame
    StorageStateUI.view = view

    local searchBox = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
    searchBox:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -28, 0)
    searchBox:SetAutoFocus(false)
    searchBox:SetSize(145, 24)

    local function MatchesQuery(element, query)
        local elName = element.name or C_Item.GetItemInfo(element.ref)
        if not elName then return false end
        return string.find(elName:lower(), query:lower(), 1, true)
    end

    local function OnTextChanged(editBox)
        local q = editBox:GetText()

        local matches = {}
        for _, element in ipairs(StorageStateUI.data) do
            if MatchesQuery(element, q) then table.insert(matches, element) end
        end

        PopulateNewDataProvider(matches)
    end

    searchBox:HookScript("OnTextChanged", OnTextChanged)
end

--- Transform storage data to flat list.
---@param account banker.Account
---@return (banker.StorageUI.Item|banker.StorageUI.ItemSource)[]
local function FlattenStorageData(account)
    ---@type table<string, banker.StorageUI.SourcedItem>
    local data = {}
    local anonymize = StorageStateUI.settings and StorageStateUI.settings.anonymizeNames

    if anonymize then ResetNameCounter() end

    for name, char in pairs(account.characters) do
        if anonymize then name = AnonymizeName() end

        for ref, count in pairs(char.inventory.items) do
            if not data[ref] then
                data[ref] = {
                    ref = ref,
                    name = C_Item.GetItemInfo(ref),
                    count = 0,
                    sources = {},
                }
            end

            ---@type banker.StorageUI.ItemSource
            local item = {
                ref = ref,
                name = data[ref].name,
                char = name,
                type = "inv",
                count = count,
            }

            table.insert(data[ref].sources, item)
            data[ref].count = data[ref].count + count
        end

        for ref, count in pairs(char.bank.items) do
            if not data[ref] then
                data[ref] = {
                    ref = ref,
                    name = C_Item.GetItemInfo(ref),
                    count = 0,
                    sources = {},
                }
            end

            ---@type banker.StorageUI.ItemSource
            local item = {
                ref = ref,
                name = data[ref].name,
                char = name,
                type = "bank",
                count = count,
            }

            table.insert(data[ref].sources, item)
            data[ref].count = data[ref].count + count
        end
    end

    local flatList = {}

    for ref, detail in pairs(data) do
        table.insert(flatList, {
            ref = ref,
            name = detail.name,
            count = detail.count,
        })

        for _, source in ipairs(detail.sources) do
            table.insert(flatList, source)
        end
    end

    return flatList
end

--- Set StorageUI data.
---@param account banker.Account
function SetStorageUIData(account)
    local data = FlattenStorageData(account)

    StorageStateUI.data = data

    PopulateNewDataProvider(data)
end

--- Toggle StorageUI window.
function ToggleStorageUI()
    if not StorageStateUI.frame then return end

    if StorageStateUI.frame:IsShown() then
        StorageStateUI.frame:Hide()
        return
    end

    SetStorageUIData(StorageStateUI.db.account)

    StorageStateUI.frame:Show()
end

--- Attach storage button to the money frame.
---@param moneyFrame any UI frame
function AttachStorageButton(moneyFrame)
    if not moneyFrame or moneyFrame.storageButtonAdded then return end
    moneyFrame.storageButtonAdded = true

    local btn = CreateFrame("Button", "BankerStorageButton", moneyFrame)
    btn:SetPoint("BOTTOMLEFT", moneyFrame, "BOTTOMLEFT", 0, -2)
    btn:SetSize(18, 18)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetSize(17, 17)
    icon:SetTexture(133628)
    btn.icon = icon

    local mask = btn:CreateMaskTexture()
    mask:SetAllPoints(icon)
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    icon:AddMaskTexture(mask)

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(40, 40)
    border:SetPoint("TOPLEFT", icon, -3, 3)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:SetText("Banker Storage")
        GameTooltip:AddLine("Toggle storage list", 1, 1, 1)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", GameTooltip_Hide)
    btn:SetScript("OnClick", ToggleStorageUI)
end
