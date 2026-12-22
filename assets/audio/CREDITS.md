# Recorded one-shots

Every file here is mono PCM16, 48 kHz except the movement foley (`step_*`, `landing`, `slide`) at
24 kHz. `client_audio/build_sfx_bank.py prepare` cuts each one from the source recordings below: it
trims from the first transient, high-passes at 30 Hz, cuts the 2–6 kHz presence band and the air
above 6 kHz, and fades out the last quarter. A movement foley file holds several takes back to back,
each layered from the listed recordings and levelled to the same loudness. The source sha256
values are pinned in that script. `build_sfx_bank.py bank` then packs the files into
`assets/sfx.pcm`, which ships with the game, and writes its clip table,
`client_audio/sfx_bank.hirsel`. Every source is CC0 1.0 Universal
(https://creativecommons.org/publicdomain/zero/1.0/), so none of these files needs attribution.
The credits below are a courtesy.

| file | cue | source file | source | author | licence |
|---|---|---|---|---|---|
| gun_rifle.wav | assault rifle shot | `AR-15/D_32P.wav` | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library) | Ben Jaszczak et al. (freefirearmsfx.com), submitted by bart | CC0 |
| gun_smg.wav | SMG shot | `PPSh/P_30P.wav` | The Free Firearm Sound Library | Ben Jaszczak et al. | CC0 |
| gun_lmg.wav | LMG shot | `AK-47/C_28P.wav` | The Free Firearm Sound Library | Ben Jaszczak et al. | CC0 |
| gun_sniper.wav | sniper rifle shot | `Mosin Nagant/M_21P.wav` | The Free Firearm Sound Library | Ben Jaszczak et al. | CC0 |
| gun_shotgun.wav | shotgun shot | `Nova/O_21P.wav` | The Free Firearm Sound Library | Ben Jaszczak et al. | CC0 |
| gun_rocket.wav | rocket launch | `Model 12/K_22P.wav`, pitched to 0.6× | The Free Firearm Sound Library | Ben Jaszczak et al. | CC0 |
| gun_dmr.wav | marksman rifle shot | `SKS/U_14P.wav` | The Free Firearm Sound Library | Ben Jaszczak et al. | CC0 |
| gun_sidearm.wav | sidearm shot | `Walther PPQ/X_39P.wav` | The Free Firearm Sound Library | Ben Jaszczak et al. | CC0 |
| blast_frag.wav | grenade blast | `explosion.wav` | [Explosion](https://opengameart.org/content/explosion-0) | TinyWorlds | CC0 |
| blast_rocket.wav | rocket blast | `lowFrequency_explosion_001.ogg` mixed with `explosion_dull.flac` | [Sci-Fi Sounds](https://kenney.nl/assets/sci-fi-sounds) and [Dull explosion](https://opengameart.org/content/dull-explosion) | Kenney; qubodup | CC0 |
| blast_heavy.wav | heavy blast | `Chunky_Explosion.mp3` | [Chunky Explosion](https://opengameart.org/content/chunky-explosion) | Joth | CC0 |
| glass.wav | glass break | `glass_breaking.wav` | [Glass Break](https://opengameart.org/content/glass-break) | Till Behrend, submitted by TinyWorlds | CC0 |
| reload_release.wav | magazine release | `assaultriflereload1_0.wav` at 0.20 s | [Gun Reload Sounds](https://opengameart.org/content/gun-reload-sounds) | SpringySpringo | CC0 |
| reload_out.wav | magazine out | `assaultriflereload1_0.wav` at 1.00 s | Gun Reload Sounds | SpringySpringo | CC0 |
| reload_in.wav | magazine in | `assaultriflereload1_0.wav` at 1.15 s | Gun Reload Sounds | SpringySpringo | CC0 |
| reload_rack.wav | bolt rack | `gunreload1.wav` at 1.22 s | Gun Reload Sounds | SpringySpringo | CC0 |
| reload_pump.wav | shotgun pump | `shotguncock_0.wav` | Gun Reload Sounds | SpringySpringo | CC0 |
| step_concrete.wav | 6 concrete steps | `Fantozzi-Stone{L,R}{1,2,3}.flac` heels and toes over `footstep_concrete_00{0,1,3}.ogg` | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) and [Impact Sounds](https://kenney.nl/assets/impact-sounds) | Fantozzi, submitted by qubodup; Kenney | CC0 |
| step_wood.wav | 6 wood steps | `footstep0{0,1,2,4,6,7}.ogg` over `impactWood_light_00{0-4}.ogg` | [RPG Audio](https://kenney.nl/assets/rpg-audio) and Impact Sounds | Kenney | CC0 |
| step_steel.wav | 6 steel steps | `metal_steps_{02,05,07,10,12,16}.wav`, `footstep0{0,2,3,5,8,9}.ogg` and `impactPlate_light_00{0-4}.ogg` | [Metal footsteps on concrete](https://opengameart.org/content/metal-footsteps-on-concrete), RPG Audio and Impact Sounds | Thimras; Kenney | CC0 |
| step_rubble.wav | 6 rubble steps | `Corsica_S-Walking_on_snow_covered_gravel_{04,05,07,08,09,10}.flac` over `footstep_concrete_00{0,1,3}.ogg` | [42 Snow and Gravel Footsteps](https://opengameart.org/content/42-snow-and-gravel-footsteps) and Impact Sounds | Corsica_S, submitted by qubodup; Kenney | CC0 |
| step_water.wav | 5 wading steps | `splash1_0.wav` and `splash2_0.wav` cuts, `water_splash-0{1,3,4,6}.flac` and `footstep_{grass,snow}_00*.ogg` | [Water Splash and sand footsteps](https://opengameart.org/content/water-splash-and-sand-footsteps), [6 Short water splashes](https://opengameart.org/content/6-short-water-splashes) (pdsounds.org) and Impact Sounds | Peludo; qubodup; Kenney | CC0 |
| step_gear.wav | 4 walking kit rustles | `cloth{1,2,3,4}.ogg`, `handleSmallLeather.ogg`, `dropLeather.ogg` | RPG Audio | Kenney | CC0 |
| step_run.wav | 4 running strides | `impactSoft_medium_00{0-3}.ogg` under `cloth{1,2,3}.ogg`, `dropLeather.ogg` and `metalClick.ogg` | Impact Sounds and RPG Audio | Kenney | CC0 |
| landing.wav | 3 landings | `impactSoft_heavy_00{0,2,4}.ogg` under two `footstep0*.ogg` contacts and `cloth{1,2,3}.ogg` | Impact Sounds and RPG Audio | Kenney | CC0 |
| slide.wav | 3 slides | `Corsica_S-Walking_on_snow_covered_{gravel_06,gravel_12,gravel_and_ice_04}.flac`, `Fantozzi-Sand{L1,R1,L3}.flac`, `cloth{1,2,3}.ogg` and `impactSoft_medium_00{1,2,4}.ogg` | 42 Snow and Gravel Footsteps, Fantozzi's Footsteps, RPG Audio and Impact Sounds | Corsica_S and Fantozzi, submitted by qubodup; Kenney | CC0 |
