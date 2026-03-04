--[[--------------------------------------------------------------------
    RotaPop – Engine Tests
----------------------------------------------------------------------]]
print("\n--- test_engine ---")

local E = RotaPop.Engine
SetMockTime(1000)

-- Prepare: all sample spells ready, usable, in range
for _, sid in ipairs({ 100, 101, 102, 103 }) do
    SetMockCooldown(sid, 0, 0, 1)
    SetMockUsable(sid, true, false)
end
SetMockRange("Charge", 1)
SetMockRange("Mortal Strike", nil) -- melee = nil, treated as in range
SetMockRange("Execute", nil)
SetMockRange("Slam", nil)
SetMockCooldown(61304, 0, 0, 1) -- GCD off

-- Test 1: Evaluate with sample_melee profile returns recommendations
E.SetActiveProfile("sample_melee")
local recs = E.Evaluate()
assert_true(#recs > 0, "engine returns recommendations")
assert_eq(recs[1].spellID, 100, "highest score spell first")

-- Test 2: max 4 recommendations
assert_true(#recs <= 4, "max 4 recs")

-- Test 3: put spell 100 on CD → should be skipped
SetMockCooldown(100, 995, 12, 1)
local recs2 = E.Evaluate()
assert_true(recs2[1].spellID ~= 100, "spell 100 on CD skipped")

-- Test 4: GetSpellStatus returns status table
SetMockCooldown(101, 0, 0, 1)
SetMockUsable(101, true, false)
local status = E.GetSpellStatus(101)
assert_eq(status.cooldown.duration, 0, "status cd duration 0")
assert_true(status.usable, "status usable")

-- Test 5: GetSnapshot returns callable functions
local snap = E.GetSnapshot()
assert_true(type(snap.GetCooldown) == "function", "snapshot GetCooldown is func")
assert_true(type(snap.IsUsable) == "function",    "snapshot IsUsable is func")
assert_true(type(snap.IsInRange) == "function",   "snapshot IsInRange is func")

-- Test 6: no active profile returns empty
E.SetActiveProfile(nil)
local recs3 = E.Evaluate()
assert_eq(#recs3, 0, "no profile → empty recs")

-- Test 7: RP_RECOMMENDATIONS_UPDATED fires on synthetic events
local lastRecs = nil
RotaPop.RegisterCallback("RP_RECOMMENDATIONS_UPDATED", function(_, r)
    lastRecs = r
end)
E.SetActiveProfile("sample_melee")
-- Reset spell 100 to ready
SetMockCooldown(100, 0, 0, 1)
-- Simulate a synthetic event fire
RotaPop.FireEvent("RP_SPELL_UPDATE_COOLDOWN")
assert_true(lastRecs ~= nil, "engine fires RP_RECOMMENDATIONS_UPDATED")

print("  engine tests complete")
