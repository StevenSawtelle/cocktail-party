# Cocktail Party

A party game for up to eight people online with a code, or four on one screen, or with phones as controllers.
Fifty mini games, four boards, and a simple house rule: the loser takes a drink.
The look is an inked cartoon of a 1962 desert motel.

There is a no-alcohol mode, and nobody has to drink to play.

## Run it

1. Get [Godot 4.7](https://godotengine.org/download) (the standard version, not .NET).
2. Clone this repository, open Godot, choose **Import** and pick `project.godot`.
3. Press **F5**. The first opening takes a minute while the sounds are read in.

The host is silent in a fresh copy: the spoken lines are not in the repository. On a Mac you can make them with
`python3 tools/voice.py sounds Daniel` (needs `numpy`), or record your own inside the game.

## Help out

Read [CONTRIBUTING.md](CONTRIBUTING.md). It covers where things are, how to add a mini game, and what to check before you
open a pull request.
