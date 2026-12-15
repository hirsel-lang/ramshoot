#!/usr/bin/env python3
"""Builds the recorded one-shot bank: assets/audio/*.wav and client_audio/sfx_bank.hirsel.

Two steps, run from the repository root:

    # 1. Cut, filter and level the CC0 source recordings (needs ffmpeg) into assets/audio/*.wav.
    uv run --no-project --python 3.12 --with numpy==2.1.3 --with scipy==1.14.1 \
        python3 client_audio/build_sfx_bank.py prepare SOURCES_DIR
    # 2. Layer and embed assets/audio/*.wav into client_audio/sfx_bank.hirsel.
    uv run --no-project --python 3.12 --with numpy==2.1.3 --with scipy==1.14.1 \
        python3 client_audio/build_sfx_bank.py bank

SOURCES_DIR holds the downloads named in assets/audio/CREDITS.md under the relative paths in
`CLIPS` and `TAKES` below; each is checked against its pinned sha256. Every clip becomes mono
PCM16, 48 kHz (movement foley 24 kHz): the first transient at or after `start`, `length` seconds
long, a 30 Hz high-pass, the air above 6 kHz and the 2-6 kHz presence band cut until each is under
the clip's share, and a cosine fade over the last quarter. Movement foley layers several such cuts
into each take and stores a clip's takes back to back at one loudness. The bank step measures each
clip (each take of it) the way `law_cue_measures` does (dry centre render at half amplitude per
channel, K-weighted 400 ms momentary maximum) and stores the gain that puts it at its `lufs`
target, so retuning a level never touches the recording, then formats the file with `$HIRSEL fmt`
(default: the Ramshoot toolchain's `hirsel`).
"""
from __future__ import annotations

import hashlib
import os
import subprocess
import sys
import wave
import zlib
from base64 import b64encode
from pathlib import Path

import numpy as np
from scipy import signal

SR = 48000
ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "assets" / "audio"
OUT = ROOT / "client_audio" / "sfx_bank.hirsel"
CEILING = 0.8912509381337456  # -1 dBTP, `MASTER_CEILING`
FOLEY_HZ = 24000  # Movement foley holds almost nothing above 6 kHz; half the rate, half the bank.

FIREARMS = "firearm/Prepared SFX Library/"
# name, [(source, start s, gain, pitch)], length s, LUFS target, max 2-6 kHz share, max >6 kHz share
CLIPS = [
    ("gun_rifle", [(FIREARMS + "AR-15/D_32P.wav", 0.0, 1.0, 1.0)], 0.45, -25.0, 0.05, 0.05),
    ("gun_smg", [(FIREARMS + "PPSh/P_30P.wav", 0.0, 1.0, 1.0)], 0.30, -26.5, 0.10, 0.05),
    ("gun_lmg", [(FIREARMS + "AK-47/C_28P.wav", 0.0, 1.0, 1.0)], 0.50, -24.5, 0.10, 0.05),
    ("gun_sniper", [(FIREARMS + "Mosin Nagant/M_21P.wav", 0.0, 1.0, 1.0)], 0.75, -23.0, 0.10,
     0.05),
    ("gun_shotgun", [(FIREARMS + "Nova/O_21P.wav", 0.0, 1.0, 1.0)], 0.55, -23.5, 0.10, 0.05),
    ("gun_rocket", [(FIREARMS + "Model 12/K_22P.wav", 0.0, 1.0, 0.6)], 0.85, -21.0, 0.10, 0.05),
    ("gun_dmr", [(FIREARMS + "SKS/U_14P.wav", 0.0, 1.0, 1.0)], 0.55, -24.5, 0.10, 0.05),
    ("gun_sidearm", [(FIREARMS + "Walther PPQ/X_39P.wav", 0.0, 1.0, 1.0)], 0.32, -27.0, 0.10,
     0.05),
    ("blast_frag", [("oga_explosion.wav", 0.0, 1.0, 1.0)], 0.95, -20.5, 0.12, 0.03),
    ("blast_rocket", [("sci-fi-sounds/Audio/lowFrequency_explosion_001.ogg", 0.0, 1.0, 1.0),
                      ("oga_explosion_dull.flac", 0.0, 0.6, 1.0)], 1.00, -19.0, 0.12, 0.03),
    ("blast_heavy", [("oga_Chunky_Explosion.mp3", 0.0, 1.0, 1.0)], 1.60, -18.0, 0.12, 0.03),
    ("glass", [("oga_glass_breaking.wav", 0.0, 1.0, 1.0)], 1.10, -26.5, 0.24, 0.10),
    ("reload_release", [("oga_assaultriflereload1_0.wav", 0.20, 1.0, 1.0)], 0.14, -31.0, 0.24,
     0.08),
    ("reload_out", [("oga_assaultriflereload1_0.wav", 1.00, 1.0, 1.0)], 0.15, -29.0, 0.24, 0.08),
    ("reload_in", [("oga_assaultriflereload1_0.wav", 1.15, 1.0, 1.0)], 0.25, -29.0, 0.24, 0.08),
    ("reload_rack", [("oga_gunreload1.wav", 1.22, 1.0, 1.0)], 0.28, -28.0, 0.24, 0.08),
    ("reload_pump", [("oga_shotguncock_0.wav", 0.0, 1.0, 1.0)], 0.42, -28.0, 0.24, 0.08),

]

KENNEY = "impact-sounds/Audio/{}.ogg"
RPG = "rpg-audio/Audio/{}.ogg"
STONE = "oga_Fantozzi-footsteps/Fantozzi-footsteps/flac/Fantozzi-{}.flac"
GRAVEL = "oga_corsica_s-walking_in_snow/Corsica_S-Walking_in_Snow/" \
    "Corsica_S-Walking_on_snow_covered_{}.flac"
METAL = "oga_metal_steps_48k24b/metal_steps_{}.wav"
SPRAY = "oga_ezwa-water_splash/ezwa-water_splash/water_splash-{}.flac"


def layer(source: str, gain: float = 1.0, at: float = 0.0, start: float = 0.0,
          lowpass: float = 0.0, decay: float = 0.0) -> tuple:
    return (source, start, gain, at, lowpass, decay)


# Movement foley: name, takes (each a list of layers: source, transient search start s, gain
# against the layer's own peak, delay s, low-pass Hz or 0, decay time constant s or 0), take
# length s, LUFS target, max 2-6
# kHz share, max >6 kHz share. Every take is levelled to the same loudness and the takes sit back
# to back in one WAV, so a clip's `takes` share one gain.
TAKES = [
    # Heel thud, the sole's scuff on the slab, and a lighter toe from another step.
    ("step_concrete", [[layer(KENNEY.format(f"footstep_concrete_{k}"), .6),
                        layer(STONE.format(heel), decay=.07),
                        layer(STONE.format(toe), .4, .085, decay=.04)]
                       for heel, toe, k in [("StoneL1", "StoneR3", "000"),
                                            ("StoneR1", "StoneL2", "001"),
                                            ("StoneL2", "StoneR1", "003"),
                                            ("StoneR2", "StoneL3", "000"),
                                            ("StoneL3", "StoneR2", "001"),
                                            ("StoneR3", "StoneL1", "003")]],
     .22, -30.5, .16, .04),
    ("step_wood", [[layer(RPG.format(f"footstep{boot}")),
                    layer(KENNEY.format(f"impactWood_light_{knock}"), .4, .003, lowpass=2400)]
                   for boot, knock in [("00", "000"), ("01", "001"), ("02", "002"), ("04", "003"),
                                       ("06", "004"), ("07", "002")]],
     .24, -30.5, .10, .03),
    ("step_steel", [[layer(METAL.format(clank), .8), layer(RPG.format(f"footstep{boot}"), .55),
                     layer(KENNEY.format(f"impactPlate_light_{ring}"), .3, .002, lowpass=5000)]
                    for clank, boot, ring in [("02", "08", "000"), ("05", "09", "001"),
                                              ("07", "03", "002"), ("10", "05", "003"),
                                              ("12", "00", "004"), ("16", "02", "001")]],
     .30, -30.5, .16, .04),
    ("step_rubble", [[layer(GRAVEL.format(f"gravel_{crunch}")),
                      layer(KENNEY.format(f"footstep_concrete_{k}"), .35)]
                     for crunch, k in [("04", "000"), ("05", "001"), ("07", "003"), ("08", "000"),
                                       ("09", "001"), ("10", "003")]],
     .32, -30.5, .16, .04),
    ("step_water", [[layer(KENNEY.format(f"footstep_{heel}"), .6),
                     layer(f"oga_splash{splash}_0.wav", 1., .012, start),
                     layer(SPRAY.format(spray), .25, .02, lowpass=3000)]
                    for heel, splash, start, spray in [("grass_000", 1, .52, "01"),
                                                       ("grass_003", 1, .70, "03"),
                                                       ("snow_001", 2, .64, "04"),
                                                       ("grass_004", 2, .76, "06"),
                                                       ("snow_004", 1, .86, "01")]],
     .36, -30.5, .16, .04),
    # Cloth and webbing under a walking step, mixed by `cue_layer`.
    ("step_gear", [[layer(RPG.format("cloth1"), 1., 0., .1)],
                   [layer(RPG.format("cloth3"))],
                   [layer(RPG.format("cloth2")), layer(RPG.format("handleSmallLeather"), .4, .03)],
                   [layer(RPG.format("cloth4"), 1., 0., 0., 4000),
                    layer(RPG.format("dropLeather"), .3, .02)]],
     .20, -31.0, .12, .03),
    # The body landing on each running stride: weight, a cloth swish, sometimes a buckle.
    ("step_run", [[layer(KENNEY.format(f"impactSoft_medium_{weight}")),
                   layer(RPG.format(cloth), .55, .01, start)]
                  + ([layer(RPG.format("metalClick"), .1, .06, lowpass=4000)] if clink else [])
                  for weight, cloth, start, clink in [("000", "cloth3", 0., False),
                                                      ("001", "cloth1", .1, True),
                                                      ("002", "cloth2", 0., False),
                                                      ("003", "dropLeather", 0., True)]],
     .22, -30.0, .12, .03),
    ("landing", [[layer(KENNEY.format(f"impactSoft_heavy_{weight}")),
                  layer(RPG.format(f"footstep{heel}"), .8),
                  layer(RPG.format(f"footstep{toe}"), .6, .045),
                  layer(RPG.format(cloth), .4, .01)]
                 for weight, heel, toe, cloth in [("000", "01", "06", "cloth3"),
                                                  ("002", "04", "08", "cloth1"),
                                                  ("004", "07", "02", "cloth2")]],
     .42, -27.5, .12, .03),
    ("slide", [[layer(GRAVEL.format(scrape), .8, 0., 0., 4000),
                layer(STONE.format(sand), .5), layer(RPG.format(cloth), .6),
                layer(KENNEY.format(f"impactSoft_medium_{weight}"), .5)]
               for scrape, sand, cloth, weight in [("gravel_06", "SandL1", "cloth1", "004"),
                                                   ("gravel_12", "SandR1", "cloth3", "001"),
                                                   ("gravel_and_ice_04", "SandL3", "cloth2",
                                                    "002")]],
     .45, -29.0, .16, .04),
]

SOURCE_SHA256 = {
    FIREARMS + "AR-15/D_32P.wav":
        "acee9d2106b68fe5956225a19d7aedf943d97793817f9bda9d486a2b74b0a812",
    FIREARMS + "PPSh/P_30P.wav":
        "75621034e31c390edc44c963e00d44c995fb62ebcb11bec36ad7a752fafd4346",
    FIREARMS + "AK-47/C_28P.wav":
        "e0934c1d79192d2216db62fdf6ab57bf9d5d585267af367a1cfb21f0972a537d",
    FIREARMS + "Mosin Nagant/M_21P.wav":
        "970ed2322ba61579dc8afaefb4f25e6ae791a3acb1e6e23372ea948cfe2a97b3",
    FIREARMS + "Nova/O_21P.wav":
        "5661d0625e4634f19e6e316c13693b80c8e28cd9f716cf9c75c465153ae40815",
    FIREARMS + "Model 12/K_22P.wav":
        "ea19e9a0be4686054847a58b0a43f6be82fbe65345489f41aa02dbcf166d34d0",
    FIREARMS + "SKS/U_14P.wav":
        "ad33d11af79d73ec8b7a527a8aed948a086a0d764cec5a54d2e86887351d6c96",
    FIREARMS + "Walther PPQ/X_39P.wav":
        "d679a3cd87eae2898d984159f83544392932e6b77526045b672e3aaa9c2dda9f",
    "oga_explosion.wav":
        "df2594dcef5cf8f8f9b131828224fc47c9e3fdaf677bd9211d1b372dfde47177",
    "sci-fi-sounds/Audio/lowFrequency_explosion_001.ogg":
        "cdda50600a4928f2f1b8371224d53c171ac799c1cf2c30b11999508985250b3b",
    "oga_explosion_dull.flac":
        "a463ff6b4cc37321f646ddbe9ff326aef244dea33d3951bc2a833a27cc611bf9",
    "oga_Chunky_Explosion.mp3":
        "4de53bffac187e59d3f5b43096df2f8fcb4160076b65b71a67074947950e025f",
    "oga_glass_breaking.wav":
        "37d29069c885afe3f7ca639293fa679fb6511a6a1e54316f0e403e4493f502b3",
    "oga_assaultriflereload1_0.wav":
        "efb2d724d634eabe6ba8d3065686abca848bb7497d4d43a5e4aed5e5ea23016f",
    "oga_gunreload1.wav":
        "685cac6a184e3cc3ec09a25b6ddb1d6feffd86d469778f339aa423d384035c50",
    "oga_shotguncock_0.wav":
        "33e007321ba83301c861aef573f2c40b70bc62f8f24c0164877e6dd123e24371",
    "impact-sounds/Audio/impactSoft_heavy_000.ogg":
        "49e7ca88743fca974bb8676ea138b751cfd8f9033b5e7af8736c2a215d6edbc1",
    KENNEY.format("footstep_concrete_000"):
        "d7267e183067757c92c169de2a379abea592cfca6b39bb2e8feea15221ad79fe",
    KENNEY.format("footstep_concrete_001"):
        "507a75eb19b897087855a3be3cf11a12d7fa37d143ad535eeebe0b8031c7325d",
    KENNEY.format("footstep_concrete_003"):
        "8b513c2f0316324060b9174b8f28df6c2147418c506e6a53b77f18e149a5547b",
    KENNEY.format("footstep_grass_000"):
        "9d49497777405d78d7cf7f2888e28277f3a23192300cfd1d79d54876b20f479f",
    KENNEY.format("footstep_grass_003"):
        "0546e1d8ab2def714425701a18bd34c5ee2794b12e858e5b595aabcf38a34137",
    KENNEY.format("footstep_grass_004"):
        "086fd4ab3546a507ea5f5c759a9a10e535c95ade13705c238bc0eeffd7d4e8ba",
    KENNEY.format("footstep_snow_001"):
        "980fb9a1c9227aed7995067b0357f373053337f2416316db8ea0438418542fb4",
    KENNEY.format("footstep_snow_004"):
        "7fe9ce5f5732aaa0a50ef02bb1ac162c27f6bd85214e86aaea6e13e7a41dbc00",
    KENNEY.format("impactPlate_light_000"):
        "6e797cf8a5bfc52d7ed5eb47c227974c1cf2a674954fec5b539cea7d62c7282c",
    KENNEY.format("impactPlate_light_001"):
        "947915c2eb6ac57ee08fd3a48b297fd108d69abc72076e79882c21cad0eef56e",
    KENNEY.format("impactPlate_light_002"):
        "8ac5869ea434cf0d364872774efe70b2d666a4f02ba35ddfc1e051d336721be8",
    KENNEY.format("impactPlate_light_003"):
        "dbfb7c1d002576696df3e9a43d6639ee3f342068398b5e7b55bc2389d20508a9",
    KENNEY.format("impactPlate_light_004"):
        "9cb33b0c0cce948313f078b60769d2f8e4075472494fc8f8129aa4a23c951897",
    KENNEY.format("impactSoft_heavy_002"):
        "d130ae541951243d3f6ed963d0057450a445ffe117fbf9a084d34eb1635cb563",
    KENNEY.format("impactSoft_heavy_004"):
        "e008f0b6b14f62339c8fe9f9b45cbd6317ba4f66604c4899053b8017020a36f0",
    KENNEY.format("impactSoft_medium_000"):
        "7d3ba0bb5e60a11b5d3e558c141303dcf494256675fbf753c0d252d2cf0481e3",
    KENNEY.format("impactSoft_medium_001"):
        "7642a4fd43e547afe4f7adfadb3dabb681c0ff512f52c1674bae30a726841faf",
    KENNEY.format("impactSoft_medium_002"):
        "5069e3571a77d7f7aae9ef71d0364aa245fb7d64a7c8cc9956f221d03088c089",
    KENNEY.format("impactSoft_medium_003"):
        "5c4a1f35fde7e14046931da7bc3d1b23736541b7190ba107e08a379c4ca43cd6",
    KENNEY.format("impactSoft_medium_004"):
        "b0a4dea90eed47accf50b768beff1166f2f1486fb139e4d025b2427637624bca",
    KENNEY.format("impactWood_light_000"):
        "eb45e35b4bed784d3f120de4afec4b0d6ac09d9e143cce8cfcb7d739e1b1f3c3",
    KENNEY.format("impactWood_light_001"):
        "4b76bf3ccc8e60d19188f3165b778a7817786faa6887c55d9049bcbeef3b425f",
    KENNEY.format("impactWood_light_002"):
        "b183cf7a5bd783817e0e4b82af34ac6658fa1927049089dadc8b15c2ecc771dc",
    KENNEY.format("impactWood_light_003"):
        "cdfbe8af2fe7ff9ee28f337a0a989deee0f327620da456c8413644880e9d0004",
    KENNEY.format("impactWood_light_004"):
        "e10009f67ddaeb3a59a3e1129cfc1615d84ba60ab578eae07e7092ac223f099c",
    STONE.format("SandL1"):
        "93a2630579a82507e3c6ceab9b012f71a50cf8922f4beadb14057dcc0636b099",
    STONE.format("SandL3"):
        "042820e65cc947d8bb8adf18524ffff7cdf5fc310f9412cbf8bdf7a139984c21",
    STONE.format("SandR1"):
        "3514d12f3369297233e915814364ed02902003d4103b010371c2ac15c2aa48fe",
    STONE.format("StoneL1"):
        "7cfa4a2f500ae2bd19a961022296611d837c34ca2e556fe68deb692388f49971",
    STONE.format("StoneL2"):
        "dcbd6be44af4b3206daa36c5398035ca527bb057c51ce00482b9ca6356be2468",
    STONE.format("StoneL3"):
        "37a25f4254cf8f2e56d271912b0569f3bb15c57bf3fde9de492466eb23853b0d",
    STONE.format("StoneR1"):
        "7073bddd2e3ba432e15a83844180c0ebc52835c2c6bab0fa902ee5952499c729",
    STONE.format("StoneR2"):
        "d66330b4a32e93b0dfdcb8c53667654de8702a0fa48b2d06c48d94dc66b3e1cc",
    STONE.format("StoneR3"):
        "b98f2c4b932242739ce8687206f7eb3313ce30afd4af7b7e148507c5cbd26787",
    GRAVEL.format("gravel_04"):
        "8473c7f83251a263065936ab6c0a06d93a188d60af41bdd2dcc116742ddf1c54",
    GRAVEL.format("gravel_05"):
        "5848213c9f5c27827b2f502d2d9e5ffdbdcacb069a56a9c92b80d4ec50b92440",
    GRAVEL.format("gravel_06"):
        "8eca849ddb6a5d084cf530fd0abb4e3706f9bb626a05e7cfc40bed2a3109e64f",
    GRAVEL.format("gravel_07"):
        "eece1d322315ed8eca24b5d5c19d48106d513b006f3c39a1b3bbe8f3a6b8e32b",
    GRAVEL.format("gravel_08"):
        "a82edcea0c9149d9b309a710841fd2fa13410e37d73195ef487a608565bcf3cd",
    GRAVEL.format("gravel_09"):
        "6b79064b83f4f3ca150ea43d9c78e9d47f82a5285fe2afa1d087c5c3d70ce9da",
    GRAVEL.format("gravel_10"):
        "70c3a1c596dd565deba9659d2d37aa631929b334977775b580d8aba70a47f40f",
    GRAVEL.format("gravel_12"):
        "db1b95e25b00a25e6d6f557798c6adb4521481e2fe5e63d5d69d336e1107c5a4",
    GRAVEL.format("gravel_and_ice_04"):
        "b10c0da38f85a76bf04246fac369b651dee07be4dac0ea97ffc49b040da954ff",
    SPRAY.format("01"):
        "9bdc7921e76e22753368a5d239bd3f5e6a204ef8eae33d469c8c8bac426d9fd8",
    SPRAY.format("03"):
        "a22c5cac675fa60aaff8d907acf7627f1e9dcc337798ff4eb34f2f8e7a4c9e2e",
    SPRAY.format("04"):
        "73c04d73e3068b1ee9369941bad69370d0713df75725e0f6ab23334c4f319f95",
    SPRAY.format("06"):
        "c6a464efeb0e1df6405165939f020c5031825e376a1e09045c130ad157bbd62e",
    METAL.format("02"):
        "cbab43c70af458eb2278fe870d9351bf9fa9d250cfcfd439d430beacaccfb8b8",
    METAL.format("05"):
        "735a560e69f50a2f995d3393176d6bccb066f03d90f639899a9fcabc8d7f13c5",
    METAL.format("07"):
        "9f283f49b55d0c648916bd8e216538215facf95937e87e66a50016c9cfdc8293",
    METAL.format("10"):
        "7f5cc3e916008cce969b133a806b331797e45699e195a1a32a00d5f3750d78c9",
    METAL.format("12"):
        "cfbcec15123cee332bfa26670dfed1b88ef132d2130aacbf5d2b485db5505a37",
    METAL.format("16"):
        "551a5a10aac3f14ad09495a9f3d16c3057903076074ebf972356b86c8ab882a7",
    "oga_splash1_0.wav":
        "e45d466f7e63e5d566f8a822a7a1a3f7d5131319d17ca0436dcc615b251e9277",
    "oga_splash2_0.wav":
        "ad9472b711666de2d43c3b102d155a5d1118b1fcd0ecd29cb63177256ab63f31",
    RPG.format("cloth1"):
        "ddb93a3671233f95da0e0b10367f082f7eb42fa6caaddcf776410aa8833c747d",
    RPG.format("cloth2"):
        "8a7451193c38bc05483aec25dd193e163a15d44cf7fff04ac7912573231b0201",
    RPG.format("cloth3"):
        "a48632d17a4f1416541d261a32a31612e01267144c407fa3ecab3ff410f0085b",
    RPG.format("cloth4"):
        "e7ab9a6c4466dea874196c61f59bf1da05cfe58748f42fadd695d441a154a99b",
    RPG.format("dropLeather"):
        "097e1d3b74949b0145fda0519d40b7e0773ab82ec4858727f95be830927e1a45",
    RPG.format("footstep00"):
        "6fe61ef1fc3bcf0e253bf2eb64759db6cb69e2fe452f4d88cc597ecf78a3d601",
    RPG.format("footstep01"):
        "313472dba31fd0c855376069fa368bb5a198c27251cc8398ef464578b7047a4c",
    RPG.format("footstep02"):
        "2d9575b7dead6e1217ca113991fc5229e9b6d998ea0726ebbb277e7398ab888f",
    RPG.format("footstep03"):
        "a86756b9af9f370455ab47844239bb07fd1bee7a113068c91f0fcd9b72703fae",
    RPG.format("footstep04"):
        "fd264d72a7cd622b82abde202f4ed09fa7de95d34c36473ee938ce66cdf39830",
    RPG.format("footstep05"):
        "817957e1f95d97fd36870064c41673895575cde17bccb245f50364c86ed10198",
    RPG.format("footstep06"):
        "6cabfe7ae95d227a84066c6e17014ac31cc7c89b14ef51d7877e98352d4a64fb",
    RPG.format("footstep07"):
        "42924cdbf998d5b3db180a339fd74afc94c570d594a536687e337ef1bdfdb346",
    RPG.format("footstep08"):
        "668f14dc1254d0d0f33025e9c7dbcdf2c2f00462ed0e07fb8f099c1d711c1337",
    RPG.format("footstep09"):
        "9324ebb9b2c5bcd078dcb523c6518d38a9f34081069d511602c2efb14ce06ce2",
    RPG.format("handleSmallLeather"):
        "ae3cbf695aa0a8b98b5a80a835be5a3ccbd5446a24db2235cd4c3cd6fc92ed96",
    RPG.format("metalClick"):
        "9851a69d0c613e13bceef08060ecc4148f098ef487927cbebe270d642398a3b3",
}


def decode(path: Path, pitch: float) -> np.ndarray:
    # Pitch by resampling: decode at a rate `pitch` times the target, then read it as 48 kHz.
    rate = str(int(round(SR / pitch)))
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", rate,
                          "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype="<f4").astype(np.float64)


def onset(x: np.ndarray, start: int) -> int:
    seg = np.abs(x[start:])
    hit = int(np.flatnonzero(seg > 0.1 * seg.max())[0])
    return start + max(hit - int(0.0015 * SR), 0)


def bands(x: np.ndarray) -> tuple[float, float]:
    spectrum = np.abs(np.fft.rfft(x)) ** 2
    hz = np.fft.rfftfreq(len(x), 1 / SR)
    total = spectrum[hz >= 20].sum() + 1e-30
    return (spectrum[(hz >= 2000) & (hz < 6000)].sum() / total,
            spectrum[hz >= 6000].sum() / total)


def peaking(x: np.ndarray, hz: float, db: float, q: float) -> np.ndarray:
    a = 10 ** (db / 40)
    w = 2 * np.pi * hz / SR
    alpha = np.sin(w) / (2 * q)
    b = [1 + alpha * a, -2 * np.cos(w), 1 - alpha * a]
    den = [1 + alpha / a, -2 * np.cos(w), 1 - alpha / a]
    return signal.lfilter(b, den, x)


def shape(x: np.ndarray, presence_max: float, air_max: float) -> np.ndarray:
    x = signal.sosfilt(signal.butter(2, 30, "highpass", fs=SR, output="sos"), x)
    cutoff = 16000.0
    rolled = x
    while bands(rolled)[1] > air_max and cutoff > 2500:
        cutoff *= 0.9
        rolled = signal.sosfilt(signal.butter(4, cutoff, "lowpass", fs=SR, output="sos"), x)
    x = rolled
    depth = 0.0
    shaped = x
    while bands(shaped)[0] > presence_max and depth > -24:
        depth -= 1.0
        shaped = peaking(x, 3500.0, depth, 0.7)
    return shaped


def pinned(sources: Path, source: str, pitch: float) -> np.ndarray:
    path = sources / source
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if SOURCE_SHA256.get(source) != digest:
        sys.exit(f"{source}: sha256 {digest} is not the pinned {SOURCE_SHA256.get(source)}")
    return decode(path, pitch)


def fade_out(mix: np.ndarray) -> None:
    fade = int(len(mix) * 0.25)
    mix[len(mix) - fade:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, fade))


def write_wav(name: str, mix: np.ndarray, hz: int) -> None:
    mix *= 10 ** (-0.3 / 20) / np.abs(mix).max()
    pcm = np.round(mix * 32767).astype("<i2")
    with wave.open(str(AUDIO / f"{name}.wav"), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(hz)
        out.writeframes(pcm.tobytes())


def prepare(sources: Path) -> None:
    AUDIO.mkdir(parents=True, exist_ok=True)
    for name, parts, length, _lufs, presence_max, air_max in CLIPS:
        frames = int(round(length * SR))
        mix = np.zeros(frames)
        for source, start, gain, pitch in parts:
            x = pinned(sources, source, pitch)
            at = onset(x, int(start * SR))
            cut = x[at:at + frames]
            mix[:len(cut)] += gain * cut
        mix = shape(mix, presence_max, air_max)
        fade_out(mix)
        write_wav(name, mix, SR)
        presence, air = bands(mix)
        print(f"{name:15s} {length:5.2f}s 2-6k {presence * 100:4.1f}% >6k {air * 100:4.1f}%")
    for name, takes, length, _lufs, presence_max, air_max in TAKES:
        frames = int(round(length * SR))
        cuts = []
        for parts in takes:
            mix = np.zeros(frames)
            for source, start, gain, at, lowpass, decay in parts:
                x = pinned(sources, source, 1.0)
                begin = onset(x, int(start * SR))
                delay = int(round(at * SR))
                piece = x[begin:begin + frames - delay]
                if lowpass:
                    piece = signal.sosfilt(
                        signal.butter(2, lowpass, "lowpass", fs=SR, output="sos"), piece)
                if decay:
                    piece = piece * np.exp(-np.arange(len(piece)) / (decay * SR))
                mix[delay:delay + len(piece)] += gain * piece / np.abs(piece).max()
            mix = shape(mix, presence_max, air_max)
            fade_out(mix)
            cuts.append(mix * 10 ** ((-24 - momentary_max(mix)) / 20))
        write_wav(name, np.concatenate(
            [signal.resample_poly(c, 1, SR // FOLEY_HZ) for c in cuts]), FOLEY_HZ)
        shares = " ".join(f"{bands(c)[0] * 100:4.1f}/{bands(c)[1] * 100:3.1f}" for c in cuts)
        print(f"{name:15s} {len(takes)}x{length:4.2f}s 2-6k/>6k % {shares}")


def read_wav(path: Path) -> tuple[np.ndarray, int]:
    with wave.open(str(path), "rb") as src:
        hz = src.getframerate()
        assert src.getnchannels() == 1 and src.getsampwidth() == 2 and hz in (SR, FOLEY_HZ), \
            f"{path.name} must be 48 or 24 kHz mono PCM16"
        return np.frombuffer(src.readframes(src.getnframes()), dtype="<i2"), hz


def k_weight(x: np.ndarray) -> np.ndarray:
    shelf = signal.lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285],
                           [1.0, -1.69065929318241, 0.73248077421585], x)
    return signal.lfilter([1.0, -2.0, 1.0], [1.0, -1.99004745483398, 0.99007225036621], shelf)


def momentary_max(x: np.ndarray) -> float:
    # Centre-panned dry render: each channel carries half the sample (`add_panned`, pan 0).
    padded = np.concatenate([0.5 * x, np.zeros(24000)])
    energy = 2 * k_weight(padded) ** 2
    acc = np.concatenate([[0.0], np.cumsum(energy)])
    window = 19200
    loudest = (acc[window:] - acc[:-window]).max()
    return -0.691 + 10 * np.log10(max(loudest / window, 1e-30))


def true_peak(x: np.ndarray) -> float:
    return float(np.abs(signal.resample_poly(x, 4, 1)).max())


# Source recording, playback rate, chest resonance, decay and dry LUFS.
# Derived voices reuse the licensed cuts rather than shipping duplicate WAVs.
REPORTS = {
    "gun_rifle": ("gun_rifle", 1., 113, .095, -24),
    "gun_smg": ("gun_smg", 1., 146, .060, -26),
    "gun_lmg": ("gun_lmg", 1., 93, .123, -23.5),
    "gun_sniper": ("gun_sniper", 1., 84, .152, -22),
    "gun_shotgun": ("gun_shotgun", 1., 101, .112, -23),
    "gun_rocket": ("gun_rocket", 1., 82, .185, -21),
    "gun_dmr": ("gun_dmr", 1., 107, .125, -24),
    "gun_sidearm": ("gun_sidearm", 1., 158, .058, -26.5),
    "gun_carbine": ("gun_rifle", 1.16, 136, .068, -25),
    "gun_tank": ("gun_rocket", .79, 80, .230, -20.5),
    "gun_coax": ("gun_lmg", 1.11, 120, .077, -24),
    "gun_auto": ("gun_dmr", .84, 89, .146, -22.5),
}


def design(name: str, x: np.ndarray) -> np.ndarray:
    """Print the layers into the bank once. Keep the original cuts as immutable inputs."""
    rng = np.random.default_rng(int.from_bytes(name.encode(), "little"))
    t = np.arange(len(x)) / SR

    def env(start, decay, attack=.001):
        age = np.maximum(0, t - start)
        return (1 - np.exp(-age / attack)) * np.exp(-age / decay)

    def noise(lo, hi):
        sos = signal.butter(2, (lo, hi), btype="bandpass", fs=SR, output="sos")
        n = signal.sosfilt(sos, rng.normal(size=len(t)))
        return n / np.std(n)

    def tone(hz, drop=0):
        # Integrate an exponentially falling frequency, with no phase reset at the sustain.
        return np.sin(2 * np.pi * (hz * t + drop * .028 * (1 - np.exp(-t / .028))))

    # Work in the same reference loudness for all source recordings.
    x = x * 10 ** ((-24 - momentary_max(x)) / 20)
    if name in REPORTS:
        _, _, body, decay, _ = REPORTS[name]
        heavy = name in ("gun_rocket", "gun_tank", "gun_auto")
        x += .23 * tone(body, body * .65) * env(.001, decay * .48)
        x += .046 * noise(130, 650) * env(.025, decay, .008)
        x += (.19 if heavy else .072) * tone(body * .53, 26) * env(.012, decay, .009)
        # Bolt and return, then two quiet, inharmonic brass bounces.
        if name != "gun_rocket":
            x += noise(1100, 4800) * (.085 * env(0, .003) + .032 * env(.032, .006))
            if not heavy:
                at = min(.34, t[-1] * .64)
                x += (.018 * tone(2170) + .010 * tone(3447) + .008 * noise(900, 4100)) * (
                    env(at, .019) + .47 * env(at + .052, .012))
        else:
            x += .069 * noise(240, 1500) * env(.022, .16, .025)
    elif name.startswith("blast_"):
        body = {"blast_frag": 57, "blast_rocket": 49, "blast_heavy": 42}[name]
        x += .27 * tone(body, 59) * env(.002, .139, .005)
        x += .083 * noise(165, 1150) * env(.008, .076, .003)
        # Irregular showers of fragments, each with a softer secondary bounce.
        grit = noise(700, 4200)
        for at in rng.uniform(.099, t[-1] * .88, 34):
            x += (.021 * grit + .041 * tone(rng.uniform(185, 870))) * (
                env(at, .008) + .39 * env(at + rng.uniform(.015, .062), .006))
    else:
        raise ValueError(name)
    x *= .5 - .5 * np.cos(np.pi * np.minimum(1, (t[-1] - t) / .037))
    return np.rint(x * (31000 / np.max(np.abs(x)))).astype("<i2")


def bank() -> None:
    lines = ["// Generated by build_sfx_bank.py. Do not edit.",
             "//   Recordings and licences: assets/audio/CREDITS.md (all CC0)."]
    pcm = []
    table = []
    offset = 0
    targets = {name: (lufs, 1) for name, _, _, lufs, _, _ in CLIPS}
    targets.update({name: (lufs, len(takes)) for name, takes, _, lufs, _, _ in TAKES})
    targets.update({name: (row[-1], 1) for name, row in REPORTS.items()})
    for name, (lufs, takes) in targets.items():
        source, rate = REPORTS[name][:2] if name in REPORTS else (name, 1.)
        path = AUDIO / f"{source}.wav"
        samples, hz = read_wav(path)
        x = samples.astype(np.float64) / 32768.0
        if rate != 1.:
            x = signal.resample_poly(x, 100, round(rate * 100))
        if name in REPORTS or name.startswith("blast_"):
            samples = design(name, x)
            x = samples.astype(np.float64) / 32768.0
        frames = len(samples) // takes
        assert frames * takes == len(samples), f"{name}: {takes} takes must split evenly"
        cuts = [signal.resample_poly(x[i * frames:(i + 1) * frames], SR // hz, 1)
                for i in range(takes)]
        gain = 10 ** ((lufs - max(momentary_max(c) for c in cuts)) / 20)
        peak = 0.5 * gain * max(true_peak(c) for c in cuts)
        if peak > CEILING:
            sys.exit(f"{name}: the {lufs} LUFS gain puts the dry render at {peak:.3f} true peak")
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        lines.append(f"//   {name}: {takes}x{frames} frames from {source}.wav sha256:{digest}")
        table.append((name, offset, hz, frames, takes, gain))
        pcm.append(samples)
        offset += len(samples)
    raw = np.concatenate(pcm).astype("<i2").tobytes()
    packed = zlib.compress(raw, 9)
    lines.append(f"//   bank pcm16: raw={len(raw)} zlib={len(packed)} "
                 f"sha256:{hashlib.sha256(raw).hexdigest()}")
    lines.append("")
    lines.append("// One recorded clip: where its mono samples start in the bank, the rate they")
    lines.append("// were stored at, how many interchangeable takes of `frames` samples follow")
    lines.append("// back to back there, and the gain that puts each take's dry centre render")
    lines.append("// at its category loudness.")
    lines.append("pub type SfxClip: cross {")
    lines.append("    offset: u64,")
    lines.append("    hz: u64,")
    lines.append("    frames: u64,")
    lines.append("    takes: u64,")
    lines.append("    gain: f64,")
    lines.append("}")
    lines.append("")
    for name, start, hz, frames, takes, gain in table:
        lines.append(f"pub const CLIP_{name.upper()}: SfxClip = SfxClip(offset: {start}u64, "
                     f"hz: {hz}u64, frames: {frames}u64,")
        lines.append(f"    takes: {takes}u64, gain: {gain:.6f})")
        lines.append("")
    lines.append(f"pub const SFX_BANK_FRAMES: u64 = {offset}u64")
    lines.append("")
    lines.append("/// Decodes every clip into one buffer of f32 samples, read with `read_f32_le`.")
    lines.append("pub fn sfx_bank() -> Bytes {")
    lines.append(f'    let text = "{b64encode(packed).decode()}"')
    lines.append("    let mut compressed: Bytes = list.new()")
    lines.append("    assert(std.base64.decode(mut compressed, string.as_bytes(text)))")
    lines.append("    let mut pcm: Bytes = list.new()")
    lines.append(f"    if let Error(_) = std.flate.decode(mut pcm, Zlib, compressed, {len(raw)}u64) {{")
    lines.append('        fail("the embedded sfx bank must inflate")')
    lines.append("    }")
    lines.append("    let mut bank = alloc_zero_bytes(SFX_BANK_FRAMES * 4u64)")
    lines.append("    for i in 0u64 .. SFX_BANK_FRAMES {")
    lines.append("        let sample: i16 = list.word_le(pcm, i * 2u64)")
    lines.append("        let value: f32 = float.from_int(sample)")
    lines.append("        write_f32_le(mut bank, i, value / 32768.0f32)")
    lines.append("    }")
    lines.append("    bank")
    lines.append("}")
    OUT.write_text("\n".join(lines) + "\n")
    hirsel = os.environ.get("HIRSEL", "/workspace/code/ramshoot-toolchain/CURRENT/hirsel")
    subprocess.run([hirsel, "fmt", str(OUT)], check=True)
    print(f"{OUT.relative_to(ROOT)}: {len(table)} clips, {offset} frames, zlib {len(packed)} bytes")


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "prepare":
        prepare(Path(sys.argv[2]))
    elif len(sys.argv) == 2 and sys.argv[1] == "bank":
        bank()
    else:
        sys.exit(__doc__)
