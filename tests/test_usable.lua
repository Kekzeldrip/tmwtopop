--[[--------------------------------------------------------------------
    RotaPop – SpellUsable Module Tests
----------------------------------------------------------------------]]
print("\n--- test_usable ---")

local SU = RotaPop.COMMON.SpellUsable

-- Test 1: usable spell
SetMockUsable(100, true, false)
local u, nm = SU.IsUsableSpell(100)
assert_true(u, "spell usable")
assert_false(nm, "no mana issue")

-- Test 2: not usable (on CD or missing resource)
SetMockUsable(101, false, false)
local u2, nm2 = SU.IsUsableSpell(101)
assert_false(u2, "spell not usable")
assert_false(nm2, "no mana flag off")

-- Test 3: not usable because of mana
SetMockUsable(202, false, true)
local u3, nm3 = SU.IsUsableSpell(202)
assert_false(u3, "spell not usable mana")
assert_true(nm3, "noMana flag set")

-- Test 4: unknown spell (fallback)
local u4, nm4 = SU.IsUsableSpell(999)
assert_false(u4, "unknown spell not usable")
assert_false(nm4, "unknown spell no mana")

print("  usable tests complete")
