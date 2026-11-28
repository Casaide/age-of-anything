-- The contract's deliveries (RULES.md, B): offers, wants and serfs, what goes first, and goods kept.

-- B3, B6, B7, D9: one site's want, one serf: a delivery is sent, that serf picks the good up at the store and puts it
-- down at the site, the same serf all the way.
function test_delivery()
  local s, sid, cx, cy = store0()
  local site = lay("lumber_camp", cx + 2, cy, false)
  expect(site ~= 0, "a woodcutter's hut is laid by the store")
  keep("site", site)
  keep("store", sid)
  wait_for("sent", 3000, nil, site)
end

function test_delivery_2()
  local sent = events_of("sent")
  local mine = nil
  for _, e in ipairs(sent) do
    if e[2] == kept("site") then mine = e end
  end
  expect(mine ~= nil, "a delivery to the site is sent")
  keep("serf", mine[1])
  keep("good", mine[3])
  wait_for("pick", 1200, mine[1])
end

function test_delivery_3()
  local p = events_of("pick")
  expect(#p == 1 or p[1][1] == kept("serf"), "the serf picks it up")
  expect(p[1][2] == kept("store") and p[1][3] == kept("good"), "the good it was sent for, from the store")
  local i = unit_index(kept("serf"))
  expect(u_carry(i) == 1 and u_carry_kind(i) == kept("good") + 1, "and carries it, one in hand")
  wait_for("drop", 1200, kept("serf"))
end

function test_delivery_4()
  local d = events_of("drop")
  expect(d[1][2] == kept("site") and d[1][3] == kept("good"), "the same serf puts it down at the site (" .. d[1][2] .. ")")
end

-- B4: what goes first. The rules' order is gold to the school, food to the inn, then building sites, then the rest.
function test_delivery_order_data()
  local lv = rules().economy.deliveries.levels
  expect(lv[1].to[1] == "school" and lv[1].goods[1] == "gold", "gold to the school first")
  expect(lv[2].to[1] == "inn" and lv[2].level < lv[1].level, "then food to the inn")
  expect(lv[3].site == true and lv[3].level < lv[2].level and lv[3].level > 0, "then building sites, before the rest")
end

-- B4: with one serf free and both an inn and a sawmill wanting, the inn's food goes first.
function test_inn_first()
  hold_serfs(0)
  local s, sid, cx, cy = store0()
  local inn = lay("inn", cx + 2, cy, true)
  local mill = lay("sawmill", cx + 2, cy + 5, true)
  expect(inn ~= 0 and mill ~= 0, "an inn and a sawmill stand by the store")
  keep("inn", inn)
  keep("mill", mill)
  wait(60)
end

function test_inn_first_2()
  expect(b_want(building_index(kept("mill")), resource_index("wood")) > 0, "the sawmill wants trunks")
  local inn = building_index(kept("inn"))
  expect(b_want(inn, resource_index("bread")) + b_want(inn, resource_index("sausage")) > 0, "the inn wants food")
  local free = serfs()[1]
  set_u_task(free, T_NONE)
  keep("serf", u_id(free))
  wait_for("sent", 400, u_id(free))
end

function test_inn_first_3()
  local e = events_of("sent")[1]
  expect(e[2] == kept("inn"), "the one serf free takes the inn's food first (sent to " .. e[2] .. ")")
end

-- B5: within one level, the shortest walk wins: two sawmills want trunks, the nearer gets them first.
function test_nearest_first()
  hold_serfs(0)
  local s, sid, cx, cy = store0()
  local near = lay("sawmill", cx + 1, cy - 1, true)
  local far = lay("sawmill", cx + 12, cy + 8, true)
  expect(near ~= 0 and far ~= 0, "two sawmills, one near the store and one far")
  keep("near", near)
  keep("far", far)
  wait(40)
end

function test_nearest_first_2()
  local free = serfs()[1]
  set_u_task(free, T_NONE)
  wait_for("sent", 400, u_id(free))
end

function test_nearest_first_3()
  local e = events_of("sent")[1]
  expect(e[2] == kept("near"), "the nearer sawmill's trunks are sent first")
end

-- B2: goods are kept: a site and its road use their goods and no more; nothing else comes or goes (planks and stone
-- here, which nobody eats or makes in this town).
function test_goods_kept()
  local pl, st = resource_index("plank"), resource_index("stone")
  keep("planks", goods(pl))
  keep("stone", goods(st))
  keep("roads", roads())
  local s, sid, cx, cy = store0()
  local site = lay("lumber_camp", cx + 2, cy, false)
  expect(site ~= 0, "a woodcutter's hut is laid")
  keep("site", site)
  wait_for("built", 6000, nil, site)
end

function test_goods_kept_2()
  wait(1200)  -- (its door's road too)
end

function test_goods_kept_3()
  local pl, st = resource_index("plank"), resource_index("stone")
  local t = building_type(building_type_index("lumber_camp"))
  local laid = roads() - kept("roads")
  expect(laid >= 1, "its door got a road")
  expect(goods(pl) == kept("planks") - t.cost.plank, "its planks went into it, no more (" .. kept("planks") - goods(pl) .. ")")
  expect(goods(st) == kept("stone") - t.cost.stone - laid, "its stone and a stone a road cell, no more (" .. kept("stone") - goods(st) .. ")")
end
