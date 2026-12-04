local strbyte, strchar = string.byte, string.char
local concat = table.concat
local floor = math.floor
local unpack = unpack or table.unpack

local bxor, band, rshift = bit.bxor, bit.band, bit.rshift

------------------------
-- Tables from RFC 1951
------------------------
-- stylua: ignore start
local LEN_BASE  = {3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258}
local LEN_EXTRA = {0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0}
local DIST_BASE  = {1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577}
local DIST_EXTRA = {0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13}
-- stylua: ignore end

local POW2 = {}
for i = 0, 31 do
    POW2[i] = 2 ^ i
end

---Maps a match length (3..258) to its index in LEN_BASE (1..29).
---@type table<integer, integer>
local LEN_INDEX = {}
for i = 1, 29 do
    local top = (i < 29) and (LEN_BASE[i + 1] - 1) or 258
    for l = LEN_BASE[i], top do
        LEN_INDEX[l] = i
    end
end
LEN_INDEX[258] = 29

---Maps a match distance (1..32768) to its index in DIST_BASE (1..30).
---@param d integer
---@return integer
local function distIndex(d)
    local lo, hi = 1, 30
    while lo < hi do
        local mid = floor((lo + hi + 1) / 2)
        if DIST_BASE[mid] <= d then
            lo = mid
        else
            hi = mid - 1
        end
    end
    return lo
end

---Reverses the lowest `n` bits of `v`. Huffman codes are packed MSB-first
---while everything else in deflate is LSB-first, so codes are pre-reversed.
---@param v integer
---@param n integer
---@return integer
local function reverseBits(v, n)
    local r = 0
    for _ = 1, n do
        local b = v % 2
        r = r * 2 + b
        v = (v - b) / 2
    end
    return r
end

---Fixed literal/length Huffman code (RFC 1951, 3.2.6), already bit-reversed.
---@type table<integer, integer>, table<integer, integer>
local FIX_CODE, FIX_LEN = {}, {}
for s = 0, 287 do
    local code, len
    if s <= 143 then
        code, len = 0x30 + s, 8
    elseif s <= 255 then
        code, len = 0x190 + (s - 144), 9
    elseif s <= 279 then
        code, len = s - 256, 7
    else
        code, len = 0xC0 + (s - 280), 8
    end
    FIX_CODE[s] = reverseBits(code, len)
    FIX_LEN[s] = len
end
---Fixed 5-bit distance codes, already bit-reversed.
---@type table<integer, integer>
local FIX_DIST = {}
for d = 0, 29 do
    FIX_DIST[d] = reverseBits(d, 5)
end

-----------------------------------
-- CRC-32 and little-endian helper
-----------------------------------
local CRC_TABLE = {}
for i = 0, 255 do
    local c = i
    for _ = 1, 8 do
        if c % 2 == 1 then
            c = bxor(0xEDB88320, rshift(c, 1))
        else
            c = rshift(c, 1)
        end
    end
    CRC_TABLE[i] = c % 4294967296
end

local STEP_BYTES = 16384

---Computes the CRC-32 of a string.
---@param s string
---@param step? fun() called periodically (used for async mode)
---@return integer crc unsigned 32-bit value
local function crc32(s, step)
    local c = 0xFFFFFFFF
    for i = 1, #s do
        c = bxor(CRC_TABLE[band(bxor(c, strbyte(s, i)), 255)], rshift(c, 8))
        if step and i % STEP_BYTES == 0 then step() end
    end
    return bxor(c, 0xFFFFFFFF) % 4294967296
end

---Encodes an unsigned 32-bit integer as 4 little-endian bytes.
---@param n integer
---@return string
local function u32le(n)
    n = n % 4294967296
    local a = n % 256
    n = (n - a) / 256
    local b = n % 256
    n = (n - b) / 256
    local c = n % 256
    local d = (n - c) / 256
    return strchar(a, b, c, d)
end

---------------------------------
-- Raw deflate stream (internal)
---------------------------------
local WINDOW = 32768
local MAX_CHAIN = 48
local HASH_PRIME = 32749
local STEP_ITERS = 2048

---Produces a raw deflate stream (one final block, fixed Huffman codes).
---@param data string
---@param step? fun() called periodically (used for async mode)
---@return string
local function deflate(data, step)
    local out, outn = {}, 0 -- finished 4096-byte chunks
    local buf, bn = {}, 0 -- current byte buffer
    local bitbuf, bitcnt = 0, 0

    ---Writes the lowest `nbits` bits of `val`, LSB first.
    ---@param val integer
    ---@param nbits integer
    local function put(val, nbits)
        bitbuf = bitbuf + val * POW2[bitcnt]
        bitcnt = bitcnt + nbits
        while bitcnt >= 8 do
            local b = bitbuf % 256
            bitbuf = (bitbuf - b) / 256
            bitcnt = bitcnt - 8
            bn = bn + 1
            buf[bn] = b
            if bn == 4096 then
                outn = outn + 1
                out[outn] = strchar(unpack(buf, 1, 4096))
                bn = 0
            end
        end
    end

    ---Writes a literal/length symbol using the fixed Huffman code.
    ---@param sym integer 0..287
    local function putLiteral(sym) put(FIX_CODE[sym], FIX_LEN[sym]) end

    ---Writes a length/distance pair.
    ---@param len integer 3..258
    ---@param dist integer 1..32768
    local function putMatch(len, dist)
        local li = LEN_INDEX[len]
        putLiteral(256 + li)
        if LEN_EXTRA[li] > 0 then put(len - LEN_BASE[li], LEN_EXTRA[li]) end
        local di = distIndex(dist)
        put(FIX_DIST[di - 1], 5)
        if DIST_EXTRA[di] > 0 then put(dist - DIST_BASE[di], DIST_EXTRA[di]) end
    end

    -- Block header: BFINAL=1, BTYPE=01 (fixed Huffman)
    put(1, 1)
    put(1, 2)

    local len = #data
    local head, prev = {}, {}

    ---Hash of the 3 bytes starting at position `p`.
    ---@param p integer
    ---@return integer
    local function hashAt(p)
        local b1, b2, b3 = strbyte(data, p, p + 2)
        return (b1 * 65536 + b2 * 256 + b3) % HASH_PRIME
    end

    ---Adds position `p` to the hash chains.
    ---@param p integer
    local function insert(p)
        if p + 2 <= len then
            local h = hashAt(p)
            prev[p] = head[h]
            head[h] = p
        end
    end

    local i = 1
    local ctr = 0
    while i <= len do
        local best_len, best_dist = 0, 0

        if i + 2 <= len then
            local maxl = len - i + 1
            if maxl > 258 then maxl = 258 end
            local cand = head[hashAt(i)]
            local chain = 0
            while cand and i - cand <= WINDOW and chain < MAX_CHAIN do
                local l = 0
                while l < maxl and strbyte(data, cand + l) == strbyte(data, i + l) do
                    l = l + 1
                end
                if l > best_len then
                    best_len, best_dist = l, i - cand
                    if l == maxl then break end
                end
                cand = prev[cand]
                chain = chain + 1
            end
        end

        if best_len >= 3 then
            putMatch(best_len, best_dist)
            for p = i, i + best_len - 1 do
                insert(p)
            end
            i = i + best_len
        else
            putLiteral(strbyte(data, i))
            insert(i)
            i = i + 1
        end

        if step then
            ctr = ctr + 1
            if ctr >= STEP_ITERS then
                ctr = 0
                step()
            end
        end
    end

    putLiteral(256) -- end of block
    if bitcnt > 0 then put(0, 8 - bitcnt) end -- pad to byte boundary
    if bn > 0 then
        outn = outn + 1
        out[outn] = strchar(unpack(buf, 1, bn))
    end
    return concat(out)
end

--- gzip/DEFLATE encoder (RFC 1951 + RFC 1952)
---
---* LZ77 with hash chains (32 KiB window, greedy matching)
---* Fixed Huffman codes (single block)
---
---Compresses a string into a gzip stream (decode with `gzip -dc`).
---@param data string
---@param step? fun() called periodically (used for async mode)
---@return string
local function gzip(data, step)
    -- magic, CM=8 (deflate), FLG=0, MTIME=0, XFL=0, OS=255 (unknown)
    local header = "\31\139\8\0\0\0\0\0\0\255"
    local body = deflate(data, step)
    return header .. body .. u32le(crc32(data, step)) .. u32le(#data)
end

JLibEncoder = JLibEncoder or {}
JLibEncoder.gzip = gzip
