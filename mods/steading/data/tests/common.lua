-- Helpers the contract's tests share (RULES.md). Tests can't call the rules' functions: they read the sim's state, and
-- the rules' columns by the same names.

-- Player 0's storehouse (its first building): its slot, id, and the cell to the right of its bottom-right corner.
function store0()
  for b = 0, building_count() - 1 do
    if b_owner(b) == 0 and bt_store(b_kind(b)) then
      local x0, y0, x1, y1 = building_rect(b)
      return b, b_id(b), x1 // TILE + 1, y1 // TILE
    end
  end
end

-- A spot for building type `name` (its buildings.json key), the first that fits for player 0 in rings round (x, y):
-- its corner cell, or nil. With `door`, the cell below its door's middle is free too (for its road plan).
function spot(name, x, y)
  local k = building_type_index(name)
  local t = building_type(k)
  local sx = t.size or 2
  for d = 0, 20 do
    for dy = -d, d do
      for dx = -d, d do
        if math.max(math.abs(dx), math.abs(dy)) == d then
          local cx, cy = x + dx, y + dy
          if cx >= 1 and cy >= 1 and cx + sx < W - 1 and cy + sx < H - 2 and fits(0, k, cx, cy) and fits(0, building_type_index("road"), cx + sx // 2, cy + sx) then
            return cx, cy
          end
        end
      end
    end
  end
  return nil
end

-- Lays type `name` for player 0 near (x, y): its id (0 if nothing fits). `built` lays it finished.
function lay(name, x, y, built)
  local cx, cy = spot(name, x, y)
  if cx == nil then return 0 end
  return place(0, name, cx, cy, built)
end

-- Player 0's goods of resource r: in its buildings' holds (sites' too) and in its units' hands.
function goods(r)
  local n = 0
  for b = 0, building_count() - 1 do
    if b_owner(b) == 0 then n = n + b_hold(b, r) end
  end
  for i = 0, unit_count() - 1 do
    if u_owner(i) == 0 and u_carry(i) > 0 and u_carry_kind(i) == r + 1 then n = n + u_carry(i) end
  end
  return n
end

-- Player 0's road cells, laid.
function roads()
  local n = 0
  for c = 0, W * H - 1 do
    if road(c) > 0 then n = n + 1 end
  end
  return n
end

-- Player 0's serfs (unit slots, in order).
function serfs()
  local out = {}
  for i = 0, unit_count() - 1 do
    if u_owner(i) == 0 and t_slot(u_kind(i)) == "worker" then table.insert(out, i) end
  end
  return out
end

-- This tick's events of kind `name` (a list of { a, b, c, n }), as a phase reads them after the tick that ran.
function events_of(name)
  local kind = event_kind(name)
  local out = {}
  for e = 0, event_count() - 1 do
    if event_get(e, 0) == kind then table.insert(out, { event_get(e, 1), event_get(e, 2), event_get(e, 3), event_get(e, 4) }) end
  end
  return out
end

HELD = 150  -- a task of the tests' own: a serf held out of the town's work (nothing in the engine or the rules takes it)

-- Holds every serf of player 0 but the first `free` out of work (they stand where they are).
function hold_serfs(free)
  for j, i in ipairs(serfs()) do
    if j > free then
      clear_task(i)
      set_u_task(i, HELD)
    end
  end
end
