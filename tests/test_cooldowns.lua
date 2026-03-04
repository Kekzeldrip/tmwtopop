--[[--------------------------------------------------------------------
    RotaPop – Cooldowns Module Tests
----------------------------------------------------------------------]]
print("\n--- test_cooldowns ---")

local CD = RotaPop.COMMON.Cooldowns

-- Test 1: spell off cooldown returns zero duration
SetMockCooldown(101, 0, 0, 1)
local r = CD.GetSpellCooldown(101)
assert_eq(r.startTime, 0, "off-cd startTime")
assert_eq(r.duration,  0, "off-cd duration")
assert_false(r.isOnGCD, "off-cd isOnGCD")

-- Test 2: spell on a real cooldown (not GCD)
SetMockCooldown(100, 995, 12, 1)
SetMockCooldown(61304, 0, 0, 1)  -- GCD not active
local r2 = CD.GetSpellCooldown(100)
assert_eq(r2.startTime, 995, "real-cd startTime")
assert_eq(r2.duration,  12,  "real-cd duration")
assert_false(r2.isOnGCD,     "real-cd not GCD")

-- Test 3: spell on GCD (matches GCD reference exactly)
SetMockCooldown(101, 999.5, 1.5, 1)
SetMockCooldown(61304, 999.5, 1.5, 1)
local r3 = CD.GetSpellCooldown(101)
assert_true(r3.isOnGCD, "gcd detected")

-- Test 4: GetSpellCharges with charges
SetMockCharges(102, 2, 3, 990, 8)
local ch = CD.GetSpellCharges(102)
assert_eq(ch.currentCharges, 2, "charges current")
assert_eq(ch.maxCharges,     3, "charges max")
assert_eq(ch.cooldownStartTime, 990, "charges cdStart")
assert_eq(ch.cooldownDuration,  8,   "charges cdDur")

-- Test 5: GetSpellCharges with no charge data
local ch2 = CD.GetSpellCharges(999)
assert_eq(ch2.currentCharges, 0, "no-charge current")
assert_eq(ch2.maxCharges,     0, "no-charge max")

-- Test 6: GetSpellCastCount — with charges
SetMockCharges(102, 2, 3, 990, 8)
assert_eq(CD.GetSpellCastCount(102), 2, "castCount with charges")

-- Test 7: GetSpellCastCount — no charges, off CD
SetMockCooldown(103, 0, 0, 1)
assert_eq(CD.GetSpellCastCount(103), 1, "castCount off-cd")

-- Test 8: GetSpellCastCount — on real CD
SetMockCooldown(100, 995, 12, 1)
SetMockCooldown(61304, 0, 0, 1)
SetMockCharges(100, nil, nil, nil, nil)  -- clear charges
assert_eq(CD.GetSpellCastCount(100), 0, "castCount on-cd")

-- Test 9: GetTimeRemaining
SetMockTime(1000)
SetMockCooldown(100, 995, 12, 1)
SetMockCooldown(61304, 0, 0, 1)
local rem = CD.GetTimeRemaining(100)
assert_eq(rem, 7, "timeRemaining 7s left")

-- Test 10: GetTimeRemaining — off CD
SetMockCooldown(101, 0, 0, 1)
assert_eq(CD.GetTimeRemaining(101), 0, "timeRemaining off-cd")

print("  cooldowns tests complete")
