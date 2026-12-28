# Reviewing canonical digest changes

The canonical law pins state, packet and combined SHA-256 digests and runs a
two-player snapshot fixture with hand-authored positions, velocities and health.
The fixture checks the stock client's decoded own state and enemy entity.

Before changing the digests, build this program from the previous pin and the
candidate with their selected Hirsel toolchains and locked dependencies.

```sh
"$HIRSEL" build determinism --locked --package-store .store --release -o target/determinism
target/determinism --decoded > target/canonical.txt
```

Compare the two captures with `diff -u`. The rows identify each authoritative
tick and player, packet and viewer, and decoded entity. Use the first changed
row to identify the behavior or format change that explains the new digests.
Record the expected deltas with the re-pin. If the rows match but a digest
changes, inspect the wire bytes or unprinted state fields until the difference
is explained.

Run the canonical law after updating the pins. Keep the allocation and datagram
bounds.

## Generic snapshots and crate contacts

Compared the locked release captures on x86-64 Linux against Ramshoot
`0ff216f1`, which reproduced all three previous digests.

* Netcode `fb6fb805` to `884ece28` changes the snapshot framing. Ramshoot now
  encodes each projected entity with a seven-bit change mask against an empty
  state or its acknowledged baseline. Tick 1, viewer 0, sequence 1 went from
  1,155 plaintext bytes and 45 entities to 1,177 bytes and 47 entities, adding
  IDs 140 and 240. All 1,920 packets kept the same viewer, sequence and duel
  count with zero NACKs. Common decoded entity fields matched through tick 22.
* Physics `bc6d9ef2` to `80fee258` changes capsule contact with box faces and
  includes contact revisions, retained pairs and resting supports in the world
  hash. The first changed player row was tick 23, player 29, where contact
  with crate 6 changed Z velocity from 33 to 32 cm/s. Raising just that crate
  out of reach in both builds made the player’s trace match through tick 28.
  The first hit difference followed at tick 60, the first death difference at
  tick 74 and the first RNG difference at tick 75.

Over 120 ticks the old and new totals were 5,516 and 5,525 shots, 489 and 479
hits, 85 and 89 carves, and 1,493 and 1,529 removed voxels. Both runs peaked at
1,200 wire bytes with zero allocation failures.
