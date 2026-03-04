--[[--------------------------------------------------------------------
    RotaPop – TMW Delegation Tests
    Verifies that COMMON modules delegate to TellMeWhen when available.
----------------------------------------------------------------------]]
print("\n--- test_tmw_delegation ---")

-- Enable TMW mock for these tests
EnableMockTMW()

local CD = RotaPop.COMMON.Cooldowns
local SR = RotaPop.COMMON.SpellRange
local SU = RotaPop.COMMON.SpellUsable
local A  = RotaPop.COMMON.Auras
local RP = RotaPop

SetMockTime(1000)

-- === Cooldowns via TMW ===

-- Test 1: GetSpellCooldown delegates to TMW
SetMockCooldown(100, 995, 12, 1)
SetMockCooldown(61304, 0, 0, 1)
local r = CD.GetSpellCooldown(100)
assert_eq(r.startTime, 995, "tmw cd startTime")
assert_eq(r.duration,  12,  "tmw cd duration")
assert_false(r.isOnGCD,     "tmw cd not GCD")

-- Test 2: GCD detection via TMW
SetMockCooldown(101, 999.5, 1.5, 1)
SetMockCooldown(61304, 999.5, 1.5, 1)
local r2 = CD.GetSpellCooldown(101)
assert_true(r2.isOnGCD, "tmw gcd detected")

-- Test 3: GetSpellCharges via TMW
SetMockCharges(102, 2, 3, 990, 8)
local ch = CD.GetSpellCharges(102)
assert_eq(ch.currentCharges, 2, "tmw charges current")
assert_eq(ch.maxCharges,     3, "tmw charges max")

-- Test 4: GetTimeRemaining still works (uses GetSpellCooldown internally)
SetMockCooldown(100, 995, 12, 1)
SetMockCooldown(61304, 0, 0, 1)
local rem = CD.GetTimeRemaining(100)
assert_eq(rem, 7, "tmw timeRemaining 7s")

-- Test 5: GetSpellCastCount via TMW
SetMockCharges(102, 2, 3, 990, 8)
assert_eq(CD.GetSpellCastCount(102), 2, "tmw castCount charges")

-- === SpellRange via TMW ===

-- Test 6: in range via TMW
SetMockRange("Charge", 1)
assert_true(SR.IsSpellInRange(100, "target"), "tmw Charge in range")

-- Test 7: out of range via TMW
SetMockRange("Charge", 0)
assert_false(SR.IsSpellInRange(100, "target"), "tmw Charge out of range")

-- Test 8: nil = no range component via TMW
SetMockRange("Mortal Strike", nil)
assert_nil(SR.IsSpellInRange(101, "target"), "tmw no range → nil")

-- === SpellUsable via TMW ===

-- Test 9: usable via TMW
SetMockUsable(100, true, false)
local u, nm = SU.IsUsableSpell(100)
assert_true(u, "tmw spell usable")
assert_false(nm, "tmw no mana issue")

-- Test 10: not usable via TMW
SetMockUsable(101, false, true)
local u2, nm2 = SU.IsUsableSpell(101)
assert_false(u2, "tmw spell not usable")
assert_true(nm2, "tmw noMana set")

-- === Auras via TMW ===

-- Test 11: find aura via TMW
ClearMockAuras()
SetMockAura("player", 1234, "Power Word: Shield", 0, 15, 1010)
local aura = A.GetAuraBySpellID("player", 1234, "HELPFUL")
assert_true(aura ~= nil, "tmw found aura")
assert_eq(aura.name, "Power Word: Shield", "tmw aura name")

-- Test 12: missing aura via TMW
local missing = A.GetAuraBySpellID("player", 9999, "HELPFUL")
assert_nil(missing, "tmw missing aura nil")

-- Test 13: GetAuraStacks via TMW (uses GetAuraBySpellID internally)
ClearMockAuras()
SetMockAura("player", 5678, "Arcane Charge", 4, 20, 1020)
assert_eq(A.GetAuraStacks("player", 5678, "HELPFUL"), 4, "tmw stacks = 4")

-- Test 14: GetAuraRemaining via TMW
assert_eq(A.GetAuraRemaining("player", 5678, "HELPFUL"), 20, "tmw remaining 20s")

-- === Core wrappers via TMW ===

-- Test 15: RP.GetSpellInfo via TMW
local name = RP.GetSpellInfo(100)
assert_eq(name, "Charge", "tmw GetSpellInfo name")

-- Test 16: RP.GetSpellTexture via TMW
local tex = RP.GetSpellTexture(100)
assert_eq(tex, 100100, "tmw GetSpellTexture")

-- Test 17: RP.GetSpellName via TMW
local sn = RP.GetSpellName(100)
assert_eq(sn, "Charge", "tmw GetSpellName")

-- === Engine still works with TMW ===

-- Test 18: full engine evaluate with TMW active
for _, sid in ipairs({ 100, 101, 102, 103 }) do
    SetMockCooldown(sid, 0, 0, 1)
    SetMockUsable(sid, true, false)
end
SetMockRange("Charge", 1)
SetMockRange("Mortal Strike", nil)
SetMockRange("Execute", nil)
SetMockRange("Slam", nil)
SetMockCooldown(61304, 0, 0, 1)

RotaPop.Engine.SetActiveProfile("sample_melee")
local recs = RotaPop.Engine.Evaluate()
assert_true(#recs > 0, "tmw engine returns recs")
assert_eq(recs[1].spellID, 100, "tmw engine highest score first")

-- Restore: disable TMW mock so subsequent tests use fallback
DisableMockTMW()

print("  tmw_delegation tests complete")
