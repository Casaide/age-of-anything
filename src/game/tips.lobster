// The opening tips (#92), a short guided first match against the AI (#287): a match's rules may give their own ("tips":
// [{ "text", "pad", "done", "label" }]), else a standard match has data/tips.json's "guide". Each is done when its "done" holds for the player:
// "trained" (more units than when they began), "gathering" (one of them gathers), "housing" (a housing building that isn't
// the hub, or four minutes gone), "laid:<building id>" (one laid, built or not), "made:<resource>:<n>" (n of it gathered or
// made in all, #104), "people:<n>" (n people), "soldiers:<n>" (n units that fight), "age:<n>" (that age reached) or
// "fighting" (a unit of theirs fighting another side's). "label" is what the bar calls it ("Tip" unless given: a town's
// goals say "Goal").
class Tip:
    text:string
    pad:string
    done:string
    label:string

def tips_of(list:[JV]) -> [Tip]:
    return map(list) t: Tip { gstr(t, "text", ""), gstr(t, "pad", gstr(t, "text", "")), gstr(t, "done", ""), gstr(t, "label", "Tip") }

def match_tips(rules:JV) -> [Tip]:
    let own = glist(rules, "tips")
    if own.length: return tips_of(own)
    if gstr(rules, "mode", "standard") != "standard": return []  // (a mode's start skips the guide's steps: its goal says it)
    return tips_of(glist(lib_data("tips.json"), "guide"))

// The match's goal, said under the bar once the tips are done (#287): the rules' "goal" (an empty one says none), else the
// mode's (data/modes.json: "goal", and "goal_attack" for the sides that don't hold the town in a defend/attack mode).
def match_goal(rules:JV, mode:JV, p:int) -> string:
    if has(rules, "goal"): return gstr(rules, "goal", "")
    if has(mode, "goal_attack") and teams[p] != teams[0]: return gstr(mode, "goal_attack", "")
    return gstr(mode, "goal", "")

// The text after a "done"'s kind ("made:", "people:"), if it starts with that kind; "" if it doesn't.
def done_arg(done:string, kind:string) -> string:
    if done.length <= kind.length or substring(done, 0, kind.length) != kind: return ""
    return substring(done, kind.length, done.length - kind.length)

def tip_done(t:Tip, p:int, units0:int) -> bool:
    if t.done == "trained": return (filter(u_owner) o: o == p).length > units0
    if t.done == "gathering": return (filter(u_owner.length) i: u_owner[i] == p and u_task[i] == GATHER).length > 0
    if t.done == "housing":  // (four minutes on, only while there's room: a full town still needs the tip, #307)
        return (tick > 20 * 240 and pop[p] < pop_cap[p]) or (filter(b_owner.length) b: b_owner[b] == p and has_role(b_kind[b], ROLE_HOUSING) and not has_role(b_kind[b], ROLE_HUB)).length > 0
    if substring(t.done, 0, min(5, t.done.length)) == "laid:":
        let k = btype_named(substring(t.done, 5, t.done.length - 5))
        assert k >= 0
        return (filter(b_owner.length) b: b_owner[b] == p and b_kind[b] == k).length > 0
    let made = done_arg(t.done, "made:")
    if made != "":
        let parts = tokenize(made, ":", " ")
        assert parts.length == 2
        let r = find(resource_names) n: n == parts[0]
        assert r >= 0
        let n, ok = string_to_int(parts[1])
        assert ok
        return gathered[r][p] + produced[r][p] >= n
    let soldiers = done_arg(t.done, "soldiers:")
    if soldiers != "":
        let n, ok = string_to_int(soldiers)
        assert ok
        return (filter(u_owner.length) i: u_owner[i] == p and t_worker[u_kind[i]] == 0 and t_animal[u_kind[i]] == 0).length >= n
    let age = done_arg(t.done, "age:")
    if age != "":
        let n, ok = string_to_int(age)
        assert ok
        return ages[p] >= n
    if t.done == "fighting":
        for(u_owner.length) i:
            let j = if u_owner[i] == p and u_foe[i] != 0: index_of(u_foe[i]) else: -1
            if j >= 0 and u_owner[j] != gaia and teams[u_owner[j]] != teams[p]: return true
        return false
    let people = done_arg(t.done, "people:")
    if people != "":
        let n, ok = string_to_int(people)
        assert ok
        return pop[p] >= n
    assert false
    return false
