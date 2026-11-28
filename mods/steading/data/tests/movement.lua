-- The contract's bodies and movement (RULES.md, A). The engine's "solid" and "stuck" invariants are checked on every
-- tick of every test (no two bodies overlap; with the rules' stuck_limit, nobody is held up more than 4 s).

-- A3: two serfs walking at each other down a one-wide road pass each other and both arrive.
function test_two_meet()
  hold_serfs(2)
  local s, sid, cx, cy = store0()
  local rk = building_type_index("road")
  local row, x0 = nil, nil
  for dy = 3, 12 do
    for dx = 0, 10 do
      if row == nil then
        local free = true
        for k = 0, 7 do free = free and fits(0, rk, cx + dx + k, cy + dy) end
        if free then row, x0 = cy + dy, cx + dx end
      end
    end
  end
  expect(row ~= nil, "eight free cells in a row")
  for k = 0, 7 do place(0, "road", x0 + k, row, true) end
  local a, b = serfs()[1], serfs()[2]
  keep("a", u_id(a))
  keep("b", u_id(b))
  keep("west", cell_of(x0 * TILE + TILE // 2, row * TILE + TILE // 2))
  keep("east", cell_of((x0 + 7) * TILE + TILE // 2, row * TILE + TILE // 2))
  approach_cell(a, kept("west"))
  approach_cell(b, kept("east"))
  wait(30 * TICK_HZ)
end

local function near(i, c)
  local x, y = c % W * TILE + TILE // 2, c // W * TILE + TILE // 2
  return math.abs(u_x(i) - x) <= TILE and math.abs(u_y(i) - y) <= TILE
end

function test_two_meet_2()
  local a, b = unit_index(kept("a")), unit_index(kept("b"))
  expect(near(a, kept("west")) and near(b, kept("east")), "each stands at its end of the road")
  approach_cell(a, kept("east"))
  approach_cell(b, kept("west"))
  wait(20 * TICK_HZ)
end

function test_two_meet_3()
  local a, b = unit_index(kept("a")), unit_index(kept("b"))
  expect(near(a, kept("east")) and near(b, kept("west")), "they pass each other on the road and both arrive")
end

-- A4: a serf walks about a tile a second, the same on a road as off it: ten tiles take about 10 s.
function test_walk_pace()
  hold_serfs(0)
  local s, sid, cx, cy = store0()
  local rk = building_type_index("road")
  local row, x0 = nil, nil
  for dy = 3, 14 do
    for dx = 0, 10 do
      if row == nil then
        local free = true
        for k = 0, 10 do free = free and fits(0, rk, cx + dx + k, cy + dy) end
        if free then row, x0 = cy + dy, cx + dx end
      end
    end
  end
  expect(row ~= nil, "eleven free cells in a row")
  for k = 0, 10 do place(0, "road", x0 + k, row, true) end
  local i = spawn(0, "worker", x0 * TILE + TILE // 2, row * TILE + TILE // 2)  -- (a serf of its own on the road's first cell)
  keep("serf", u_id(i))
  keep("x0", u_x(i))
  approach_cell(i, cell_of((x0 + 10) * TILE + TILE // 2, row * TILE + TILE // 2))
  wait(8 * TICK_HZ)
end

function test_walk_pace_2()
  local i = unit_index(kept("serf"))
  local tiles = (u_x(i) - kept("x0")) * 10 // TILE
  expect(tiles >= 60 and tiles <= 100, "8 s on, it has walked about 8 tiles along the road (" .. tiles // 10 .. "." .. tiles % 10 .. ")")
end
