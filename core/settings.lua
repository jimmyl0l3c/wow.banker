JLibSettings = JLibSettings or {}

local function OnSettingChanged(setting, value)
    -- setting.variableKey
    JLibLog:Debug({}, "Setting changed: %s=%s", setting:GetVariable(), tostring(value))
end

--- Register addon settings.
---@param opts jlib.Settings.RegisterOpts
function JLibSettings:RegisterSettings(opts)
    if self.category then return end

    self.category = Settings.RegisterVerticalLayoutCategory(opts.addonName)

    for _, field in ipairs(opts.fields) do
        local setting = Settings.RegisterAddOnSetting(
            self.category,
            opts.addonName .. "_" .. field.key,
            field.key,
            opts.db.settings,
            field.type, -- Settings.VarType.Boolean
            field.label,
            opts.defaults[field.key]
        )
        setting:SetValueChangedCallback(OnSettingChanged)

        if field.type == JLibEnum.SettingsFieldType.Bool then
            Settings.CreateCheckbox(self.category, setting, field.tooltip)
        end
    end

    Settings.RegisterAddOnCategory(self.category)
end
