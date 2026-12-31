#!/bin/sh
# Every automatic check, independent parts side by side. usage: tests/all.sh [--long]   --long adds planted defects, the AI ladder, line-up balance and a 1200-match soak (about 35 minutes more).
# Exit 1 when any part fails. Logs: ../builds/test-logs/ . SK_BUILDS: another place for the logs and for the web build under test (the football test version has its own).
cd "$(dirname "$0")/.." || exit 2
case "${1:-}" in ""|--long) ;; *) sed -n 2,4p tests/all.sh; exit 2 ;; esac          # anything else is a question, not an order
G="${GODOT:-$PWD/../tools/godot/Godot.app/Contents/MacOS/Godot}"; B="${SK_BUILDS:-$PWD/../builds}"; export SITE="$B/site"; L="$B/test-logs"; T="$(command -v timeout)"; mkdir -p "$L"
# AMENDMENT-005: at most 4 at a time, and not at all in the protected hours. tools/godot_gate.py keeps the count for the whole project; waiting for a place counts as time here, so the limits only catch what hangs
python3 tools/godot_gate.py --quiet && { echo "protected hours (AMENDMENT-005): no large regression before 06:00. Run single tests instead."; exit 75; }
rm -f "$L"/*.log "$L"/*.rc          # only now: a run that is refused leaves the logs of the last one
# a test that stops on a script error would wait for ever: forty minutes, then it has failed. Godot ends with 0 when a test cannot even be read, so the log is looked at too
part() { n=$1; shift; while [ "$(jobs -r | wc -l)" -ge 4 ]; do sleep 0.2; done; ( ${T:+$T 2400} "$@" >"$L/$n.log" 2>&1; r=$?; grep -qE "^SCRIPT ERROR|Parse Error" "$L/$n.log" && r=3; echo $r >"$L/$n.rc" ) & }
tools/gate_install.sh --check || exit 1
python3 tests/gate.py || exit 1
tools/gdcheck.sh || exit 1
part unit "$G" --headless --path game -s ../tests/unit.gd
part guard "$G" --headless --path game -s ../tests/guard.gd
part hoop_ease "$G" --headless --path game -s ../tests/hoop_ease.gd
part six "$G" --headless --fixed-fps 60 --path game -s ../tests/six.gd
part accept "$G" --headless --path game -s ../tests/accept.gd
part court "$G" --headless --path game -s ../tests/free_court.gd
for n in body shots; do part real_$n "$G" --headless --path game -s ../tests/realism.gd -- $n; done
part physics "$G" --headless --path game -s ../tests/physics.gd
part after_basket "$G" --headless --path game -s ../tests/after_basket.gd
part feetturn "$G" --headless --path game -s ../tests/feet_turn.gd
part travel "$G" --headless --path game -s ../tests/travel.gd
part steps "$G" --headless --path game -s ../tests/steps.gd
part move_feet "$G" --headless --path game -s ../tests/move_feet.gd
part passes "$G" --headless --path game -s ../tests/passes.gd
part ink "$G" --headless --path game -s ../tests/ink.gd
part airborne "$G" --headless --path game -s ../tests/airborne.gd
part fbmoments "$G" --headless --path game -s ../tests/fb_moments.gd
part advice    "$G" --headless --path game -s ../tests/advice.gd
part bbseen    "$G" --headless --path game -s ../tests/bb_seen.gd
part shotwords "$G" --headless --path game -s ../tests/shot_words.gd
part ultnow "$G" --headless --path game -s ../tests/ult_now.gd
part fbweight  "$G" --headless --path game -s ../tests/fb_weight.gd
part fbcall    "$G" --headless --path game -s ../tests/fb_call.gd
part fbjolt    "$G" --headless --path game -s ../tests/fb_jolt.gd
part fbapart   "$G" --headless --path game -s ../tests/fb_apart.gd
part fbseen    "$G" --headless --path game -s ../tests/fb_seen.gd
part fbdrill   "$G" --headless --path game -s ../tests/fb_drill.gd
part abilities "$G" --headless --path game -s ../tests/abilities.gd
part streetpad "$G" --headless --path game -s ../tests/street_pad.gd
part settings  "$G" --headless --path game -s ../tests/settings.gd
part dial "$G" --headless --path game -s ../tests/dial.gd
part clipplate "$G" --headless --path game -s ../tests/clip_plate.gd
part whodidit "$G" --headless --path game -s ../tests/who_did_it.gd
part fxbig "$G" --headless --path game -s ../tests/fx_big.gd
part whoselight "$G" --headless --path game -s ../tests/whose_light.gd
part bestone "$G" --headless --path game -s ../tests/best_one.gd
part tops "$G" --headless --path game -s ../tests/tops.gd
part skills "$G" --headless --path game -s ../tests/skills.gd
part music "$G" --headless --path game -s ../tests/music.gd
part photo "$G" --path game --fixed-fps 60 --resolution 844x390 -s ../tests/photo.gd
part fbreel    "$G" --headless --path game -s ../tests/fb_reel.gd
part party     "$G" --headless --path game -s ../tests/party.gd
part fbparty   "$G" --headless --path game -s ../tests/fb_party.gd
part partyanim "$G" --headless --path game -s ../tests/fb_anim.gd -- scenes=res://../tests/party_scenes.gd
part fbowncheer "$G" --headless --path game -s ../tests/fb_own_cheer.gd
part fbcheers36 "$G" --headless --path game -s ../tests/fb_anim.gd -- scenes=res://../tests/fb_anim_cheers.gd
part fbstyles  "$G" --headless --path game -s ../tests/fb_moments.gd -- styles
part ultsound  "$G" --headless --path game -s ../tests/ult_sound.gd
part fbsound   "$G" --headless --path game -s ../tests/fb_sound.gd
part soclose   "$G" --headless --path game -s ../tests/so_close.gd
part bbtips    "$G" --headless --path game -s ../tests/bb_tips.gd
part fbarts    "$G" --headless --path game -s ../tests/fb_arts.gd
part fbtips    "$G" --headless --path game -s ../tests/fb_tips.gd
part fbnow     "$G" --headless --path game -s ../tests/fb_now.gd
part fbcalled  "$G" --headless --path game -s ../tests/fb_called.gd
part bbbank    "$G" --headless --path game -s ../tests/bb_bank.gd
part bbshare   "$G" --headless --path game -s ../tests/bb_share.gd
part bbdrill   "$G" --headless --path game -s ../tests/bb_drill.gd
part fbstreet  "$G" --headless --path game -s ../tests/fb_street.gd
part fbladder  "$G" --headless --path game -s ../tests/fb_ladder.gd
part fbflow    "$G" --headless --path game -s ../tests/fb_flow.gd
part fbcareer  "$G" --headless --path game -s ../tests/fb_career.gd
part fbwords   "$G" --headless --path game -s ../tests/fb_words.gd
part fbease    "$G" --headless --path game -s ../tests/fb_ease.gd
part fbphys    "$G" --headless --path game -s ../tests/fb_physics.gd
part fbplay    "$G" --headless --path game -s ../tests/fb_play.gd
part fbrestarts "$G" --headless --path game -s ../tests/fb_restarts.gd
part fbsix     "$G" --headless --path game -s ../tests/fb_six.gd
part fbmatch   "$G" --headless --path game -s ../tests/fb_match.gd
for n in 1 2 3; do part fbhuman$n "$G" --headless --path game -s ../tests/fb_human.gd -- check=1 matches=4 part=$n; done
part fbcam     "$G" --headless --path game -s ../tests/fb_cam.gd
part fbanimult "$G" --headless --path game -s ../tests/fb_anim_ults.gd
part fbanimrec "$G" --headless --path game -s ../tests/fb_anim_receiver.gd -- matches=5
part fbfree    "$G" --headless --path game -s ../tests/fb_free.gd
part fbults    "$G" --headless --path game -s ../tests/fb_ults.gd
part fbskill   "$G" --headless --path game -s ../tests/fb_skill.gd
part fbanimgoal "$G" --headless --path game -s ../tests/fb_anim.gd -- scenes=res://../tests/fb_anim_goals.gd
part fbmoods "$G" --headless --path game -s ../tests/fb_anim_moods.gd
part fbmoodsb "$G" --headless --path game -s ../tests/fb_anim.gd -- scenes=res://../tests/fb_anim_moods.gd
part fbanim    "$G" --headless --path game -s ../tests/fb_anim.gd -- seconds=40
part fbanimhalf "$G" --headless --path game -s ../tests/fb_anim.gd -- halves seconds=60
part fbhalf    "$G" --headless --path game -s ../tests/fb_half.gd
part fbahead   "$G" --headless --path game -s ../tests/fb_ahead.gd
part fbload    "$G" --headless --path game -s ../tests/fb_load.gd
part fbstage   "$G" --headless --path game -s ../tests/fb_stage.gd
part kits      "$G" --headless --path game -s ../tests/team_kits.gd
part passmark  "$G" --headless --path game -s ../tests/pass_mark.gd
part lighter   "$G" --headless --path game -s ../tests/lighter.gd
part worldflow "$G" --headless --path game -s ../tests/world_flow.gd
part worldmap "$G" --headless --path game -s ../tests/world_map.gd
part places  "$G" --headless --path game -s ../tests/world_places.gd
for n in walk street journey ride shaders photo; do part world_$n "$G" --headless --path game -s ../tests/world_$n.gd; done
for n in tapseac saivan areia guia southshore taipa kuniam coloane; do part ground_$n "$G" --headless --path game -s ../tests/world_grounds.gd -- $n; done
part worldtxt "$G" --headless --path game -s ../tests/world_text.gd
part arms "$G" --headless --path game -s ../tests/arms.gd
part ball_body "$G" --headless --path game -s ../tests/ball_body.gd
part early "$G" --headless --path game -s ../tests/early.gd
part calls "$G" --headless --path game -s ../tests/calls.gd
part hero_pad "$G" --headless --path game -s ../tests/hero_pad.gd
part fb_rest "$G" --headless --path game --fixed-fps 60 -s ../tests/fb_rest.gd
part poser "$G" --headless --path game --fixed-fps 60 -s ../tests/poser.gd
part win_view "$G" --headless --path game --fixed-fps 60 -s ../tests/win_view.gd
part crowd_side "$G" --headless --path game --fixed-fps 60 -s ../tests/crowd_side.gd
part quip "$G" --headless --path game --fixed-fps 60 -s ../tests/quip.gd
part finale "$G" --headless --path game -s ../tests/finale.gd
part plates "$G" --headless --path game --fixed-fps 60 -s ../tests/plates.gd
part gold "$G" --headless --path game -s ../tests/gold.gd
part hands_feet "$G" --headless --path game -s ../tests/hands_feet.gd
part dribble_hand "$G" --headless --path game -s ../tests/dribble_hand.gd
part bbhalf "$G" --headless --path game -s ../tests/bb_half.gd
part calm "$G" --headless --path game -s ../tests/calm.gd
part weight "$G" --headless --path game -s ../tests/weight.gd
part l10n "$G" --headless --path game -s ../tests/l10n.gd
part wear "$G" --headless --path game -s ../tests/wear.gd
part appdef "$G" --headless --path game -s ../tests/app_defects.gd
part duel "$G" --headless --fixed-fps 60 --path game -s ../tests/duel.gd
part padpages "$G" --headless --fixed-fps 60 --path game -s ../tests/pad_flow.gd -- part=pages
part padbb "$G" --headless --fixed-fps 60 --path game -s ../tests/pad_flow.gd -- part=basketball
part padfb "$G" --headless --fixed-fps 60 --path game -s ../tests/pad_flow.gd -- part=football
part padstops "$G" --headless --fixed-fps 60 --path game -s ../tests/pad_flow.gd -- part=stops
part holdcounters "$G" --headless --path game -s ../tests/hold_counters.gd
part leak "$G" --headless --path game -s ../tests/leak.gd
part quality "$G" --headless --path game -s ../tests/quality.gd
part features "$G" --headless --path game -s ../tests/features.gd
part rules "$G" --headless --path game -s ../tests/rules.gd
part flow "$G" --headless --path game -s ../tests/flow.gd
part shootout  "$G" --headless --path game -s ../tests/shootout.gd
part lastsecs  "$G" --headless --path game -s ../tests/last_seconds.gd
for l in 2 4; do for h in 0 1; do part lastclock_$l$h "$G" --headless --path game -s ../tests/last_seconds.gd -- clock lv=$l ahead=$h; done; done
part fakebite  "$G" --headless --path game -s ../tests/fake_bite.gd
part shootrule "$G" --headless --path game -s ../tests/shootout_rules.gd
for n in data a b ends; do part rules_$n "$G" --headless --path game -s ../tests/court_rules.gd -- $n; done
part waitcourt "$G" --headless --path game -s ../tests/wait_court.gd
part combo "$G" --headless --path game -s ../tests/combo.gd
part basics "$G" --headless --path game -s ../tests/basics.gd
part anim "$G" --headless --path game -s ../tests/anim_contact.gd
part snapshot "$G" --headless --path game -s ../tests/snapshot.gd
part pelvis "$G" --headless --path game -s ../tests/pelvis.gd
part anatomy python3 tests/anatomy.py
part spectacle "$G" --headless --path game -s ../tests/spectacle.gd
part gear python3 tests/gear.py
part plays python3 tests/plays.py
part hype "$G" --headless --path game -s ../tests/hype.gd
part arc "$G" --headless --path game -s ../tests/arc.gd
part feel "$G" --headless --path game -s ../tests/feel.gd
part pages "$G" --headless --path game -s ../tests/pages.gd
part tall "$G" --headless --path game -s ../tests/tall.gd
part lesson "$G" --headless --fixed-fps 60 --path game -s ../tests/lesson.gd
part fb_lesson "$G" --headless --fixed-fps 60 --path game -s ../tests/fb_lesson.gd
part versus "$G" --headless --path game -s ../tests/versus.gd
part road "$G" --headless --path game -s ../tests/versus.gd -- road
part metphone "$G" --headless --path game -s ../tests/versus.gd -- met=phone
part mettab "$G" --headless --path game -s ../tests/versus.gd -- met=tab
part metwide "$G" --headless --path game -s ../tests/versus.gd -- met=wide
part met "$G" --headless --path game -s ../tests/met.gd
part gossipbook "$G" --headless --path game -s ../tests/gossip.gd -- book
part gossipphone "$G" --headless --path game -s ../tests/gossip.gd -- phone
part gossiptab "$G" --headless --path game -s ../tests/gossip.gd -- tab
# fives.gd (CR-201) comes back here together with the hand slap: it is not switched on in the game yet (MatchSim.meets), and the test does not pass yet
part fbheads "$G" --headless --path game -s ../tests/fb_heads.gd
part fbcross "$G" --headless --path game -s ../tests/fb_cross.gd
part fbopening "$G" --headless --path game -s ../tests/fb_opening.gd
part holdstyles "$G" --headless --path game -s ../tests/hold_styles.gd
part fbhold    "$G" --headless --path game -s ../tests/fb_hold.gd
part fbholdstyles "$G" --headless --path game -s ../tests/fb_hold.gd -- part=styles
part faces "$G" --headless --path game -s ../tests/faces.gd
for n in 1 2 3 4 5; do part depth$n "$G" --headless --path game -s ../tests/play_depth.gd -- $n; done
part accsim "$G" --headless --path game -s ../tests/accept_sim.gd -- only=core004,core008,phys005,phys008,phys009,phys010,input004,anim007,anim008,pad,pause,tov,lastfoul
for n in 1 2 3 4; do part accpass$n "$G" --headless --path game -s ../tests/accept_sim.gd -- only=phys004 share=$n; done
for n in 004 005 006b 006c 013 014; do part ai$n "$G" --headless --path game -s ../tests/accept_ai.gd -- part=$n; done
for n in 1 2 3; do part open$n "$G" --headless --path game -s ../tests/open_looks.gd -- $n; done
part away "$G" --headless --path game -s ../tests/away_tags.gd
part assets python3 tests/assets.py
part docs python3 tests/docs.py
for n in 1 2 3; do part sim$n python3 tests/sim_stats.py matches=120 jobs=4 n=$n seed=$((n * 31)); done
[ -d "$SITE/b" ] && part web node tests/web.mjs
wait
# measures how smoothly the bar moves: on its own, or it measures the other tests
[ -d "$SITE/b" ] && part loader node tests/loader.mjs
[ -d "$SITE/b" ] && part packs python3 tests/packs.py
[ -d "$SITE/b" ] && part home_icon python3 tests/home_icon.py
wait
if [ "$1" = "--long" ]; then
  part mutants python3 tests/mutants.py; wait; part accept_big python3 tests/accept.py; wait; part ladder python3 tests/ai_ladder.py matches=1600; wait; part ladder11 python3 tests/ai_ladder.py matches=1600 near target=11; wait; part acceptai python3 tests/accept_ai.py matches=1400; wait; part balance python3 tests/balance.py matches=350; wait
  for n in 1 2 3; do part soak$n python3 tests/sim_stats.py matches=400 jobs=3 n=$n seed=$((n * 13)); done; wait
fi
bad=0; for f in "$L"/*.rc; do n=$(basename "$f" .rc); r=$(cat "$f"); s=PASS
  grep -qE 'SCRIPT ERROR|Parse Error' "$L/$n.log" && r=1            # a script error must never hide behind exit 0
  [ "$r" = 0 ] || { s=FAIL; bad=1; }; printf '%-8s %s  %s\n' "$n" "$s" "$(grep -E '^((PASS|FAIL) open|unit|accept|accept_sim|feel|spectacle|gear:|plays|weight|hype|arc|combo|basics|play_depth|pages|versus|faces|leak:|quality|l10n|app_defects|features|rules|balance|mutants|flow|anim|anatomy|assets|docs|web|matches|L4 beats L0)|failed|PASS' "$L/$n.log" | tail -1 | cut -c1-110)"; done
exit $bad
