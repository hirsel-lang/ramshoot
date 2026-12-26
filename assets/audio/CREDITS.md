# Sound effects and canal ambience

The 30 tracked WAVs in this directory are the PCM16 masters. The 29 mono effects use
48 kHz, or 24 kHz for movement and the pick. Each 24 kHz effects WAV stores
equal-length takes in playback order. The canal recording uses stereo at 24 kHz.
Keep these files when archiving the game. A clean checkout contains
all the audio needed to rebuild the effects, including the four voices derived from other cuts.

## Build and retune

From the checkout root, build the standalone tool in its own workspace, then run it
against the checkout. The tool pins the native `hirsel.ai/audio_pcm@1` library in its
own lock. Once Hirsel has cached that package, the build also works with `--frozen`.

```sh
(cd tools/sfx_bank && hirsel build . --locked --dir . --grant Stdout --grant Stderr -o target/sfx_bank)
tools/sfx_bank/target/sfx_bank
```

[The catalog](../../tools/sfx_bank/catalog.hirsel) gives the dry LUFS target for every clip.
Edit it and run both commands to change levels. The tool writes [the packed mono PCM16
bank](../sfx.pcm) and [the client table](../../client_audio/sfx_bank.hirsel), including each
master's SHA-256. The [template](../../tools/sfx_bank/client.hirsel.in) holds the client API.
To compare a fresh in-memory build with both shipped files and exercise gain and take
handling, run `(cd tools/sfx_bank && hirsel test . --all --locked --fixture checkout=../..)`.

Reloads, glass, movement and the signal bell keep their PCM samples. Gun reports and blasts use the recordings
at a common −24 LUFS reference with the resonances, filtered noise and timed impacts in
[design.hirsel](../../tools/sfx_bank/design.hirsel). Carbine, tank, coax and autocannon use rifle,
rocket, LMG and DMR cuts at 1.16×, 0.79×, 1.11× and 0.84× speed respectively. Each designed clip
ends with a 37 ms cosine fade and peaks at 31000 before playback gain.

The meter handles each take separately at 48 kHz, with half amplitude per channel at centre,
BS.1770 K weighting, a 400 ms sliding window and 500 ms of trailing silence. The loudest take
sets the common gain. The tool checks the dry centre peak of every take at 4× oversampling
against −1 dBTP. Retuning a target changes the gain in the table and leaves the master and
bank samples alone.

## Knock Pass

[Knocks](pick_knock.wav) and [excavation strikes](pick_cut.wav) come from one original
OpenAI Sound recording for Ramshoot. The 48 kHz stereo source `Knock-Pass.wav` has SHA-256
`423f49c786105674c42769faa04f2d1e8eb029341a2abc32a36b730a4f950f9a`.
To reproduce the masters, put the source in the checkout root and run
`tools/sfx_bank/target/sfx_bank --import-pick`.

The [importer](../../tools/sfx_bank/pick.hirsel) folds the channels to mono and cuts
two 220 ms taps at 250 and 1280 ms and two 380 ms breaks at 3082 and 4149 ms.
Each take is resampled to 24 kHz. A −9 dB high shelf at 1750 Hz softens the steel edge
on repeated strikes. Raised cosine fades cover the first 2 and last 30 ms. The importer
normalizes each peak to 31000. The ordinary build uses the two masters here.

## Canal steps

[`canal_steps.wav`](canal_steps.wav) is an original OpenAI Sound recording for Last Call,
separate from the CC0 collection below. The supplied 48 kHz stereo PCM16 `Canal-Steps.wav`
has SHA-256 `f644b090b911b747e69c2baf3ce4306bc34c7be12f570a639933e9c975e5f366`.
To recreate the master, place the original in the checkout root and run
`tools/sfx_bank/target/sfx_bank --import-canal`. The [importer](../../tools/sfx_bank/canal.hirsel)
checks the hash, removes rumble with an 80 Hz second-order Butterworth high-pass and
softens the top with a −3 dB shelf at 3800 Hz. It keeps 240–13200 ms, resamples both
channels to 24 kHz at high quality and applies one gain to bring the peak to 31000.

The regular build reads the stereo master and appends the two channels as consecutive
mono clips. The louder channel sets the shared −40 LUFS dry-centre target. Each side
plays at half that gain on its own channel before distance, speech and ambience controls.
The [mixer](../../client_audio/ambience_bed.hirsel) moves the loop points between passes
and overlaps the two cuts for two seconds with an equal-power crossfade.

## Signal bell

[`signal_bell.wav`](signal_bell.wav) is an original OpenAI Sound effect for Ramshoot.
It is separate from the CC0 collection below. The supplied stereo PCM16 recording
`Signal-Bell.wav` at 48 kHz has SHA-256
`fbf0e74795f8a501ca059a668dd2ecb40fcac99cd40e379fbf97216f725b7c16`.
The [native import](../../tools/sfx_bank/bell.hirsel) averages the channels and keeps
155–2355 ms, including both strikes and the ring. A −13.5 dB high shelf at 1800 Hz
softens the upper partials. Raised cosine fades cover the first 4 ms and last 400 ms.
The master peaks at 31000 and the objective cue targets −24 LUFS at dry centre.

The regular build reads the checked-in mono master. To recreate it from the original,
place `Signal-Bell.wav` in the checkout root and run
`tools/sfx_bank/target/sfx_bank --import-bell`. This checks the source hash, replaces the
mono master and rebuilds the bank.

## CC0 recording credits

The following 26 masters use [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/) sources.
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

## Archive of the original cuts

These notes identify the upstream recordings and document how they became the masters.
The uncut downloads are outside this repository. For the historical cutting procedure,
see `client_audio/build_sfx_bank.py` at Git revision `a456d30933a7b4bf4fdd5e8f462d57f229d38df7`.
The original session used Python 3.12, NumPy 2.1.3, SciPy 1.14.1 and FFmpeg. None is needed
to generate the bank from the masters.

1. Decode to mono float32 at 48000 Hz, or 80000 Hz for the rocket launch, then treat the
   result as 48000 Hz float64. Starting at the listed search time (default zero), locate the
   first sample over 10% of the remaining absolute peak. Back up 72 samples, stopping at
   the search time. Fill to the duration below, padding short cuts with zeros.
2. Sum at unity except for the dull explosion in `blast_rocket` (0.6). For movement, use
   the layer recipes below instead. Cut each layer to the remaining duration after its
   delay. Apply any specified second-order Butterworth low-pass and exponential decay
   before scaling the layer by its gain divided by its own absolute peak.
3. Apply a second-order Butterworth high-pass at 30 Hz. Measure power in the unwindowed
   real FFT as a fraction of power from 20 Hz up. If the share at or above 6 kHz exceeds
   the air limit, start at 16000 Hz and multiply the cutoff by 0.9 before each trial of a
   fourth-order Butterworth low-pass on the high-passed signal. Stop on success or at
   2500 Hz or lower. Then cut 3500 Hz at Q 0.7 with a peaking EQ in 1 dB steps down to
   −24 dB until the 2–6 kHz share is within its presence limit. Each trial starts from
   the same rolled-off signal. Use causal filters from rest.
4. Fade the last quarter from one to zero with half a raised cosine, including both endpoints.
   For movement, level each take to −24 LUFS with the meter above, downsample separately
   by two with a Kaiser β 5 polyphase FIR (41 taps), then concatenate. Scale the entire
   file to −0.3 dB relative to 32767 and round to nearest even signed little-endian PCM16.

| Cut or set in order | Duration per take in ms | Presence / air limit in % |
|---|---|---|
| Rifle | 450 | 5 / 5 |
| SMG, LMG, sniper, shotgun, rocket, DMR, sidearm | 300, 500, 750, 550, 850, 550, 320 | 10 / 5 |
| Frag, rocket blast, heavy blast | 950, 1000, 1600 | 12 / 3 |
| Glass | 1100 | 24 / 10 |
| Reload release, out, in, rack, pump | 140, 150, 250, 280, 420 | 24 / 8 |
| Concrete, steel, rubble, water, slide | 220, 300, 320, 360, 450 | 16 / 4 |
| Wood | 240 | 10 / 3 |
| Gear, run, landing | 200, 220, 420 | 12 / 3 |

### Movement layers in take order

Names and suffixes refer to the recordings in the credits and checksum list. All times
below are milliseconds. Gains default to 1, delays and search starts to 0.

- **Concrete** combines concrete at 0.6, a stone heel with 70 ms decay and a stone toe
  at 0.4 delayed 85 with 40 ms decay. The (concrete, heel, toe) triples are
  `000 L1 R3`, `001 R1 L2`, `003 L2 R1`, `000 R2 L3`, `001 L3 R2`, `003 R3 L1`.
- **Wood** combines a boot with a light wood knock at 0.4 delayed 3 and low-passed at
  2400 Hz. Boot and knock pairs are `00 000`, `01 001`, `02 002`, `04 003`, `06 004`, `07 002`.
- **Steel** combines metal at 0.8, a boot at 0.55 and a light plate at 0.3 delayed 2 and
  low-passed at 5000 Hz. Triples are `02 08 000`, `05 09 001`, `07 03 002`, `10 05 003`,
  `12 00 004`, `16 02 001`.
- **Rubble** combines gravel with concrete at 0.35. Pairs are `04 000`, `05 001`, `07 003`,
  `08 000`, `09 001`, `10 003`.
- **Water** combines a grass or snow step at 0.6, a splash delayed 12 and spray at 0.25
  delayed 20 and low-passed at 3000 Hz. The (step, splash, splash search start, spray)
  rows are `grass_000 1 520 01`, `grass_003 1 700 03`, `snow_001 2 640 04`,
  `grass_004 2 760 06`, `snow_004 1 860 01`.
- **Gear** uses cloth1 starting at 100, then cloth3 alone, then cloth2 with handleSmallLeather
  at 0.4 delayed 30, then cloth4 low-passed at 4000 Hz with dropLeather at 0.3 delayed 20.
- **Run** combines medium soft impacts 000–003 with cloth3, cloth1 (search from 100),
  cloth2 and dropLeather respectively at 0.55 delayed 10. Add metalClick at 0.1 delayed
  60 and low-passed at 4000 Hz to the second and fourth takes.
- **Landing** combines a heavy soft impact, boot heel at 0.8, boot toe at 0.6 delayed 45
  and cloth at 0.4 delayed 10. Rows are `000 01 06 cloth3`, `002 04 08 cloth1`, `004 07 02 cloth2`.
- **Slide** combines scrape at 0.8 low-passed at 4000 Hz, sand at 0.5, cloth at 0.6 and
  a medium soft impact at 0.5. Rows are `gravel_06 L1 cloth1 004`, `gravel_12 R1 cloth3 001`,
  `gravel_and_ice_04 L3 cloth2 002`.

### Original source files and SHA-256

Paths are relative to the original recording archive. The generated clip table records
the separate hashes of the checked-in WAV masters.

```text
acee9d2106b68fe5956225a19d7aedf943d97793817f9bda9d486a2b74b0a812  firearm/Prepared SFX Library/AR-15/D_32P.wav
75621034e31c390edc44c963e00d44c995fb62ebcb11bec36ad7a752fafd4346  firearm/Prepared SFX Library/PPSh/P_30P.wav
e0934c1d79192d2216db62fdf6ab57bf9d5d585267af367a1cfb21f0972a537d  firearm/Prepared SFX Library/AK-47/C_28P.wav
970ed2322ba61579dc8afaefb4f25e6ae791a3acb1e6e23372ea948cfe2a97b3  firearm/Prepared SFX Library/Mosin Nagant/M_21P.wav
5661d0625e4634f19e6e316c13693b80c8e28cd9f716cf9c75c465153ae40815  firearm/Prepared SFX Library/Nova/O_21P.wav
ea19e9a0be4686054847a58b0a43f6be82fbe65345489f41aa02dbcf166d34d0  firearm/Prepared SFX Library/Model 12/K_22P.wav
ad33d11af79d73ec8b7a527a8aed948a086a0d764cec5a54d2e86887351d6c96  firearm/Prepared SFX Library/SKS/U_14P.wav
d679a3cd87eae2898d984159f83544392932e6b77526045b672e3aaa9c2dda9f  firearm/Prepared SFX Library/Walther PPQ/X_39P.wav
df2594dcef5cf8f8f9b131828224fc47c9e3fdaf677bd9211d1b372dfde47177  oga_explosion.wav
cdda50600a4928f2f1b8371224d53c171ac799c1cf2c30b11999508985250b3b  sci-fi-sounds/Audio/lowFrequency_explosion_001.ogg
a463ff6b4cc37321f646ddbe9ff326aef244dea33d3951bc2a833a27cc611bf9  oga_explosion_dull.flac
4de53bffac187e59d3f5b43096df2f8fcb4160076b65b71a67074947950e025f  oga_Chunky_Explosion.mp3
37d29069c885afe3f7ca639293fa679fb6511a6a1e54316f0e403e4493f502b3  oga_glass_breaking.wav
efb2d724d634eabe6ba8d3065686abca848bb7497d4d43a5e4aed5e5ea23016f  oga_assaultriflereload1_0.wav
685cac6a184e3cc3ec09a25b6ddb1d6feffd86d469778f339aa423d384035c50  oga_gunreload1.wav
33e007321ba83301c861aef573f2c40b70bc62f8f24c0164877e6dd123e24371  oga_shotguncock_0.wav
49e7ca88743fca974bb8676ea138b751cfd8f9033b5e7af8736c2a215d6edbc1  impact-sounds/Audio/impactSoft_heavy_000.ogg
d7267e183067757c92c169de2a379abea592cfca6b39bb2e8feea15221ad79fe  impact-sounds/Audio/footstep_concrete_000.ogg
507a75eb19b897087855a3be3cf11a12d7fa37d143ad535eeebe0b8031c7325d  impact-sounds/Audio/footstep_concrete_001.ogg
8b513c2f0316324060b9174b8f28df6c2147418c506e6a53b77f18e149a5547b  impact-sounds/Audio/footstep_concrete_003.ogg
9d49497777405d78d7cf7f2888e28277f3a23192300cfd1d79d54876b20f479f  impact-sounds/Audio/footstep_grass_000.ogg
0546e1d8ab2def714425701a18bd34c5ee2794b12e858e5b595aabcf38a34137  impact-sounds/Audio/footstep_grass_003.ogg
086fd4ab3546a507ea5f5c759a9a10e535c95ade13705c238bc0eeffd7d4e8ba  impact-sounds/Audio/footstep_grass_004.ogg
980fb9a1c9227aed7995067b0357f373053337f2416316db8ea0438418542fb4  impact-sounds/Audio/footstep_snow_001.ogg
7fe9ce5f5732aaa0a50ef02bb1ac162c27f6bd85214e86aaea6e13e7a41dbc00  impact-sounds/Audio/footstep_snow_004.ogg
6e797cf8a5bfc52d7ed5eb47c227974c1cf2a674954fec5b539cea7d62c7282c  impact-sounds/Audio/impactPlate_light_000.ogg
947915c2eb6ac57ee08fd3a48b297fd108d69abc72076e79882c21cad0eef56e  impact-sounds/Audio/impactPlate_light_001.ogg
8ac5869ea434cf0d364872774efe70b2d666a4f02ba35ddfc1e051d336721be8  impact-sounds/Audio/impactPlate_light_002.ogg
dbfb7c1d002576696df3e9a43d6639ee3f342068398b5e7b55bc2389d20508a9  impact-sounds/Audio/impactPlate_light_003.ogg
9cb33b0c0cce948313f078b60769d2f8e4075472494fc8f8129aa4a23c951897  impact-sounds/Audio/impactPlate_light_004.ogg
d130ae541951243d3f6ed963d0057450a445ffe117fbf9a084d34eb1635cb563  impact-sounds/Audio/impactSoft_heavy_002.ogg
e008f0b6b14f62339c8fe9f9b45cbd6317ba4f66604c4899053b8017020a36f0  impact-sounds/Audio/impactSoft_heavy_004.ogg
7d3ba0bb5e60a11b5d3e558c141303dcf494256675fbf753c0d252d2cf0481e3  impact-sounds/Audio/impactSoft_medium_000.ogg
7642a4fd43e547afe4f7adfadb3dabb681c0ff512f52c1674bae30a726841faf  impact-sounds/Audio/impactSoft_medium_001.ogg
5069e3571a77d7f7aae9ef71d0364aa245fb7d64a7c8cc9956f221d03088c089  impact-sounds/Audio/impactSoft_medium_002.ogg
5c4a1f35fde7e14046931da7bc3d1b23736541b7190ba107e08a379c4ca43cd6  impact-sounds/Audio/impactSoft_medium_003.ogg
b0a4dea90eed47accf50b768beff1166f2f1486fb139e4d025b2427637624bca  impact-sounds/Audio/impactSoft_medium_004.ogg
eb45e35b4bed784d3f120de4afec4b0d6ac09d9e143cce8cfcb7d739e1b1f3c3  impact-sounds/Audio/impactWood_light_000.ogg
4b76bf3ccc8e60d19188f3165b778a7817786faa6887c55d9049bcbeef3b425f  impact-sounds/Audio/impactWood_light_001.ogg
b183cf7a5bd783817e0e4b82af34ac6658fa1927049089dadc8b15c2ecc771dc  impact-sounds/Audio/impactWood_light_002.ogg
cdfbe8af2fe7ff9ee28f337a0a989deee0f327620da456c8413644880e9d0004  impact-sounds/Audio/impactWood_light_003.ogg
e10009f67ddaeb3a59a3e1129cfc1615d84ba60ab578eae07e7092ac223f099c  impact-sounds/Audio/impactWood_light_004.ogg
93a2630579a82507e3c6ceab9b012f71a50cf8922f4beadb14057dcc0636b099  oga_Fantozzi-footsteps/Fantozzi-footsteps/flac/Fantozzi-SandL1.flac
042820e65cc947d8bb8adf18524ffff7cdf5fc310f9412cbf8bdf7a139984c21  oga_Fantozzi-footsteps/Fantozzi-footsteps/flac/Fantozzi-SandL3.flac
3514d12f3369297233e915814364ed02902003d4103b010371c2ac15c2aa48fe  oga_Fantozzi-footsteps/Fantozzi-footsteps/flac/Fantozzi-SandR1.flac
7cfa4a2f500ae2bd19a961022296611d837c34ca2e556fe68deb692388f49971  oga_Fantozzi-footsteps/Fantozzi-footsteps/flac/Fantozzi-StoneL1.flac
dcbd6be44af4b3206daa36c5398035ca527bb057c51ce00482b9ca6356be2468  oga_Fantozzi-footsteps/Fantozzi-footsteps/flac/Fantozzi-StoneL2.flac
37a25f4254cf8f2e56d271912b0569f3bb15c57bf3fde9de492466eb23853b0d  oga_Fantozzi-footsteps/Fantozzi-footsteps/flac/Fantozzi-StoneL3.flac
7073bddd2e3ba432e15a83844180c0ebc52835c2c6bab0fa902ee5952499c729  oga_Fantozzi-footsteps/Fantozzi-footsteps/flac/Fantozzi-StoneR1.flac
d66330b4a32e93b0dfdcb8c53667654de8702a0fa48b2d06c48d94dc66b3e1cc  oga_Fantozzi-footsteps/Fantozzi-footsteps/flac/Fantozzi-StoneR2.flac
b98f2c4b932242739ce8687206f7eb3313ce30afd4af7b7e148507c5cbd26787  oga_Fantozzi-footsteps/Fantozzi-footsteps/flac/Fantozzi-StoneR3.flac
8473c7f83251a263065936ab6c0a06d93a188d60af41bdd2dcc116742ddf1c54  oga_corsica_s-walking_in_snow/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_04.flac
5848213c9f5c27827b2f502d2d9e5ffdbdcacb069a56a9c92b80d4ec50b92440  oga_corsica_s-walking_in_snow/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_05.flac
8eca849ddb6a5d084cf530fd0abb4e3706f9bb626a05e7cfc40bed2a3109e64f  oga_corsica_s-walking_in_snow/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_06.flac
eece1d322315ed8eca24b5d5c19d48106d513b006f3c39a1b3bbe8f3a6b8e32b  oga_corsica_s-walking_in_snow/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_07.flac
a82edcea0c9149d9b309a710841fd2fa13410e37d73195ef487a608565bcf3cd  oga_corsica_s-walking_in_snow/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_08.flac
6b79064b83f4f3ca150ea43d9c78e9d47f82a5285fe2afa1d087c5c3d70ce9da  oga_corsica_s-walking_in_snow/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_09.flac
70c3a1c596dd565deba9659d2d37aa631929b334977775b580d8aba70a47f40f  oga_corsica_s-walking_in_snow/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_10.flac
db1b95e25b00a25e6d6f557798c6adb4521481e2fe5e63d5d69d336e1107c5a4  oga_corsica_s-walking_in_snow/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_12.flac
b10c0da38f85a76bf04246fac369b651dee07be4dac0ea97ffc49b040da954ff  oga_corsica_s-walking_in_snow/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_and_ice_04.flac
9bdc7921e76e22753368a5d239bd3f5e6a204ef8eae33d469c8c8bac426d9fd8  oga_ezwa-water_splash/ezwa-water_splash/water_splash-01.flac
a22c5cac675fa60aaff8d907acf7627f1e9dcc337798ff4eb34f2f8e7a4c9e2e  oga_ezwa-water_splash/ezwa-water_splash/water_splash-03.flac
73c04d73e3068b1ee9369941bad69370d0713df75725e0f6ab23334c4f319f95  oga_ezwa-water_splash/ezwa-water_splash/water_splash-04.flac
c6a464efeb0e1df6405165939f020c5031825e376a1e09045c130ad157bbd62e  oga_ezwa-water_splash/ezwa-water_splash/water_splash-06.flac
cbab43c70af458eb2278fe870d9351bf9fa9d250cfcfd439d430beacaccfb8b8  oga_metal_steps_48k24b/metal_steps_02.wav
735a560e69f50a2f995d3393176d6bccb066f03d90f639899a9fcabc8d7f13c5  oga_metal_steps_48k24b/metal_steps_05.wav
9f283f49b55d0c648916bd8e216538215facf95937e87e66a50016c9cfdc8293  oga_metal_steps_48k24b/metal_steps_07.wav
7f5cc3e916008cce969b133a806b331797e45699e195a1a32a00d5f3750d78c9  oga_metal_steps_48k24b/metal_steps_10.wav
cfbcec15123cee332bfa26670dfed1b88ef132d2130aacbf5d2b485db5505a37  oga_metal_steps_48k24b/metal_steps_12.wav
551a5a10aac3f14ad09495a9f3d16c3057903076074ebf972356b86c8ab882a7  oga_metal_steps_48k24b/metal_steps_16.wav
e45d466f7e63e5d566f8a822a7a1a3f7d5131319d17ca0436dcc615b251e9277  oga_splash1_0.wav
ad9472b711666de2d43c3b102d155a5d1118b1fcd0ecd29cb63177256ab63f31  oga_splash2_0.wav
ddb93a3671233f95da0e0b10367f082f7eb42fa6caaddcf776410aa8833c747d  rpg-audio/Audio/cloth1.ogg
8a7451193c38bc05483aec25dd193e163a15d44cf7fff04ac7912573231b0201  rpg-audio/Audio/cloth2.ogg
a48632d17a4f1416541d261a32a31612e01267144c407fa3ecab3ff410f0085b  rpg-audio/Audio/cloth3.ogg
e7ab9a6c4466dea874196c61f59bf1da05cfe58748f42fadd695d441a154a99b  rpg-audio/Audio/cloth4.ogg
097e1d3b74949b0145fda0519d40b7e0773ab82ec4858727f95be830927e1a45  rpg-audio/Audio/dropLeather.ogg
6fe61ef1fc3bcf0e253bf2eb64759db6cb69e2fe452f4d88cc597ecf78a3d601  rpg-audio/Audio/footstep00.ogg
313472dba31fd0c855376069fa368bb5a198c27251cc8398ef464578b7047a4c  rpg-audio/Audio/footstep01.ogg
2d9575b7dead6e1217ca113991fc5229e9b6d998ea0726ebbb277e7398ab888f  rpg-audio/Audio/footstep02.ogg
a86756b9af9f370455ab47844239bb07fd1bee7a113068c91f0fcd9b72703fae  rpg-audio/Audio/footstep03.ogg
fd264d72a7cd622b82abde202f4ed09fa7de95d34c36473ee938ce66cdf39830  rpg-audio/Audio/footstep04.ogg
817957e1f95d97fd36870064c41673895575cde17bccb245f50364c86ed10198  rpg-audio/Audio/footstep05.ogg
6cabfe7ae95d227a84066c6e17014ac31cc7c89b14ef51d7877e98352d4a64fb  rpg-audio/Audio/footstep06.ogg
42924cdbf998d5b3db180a339fd74afc94c570d594a536687e337ef1bdfdb346  rpg-audio/Audio/footstep07.ogg
668f14dc1254d0d0f33025e9c7dbcdf2c2f00462ed0e07fb8f099c1d711c1337  rpg-audio/Audio/footstep08.ogg
9324ebb9b2c5bcd078dcb523c6518d38a9f34081069d511602c2efb14ce06ce2  rpg-audio/Audio/footstep09.ogg
ae3cbf695aa0a8b98b5a80a835be5a3ccbd5446a24db2235cd4c3cd6fc92ed96  rpg-audio/Audio/handleSmallLeather.ogg
9851a69d0c613e13bceef08060ecc4148f098ef487927cbebe270d642398a3b3  rpg-audio/Audio/metalClick.ogg
```
