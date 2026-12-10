// ------------------------------------------------------------------ perf:<seconds>: a house finished in the measure
// Ours, beside Creel's game/perf (the iso addon): imported after it and gen/modes (fort_put).

var perf_house_put = false

// A house of yours finished a second into the measure, by the Town Center (#335): a building finishing is measured on
// every run, not only when the bots happen to finish one in time.
def perf_finish_house(clock:float, me:int):
    if perf_for <= 0.0 or perf_house_put or clock < PERF_WARM + 1.0: return
    perf_house_put = true
    let tc = town_center(me)
    let k = btype_index("house")
    if tc < 0 or k < 0: return
    var done = false
    for(12) r:
        for(2 * r + 1) j:
            for([ -r, r ]) dy:
                let x = b_cx[tc] + j - r
                let y = b_cy[tc] + dy
                if not done and r >= 4 and can_place(me, k, x, y):
                    fort_put(me, k, x, y, 0)
                    update_pop()
                    print "perf: a house finished at {x},{y}, {clock} s"
                    done = true
