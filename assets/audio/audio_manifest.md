# Audio manifest — BLACK WATER

All files are original, synthesized in-house by `tools/gen_audio.py` (numpy + ffmpeg → OGG Vorbis), dedicated CC0 — except `ambience/adhan.ogg`, a CC0 Wikimedia Commons recording (see `ASSET_CREDITS.md`).

| File | Use in game |
|---|---|
| ambience/wind_desert.ogg | looping desert wind bed (village, levels 1) |
| ambience/village_night.ogg | night crickets + low air, village bed |
| ambience/room_tone.ogg | low interior room tone (bathhouse, interiors) |
| ambience/bathhouse.ogg | bathhouse room tone with dripping water, echoes |
| ambience/qanat_underground.ogg | deep underground rumble and drips under the qanat |
| ambience/black_water.ogg | sub drone for the black water chamber |
| footsteps/step_earth_1..4.ogg | footsteps on ground (village) |
| footsteps/step_stone_1..4.ogg | footsteps on stone (bathhouse, qanat, chamber) |
| footsteps/step_wood_1..4.ogg | wooden floors (reserve) |
| doors/door_open.ogg | opening a door |
| doors/door_close.ogg | closing a door |
| doors/door_locked.ogg | trying a locked door |
| doors/key_turn.ogg | key turning |
| water/water_channel_loop.ogg | running water (channel, basin, puzzle solved) |
| water/water_drip.ogg | single drip |
| water/water_splash.ogg | splash |
| water/valve_turn.ogg | turning a valve (secondary valves, decision) |
| water/stone_slide.ogg | stone moving, hidden passage opening |
| supernatural/cry_child_distant.ogg | distant child cry (hammam child, echoes) |
| supernatural/whisper.ogg | whisper bed for listen moments and memory whispers |
| supernatural/wail.ogg | wail (jumpscare layers) |
| supernatural/breath.ogg | breath bed (reserve for the qanat) |
| supernatural/heartbeat_loop.ogg | heartbeat loop (reserve) |
| supernatural/jumpscare_stinger.ogg | stinger when the reflection event fires |
| objects/paper.ogg | paper rustle |
| objects/book_open.ogg | opening a notebook |
| objects/pickup.ogg | picking up an item |
| objects/tape_click.ogg | tape recorder click |
| objects/jar_move.ogg | clay jug turning |
| ui/ui_hover.ogg | button hover |
| ui/ui_click.ogg | button press |
| ui/ui_open.ogg | panel/document opening |
| music/menu_theme.ogg | main menu / pause menu loop (dark, slow ambient, 69 s) |
| music/ending_theme.ogg | ending screen loop (44 s) |

## Added in the third polish pass

| File | Use in game |
|---|---|
| supernatural/jumpscare_demon.ogg | the demonic scream of the jumpscares: sub-bass impact, formant-swept roar and distorted growl (4.8 s), synthesized by `tools/gen_audio.py` (`demon` mode); played with two pitched growl layers in the bathhouse and at the mosque door |
| ambience/adhan.ogg | the call to prayer, played from the minarets at 05:30, 12:00, 16:36 and 19:09 game time (`world.gd::_adhan_check()`); CC0 recording from Wikimedia Commons, see `ASSET_CREDITS.md` |

## Added in the second polish pass (also synthesized in-house, CC0)

| File | Use in game |
|---|---|
| supernatural/bell.ogg | distant old bell, rings rarely in the village and at the Heir ending |
| supernatural/gust.ogg | a gust of desert wind swelling around the player |
| supernatural/knock.ogg | three dull knocks from behind a wall |
| supernatural/creak_wood.ogg | old timber creak |
| supernatural/whisper_crowd.ogg | several overlapping whispers (hammam and qanat) |

Random haunting layer: every 16–40 s `world.gd::_haunt_tick()` places one of the level's cues at a random 3D
position around the player (village: cry/whisper/gust/knock/bell/door/creak; bathhouse: drip/whisper/cry/
stone/knock/creak/whisper_crowd; qanat: cry/whisper/knock/drip/breath/whisper_crowd/creak; black chamber:
breath/whisper/cry/whisper_crowd/knock).
