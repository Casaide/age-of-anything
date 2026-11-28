-- The contract's food and the inn (RULES.md, F). The rules keep each unit's bar in its "meal" column: 1 + the ticks of
-- it used up (0 for one not yet seen).

local col_meal = unit_column("meal")
local T_EAT = 100  -- hunger.lua's task: going to eat

local function hc() return rules().economy.hunger end
local function life() return hc().life * TICK_HZ end

-- F1: a bar lasts 45 minutes; a new unit starts at 60% of it, give or take 10.
function test_bar_starts()
  expect(hc().life == 45 * 60, "a full bar lasts 45 minutes")
  wait(1)
end

function test_bar_starts_2()
  for _, i in ipairs(serfs()) do
    local used = unit_get(col_meal, i) - 1
    local left = 100 - used * 100 // life()
    expect(left >= 49 and left <= 71, "serf " .. u_id(i) .. " starts at 60% give or take 10 (" .. left .. "%)")
  end
end

-- F2: with about 6 minutes left, a unit goes to eat at its side's inn.
function test_goes_to_eat()
  expect(hc().hungry_at == 6 * 60, "6 minutes left is hungry")
  local s, sid, cx, cy = store0()
  local inn = lay("inn", cx + 2, cy, true)
  expect(inn ~= 0, "an inn stands by the store")
  give(building_index(inn), resource_index("bread"), 4)
  local i = serfs()[1]
  unit_set(col_meal, i, life() - hc().hungry_at * TICK_HZ + 2)  -- (its bar a tick past hungry)
  keep("serf", u_id(i))
  keep("inn", inn)
  wait(2 * TICK_HZ)
end

function test_goes_to_eat_2()
  local i = unit_index(kept("serf"))
  expect(u_task(i) == T_EAT and u_target(i) == kept("inn"), "it goes to eat at the inn")
  wait(60 * TICK_HZ)
end

function test_goes_to_eat_3()
  local i = unit_index(kept("serf"))
  local left = 100 - (unit_get(col_meal, i) - 1) * 100 // life()
  expect(u_task(i) ~= T_EAT and left >= 45, "and comes back fed (" .. left .. "% left)")
end

-- F3: an inn seats 6; foods fill the bar by their share, the most filling first: sausage 60, fish 50, bread 40, wine 30.
function test_foods_data()
  local f = hc().foods
  local want = { { "sausage", 60 }, { "fish", 50 }, { "bread", 40 }, { "wine", 30 } }
  for j, w in ipairs(want) do
    expect(f[j][1] == w[1] and f[j][2] == w[2], w[1] .. " fills " .. w[2] .. "%")
  end
  expect(building_type(building_type_index("inn")).seats == 6, "an inn seats 6")
end

-- F4: with no food, a unit stays hungry, and dies once its bar runs out.
function test_starves()
  local i = serfs()[1]
  unit_set(col_meal, i, life() - 5)  -- (5 ticks left, and nothing to eat anywhere: the store's food is gone)
  local s = store0()
  for _, f in ipairs(hc().foods) do hold_take(s, resource_index(f[1]), 1000) end
  keep("serf", u_id(i))
  wait_for("die", 40, u_id(i))
end

function test_starves_2()
  expect(unit_index(kept("serf")) < 0, "it died when its bar ran out")
end
