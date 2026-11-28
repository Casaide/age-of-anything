-- The contract's roads, fields and house sites (RULES.md, C and D).

-- C1, C2, D1: a road plan costs nothing and asks for nothing while it's dug; C3: one builder digs it in about 3.5 s;
-- C4, C5: it waits for its stone, carried there, then is laid in about 3.5 s.
function test_road_steps()
  local s, sid, cx, cy = store0()
  local st = resource_index("stone")
  keep("stone", b_hold(s, st))
  local r = lay("road", cx + 3, cy + 2, false)
  expect(r ~= 0, "a road cell is planned")
  local b = building_index(r)
  expect(b_hold(s, st) == kept("stone"), "the plan costs nothing yet")
  expect(site_phase(b) == 0 and b_progress(b) == 0 and b_coming(b, st) == 0, "it is a plan, not yet dug, asking for nothing")
  keep("road", r)
  keep("dug", 0)
  wait_for("drop", 2400, nil, r, st)
end

function test_road_steps_2()
  local b = building_index(kept("road"))
  local half = bt_build_ticks(b_kind(b)) // 2
  expect(b_progress(b) == half, "dug, and no further, before its stone came (" .. b_progress(b) .. " of " .. half .. ")")
  expect(half >= 66 and half <= 74, "digging takes about 3 steps of 1.1 s (" .. half .. " ticks)")
  keep("in", tick())
  wait_for("built", 600, nil, kept("road"))
end

function test_road_steps_3()
  local took = tick() - kept("in")
  expect(took >= 60 and took <= 90, "laid by one builder in about 3 steps of 1.1 s once its stone is in (" .. took .. " ticks)")
end

-- C7: a wheat field is dug by a builder and needs no goods.
function test_field_no_goods()
  local s, sid, cx, cy = store0()
  local farm = lay("farm", cx + 3, cy + 1, true)
  expect(farm ~= 0, "a farm stands by the store")
  local fb = building_index(farm)
  local x0, y0, x1, y1 = building_rect(fb)
  local f = 0
  for dx = 0, 4 do
    if f == 0 then f = place(0, "wheat_field", x1 // TILE + 1 + dx, y0 // TILE, false) end
  end
  expect(f ~= 0, "a wheat field is laid beside it")
  keep("field", f)
  wait_for("built", 2400, nil, f)
end

function test_field_no_goods_2()
  for _, e in ipairs(events_of("used")) do
    expect(e[2] ~= kept("field"), "the field used no goods")
  end
end

-- D1, D2, D3, D4: a house laid is an outline: nothing built, nothing asked for. A builder comes and levels it with no
-- goods; only then are its goods brought (and the invariants check none came before).
function test_site_levelled_first()
  local s, sid, cx, cy = store0()
  local site = lay("lumber_camp", cx + 2, cy, false)
  expect(site ~= 0, "a woodcutter's hut is laid")
  local b = building_index(site)
  expect(site_phase(b) == 0 and b_progress(b) == 0, "it's an outline: nothing built")
  for r = 0, resource_count() - 1 do
    expect(b_coming(b, r) + b_hold(b, r) == 0, "and nothing on its way")
  end
  keep("site", site)
  wait_for("drop", 2400, nil, site)
end

function test_site_levelled_first_2()
  local b = building_index(kept("site"))
  local f = bt_build_ticks(b_kind(b)) * 30 // 100
  expect(b_progress(b) >= f, "its first good came once it was levelled (" .. b_progress(b) .. " of " .. f .. ")")
end

-- D5: planks first, then stone: with both in, the stone stage is built only after the planks' (the invariants check
-- this every tick); the site is finished with its goods all used.
function test_site_planks_then_stone()
  local s, sid, cx, cy = store0()
  local site = lay("lumber_camp", cx + 2, cy, false)
  keep("site", site)
  wait_for("built", 6000, nil, site)
end

function test_site_planks_then_stone_2()
  local used = {}
  for _, e in ipairs(events_of("used")) do
    if e[2] == kept("site") then used[e[3]] = e[4] end
  end
  local t = building_type(building_type_index("lumber_camp"))
  expect(used[resource_index("plank")] == t.cost.plank and used[resource_index("stone")] == t.cost.stone, "built with its planks and stone, all used")
end
