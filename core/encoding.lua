JLibEncoder = JLibEncoder or {}

--- Serialize value.
---@param val any
---@param clean boolean? cleaner format, but produces uninterpretable lua code
---@param _key boolean?
---@return string
local function SerializeValue(val, clean, _key)
    if not val then return "nil" end

    local fmt = clean and "%s=%s, " or "[%s]=%s,"
    local t = type(val)

    if t == "number" then
        return tostring(val)
    elseif t == "string" then
        return string.format(clean and _key and "%s" or "%q", val)
    elseif t == "boolean" then
        return val and "true" or "false"
    elseif t == "table" then
        local tmp = "{"

        for k, v in pairs(val) do
            tmp = tmp .. string.format(fmt, SerializeValue(k, clean, true), SerializeValue(v, clean))
        end

        return string.rtrim(tmp, " ,") .. "}"
    end

    return '"[INSERIALIZABLE:' .. t .. ']"'
end

local function b64Encode(s)
    local charset = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local out = {}

    local remainder = 0
    local rembits = 0

    for i = 1, #s do
        local b = type(s) == "string" and string.byte(s, i) or s[i]

        if b > 255 then
            JLibLog:Error({}, "Unexpected value over 1 B: %s (%d)", string.sub(s, i, i), b)
            return out
        end

        local shift = rembits + 2
        local idx = bit.bor(bit.rshift(b, shift), remainder) + 1
        out[#out + 1] = charset:sub(idx, idx)

        remainder = bit.lshift(bit.band(b, bit.rshift(0xff, 8 - shift)), 6 - shift)
        rembits = shift

        if rembits == 6 then
            out[#out + 1] = charset:sub(remainder + 1, remainder + 1)
            remainder = 0
            rembits = 0
        end
    end

    if rembits > 0 then
        out[#out + 1] = charset:sub(remainder + 1, remainder + 1)
        out[#out + 1] = (rembits == 2) and "==" or "="
    end

    return table.concat(out)
end

JLibEncoder.SerializeValue = SerializeValue
JLibEncoder.b64Encode = b64Encode
