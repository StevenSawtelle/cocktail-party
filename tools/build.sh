#!/bin/zsh
# Build the Mac app, the Mac zip for a friend and the Windows zip, with whatever you have recorded in the game.
#   tools/build.sh SOMEWHERE/EMPTY
# Recordings come from the game's own save folder. They are copied to voices/ here, so the project keeps them too.
set -e
cd "${0:A:h}/.."
OUT="${1:?say where to put the builds}"
G4="${GODOT:-$HOME/Downloads/Godot 2.app/Contents/MacOS/Godot}"
MINE="$HOME/Library/Application Support/Godot/app_userdata/Cocktail Party/voices"
mkdir -p voices "$OUT/mac" "$OUT/win/Cocktail Party"
for f in "$MINE"/say_*.wav(N); do
	k="${f:t:r}"
	[[ -e "$MINE/$k.off" ]] || cp "$f" "voices/$k.wav"
done
# lines put back to the original voice: the recording is set aside, not thrown away
for f in "$MINE"/say_*.off(N); do
	k="${f:t:r}"
	if [[ -e "voices/$k.wav" ]]; then
		mkdir -p tools/unused_voices; touch tools/.gdignore
		mv "voices/$k.wav" "tools/unused_voices/$k.wav"
		rm -f "voices/$k.wav.import"
	fi
done
# which lines are switched off
[[ -e "$MINE/quiet.txt" ]] && cp "$MINE/quiet.txt" voices/quiet.txt
[[ -e voices/quiet.txt ]] && echo "lines switched off: $(grep -c . voices/quiet.txt)"
# the words you changed, and the list of everything that can be changed
WORDS="$HOME/Library/Application Support/Godot/app_userdata/Cocktail Party/words.json"
[[ -e "$WORDS" ]] && cp "$WORDS" words.json
[[ -e words.json ]] && echo "changed words going in: $(grep -c '": "' words.json || true)"
python3 tools/words.py
V=(voices/say_*.wav(N)); echo "recorded lines going in: ${#V}"
"$G4" --headless --path "$PWD" --import >/dev/null 2>&1 || true
"$G4" --headless --path "$PWD" --export-release "Mac" "$OUT/mac/Cocktail Party.app" 2>&1 | grep -iE "^ERROR|SCRIPT ERROR" || true
"$G4" --headless --path "$PWD" --export-release "Windows" "$OUT/win/Cocktail Party/Cocktail Party.exe" 2>&1 | grep -iE "^ERROR|SCRIPT ERROR" || true
cp "tools/Read me first.txt" "$OUT/win/Cocktail Party/"
(cd "$OUT/win" && rm -f "../Cocktail Party Windows.zip" && zip -qr "../Cocktail Party Windows.zip" "Cocktail Party")
# the same Mac app for a friend, with dev mode off until they turn it on. ditto keeps the signature whole
mkdir -p "$OUT/macfriend/Cocktail Party"
"$G4" --headless --path "$PWD" --export-release "Mac friend" "$OUT/macfriend/Cocktail Party/Cocktail Party.app" 2>&1 | grep -iE "^ERROR|SCRIPT ERROR" || true
codesign --verify --deep --strict "$OUT/macfriend/Cocktail Party/Cocktail Party.app" && echo "friend's mac app signed"
cp "tools/Read me first (Mac).txt" "$OUT/macfriend/Cocktail Party/Read me first.txt"
rm -f "$OUT/Cocktail Party Mac.zip"
ditto -c -k --norsrc --keepParent "$OUT/macfriend/Cocktail Party" "$OUT/Cocktail Party Mac.zip"
codesign --verify --deep --strict "$OUT/mac/Cocktail Party.app" && echo "mac app signed"
ls -la "$OUT" | awk '{print $5, $9, $10, $11}'
