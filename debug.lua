function SerializeTable(val, name, skipnewlines, depth)
    if not val then return "nil" end

    skipnewlines = skipnewlines or false
    depth = depth or 0

    local tmp = string.rep(" ", depth)

    if name then tmp = tmp .. name .. " = " end

    if type(val) == "table" then
        tmp = tmp .. "{" .. (not skipnewlines and "\n" or "")

        for k, v in pairs(val) do
            tmp = tmp .. SerializeTable(v, k, skipnewlines, depth + 1) .. "," .. (not skipnewlines and "\n" or "")
        end

        tmp = tmp .. string.rep(" ", depth) .. "}"
    elseif type(val) == "number" then
        tmp = tmp .. tostring(val)
    elseif type(val) == "string" then
        tmp = tmp .. string.format("%q", val)
    elseif type(val) == "boolean" then
        tmp = tmp .. (val and "true" or "false")
    else
        tmp = tmp .. '"[inserializeable datatype:' .. type(val) .. ']"'
    end

    return tmp
end

local debugNames = {
    index = 1,
    names = {
        "Illidan Stormrage",
        "Orgrim Doomhammer",
        "Cairne Bloodhoof",
        "Jaina Proudmoore",
        "Muradin Bronzebeard",
        "Tirion Fordring",
    },
}

function AnonymizeName()
    local name = debugNames.names[debugNames.index]
    debugNames.index = (debugNames.index + 1) % (#debugNames.names + 1)
    return name
end

function ResetNameCounter() debugNames.index = 1 end
