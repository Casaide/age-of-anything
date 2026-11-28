-- Steading's own invariants (RULES.md, "Invariants"): what must hold after every tick, on top of the engine's
-- (creel's testkit/invariants). The testkit and the MCP call invariants() after each tick they check; it only reads.

local ec = rules().economy or {}
local rules_foundation = ec.foundation_pct or 0

local carrier_slots = {}
for _, s in ipairs(ec.carriers or {}) do carrier_slots[s] = true end

-- Per building type (k + 1): its stages as { permille, goods (resources), how many of them it costs }, the foundation
-- first; a type without "stages" is its foundation, then all its goods in one.
local stages_of = {}
for k = 0, building_type_count() - 1 do
  local t = building_type(k)
  local cost = t.cost or {}
  local out = {}
  local function need(names)
    local rs, n = {}, 0
    for _, g in ipairs(names) do
      local r = resource_index(g)
      if r >= 0 then
        table.insert(rs, r)
        n = n + (cost[g] or 0)
      end
    end
    return rs, n
  end
  if t.stages then
    for _, st in ipairs(t.stages) do
      local rs, n = need(st.goods or {})
      table.insert(out, { st.pct * 10, rs, n })
    end
  else
    local f = t.foundation_pct or rules_foundation
    local names = {}
    for g, n in pairs(cost) do
      if n > 0 then table.insert(names, g) end
    end
    local rs, n = need(names)
    table.insert(out, { f * 10, {}, 0 })
    table.insert(out, { 1000 - f * 10, rs, n })
  end
  stages_of[k + 1] = out
end

-- How far site b may be built with the goods it has (permille): each stage in order, as far as its goods allow, and
-- none past a stage whose goods aren't all in.
local function allowed(b)
  local a = 0
  for _, st in ipairs(stages_of[b_kind(b) + 1]) do
    if st[3] == 0 then
      a = a + st[1]
    else
      local have = 0
      for _, r in ipairs(st[2]) do have = have + b_hold(b, r) end
      a = a + st[1] * math.min(have, st[3]) // st[3]
      if have < st[3] then return a end
    end
  end
  return a
end

function invariants()
  for i = 0, unit_count() - 1 do
    if carrier_slots[t_slot(u_kind(i))] and u_carry(i) > 1 then  -- B1
      return "one in hand: unit " .. u_id(i) .. " carries " .. u_carry(i)
    end
  end
  local n = resource_count()
  for b = 0, building_count() - 1 do
    if b_is_site(b) and b_done(b) == 0 then
      if site_phase(b) == 0 then  -- D4
        for r = 0, n - 1 do
          if b_coming(b, r) + b_hold(b, r) > 0 then
            return "level before goods: site " .. b_id(b) .. " has goods brought or on their way while it's levelled"
          end
        end
      end
      local a = allowed(b)
      local built = b_progress(b) * 1000 // bt_build_ticks(b_kind(b))
      if built > a + 1 then  -- D5, D6
        return "build from what's there: site " .. b_id(b) .. " is " .. built .. " permille built, its goods allow " .. a
      end
    end
  end
  return nil
end
