// ROTRBIF# of SPLORR!!: one command in, some lines out. No JS in this package.
// The same seed and the same commands always give the same story, which is how the page keeps a game.
package game

import "core:fmt"
import "core:strings"

Game :: struct {
	rng:       u64,
	locations: [LOCATIONS]Location,
	at:        int, // where N00b is
	n00b:      N00b,
	bag:       Bag,
	quit:      bool,
	out:       strings.Builder, // what the last command said, a line each
}

N00b :: struct {
	facing:                       Facing,
	bent_over, has_ass_key:       bool,
	checks, jools, health:        int,
	xp, xp_goal, level, skill:    int,
	cellar_quest:                 bool,
	tails_wanted:                 int,
}

HEALTH :: 3
SIX :: 6 // a die; only a six counts
INVALID :: "INVALID COMMAND!" // the page shows this line in red

Facing :: enum u8 {North, East, South, West}

start :: proc(g: ^Game, seed: u64) {
	for &l in g.locations do destroy_bag(&l.ground)
	destroy_bag(&g.bag)
	out := g.out
	g^ = {rng = seed, out = out}
	strings.builder_reset(&g.out)
	g.n00b = {has_ass_key = true, health = HEALTH, xp_goal = 5, level = 1}
	make_world(g)
}

// What it said is in `g.out` until the next one. A blank line does nothing.
command :: proc(g: ^Game, text: string) {
	strings.builder_reset(&g.out)
	if strings.trim_space(text) == "" do return
	ok := false
	word, rest, more := cut(text[:len(text) - 1])
	switch text[len(text) - 1] {
	case '.': ok = statement(g, word, rest, more)
	case '?': ok = question(g, word, more)
	case '!': ok = word == "Attack" && attack(g, rest)
	}
	if !ok do say(g, INVALID)
}

is_dead :: proc(g: ^Game) -> bool {return g.n00b.health <= 0}

// False from here down means the command was invalid.
@(private)
statement :: proc(g: ^Game, word, rest: string, more: bool) -> bool {
	if word == "Quit" && !more {
		g.quit = true
		return true
	}
	if word == "Give" do return give(g, rest) // the one thing the dead may still do
	if is_dead(g) do return false
	n := &g.n00b
	switch word {
	case "Turn":
		turn, _, _ := cut(rest)
		quarters: int
		switch turn {
		case "left": quarters = 3
		case "right": quarters = 1
		case "around": quarters = 2
		case: return false
		}
		n.facing = Facing((int(n.facing) + quarters) % 4)
		say(g, "N00b turns ", turn, ".")
		say(g, "N00b now faces ", FACING_NAMES[n.facing], ".")
	case "Bend":
		if rest != "over" do return false
		say(g, n.bent_over ? "N00b is already bent over!" : "N00b bends over.")
		n.bent_over = true
	case "Straighten":
		if rest != "up" do return false
		say(g, n.bent_over ? "N00b straightens up." : "N00b is not bent over!")
		n.bent_over = false
	case "Check":
		if rest != "it" do return false
		if !n.bent_over {
			say(g, "N00b cannot check it without bending over.")
			return true
		}
		n.checks += 1
		say(g, "N00b checks it.")
		if n.has_ass_key && roll(g, 1, SIX) == 1 {
			n.has_ass_key = false
			put(&g.bag, .Ass_Key)
			say(g, "N00b finds ass key.")
		} else {
			say(g, "It seems fine.")
		}
	case "Drop":
		item := find(&g.bag, rest) or_return
		remove(&g.bag, item)
		put(&here(g).ground, item)
		say(g, "N00b drops ", rest, ".")
	case "Take":
		if strings.trim_space(rest) == "" do return false
		if !n.bent_over {
			say(g, "N00b cannot reach the ground from this height.")
			return true
		}
		item := find(&here(g).ground, rest) or_return
		remove(&here(g).ground, item)
		put(&g.bag, item)
		say(g, "N00b takes ", rest, ".")
	case "Go":
		exit := exit_to(g, rest) or_return
		if exit.locked {
			say(g, "N00b cannot go that way for it is locked.")
			return true
		}
		say(g, "N00b goes ", rest, ".")
		g.at = exit.to
		if l := here(g); l.wild && l.other.type == .None {
			l.other = {.Pea, 1}
			say(g, "N00b is waylaid by pea!")
		}
	case "Unlock":
		exit := exit_to(g, rest) or_return
		if !exit.locked {
			say(g, "N00b cannot unlock something that is not locked.")
		} else if !holds(&g.bag, .Cellar_Key) {
			say(g, "N00b cannot unlock that.")
		} else {
			exit.locked = false
			say(g, "N00b unlocks ", rest, ".")
		}
	case "Search": return search(g, rest)
	case "Greet":
		if rest == "" || rest != OTHER_NAMES[here(g).other.type] do return false
		#partial switch here(g).other.type {
		case .Gorachan:
			say(g, "N00b greets Gorachan.")
			say(g, "Gorachan says \"Henlo.\"")
		case .Mårten:
			say(g, "N00b greets Mårten.")
			say(g, "Mårten says \"Nothing matters.\"")
		case: return false
		}
	case "Ask": return ask(g, rest)
	case: return false
	}
	return true
}

@(private)
question :: proc(g: ^Game, word: string, more: bool) -> bool {
	if more do return false
	n := &g.n00b
	l := here(g)
	if word == "Status" {
		say(g, "N00b is ", is_dead(g) ? "dead" : "alive", ".")
		if is_dead(g) do return true
		say(g, "N00b is facing ", FACING_NAMES[n.facing], ".")
		if n.bent_over do say(g, "N00b is bent over.")
		if n.checks > 0 do say(g, "N00b has checked it ", number(n.checks), " times.")
		say(g, "N00b is in ", l.name, ".")
		if count(&l.ground) > 0 do say(g, "N00b sees things on the ground.")
		if l.exit_count > 0 do say(g, "N00b sees exits.")
		if l.feature != .None do say(g, "N00b sees features.")
		if l.other.type != .None do say(g, "N00b sees others.")
		if n.jools > 0 do say(g, "N00b has ", number(n.jools), " jools.")
		return true
	}
	if is_dead(g) do return false
	switch word {
	case "Inventory": say(g, "N00b is carrying ", items_text(&g.bag), ".")
	case "Ground": say(g, "N00b sees ", items_text(&l.ground), " on the ground.")
	case "Exits":
		names := make([dynamic]string, context.temp_allocator)
		for e in l.exits[:l.exit_count] do append(&names, e.way)
		say(g, "N00b sees exit(s) going ", list(names[:], "nowhere"), ".")
	case "Features": say(g, "N00b sees ", l.feature == .None ? "nothing" : FEATURE_NAMES[l.feature], ".")
	case "Others": say(g, "N00b sees ", l.other.type == .None ? "nobody" : OTHER_NAMES[l.other.type], ".")
	case "Statistics":
		say(g, "Health: ", number(n.health), "/", number(HEALTH))
		say(g, "XP: ", number(n.xp), "/", number(n.xp_goal))
		say(g, "XP Level: ", number(n.level))
		say(g, "Skill Points: ", number(n.skill))
	case: return false
	}
	return true
}

@(private)
search :: proc(g: ^Game, target: string) -> bool {
	l := here(g)
	if l.feature != .None && target == FEATURE_NAMES[l.feature] {
		if l.searched {
			say(g, "N00b has already searched ", target, ".")
			return true
		}
		l.searched = true
		say(g, "N00b searches ", target, ".")
		if l.feature == .Bed {
			put(&g.bag, .Rusty_Dagger)
			say(g, "N00b finds rusty dagger.")
		} else {
			g.n00b.jools += 5
			say(g, "N00b finds 5 jools.")
		}
		return true
	}
	if target != l.name do return false
	say(g, "N00b searches ", target, ".")
	if !l.rats {
		say(g, "N00b finds nothing.")
	} else if l.other.type == .Rat {
		say(g, "N00b is engaged in combat with rat and cannot search now.")
	} else {
		l.other = {.Rat, 1}
		say(g, "N00b finds rat!")
	}
	return true
}

@(private)
ask :: proc(g: ^Game, rest: string) -> bool {
	name, topic := split_at(rest, "about") or_return
	type := here(g).other.type
	if name == "" || name != OTHER_NAMES[type] do return false
	if topic == "work" || topic == "healing" {
		say(g, "N00b asks ", name, " about ", topic, ".")
		n := &g.n00b
		switch {
		case topic == "healing" && type == .Mårten:
			say(g, "Mårten says:")
			say(g, "\"Nothing matters.\"")
			say(g, "Mårten fully heals N00b.")
			n.health = HEALTH
			return true
		case topic == "work" && type == .Gorachan && !n.cellar_quest:
			say(g, "Gorachan says:")
			say(g, "\"As it turns out, I've got a bunch of rats in my cellar that need some killing.\"")
			say(g, "\"I will give you one jools for each rat tail you collect.\"")
			say(g, "\"But only ten tails.\"")
			say(g, "\"Here's the key to the cellar.\"")
			put(&g.bag, .Cellar_Key)
			say(g, "Gorachan gives cellar key to N00b.")
			n.cellar_quest = true
			n.tails_wanted = 10
			return true
		case topic == "work" && type == .Gorachan && n.tails_wanted > 0:
			say(g, "Gorachan says:")
			say(g, "\"You still have ", number(n.tails_wanted), " rat tails left to go.\"")
			return true
		case topic == "work" && type == .Gorachan:
			say(g, "Gorachan compliments N00b on a job well-done.")
			return true
		}
	}
	say(g, name, " has nothing to say to N00b about ", topic, ".")
	return true
}

@(private)
give :: proc(g: ^Game, rest: string) -> bool {
	item_name, name := split_at(rest, "to") or_return
	item := find(&g.bag, item_name) or_return
	type := here(g).other.type
	if name == "" || name != OTHER_NAMES[type] do return false
	if type != .Gorachan || item != .Rat_Tail {
		say(g, name, " refuses to take ", item_name, ".")
	} else if g.n00b.tails_wanted <= 0 {
		say(g, "Gorachan won't accept another rat tail from N00b.")
	} else {
		say(g, "Gorachan trades 1 jools to N00b for the rat tail.")
		remove(&g.bag, .Rat_Tail)
		g.n00b.jools += 1
		g.n00b.tails_wanted -= 1
	}
	return true
}

@(private)
attack :: proc(g: ^Game, name: string) -> bool {
	other := &here(g).other
	if is_dead(g) || name == "" || name != OTHER_NAMES[other.type] do return false
	if other.type != .Rat && other.type != .Pea {
		say(g, "N00b may not attack ", name, ".")
		return true
	}
	if strike(g, "N00b", name, &other.health) {
		win_xp(g, 1)
		if other.type == .Rat do put(&here(g).ground, .Rat_Tail)
		other^ = {}
		return true
	}
	strike(g, name, "N00b", &g.n00b.health)
	return true
}

// Everybody has one attack die and one defend die. True if the defender dies.
@(private)
strike :: proc(g: ^Game, attacker, defender: string, health: ^int) -> bool {
	say(g, attacker, " attacks ", defender, "!")
	hit := int(roll(g, 1, SIX) == SIX)
	say(g, attacker, " rolls an attack of ", number(hit), "!")
	block := int(roll(g, 1, SIX) == SIX)
	say(g, defender, " rolls a defend of ", number(block), "!")
	if hit <= block {
		say(g, attacker, " misses!")
		return false
	}
	say(g, defender, " takes ", number(hit - block), " damage!")
	health^ -= hit - block
	if health^ <= 0 {
		say(g, attacker, " kills ", defender, "!")
		return true
	}
	say(g, defender, " has ", number(health^), " health remaining!")
	return false
}

@(private)
win_xp :: proc(g: ^Game, xp: int) {
	n := &g.n00b
	say(g, "N00b gains ", number(xp), " XP.")
	n.xp += xp
	if n.xp < n.xp_goal do return
	n.xp = 0
	n.xp_goal *= 2
	n.level += 1
	n.skill += n.level
	say(g, "N00b is now level ", number(n.level), ".")
	say(g, "N00b now has ", number(n.skill), " skill points.")
}

// The first word, the rest after one space, and if there was a space at all.
@(private)
cut :: proc(text: string) -> (word, rest: string, more: bool) {
	i := strings.index_byte(text, ' ')
	if i < 0 do return text, "", false
	return text[:i], text[i + 1:], true
}

// What is before and after the first whole word `word`.
@(private)
split_at :: proc(text, word: string) -> (before, after: string, ok: bool) {
	for from := 0; from <= len(text); {
		token, rest, more := cut(text[from:])
		if token == word do return text[:max(0, from - 1)], rest, true
		if !more do break
		from += len(token) + 1
	}
	return
}

// One line, its first letter a capital.
@(private)
say :: proc(g: ^Game, parts: ..string) {
	from := len(g.out.buf)
	for part in parts do strings.write_string(&g.out, part)
	if c := g.out.buf[from]; c >= 'a' && c <= 'z' do g.out.buf[from] -= 'a' - 'A'
	strings.write_byte(&g.out, '\n')
}

@(private)
number :: proc(n: int) -> string {return fmt.tprint(n)}

// "a", "a and b", "a, b And c": the capital is the original's.
@(private)
list :: proc(names: []string, none: string) -> string {
	switch len(names) {
	case 0: return none
	case 1: return names[0]
	case 2: return fmt.tprintf("%s and %s", names[0], names[1])
	}
	last := len(names) - 1
	return fmt.tprintf("%s And %s", strings.join(names[:last], ", ", context.temp_allocator), names[last])
}
