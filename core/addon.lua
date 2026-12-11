local addonName, JLib = ...

JLib._ready = false

JLib.eventFrame = JLib.eventFrame or CreateFrame("Frame", "JLibEventFrame")
JLib.eventHandlers = JLib.eventHandlers or {}
JLib.registeredEvents = JLib.registeredEvents or {}

JLib.addons = JLib.addons or {}

JLib.eventFrame:SetScript("OnEvent", function(self, event, ...)
    local handlers = JLib.eventHandlers[event]
    if not handlers then return end

    for _, handler in pairs(handlers) do
        local ctx = { ["source"] = event }
        local ok, err = pcall(handler, ctx, event, ...)
        if not ok then JLibLog:Error(ctx, "Event handler %s failed: %s", event, err) end
    end
end)

--- Register event handler.
---@param event string event name
---@param callback fun(ctx: table<string, any>, event: string, ...) event handler
---@param id string? handler ID
function JLib:RegisterEvent(event, callback, id)
    local handlerID = id or tostring(callback)

    if not self.eventHandlers[event] then self.eventHandlers[event] = {} end

    if not self.registeredEvents[event] then
        local ok, registered = pcall(self.eventFrame.RegisterEvent, self.eventFrame, event)
        if not ok or not registered then
            JLibLog:Error({}, "Could not register event %s: %s", event, registered)
            return
        end

        self.registeredEvents[event] = true
    end

    self.eventHandlers[event][handlerID] = callback
end

--- Register OnInit callback (on ADDON_LOADED).
---@param callback fun()
---@param name string addon name
function JLib:OnInit(callback, name)
    return self:RegisterEvent("ADDON_LOADED", function(_, _, addon)
        if addon ~= name then return end
        callback()
    end, name .. ".Init")
end

JLib:RegisterEvent("ADDON_LOADED", function(ctx, _, addon)
    if addon ~= addonName then return end

    JLibLog:Info(ctx, "Initializing JLib.")

    JLibLog:Init()
end, "JLib.Init")

--- Initialize addon declaratively.
---@param opts jlib.AddonOpts
function JLib:Addon(opts)
    if JLib.addons[opts.name] then return end

    JLib.addons[opts.name] = opts

    self:OnInit(function()
        JLibLog:Info({}, "Initializing %s.", opts.name)

        local db = nil

        if opts.db then
            JLibDB:MigrateFromRGX(opts.db.name)

            db = JLibDB:Init(opts.db.name, opts.db.defaults, opts.db.migrations)
        end

        if opts.onInit then opts.onInit() end

        if opts.db and opts.settings then
            JLibSettings:RegisterSettings({
                addonName = opts.name,
                db = db,
                fields = opts.settings,
                defaults = opts.db.defaults,
            })
        end
    end, opts.name)

    if opts.events then
        for eventName, callback in pairs(opts.events) do
            self:RegisterEvent(eventName, callback, opts.name .. "." .. eventName)
        end
    end
end

_G.JLib = JLib
