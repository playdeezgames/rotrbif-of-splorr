#+build !js
package game

import "core:fmt"
import "core:strings"
import "core:testing"

begin :: proc(seed: u64) -> ^Game {
	g := new(Game)
	start(g, seed)
	return g
}

end :: proc(g: ^Game) {
	for &l in g.locations do destroy_bag(&l.ground)
	destroy_bag(&g.bag)
	strings.builder_destroy(&g.out)
	free(g)
}

says :: proc(t: ^testing.T, g: ^Game, text: string, lines: ..string, loc := #caller_location) {
	command(g, text)
	want := strings.concatenate({strings.join(lines, "\n", context.temp_allocator), len(lines) > 0 ? "\n" : ""}, context.temp_allocator)
	testing.expectf(t, strings.to_string(g.out) == want, "%q said %q, not %q", text, strings.to_string(g.out), want, loc = loc)
}

// Walks the shortest way, killing what gets in the way of nothing: peas are ignored.
go_to :: proc(t: ^testing.T, g: ^Game, target: int) {
	for g.at != target {
		first: [LOCATIONS]string
		seen: [LOCATIONS]bool
		seen[g.at] = true
		queue: [LOCATIONS]int
		queue[0] = g.at
		tail := 1
		for head := 0; head < tail; head += 1 {
			l := &g.locations[queue[head]]
			for e in l.exits[:l.exit_count] do if !seen[e.to] && !e.locked {
				seen[e.to] = true
				first[e.to] = head == 0 ? e.way : first[queue[head]]
				queue[tail] = e.to
				tail += 1
			}
		}
		if !testing.expectf(t, seen[target], "no way to %d", target) do return
		command(g, fmt.tprintf("Go %s.", first[target]))
	}
}

@(test)
worlds :: proc(t: ^testing.T) {
	for seed in 0 ..< 500 {
		g := begin(u64(seed))
		defer end(g)
		g.locations[INN].exits[1].locked = false
		seen: [LOCATIONS]bool
		queue := [LOCATIONS]int{0 = g.at}
		seen[g.at] = true
		tail := 1
		for head := 0; head < tail; head += 1 {
			l := &g.locations[queue[head]]
			testing.expect(t, l.name != "")
			for e, i in l.exits[:l.exit_count] {
				for other in l.exits[:i] do testing.expect(t, other.way != e.way)
				back := false
				for b in g.locations[e.to].exits[:g.locations[e.to].exit_count] do back |= b.to == queue[head]
				testing.expect(t, back)
				if !seen[e.to] {
					seen[e.to] = true
					queue[tail] = e.to
					tail += 1
				}
			}
		}
		testing.expect_value(t, tail, LOCATIONS)
	}
}

@(test)
whole_story :: proc(t: ^testing.T) {
	g := begin(1)
	defer end(g)
	says(t, g, "Status?", "N00b is alive.", "N00b is facing north.", "N00b is in the blue room.", "N00b sees things on the ground.", "N00b sees exits.", "N00b sees features.")
	says(t, g, "Exits?", "N00b sees exit(s) going out and up.")
	says(t, g, "Features?", "N00b sees bed.")
	says(t, g, "Others?", "N00b sees nobody.")
	says(t, g, "Search bed.", "N00b searches bed.", "N00b finds rusty dagger.")
	says(t, g, "Search bed.", "N00b has already searched bed.")
	says(t, g, "Take ylioppilaslakki.", "N00b cannot reach the ground from this height.")
	says(t, g, "Bend over.", "N00b bends over.")
	says(t, g, "Bend over.", "N00b is already bent over!")
	says(t, g, "Take ylioppilaslakki.", "N00b takes ylioppilaslakki.")
	for g.n00b.has_ass_key do command(g, "Check it.")
	says(t, g, "Inventory?", "N00b is carrying rusty dagger, ylioppilaslakki And ass key.")
	says(t, g, "Drop rusty dagger.", "N00b drops rusty dagger.")
	says(t, g, "Ground?", "N00b sees rusty dagger on the ground.")
	says(t, g, "Take rusty dagger.", "N00b takes rusty dagger.")
	says(t, g, "Drop ass key.", "N00b drops ass key.")
	says(t, g, "Inventory?", "N00b is carrying rusty dagger and ylioppilaslakki.")
	says(t, g, "Straighten up.", "N00b straightens up.")
	says(t, g, "Straighten up.", "N00b is not bent over!")
	says(t, g, "Check it.", "N00b cannot check it without bending over.")
	says(t, g, "Turn left.", "N00b turns left.", "N00b now faces west.")
	says(t, g, "Turn around quickly.", "N00b turns around.", "N00b now faces east.")
	says(t, g, "Go up.", "N00b goes up.")
	says(t, g, "Search crate.", "N00b searches crate.", "N00b finds 5 jools.")
	go_to(t, g, INN)
	says(t, g, "Greet Gorachan.", "N00b greets Gorachan.", "Gorachan says \"Henlo.\"")
	says(t, g, "Attack Gorachan!", "N00b may not attack Gorachan.")
	says(t, g, "Go down.", "N00b cannot go that way for it is locked.")
	says(t, g, "Unlock down.", "N00b cannot unlock that.")
	says(t, g, "Unlock out.", "N00b cannot unlock something that is not locked.")
	says(t, g, "Ask Gorachan about the meaning of life.", "Gorachan has nothing to say to N00b about the meaning of life.")
	says(t, g, "Ask Gorachan about healing.", "N00b asks Gorachan about healing.", "Gorachan has nothing to say to N00b about healing.")
	command(g, "Ask Gorachan about work.")
	testing.expect(t, strings.has_suffix(strings.to_string(g.out), "Gorachan gives cellar key to N00b.\n"))
	says(t, g, "Ask Gorachan about work.", "N00b asks Gorachan about work.", "Gorachan says:", "\"You still have 10 rat tails left to go.\"")
	says(t, g, "Give rusty dagger to Gorachan.", "Gorachan refuses to take rusty dagger.")
	says(t, g, "Unlock down.", "N00b unlocks down.")
	command(g, "Bend over.")
	for tail in 0 ..< 11 {
		go_to(t, g, CELLAR)
		says(t, g, "Search cellar.", "N00b searches cellar.", "N00b finds rat!")
		says(t, g, "Search cellar.", "N00b searches cellar.", "N00b is engaged in combat with rat and cannot search now.")
		for g.locations[CELLAR].other.type == .Rat {
			command(g, "Attack rat!")
			if g.n00b.health == 1 {
				go_to(t, g, HEALER)
				says(t, g, "Ask Mårten about healing.", "N00b asks Mårten about healing.", "Mårten says:", "\"Nothing matters.\"", "Mårten fully heals N00b.")
				go_to(t, g, CELLAR)
			}
		}
		says(t, g, "Take rat tail.", "N00b takes rat tail.")
		go_to(t, g, INN)
		says(t, g, "Give rat tail to Gorachan.", tail < 10 ? "Gorachan trades 1 jools to N00b for the rat tail." : "Gorachan won't accept another rat tail from N00b.")
	}
	says(t, g, "Ask Gorachan about work.", "N00b asks Gorachan about work.", "Gorachan compliments N00b on a job well-done.")
	testing.expect_value(t, g.n00b.jools, 15)
	says(t, g, "Statistics?", fmt.tprintf("Health: %d/3", g.n00b.health), "XP: 6/10", "XP Level: 2", "Skill Points: 2")
	go_to(t, g, HEALER)
	says(t, g, "Give rat tail to Mårten.", "Mårten refuses to take rat tail.")
	says(t, g, "Greet Mårten.", "N00b greets Mårten.", "Mårten says \"Nothing matters.\"")
}

@(test)
pedantic :: proc(t: ^testing.T) {
	g := begin(2)
	defer end(g)
	for bad in ([]string{"status?", "Status.", "Status", "Status? ", " Status?", "Status ?", ".", "?", "!", "Help!", "Bend.", "Bend over please.", "Take .", "Go.", "Go sideways.", "Attack!", "Attack N00b!", "Attack!!", "Greet .", "Ask about work.", "Ask Gorachan about work.", "Give bed to N00b.", "Search.", "Search  bed.", "Quit now.", "Turn.", "Turn Left.", "é"}) {
		says(t, g, bad, INVALID)
	}
	says(t, g, "")
	says(t, g, "   ")
	// Peas, death, and what the dead can do.
	for g.n00b.health > 0 {
		for g.locations[g.at].other.type != .Pea {
			target := 0
			for !g.locations[target].wild || g.locations[target].other.type != .None || target == g.at do target += 1
			go_to(t, g, target)
		}
		command(g, "Attack pea!")
	}
	testing.expect(t, strings.has_suffix(strings.to_string(g.out), "Pea kills N00b!\n"))
	says(t, g, "Status?", "N00b is dead.")
	for bad in ([]string{"Statistics?", "Turn left.", "Greet pea.", "Attack pea!", "Take rat tail."}) do says(t, g, bad, INVALID)
	testing.expect(t, is_dead(g) && !g.quit)
	says(t, g, "Quit.")
	testing.expect(t, g.quit)
}

// Every mix of words, right or wrong: always an answer, and the same one for the same seed.
@(test)
any_words :: proc(t: ^testing.T) {
	words := []string{"Turn", "left", "Bend", "over", "Straighten", "up", "Check", "it", "Drop", "Take", "Go", "in", "out", "north", "east", "south", "west", "down", "Unlock", "Search", "bed", "crate", "cellar", "Greet", "Ask", "about", "work", "healing", "Give", "to", "Gorachan", "Mårten", "rat", "tail", "pea", "Attack", "key", "ass", "rusty", "dagger", "ylioppilaslakki", "Status", "Inventory", "Ground", "Exits", "Features", "Others", "Statistics", ""}
	ends := [4]u8{'.', '.', '?', '!'}
	dice := Game{rng = 99}
	a, b := begin(5), begin(5)
	defer end(a)
	defer end(b)
	for _ in 0 ..< 60000 {
		buf: [200]u8
		s := strings.builder_from_bytes(buf[:])
		for i in 0 ..< roll(&dice, 1, 4) {
			if i > 0 do strings.write_byte(&s, ' ')
			strings.write_string(&s, words[roll(&dice, 0, len(words) - 1)])
		}
		strings.write_byte(&s, ends[roll(&dice, 0, 3)])
		text := strings.to_string(s)
		command(a, text)
		command(b, text)
		testing.expectf(t, len(a.out.buf) > 0, "%q", text)
		testing.expect(t, strings.to_string(a.out) == strings.to_string(b.out))
		if is_dead(a) {
			seed := u64(roll(&dice, 0, 1000))
			start(a, seed)
			start(b, seed)
		}
	}
}
