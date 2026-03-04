--[[--------------------------------------------------------------------
    RotaPop – Aura Module Tests
----------------------------------------------------------------------]]
print("\n--- test_auras ---")

local A = RotaPop.COMMON.Auras
SetMockTime(1000)

-- Setup: add a buff on player
ClearMockAuras()
SetMockAura("player", 1234, "Power Word: Shield", 0, 15, 1010)

-- Test 1: find aura by spell ID
local aura = A.GetAuraBySpellID("player", 1234, "HELPFUL")
assert_true(aura ~= nil, "found aura")
assert_eq(aura.name, "Power Word: Shield", "aura name")
assert_eq(aura.spellID, 1234, "aura spellID")

-- Test 2: aura not found
local missing = A.GetAuraBySpellID("player", 9999, "HELPFUL")
assert_nil(missing, "missing aura is nil")

-- Test 3: GetPlayerBuff convenience
local buff = A.GetPlayerBuff(1234)
assert_true(buff ~= nil, "GetPlayerBuff found")

-- Test 4: GetAuraStacks
ClearMockAuras()
SetMockAura("player", 5678, "Arcane Charge", 4, 20, 1020)
local stacks = A.GetAuraStacks("player", 5678, "HELPFUL")
assert_eq(stacks, 4, "aura stacks = 4")

-- Test 5: GetAuraStacks on missing aura
local noStacks = A.GetAuraStacks("player", 9999, "HELPFUL")
assert_eq(noStacks, 0, "missing aura stacks = 0")

-- Test 6: GetAuraRemaining
local rem = A.GetAuraRemaining("player", 5678, "HELPFUL")
assert_eq(rem, 20, "aura remaining 20s")

-- Test 7: GetAuraRemaining on missing aura
local noRem = A.GetAuraRemaining("player", 9999, "HELPFUL")
assert_eq(noRem, 0, "missing aura remaining = 0")

-- Test 8: GetTargetDebuff
ClearMockAuras()
SetMockAura("target", 8888, "Rend", 0, 12, 1012)
local debuff = A.GetTargetDebuff(8888)
assert_true(debuff ~= nil, "GetTargetDebuff found")
assert_eq(debuff.name, "Rend", "debuff name")

print("  auras tests complete")
