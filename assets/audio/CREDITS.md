# Recorded one-shots

Every file here is 48 kHz mono PCM16. `client_audio/build_sfx_bank.py prepare` cuts each one from
the source recording below: it trims from the first transient, high-passes at 30 Hz, cuts the
2–6 kHz presence band and the air above 6 kHz, and fades out the last quarter. The source sha256
values are pinned in that script. `build_sfx_bank.py bank` then embeds the files into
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
| landing.wav | landing thud | `impactSoft_heavy_000.ogg` | [Impact Sounds](https://kenney.nl/assets/impact-sounds) | Kenney | CC0 |
