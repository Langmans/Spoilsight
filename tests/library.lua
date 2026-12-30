-- The tag of LibForeverLoot in .pkgmeta, for .github/workflows/library.yml:
--
--   lua tests/library.lua            prints it
--   lua tests/library.lua v2026.1.2  sets it
--
-- A tag is a "v" and a date-like version; anything else is refused, since it comes from outside.

local PATTERN = "(LibForeverLoot%.git%s+tag: )(%S+)"

local file = assert(io.open(".pkgmeta", "rb"))
local text = file:read("*a")
file:close()

local tag = arg[1]
if not tag then
    print((select(2, text:match(PATTERN))))
    return
end
assert(tag:match("^v%d+[%d%.]*$"), "not a release tag: " .. tag)
local changed, count = text:gsub(PATTERN, "%1" .. tag)
assert(count == 1, "LibForeverLoot is not in .pkgmeta")
file = assert(io.open(".pkgmeta", "wb"))
file:write(changed)
file:close()
