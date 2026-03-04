--[[--------------------------------------------------------------------
    RotaPop – SpellRange Module Tests
----------------------------------------------------------------------]]
print("\n--- test_range ---")

local SR = RotaPop.COMMON.SpellRange

-- Test 1: in range (mock returns 1)
SetMockRange("Charge", 1)
assert_true(SR.IsSpellInRange(100, "target"), "Charge in range")

-- Test 2: out of range (mock returns 0)
SetMockRange("Charge", 0)
assert_false(SR.IsSpellInRange(100, "target"), "Charge out of range")

-- Test 3: nil = no range component
SetMockRange("Mortal Strike", nil)
assert_nil(SR.IsSpellInRange(101, "target"), "no range component → nil")

-- Test 4: HasRangeEvents — Charge has maxRange 25
assert_true(SR.HasRangeEvents(100), "Charge has range events")

-- Test 5: HasRangeEvents — Mortal Strike has maxRange 0
assert_false(SR.HasRangeEvents(101), "Mortal Strike no range events")

-- Test 6: default unit = "target"
SetMockRange("Charge", 1)
assert_true(SR.IsSpellInRange(100), "default unit target")

print("  range tests complete")
