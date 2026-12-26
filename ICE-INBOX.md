# Ramshoot ice handoff

Development and automatic release work is paused after the `v0.11.1-alpha`
desktop release was promoted as GitHub Latest and the matching public server
was updated successfully.

- Release commit `d35b89b13f1f288e0071c06499337a44961343e2`
- Release tag `v0.11.1-alpha`
- Linux archive SHA-256 `c1d1e1a6e1f774d6470f913af48218594f90b9a4bc032edc38ea0e1b3f108203`
- macOS archive SHA-256 `e66e1c062af3c150dc030e48760aed364cc2e2a448909da4b56be427a03914c8`
- macOS disk image SHA-256 `5b3bac97f626f2c12c9a41486f5cf9e6673e0b0d9a8447673fbb0a10ad00c9a0`
- Public machine `hirsel-ramshoot` is serving Knock Pass Last Call in Amsterdam
  at 120 Hz with 12 bot seats and is healthy at `/readyz`.

Resume only on an explicit request. Preserve the Wayland-safe release helper
and its pinned patch, and avoid starting another release or changing the public
server while this file is the active handoff.
