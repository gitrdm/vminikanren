// miniKanren core for V language (library module)
module minikanren

// Variable type for logic variables
pub struct Var {
    id int
}

// Term type: can be a variable or a value
pub struct Term {
    mut:
    // private fields; use constructors to create
    var    Var
    val    string
    is_var bool
}

// Constructors
pub fn var_term(id int) Term {
    return Term{ var: Var{id: id}, is_var: true }
}

pub fn atom(value string) Term {
    return Term{ val: value, is_var: false }
}

// Substitution: mapping from variable id to term
pub struct Subst {
    map map[int]Term
}

// Walk: resolve variable to its value
fn walk(t Term, s Subst) Term {
    if t.is_var {
        if val := s.map[t.var.id] {
            return walk(val, s)
        }
    }
    return t
}

// Public reify and value accessors
pub fn reify(s Subst, t Term) Term {
    return walk(t, s)
}

pub fn value_of(s Subst, t Term) !string {
    wt := walk(t, s)
    if wt.is_var { return error('unbound') }
    return wt.val
}

// Unification function
fn unify(t1 Term, t2 Term, s Subst) !Subst {
    u1 := walk(t1, s)
    u2 := walk(t2, s)
    if u1.is_var {
        return extend_subst(u1.var, u2, s)
    }
    if u2.is_var {
        return extend_subst(u2.var, u1, s)
    }
    if u1.val == u2.val {
        return s
    }
    return error('Unification failed')
}

// Extend substitution
fn extend_subst(v Var, t Term, s Subst) !Subst {
    mut new_map := s.map.clone()
    new_map[v.id] = t
    return Subst{map: new_map}
}

// Stream type: represents a sequence of substitutions
pub type Stream = []Subst

// Goal type: a function that takes a substitution and returns a stream
pub type Goal = fn(Subst) Stream

// Unify goal: creates a goal that unifies two terms
pub fn unify_goal(t1 Term, t2 Term) Goal {
    return fn [t1, t2] (s Subst) Stream {
        new_s := unify(t1, t2, s) or { return []Subst{} }
        return [new_s]
    }
}

// Fresh: introduces a new variable and applies a goal to it
pub fn fresh(f fn(Term) Goal) Goal {
    return fn [f] (s Subst) Stream {
        new_var := Var{id: s.map.len} // Simple ID generation
        g := f(Term{var: new_var, is_var: true})
        return g(s)
    }
}

// Conde: disjunction of goals
pub fn conde(goals ...Goal) Goal {
    return fn [goals] (s Subst) Stream {
        mut result := []Subst{}
        for goal in goals {
            for res in goal(s) {
                result << res
            }
        }
        return result
    }
}

// both: conjunction of two goals (logical AND)
pub fn both(g1 Goal, g2 Goal) Goal {
    return fn [g1, g2] (s Subst) Stream {
        mut out := []Subst{}
        for s1 in g1(s) {
            for s2 in g2(s1) {
                out << s2
            }
        }
        return out
    }
}

// conjoin a list of goals
pub fn conjoin_goals(goals []Goal) Goal {
    // identity goal that returns the input substitution
    identity := fn (s Subst) Stream { return [s] }
    mut g := Goal(identity)
    for goal in goals {
        g = both(g, goal)
    }
    return g
}

pub fn conde_from_list(goals []Goal) Goal {
    return fn [goals] (s Subst) Stream {
        mut result := []Subst{}
        for goal in goals {
            for res in goal(s) {
                result << res
            }
        }
        return result
    }
}

// General-purpose helper relations
// next_to_goal: x and y are adjacent somewhere in list l (either order)
pub fn next_to_goal(x Term, y Term, l []Term) Goal {
    mut goals := []Goal{}
    for i := 0; i < l.len - 1; i++ {
        goals << conjoin_goals([unify_goal(l[i], x), unify_goal(l[i+1], y)])
        goals << conjoin_goals([unify_goal(l[i], y), unify_goal(l[i+1], x)])
    }
    return conde_from_list(goals)
}

// not_equal_goal: enforce disequality (succeeds unless both are same concrete value)
pub fn not_equal_goal(t1 Term, t2 Term) Goal {
    return fn [t1, t2] (s Subst) Stream {
        val1 := walk(t1, s)
        val2 := walk(t2, s)
        if val1.is_var || val2.is_var || val1.val != val2.val {
            return [s]
        }
        return []Subst{}
    }
}

// all_different_goals: pairwise disequality over a list of terms
pub fn all_different_goals(terms []Term) []Goal {
    mut goals := []Goal{}
    for i := 0; i < terms.len; i++ {
        for j := i + 1; j < terms.len; j++ {
            goals << not_equal_goal(terms[i], terms[j])
        }
    }
    return goals
}

// exists_in_list_goal: some l[i] == v
pub fn exists_in_list_goal(l []Term, v Term) Goal {
    mut goals := []Goal{}
    for i := 0; i < l.len; i++ {
        goals << unify_goal(l[i], v)
    }
    return conde_from_list(goals)
}

// one_of_goal: x is one of values
pub fn one_of_goal(x Term, values []Term) Goal {
    mut gs := []Goal{}
    for v in values {
        gs << unify_goal(x, v)
    }
    return conde_from_list(gs)
}

// List operations for puzzle solving
pub fn nth_goal(l []Term, n int, result Term) Goal {
    if n >= 0 && n < l.len {
        return unify_goal(l[n], result)
    }
    return fn (s Subst) Stream { return []Subst{} } // Fail if out of bounds
}

pub fn right_of_goal(x Term, y Term, l []Term) Goal {
    mut goals := []Goal{}
    for i := 0; i < l.len - 1; i++ {
        // x is immediately to the right of y at position i -> l[i]==y AND l[i+1]==x
        goals << conjoin_goals([unify_goal(l[i], y), unify_goal(l[i+1], x)])
    }
    return conde_from_list(goals)
}

// cross-attribute next-to: a[i]==aval AND b[i±1]==bval for some i
pub fn next_to_cross_goal(a []Term, aval Term, b []Term, bval Term) Goal {
    mut goals := []Goal{}
    for i := 0; i < a.len; i++ {
        if i + 1 < a.len {
            goals << conjoin_goals([nth_goal(a, i, aval), nth_goal(b, i + 1, bval)])
        }
        if i - 1 >= 0 {
            goals << conjoin_goals([nth_goal(a, i, aval), nth_goal(b, i - 1, bval)])
        }
    }
    return conde_from_list(goals)
}

// same_position: a[i]==aval AND b[i]==bval for some i
pub fn same_position_goal(a []Term, aval Term, b []Term, bval Term) Goal {
    mut goals := []Goal{}
    for i := 0; i < a.len; i++ {
        goals << conjoin_goals([nth_goal(a, i, aval), nth_goal(b, i, bval)])
    }
    return conde_from_list(goals)
}

// permute_search: backtracking assignment of vars to distinct values
fn permute_search(vars []Term, values []Term, s Subst) []Subst {
    if vars.len == 0 {
        return [s]
    }
    mut out := []Subst{}
    for i, v in values {
        new_s := unify(vars[0], v, s) or { continue }
        // remove chosen value
        mut remaining := []Term{}
        for j, vv in values {
            if j != i { remaining << vv }
        }
        // recurse on tail
        tail := permute_search(vars[1..], remaining, new_s)
        for ss in tail { out << ss }
    }
    return out
}

pub fn permute_goal(vars []Term, values []Term) Goal {
    return fn [vars, values] (s Subst) Stream {
        return permute_search(vars, values, s)
    }
}

// Run: executes a goal and returns the first n results
pub fn run(n int, g Goal) []Subst {
    initial_s := Subst{map: map[int]Term{}}
    stream := g(initial_s)
    if stream.len > n {
        return stream[..n]
    }
    return stream
}
