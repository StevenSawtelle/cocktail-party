# Helping with Cocktail Party

## How to send a change

1. Make a branch: `git switch -c short-name-of-the-change`
2. Make the change, and run the checks below.
3. Push the branch and open a pull request into `main`. Say what changed, and add a picture if it can be seen.

One change per pull request, please. Work on `main` directly only if you own the repository.

## Where things are

| Folder | What is in it |
| --- | --- |
| `scripts/` | The game. Nearly everything is made in code, the art included, so there are few scenes to open |
| `shaders/` | How surfaces are coloured, and the ink lines |
| `sounds/` | Effects and tunes, made by `tools/synth.py` and `tools/songs.py` |
| `fonts/`, `art/` | Two fonts with their licences, pictures of the boards, and icons |
| `tests/` | A driver that plays the game by itself and takes pictures. Not in the finished game |
| `tools/` | Building, sounds, word lists, and the art checker |

Good places to start reading:

- `scripts/g.gd` (`G`): screens, players, settings, sound
- `scripts/net.gd` (`N`): the current game, and playing online
- `scripts/mini.gd`: the list of mini games, with their rules, and what they all share
- `scripts/board.gd`: the board game. The boards are `airport.gd`, `lounge.gd` and `pool.gd`
- `scripts/kit.gd`: shapes and colours. `scripts/garnish.gd`: the cast

Mini games build on each other: `Stage` > `Mini` > `Arena` (walking about) > `Table` > `Parlor` (cards and dice).
Platform games use `Plat`.

## Adding a mini game

1. Add a line to the list in `scripts/mini.gd`: its id, name, goal and tips. Keep the goal to a few words.
2. Make `scripts/ID.gd`. The quickest start is to copy a small game of the same kind.
3. Random choices that everybody must share go through `N.agree`, and a player's choice through `N.decide`. Plain `randi()`
   would give each online player a different game.
4. Bots must be able to play it, and it has to work for one to four people.
5. Add the id to `tools/art_check/games.txt`.

## House rules for the art

The full rules are at the top of `scripts/way.gd`. In short:

- Two things never share the same space or the same surface.
- Everything stands on something, with a shadow under it.
- A pattern stops at the border of what it is painted on.
- Never draw an outline yourself. Give a shape a `line` width and `shaders/ink.gdshader` does the rest.
- Matte and bold, with orange leading. No gloss, and no writing in the background that means nothing.

And for words: say "drinks", keep it short, and use everyday language.

## Checks

The commands are for Mac or Linux and run from the project folder. If Godot is somewhere else, set `GODOT` first:

```bash
export GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
```

Does every script load? No output that starts with `bad` or `SCRIPT ERROR` means yes:

```bash
"$GODOT" --headless --path . --quit-after 3 res://tests/check.tscn
```

Do things on the boards stand on their floors?

```bash
tools/art_check/check.sh /tmp/art feet
```

Leave off `feet` for the whole art check. It opens game windows, takes several minutes, and needs Python with `numpy`
and `Pillow`.

If you changed any words the game shows, run `python3 tools/words.py`. It refreshes the list that the in-game word editor uses.

## Online play

People can only play together if they have the same version. The number is `VERSION` in `scripts/net.gd`. Raise it when a
change would make two copies disagree. A quick test is two copies on one computer.

## Please leave out

Built games, voice recordings and feedback notes. `.gitignore` already does this.
