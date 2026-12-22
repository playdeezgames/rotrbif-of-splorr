# The Visual Basic build, and what the port did with it

**This gives commands away.** The hints for players are in the crosshatched red screenshots.

The reference is the Visual Basic source at commit `8a844d3` (May 12, 2026), in this repo's history. There was no way to run it here, so the port was written from reading all of it, and a script checked that all 76 of its texts are in the port.

## Kept

- **Every command, and how fussy each one is**: capitals, one space, the right mark at the very end (a space after it is an error too). "Turn left." does not mind extra words; "Bend over." does.
- **One error message** for everything.
- **The world**: 25 pieces of wilderness that do not fit on a map, a town of three by three, and the buildings on random streets.
- **The words**, with "And" before the last of three things, "checked it 1 times" and "1 jools". They are meant to be like that.
- **The order in lists**, holes and all.
- **The look**: a yellow screen with black behind whatever was written on it.
- Skill points and jools can be earned and not spent, as in the original.

## Changed

- **Giving Mårten a rat tail or the cellar key** stopped the original with an error. Mårten now refuses, as with everything else.
- **"Ask ... about ..."** with square brackets in the topic was read as colors by the console, or stopped it with an error. Now it is only text.
- **The story is kept** in the browser until N00b dies. (The page keeps the seed and the commands, and types them again.)
- **"Quit."** closed the console; here it opens a new story. So does "Start over" below the page, which the original did not need.
