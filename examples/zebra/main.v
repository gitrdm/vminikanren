module main

import minikanren { Term, Goal, Subst, var_term, atom, run, unify_goal, conjoin_goals, nth_goal, same_position_goal, next_to_cross_goal, right_of_goal, permute_goal, value_of }

fn zebra_puzzle() Goal {
	// Define all variables (5 houses x 5 attributes = 25 variables)
	mut all_vars := []Term{}

	// Colors: 0-4
	for i := 0; i < 5; i++ {
		all_vars << var_term(i)
	}
	// Nationalities: 5-9
	for i := 5; i < 10; i++ {
		all_vars << var_term(i)
	}
	// Pets: 10-14
	for i := 10; i < 15; i++ {
		all_vars << var_term(i)
	}
	// Drinks: 15-19
	for i := 15; i < 20; i++ {
		all_vars << var_term(i)
	}
	// Hobbies: 20-24
	for i := 20; i < 25; i++ {
		all_vars << var_term(i)
	}

	// Extract house arrays (explicit clones for safety)
	colors := all_vars[0..5].clone()
	nationalities := all_vars[5..10].clone()
	pets := all_vars[10..15].clone()
	drinks := all_vars[15..20].clone()
	hobbies := all_vars[20..25].clone()

	// Define values
	red := atom('red')
	green := atom('green')
	ivory := atom('ivory')
	yellow := atom('yellow')
	blue := atom('blue')

	englishman := atom('englishman')
	spaniard := atom('spaniard')
	ukrainian := atom('ukrainian')
	norwegian := atom('norwegian')
	japanese := atom('japanese')

	dog := atom('dog')
	snail := atom('snail')
	fox := atom('fox')
	horse := atom('horse')
	zebra := atom('zebra')

	coffee := atom('coffee')
	tea := atom('tea')
	milk := atom('milk')
	orange_juice := atom('orange_juice')
	water := atom('water')

	dancing := atom('dancing')
	painting := atom('painting')
	reading := atom('reading')
	football := atom('football')
	chess := atom('chess')

	// Collect goals
	mut goals_all := []Goal{}

	// Core constraints
	goals_all << nth_goal(nationalities, 0, norwegian)
	goals_all << nth_goal(drinks, 2, milk)
	goals_all << same_position_goal(nationalities, englishman, colors, red)
	goals_all << same_position_goal(nationalities, spaniard, pets, dog)
	goals_all << same_position_goal(colors, green, drinks, coffee)
	goals_all << same_position_goal(nationalities, ukrainian, drinks, tea)
	goals_all << right_of_goal(green, ivory, colors)
	goals_all << same_position_goal(pets, snail, hobbies, dancing)
	goals_all << same_position_goal(colors, yellow, hobbies, painting)
	goals_all << next_to_cross_goal(hobbies, reading, pets, fox)
	goals_all << next_to_cross_goal(hobbies, painting, pets, horse)
	goals_all << same_position_goal(hobbies, football, drinks, orange_juice)
	goals_all << same_position_goal(nationalities, japanese, hobbies, chess)
	goals_all << next_to_cross_goal(nationalities, norwegian, colors, blue)

	// Enforce all-different by permutation assignment for each category
	color_vals := [red, green, ivory, yellow, blue]
	nat_vals := [englishman, spaniard, ukrainian, norwegian, japanese]
	pet_vals := [dog, fox, horse, snail, zebra]
	drink_vals := [coffee, tea, milk, orange_juice, water]
	hobby_vals := [dancing, painting, reading, football, chess]
	goals_all << permute_goal(colors, color_vals)
	goals_all << permute_goal(nationalities, nat_vals)
	goals_all << permute_goal(pets, pet_vals)
	goals_all << permute_goal(drinks, drink_vals)
	goals_all << permute_goal(hobbies, hobby_vals)

	return conjoin_goals(goals_all)
}

fn main() {
	println('Solving Zebra Puzzle...')
	puzzle_goal := zebra_puzzle()
	results := run(1, puzzle_goal)
	if results.len == 0 {
		println('No solution found')
		return
	}
	solution := results[0]
	println('Solution found!')
	println('\nHouse assignments:')
	for house := 0; house < 5; house++ {
		color := value_of(solution, var_term(house)) or { '<?>'}
		nationality := value_of(solution, var_term(house + 5)) or { '<?>'}
		pet := value_of(solution, var_term(house + 10)) or { '<?>'}
		drink := value_of(solution, var_term(house + 15)) or { '<?>'}
		hobby := value_of(solution, var_term(house + 20)) or { '<?>'}
		println('House ${house + 1}: ${nationality} in ${color} house, owns ${pet}, drinks ${drink}, enjoys ${hobby}')
	}
	println('\nAnswers:')
	for house := 0; house < 5; house++ {
		if (value_of(solution, var_term(house + 10)) or { '' }) == 'zebra' {
			nat := value_of(solution, var_term(house + 5)) or { '<?>'}
			println('The ${nat} owns the zebra')
		}
		if (value_of(solution, var_term(house + 15)) or { '' }) == 'water' {
			nat := value_of(solution, var_term(house + 5)) or { '<?>'}
			println('The ${nat} drinks water')
		}
	}
}
