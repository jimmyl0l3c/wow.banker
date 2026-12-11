JLibSettings = JLibSettings or {}

--- Setting changed callback
---@param field jlib.Settings.Field
---@param setting any
---@param value any
local function OnSettingChanged(field, setting, value)
    JLibLog:Debug({}, "Setting changed: %s=%s", setting:GetVariable(), tostring(value))

    if field.onUpdate and type(field.onUpdate) == "function" then
        local ok, err = pcall(field.onUpdate, setting, value)
        if not ok then
            JLibLog:Error(
                {},
                "Setting %s.onUpdate handler failed: %s",
                setting.variableKey or setting:GetVariable() or "nil",
                err
            )
        end
    end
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
        setting:SetValueChangedCallback(
            function(updatedSetting, value) OnSettingChanged(field, updatedSetting, value) end
        )

        if field.type == JLibEnum.SettingsFieldType.Bool then
            Settings.CreateCheckbox(self.category, setting, field.tooltip)
        end
    end

    Settings.RegisterAddOnCategory(self.category)
end
