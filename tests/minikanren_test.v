module main

import minikanren { Term, var_term, atom, run, unify_goal, conde, both, conjoin_goals, not_equal_goal, all_different_goals, one_of_goal, next_to_goal, nth_goal }

fn test_unify_and_run_single() {
	x := var_term(0)
	g := unify_goal(x, atom('a'))
	results := run(1, g)
	assert results.len == 1
}

fn test_conjunction_and_disjunction() {
	x := var_term(0)
	g1 := unify_goal(x, atom('a'))
	g2 := unify_goal(x, atom('a'))
	g3 := unify_goal(x, atom('b'))
	// (x == a) AND (x == a) OR (x == b) -> only a
	g := conde(both(g1, g2), g3)
	results := run(2, g)
	assert results.len >= 1
}

fn test_all_different_and_one_of() {
	// simple all-different over two vars from {a,b}
	x := var_term(0)
	y := var_term(1)
	vals := [atom('a'), atom('b')]
	g := conjoin_goals([
		one_of_goal(x, vals),
		one_of_goal(y, vals),
		conjoin_goals(all_different_goals([x, y])),
	])
	results := run(3, g)
	assert results.len >= 2
}

fn test_next_to_and_nth() {
	// l = [x0, x1, x2]
	l := [var_term(0), var_term(1), var_term(2)]
	// enforce x0 == a, x2 == b, and a/b adjacent -> implies x1 is a or b appropriately
	g := conjoin_goals([
		nth_goal(l, 0, atom('a')),
		nth_goal(l, 2, atom('b')),
		next_to_goal(atom('a'), atom('b'), l),
	])
	results := run(5, g)
	assert results.len >= 1
}
