#!/usr/bin/env lua
--[[--------------------------------------------------------------------
    RotaPop – Test Runner
    Loads mock harness + all addon files + runs all test suites.
    Usage:  lua tests/run_tests.lua
----------------------------------------------------------------------]]

-- Load mock environment first
dofile("tests/test_harness.lua")

-- Load addon sources in TOC order
dofile("src/core.lua")
dofile("src/dispatcher.lua")
dofile("src/common/cooldowns.lua")
dofile("src/common/range.lua")
dofile("src/common/usable.lua")
dofile("src/common/auras.lua")
dofile("src/engine.lua")
dofile("src/ui.lua")

-- Initialise DB (normally happens on PLAYER_LOGIN)
RotaPop.InitDB()

-- Run test suites
dofile("tests/test_cooldowns.lua")
dofile("tests/test_range.lua")
dofile("tests/test_usable.lua")
dofile("tests/test_auras.lua")
dofile("tests/test_dispatcher.lua")
dofile("tests/test_engine.lua")
dofile("tests/test_tmw_delegation.lua")

-- Summary
local ok = test_summary()
os.exit(ok and 0 or 1)
