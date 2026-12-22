// The places, who and what is in them, and how they are laid out at the start.
package game

WILDERNESS :: 25
TOWN :: 9
BLUE_ROOM :: WILDERNESS + TOWN
LOFT :: BLUE_ROOM + 1
INN :: LOFT + 1
CELLAR :: INN + 1
HEALER :: CELLAR + 1
LOCATIONS :: HEALER + 1

Item :: enum u8 {None, Ylioppilaslakki, Rusty_Dagger, Ass_Key, Cellar_Key, Rat_Tail}
@(rodata)
ITEM_NAMES := [Item]string {
	.None = "", .Ylioppilaslakki = "ylioppilaslakki", .Rusty_Dagger = "rusty dagger",
	.Ass_Key = "ass key", .Cellar_Key = "cellar key", .Rat_Tail = "rat tail",
}
Other_Type :: enum u8 {None, Gorachan, Mårten, Rat, Pea}
@(rodata)
OTHER_NAMES := [Other_Type]string{.None = "", .Gorachan = "Gorachan", .Mårten = "Mårten", .Rat = "rat", .Pea = "pea"}
Feature :: enum u8 {None, Bed, Crate}
@(rodata)
FEATURE_NAMES := [Feature]string{.None = "", .Bed = "bed", .Crate = "crate"}
@(rodata)
FACING_NAMES := [Facing]string{.North = "north", .East = "east", .South = "south", .West = "west"}
@(rodata)
TOWN_NAMES := [TOWN]string {
	"Town Location (0,0)", "Town Location (1,0)", "Town Location (2,0)",
	"Town Location (0,1)", "Town Location (1,1)", "Town Location (2,1)",
	"Town Location (0,2)", "Town Location (1,2)", "Town Location (2,2)",
}

Exit :: struct {way: string, to: int, locked: bool}
Other :: struct {type: Other_Type, health: int}
// There is never more than one feature or one other in a place.
Location :: struct {
	name:       string,
	exits:      [6]Exit, // in the order they were made, which is the order they are listed
	exit_count: int,
	feature:    Feature,
	searched:   bool,
	other:      Other,
	wild, rats: bool, // peas come out of the wild, rats are found by searching
	ground:     Bag,
}

// Things in a place or on N00b. The last hole left is filled first, like the original's HashSet, which
// decides the order in lists. `.None` is a hole.
Bag :: struct {slots: [dynamic]Item, holes: [dynamic]int}

put :: proc(b: ^Bag, item: Item) {
	if len(b.holes) > 0 {
		b.slots[pop(&b.holes)] = item
	} else {
		append(&b.slots, item)
	}
}

remove :: proc(b: ^Bag, item: Item) {
	for &s, i in b.slots do if s == item {
		s = .None
		append(&b.holes, i)
		return
	}
}

find :: proc(b: ^Bag, name: string) -> (Item, bool) {
	for s in b.slots do if s != .None && ITEM_NAMES[s] == name do return s, true
	return .None, false
}

holds :: proc(b: ^Bag, item: Item) -> bool {
	_, ok := find(b, ITEM_NAMES[item])
	return ok
}

count :: proc(b: ^Bag) -> int {return len(b.slots) - len(b.holes)}

@(private)
items_text :: proc(b: ^Bag) -> string {
	names := make([dynamic]string, context.temp_allocator)
	for s in b.slots do if s != .None do append(&names, ITEM_NAMES[s])
	return list(names[:], "nothing")
}

@(private)
destroy_bag :: proc(b: ^Bag) {
	delete(b.slots)
	delete(b.holes)
	b^ = {}
}

here :: proc(g: ^Game) -> ^Location {return &g.locations[g.at]}

@(private)
exit_to :: proc(g: ^Game, way: string) -> (^Exit, bool) {
	l := here(g)
	for &e in l.exits[:l.exit_count] do if e.way == way do return &e, true
	return nil, false
}

@(private)
add_exit :: proc(g: ^Game, from: int, way: string, to: int, locked := false) {
	l := &g.locations[from]
	l.exits[l.exit_count] = {way, to, locked}
	l.exit_count += 1
}

// low to high, both included.
@(private)
roll :: proc(g: ^Game, low, high: int) -> int {
	g.rng += 0x9E3779B97F4A7C15 // splitmix64
	z := g.rng
	z = (z ~ (z >> 30)) * 0xBF58476D1CE4E5B9
	z = (z ~ (z >> 27)) * 0x94D049BB133111EB
	z ~= z >> 31
	return low + int((z >> 32) % u64(high - low + 1))
}

@(private)
make_world :: proc(g: ^Game) {
	// The wilderness goes in every direction and does not fit on a map.
	for made := 0; made < WILDERNESS; {
		if made > 0 {
			from := roll(g, 0, made - 1)
			way := Facing(roll(g, 0, 3))
			l := &g.locations[from]
			taken := false
			for e in l.exits[:l.exit_count] do taken |= e.way == FACING_NAMES[way]
			if taken do continue
			add_exit(g, from, FACING_NAMES[way], made)
			add_exit(g, made, FACING_NAMES[Facing((int(way) + 2) % 4)], from)
		}
		g.locations[made].name = "wilderness"
		g.locations[made].wild = true
		made += 1
	}
	// Three by three streets, with the way out in the middle of the north side.
	gate := roll(g, 0, WILDERNESS - 1)
	g.locations[gate].wild = false
	for name, i in TOWN_NAMES {
		place := WILDERNESS + i
		g.locations[place].name = name
		if i == 1 {
			add_exit(g, gate, "in", place)
			add_exit(g, place, "out", gate)
		}
		if i / 3 > 0 do add_exit(g, place, "north", place - 3)
		if i % 3 < 2 do add_exit(g, place, "east", place + 1)
		if i / 3 < 2 do add_exit(g, place, "south", place + 3)
		if i % 3 > 0 do add_exit(g, place, "west", place - 1)
	}
	// Each building stands on a street of its own.
	streets: [TOWN]int
	for &s, i in streets do s = WILDERNESS + i
	left := TOWN
	for building in ([]int{BLUE_ROOM, INN, HEALER}) {
		i := roll(g, 0, left - 1)
		add_exit(g, building, "out", streets[i])
		add_exit(g, streets[i], "in", building)
		left -= 1
		streets[i] = streets[left]
	}
	g.locations[BLUE_ROOM].name = "the blue room"
	g.locations[BLUE_ROOM].feature = .Bed
	put(&g.locations[BLUE_ROOM].ground, .Ylioppilaslakki)
	add_exit(g, LOFT, "down", BLUE_ROOM)
	add_exit(g, BLUE_ROOM, "up", LOFT)
	g.locations[LOFT].name = "the loft"
	g.locations[LOFT].feature = .Crate
	g.locations[INN].name = "Jusdatip Inn"
	g.locations[INN].other = {type = .Gorachan}
	add_exit(g, CELLAR, "up", INN)
	add_exit(g, INN, "down", CELLAR, locked = true)
	g.locations[CELLAR].name = "cellar"
	g.locations[CELLAR].rats = true
	g.locations[HEALER].name = "Nihilistic House of Healing"
	g.locations[HEALER].other = {type = .Mårten}
	g.at = BLUE_ROOM
}
