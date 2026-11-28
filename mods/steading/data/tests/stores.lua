-- The contract's stores, the school and the storehouse (RULES.md, B8, G).

-- B8: a workplace holds up to 5 of each good it takes in or makes (the storehouse, the inn's table and the marketplace
-- aside).
function test_workplace_holds_five()
  local aside = { Storehouse = true, Inn = true, Marketplace = true }
  for k = 0, building_type_count() - 1 do
    local t = building_type(k)
    if not aside[t.name] then
      for r = 0, resource_count() - 1 do
        expect(bt_hold(k, r) <= 5, t.name .. " holds " .. bt_hold(k, r) .. " of good " .. r .. ", more than 5")
      end
    end
  end
end

-- B8: a woodcutter whose hut nobody empties stops at 5 trunks.
function test_full_hut_stops()
  hold_serfs(0)
  local s, sid, cx, cy = store0()
  local w = resource_index("wood")
  local best, bd = -1, 1 << 40
  for c = 0, W * H - 1 do  -- (the nearest tree to the store)
    if res_at(c) == w + 1 then
      local d = (c % W - cx) * (c % W - cx) + (c // W - cy) * (c // W - cy)
      if d < bd then best, bd = c, d end
    end
  end
  expect(best >= 0, "there are trees")
  local hut = lay("lumber_camp", best % W, best // W + 2, true)
  expect(hut ~= 0, "a woodcutter's hut stands by the woods")
  local b = building_index(hut)
  local x0, y0, x1, y1 = building_rect(b)
  local wc = spawn(0, "woodcutter", (x0 + x1) // 2, y1 + TILE)
  keep("wc", u_id(wc))
  keep("hut", hut)
  wait(5 * 60 * TICK_HZ)
end

function test_full_hut_stops_2()
  local w = resource_index("wood")
  local b = building_index(kept("hut"))
  expect(b_hold(b, w) == 5, "its hut is full at 5 trunks (" .. b_hold(b, w) .. ")")
  keep("n", b_hold(b, w))
  wait(60 * TICK_HZ)
end

function test_full_hut_stops_3()
  local b = building_index(kept("hut"))
  expect(b_hold(b, resource_index("wood")) == 5, "and it cuts no more till it's emptied")
end

-- G1: the school teaches a trade for gold (10), and gold goes to it first.
function test_school_takes_gold()
  local w = rules().cost.roles.worker
  expect(w.mix.gold == 1 and (w.mix.food or 0) == 0 and w.floor == 10 and w.ceiling == 10, "a trade costs 10 gold to teach")
end

-- G2: the storehouse takes every good.
function test_store_takes_all()
  local s = store0()
  for r = 0, resource_count() - 1 do
    expect(bt_hold(b_kind(s), r) > 0, "the storehouse takes good " .. r)
  end
end
