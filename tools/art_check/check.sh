#!/bin/zsh
# Looks for the art faults people notice: flicker, things that float, rounded feet and lost shadows.
# Run it from the game folder before every release: tools/art_check/check.sh OUTPUT_FOLDER [PART]
#   feet     do things on the boards stand on their floors, and does every shadow land (about 10 seconds)
#   solids   does anything share space with anything else, or stand badly, on the three boards (about 30 seconds)
#   events   the same while each of the board events runs (about 2 minutes)
#            Both must end in "0 to look at". The rule they measure is at the top of scripts/way.gd
#   boards   flicker on the three boards
#   0 to 8   flicker on a ninth of the mini games
#   tags     does everything drawn have a number? Without one it gets no ink line, or a wrong one. Every line must say 0
#   ink 0-5  are the ink lines clean: no solid black patches, no loose crumbs? a sixth of the mini games; "ink b" the boards
#   card 0-5 the ink lines on the rule cards, where the same game plays in a small window. A sixth of the games
#   border 0-8  does any pattern run over the border of what it lies on? a ninth of the mini games; "border b" the boards
#            What may stick out on purpose is listed, with the reason, in loose.txt
#   moving   the game as it really runs, camera and all: is every ink line where its object is, in every frame? Must be 0.
#            (Everything else here looks at a stopped picture, and a line that trails behind catches up when things stop)
#   glide    slide the camera a hair at a time: how many dots shimmer, with the ink lines and without. Should stay under 1500
#   look     compare the pictures
# With no part it does everything. Never more than two windows at once.
O=${1:?where should the pictures go}; mkdir -p $O; export SHOTS=$O
GD="${GODOT:-$HOME/Downloads/Godot 2.app/Contents/MacOS/Godot}"; ME=${0:A}
# a window behind another one is not drawn unless the Mac is told not to let it nap
win() { PLAN="$1" perl -e 'alarm 75; exec @ARGV' "$GD" --audio-driver Dummy --path "$PWD" --resolution ${SIZE:-1280x720} res://tests/drive.tscn -- -NSAppSleepDisabled YES 2>&1 | grep -E "SCRIPT|gd:[0-9]" | sort | uniq -c; }
case $2 in
 feet) for b in air pool star train; do (PLAN="raw still mode:board set:rounds:3 on:$b go:board wait:1 footing" perl -e 'alarm 40; exec @ARGV' "$GD" --headless --audio-driver Dummy --path "$PWD" res://tests/drive.tscn 2>&1 | grep "FOOT\|SCRIPT" | sed "s/^/$b /") & done; wait;;
 solids) for b in air star pool train; do $ME $O sol1 $b 0 0 5 1.3 & done; wait;;
 events) printf '%s\n' "air 10 9:10:11:12 8 .3" "air 17 16:17:18:19 8 .4" "air 26 25:26:27:24 14 .8" "air 34 33:34:35:36 12 .35" "air 71 70:71:72:73 11 .3" "air 80 80:81:13:14 8 .3" \
   "star 7 6:7:8:9 14 .35" "star 22 21:22:23:24 12 .2" "star 43 42:43:44:7 10 .25" "star 71 70:71:72:73 8 .4" "star 82 81:82:83:22 10 .2" \
   "pool 7 6:7:8:9 16 .2" "pool 21 20:21:22:23 8 .4" "pool 30 29:30:0:7 10 .15" "pool 43 42:43:44:45 10 .2" "pool 82 83:82:22:3 12 .25" \
   "train 11 10:11:12:20 7 .2" "train 24 21:24:25:26 9 .2" "train 32 31:32:36:40 10 .25" "train 45 43:45:14:41 8 .2" "train 99 13:24:35:7 9 .2" | xargs -P 4 -I{} zsh -c 'a=(${=1}); '"${(q)ME} ${(q)O}"' sol1 $a' _ {};;
 sol1) D=$O/solid_$3_$4; mkdir -p $D; export OPENBLAS_NUM_THREADS=1; E=""; [[ $4 != 0 ]] && E="spots:$5 evgo:$4"
   SHOTS=$D PLAN="raw set:auto:1 mode:board set:rounds:3 on:$3 go:board wait:1 $E solids:$3:$6:$7" perl -e 'alarm 60; exec @ARGV' "$GD" --headless --audio-driver Dummy --path "$PWD" res://tests/drive.tscn 2>&1 | grep -E "SCRIPT|gd:[0-9]"
   python3 ${ME:h}/solid.py $D $3 ${4:#0}; rm -f $D/*.bin;;
 boards) for b in air pool star train; do win "still mode:board set:rounds:3 on:$b go:board wait:4.5 see:0:0:112 wait:.3 jitter:${b}_0 see:-40:-6:46 wait:.2 jitter:${b}_1 see:0:-6:46 wait:.2 jitter:${b}_2 see:40:-4:46 wait:.2 jitter:${b}_3"; done;;
 [0-8]) P="set:auto:1 set:rounds:1"; i=0
   for g in $(cat ${ME:h}/games.txt); do (( i++ % 9 == $2 )) && P="$P speed:8 go:$g until:$g playing jitter:$g"; done; win "$P";;
 tags) one() { PLAN="$1" perl -e 'alarm 75; exec @ARGV' "$GD" --headless --audio-driver Dummy --path "$PWD" res://tests/drive.tscn 2>&1 | grep "TAGS\|gd:[0-9]" | cut -c1-200; }
   G=($(cat ${ME:h}/games.txt)); for k in 0 1 2; do P="set:auto:1 set:rounds:1"; for ((i=k+1;i<=$#G;i+=3)); do P="$P speed:8 go:$G[$i] until:$G[$i] playing tags:$G[$i]:1"; done; one "$P" & done
   P=""; for b in air pool star train; do P="$P mode:board set:rounds:3 on:$b go:board wait:1 tags:$b:1"; done; one "$P" & wait;;
 ink) SIZE=1440x900; if [[ $3 == b ]]; then for b in air pool star train; do win "still mode:board set:rounds:3 on:$b go:board wait:4.5 leak:$b see:-30:-6:46 wait:.2 leak:${b}1 see:30:-6:46 wait:.2 leak:${b}2"; done
   else P="set:auto:1 set:rounds:1"; i=0; for g in $(cat ${ME:h}/games.txt); do (( i++ % 6 == $3 )) && P="$P speed:8 go:$g until:$g playing leak:$g"; done; win "$P"; fi;;
 border) spill() { PLAN="$1" perl -e 'alarm 75; exec @ARGV' "$GD" --headless --audio-driver Dummy --path "$PWD" res://tests/drive.tscn 2>&1 | grep -E "SPILL|SCRIPT|gd:[0-9]"; }
   if [[ $3 == b ]]; then for b in air pool star train; do spill "raw mode:board set:rounds:3 on:$b go:board wait:1 spill:$b"; done
   else P="raw set:auto:1 set:rounds:1"; i=0; for g in $(cat ${ME:h}/games.txt); do (( i++ % 9 == $3 )) && P="$P speed:8 go:$g until:$g playing spill:$g"; done; spill "$P"; fi;;
 card) SIZE=1440x900; P="set:rounds:1 opt:learn:1"; i=0; for g in $(cat ${ME:h}/games.txt); do (( i++ % 6 == $3 )) && P="$P go:$g wait:3.2 leak:card_$g"; done; win "$P";;
 cards) printf '%s\n' 0 1 2 3 4 5 | xargs -P 2 -n 1 $ME $O card; python3 ${ME:h}/leak.py $O;;
 borders) printf '%s\n' b 0 1 2 3 4 5 6 7 8 | xargs -P 4 -n 1 $ME $O border > $O/borders.txt; python3 ${ME:h}/borders.py $O;;
 inks) rm -f $O/leak*.png(N); printf '%s\n' b 0 1 2 3 4 5 | xargs -P 2 -n 1 $ME $O ink; python3 ${ME:h}/leak.py $O;;
 moving) mkdir -p $O/moving; m() { SHOTS=$O/moving PLAN="$1" perl -e 'alarm 75; exec @ARGV' "$GD" --audio-driver Dummy --path "$PWD" --resolution 700x437 --always-on-top --position $2 res://tests/drive.tscn -- -NSAppSleepDisabled YES 2>&1 | grep -E "SCRIPT|gd:[0-9]|itself false" | sort | uniq -c; }
   m "set:auto:1 mode:board set:rounds:3 on:air go:board wait:4 moving:air:10 on:star go:board wait:4 moving:star:10 on:pool go:board wait:4 moving:pool:10 on:train go:board wait:4 moving:train:10" 10,40 &
   m "set:auto:1 set:rounds:1 go:topshelf until:topshelf playing moving:topshelf:10 go:maze until:maze playing moving:maze:10 go:pubgolf until:pubgolf playing moving:pubgolf:10" 10,520 & wait
   python3 ${ME:h}/moving.py $O/moving;;
 glide) mkdir -p $O/glide; SIZE=1440x900 SHOTS=$O/glide win "still mode:board set:rounds:3 on:star go:board wait:4 see:0:-6:46 wait:.2 glide:star:12 on:air go:board wait:4 see:-40:-6:46 wait:.2 glide:air:12"; python3 ${ME:h}/glide.py $O/glide; rm -f $O/glide/*.raw;;
 look) python3 ${ME:h}/look.py $O;;
 *) rm -f $O/jit_*.png(N) $O/flicker_*.png(N); $ME $O feet; $ME $O solids; $ME $O events; $ME $O borders; $ME $O tags; $ME $O inks; $ME $O cards; $ME $O moving; $ME $O glide; printf '%s\n' boards 0 1 2 3 4 5 6 7 8 | xargs -P 2 -n 1 $ME $O; $ME $O look;;
esac
