# Ramshoot score

The desktop opens on `Lobby(Servers)`. The first scene selects `LobbyMusic` →
`MusicChillLobby` → **slot 6, Last Ferry**. The output task waits for that
scene before starting playback. Slot 0 is the music bus default.

## Rebuild Last Ferry

Run from the checkout root with Hirsel. This standalone package uses
`hirsel.ai/opus` 0.1.0 to encode and decode in pure Hirsel.

```sh
mkdir -p target
hirsel build tools/score --workspace-root tools/score --locked --release -o target/score
target/score assets/music.rsopus 6 tools/score/Last-Ferry.wav 24 41680 24 -17 assets/music.rsopus
```

To audition a cut before replacing the shipped pack, write to `target`
and request the decoded loop. Play `target/title.rsopus.wav` on repeat to
hear the join. The preview contains one cycle at stem level, including
the 20 ms overlap. It omits the pre-roll, guard tail and game volume controls.

```sh
target/score assets/music.rsopus 6 tools/score/Last-Ferry.wav 24 41680 24 -17 target/title.rsopus --preview
```

The sole new master is the original OpenAI Sound PCM WAV,
SHA-256 `906af1da41558f1ba65e088b90623131b690f60578bbc5933f732e3da0faa847`.
Only `assets/music.rsopus` ships. The existing pack supplies every other
track. Rebuilding always takes slot 6 from the WAV, so repeated edits avoid
lossy transcoding. The original slot 6 is available in the pack at
`702bd2c`.

## Replace a loop

```text
score BASE.rsopus SLOT SOURCE.wav START_MS SPAN_MS BLEND_MS LUFS OUT.rsopus [--preview]
```

| Slot | Use |
| --- | --- |
| 0 | Menu Works |
| 1 | Deploy and loss excerpts |
| 2 | Capture excerpt |
| 3 | Overtime excerpt |
| 4, 5 | Victory and defeat stingers, always preserved |
| 6 | Title and lobby |
| 7 | Deploy overview |
| 8 | Post-match and draw excerpt |

- Use a 48 kHz stereo signed PCM16 RIFF/WAVE file up to 64 MiB. All paths
  are relative to the working directory. Supply whole numbers.
- `START_MS` locates the first frame heard. `SPAN_MS` selects the phrase
  duration. The tool fits it to the pack's loop using a 32-tap windowed
  sinc resampler. Speed and pitch change together. Use 41200 for the
  current grid at original speed.
- `BLEND_MS` takes the audio immediately before the start and fades it into
  the final part of the phrase. Allow at least 20 ms, no more than the start
  offset and less than the span. Last Ferry starts in the quiet pickup at
  24 ms. Its 41.68 s phrase plays about 1.17% faster across 20 bars.
- `LUFS` targets ungated BS.1770 K-weighted stereo loudness from −40 to −6.
  Peak headroom can reduce the gain. The tool reports the decoded level,
  sample peak and largest step at the two edges of the loop transition.
- `--preview` writes a 48 kHz stereo PCM16 WAV next to the output, appending
  `.wav` to its name. The preview limit is 32 MiB.

The encoder uses the Audio profile at 64 kbit/s stereo. Each 20 ms packet
holds 960 left/right f32 pairs in 160 encoded bytes. The circular read
starts 120 samples per channel ahead to compensate for codec delay.

The encoder feeds the preceding audio into the pre-roll and wraps the
opening through the guard bar. The mixer warms its second decoder with two
packets and crossfades for 20 ms. Both copies of that first packet have the
same signal, so the tool divides it by the sum of the two fade gains to
avoid a level bump.

The output directory must exist. In-place replacement is atomic. Before
writing, the tool checks the RSOP grid, the 4,000,000-byte exclusive limit,
all untouched packets and track metadata, and the decoded loop including
the guard and overlap. Packet offsets are recomputed for the new lengths.
