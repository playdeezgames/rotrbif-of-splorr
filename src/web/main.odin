// Browser layer: starts a story from a seed, hands commands in and lines out.
#+build js
package main

import "base:runtime"
import "core:strings"
import "rotrbif:game"

foreign import page "page"
@(default_calling_convention = "contextless")
foreign page {
	read_command :: proc(buf: [^]u8, cap: i32) -> i32 ---
	output :: proc(text: string) ---
}

ctx: runtime.Context
state: game.Game
typed: [4096]u8

main :: proc() {
	ctx = context
}

// A whole number below 2^53.
@(export)
start :: proc "c" (seed: f64) {
	context = ctx
	game.start(&state, u64(seed))
}

// 0 while the story goes on, 1 when N00b is dead, 2 after quitting.
@(export)
command :: proc "c" () -> i32 {
	context = ctx
	free_all(context.temp_allocator)
	n := clamp(int(read_command(raw_data(typed[:]), len(typed))), 0, len(typed))
	game.command(&state, string(typed[:n]))
	output(strings.to_string(state.out))
	return state.quit ? 2 : i32(game.is_dead(&state))
}
