--[[--------------------------------------------------------------------
    RotaPop – EventDispatcher Tests
----------------------------------------------------------------------]]
print("\n--- test_dispatcher ---")

-- Test 1: RegisterCallback + FireEvent
local received = false
local receivedArgs = nil
RP = RotaPop

local function handler(ev, ...)
    received = true
    receivedArgs = { ev, ... }
end

RP.RegisterCallback("TEST_EVENT", handler)
RP.FireEvent("TEST_EVENT", "arg1", 42)
assert_true(received, "callback received")
assert_eq(receivedArgs[1], "TEST_EVENT", "event name passed")
assert_eq(receivedArgs[2], "arg1",       "arg1 passed")
assert_eq(receivedArgs[3], 42,           "arg2 passed")

-- Test 2: UnregisterCallback
received = false
RP.UnregisterCallback("TEST_EVENT", handler)
RP.FireEvent("TEST_EVENT", "should not fire")
assert_false(received, "unregistered callback not called")

-- Test 3: multiple callbacks on same event
local count = 0
local fn1 = function() count = count + 1 end
local fn2 = function() count = count + 1 end
RP.RegisterCallback("MULTI_TEST", fn1)
RP.RegisterCallback("MULTI_TEST", fn2)
RP.FireEvent("MULTI_TEST")
assert_eq(count, 2, "both callbacks fired")

-- Test 4: FireEvent with no listeners (should not error)
RP.FireEvent("NO_LISTENERS_EVENT", "safe")
assert_true(true, "no-listener fire is safe")

print("  dispatcher tests complete")
