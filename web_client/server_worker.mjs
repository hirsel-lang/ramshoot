// Dedicated Web Worker driving the Ramshoot MatchCore Wasm32 compute module via compute-worker.
import { openComputeWorker, clockEpoch } from './compute-worker.mjs';
import { load } from './server_sdk/index.js';

const LIMITS = Object.freeze({ bytes: 240_000_000n, steps: 20_000_000_000n });
const LOCAL_PEER = Object.freeze({ ip: { tag: 'V4', values: [127, 0, 0, 1] }, port: 41090 });
const MAX_CATCHUP_TICKS = 4;
const STALL_SNAP_MS = 250;

function unwrap(outcome, label) {
  if (outcome.tag === 'Returned') return outcome.value;
  throw new Error(`${label} failed: ${JSON.stringify(outcome, (_, v) => typeof v === 'bigint' ? v.toString() : v)}`);
}

function msToNs(ms) {
  return BigInt(Math.max(0, Math.round(ms * 1e6)));
}

function readU64Be(bytes, offset) {
  const dv = new DataView(bytes.buffer, bytes.byteOffset + offset, 8);
  return dv.getBigUint64(0, false);
}

let workerHandle = null;
let serverMachine = null;
let metrics = {
  ticks: 0,
  tickTotalMs: 0,
  tickMaxMs: 0,
  snapshotsSent: 0,
  inputsIngested: 0,
  packetsDropped: 0,
  lastTick: 0,
  activePlayers: 0,
};

function emitPackets(packets) {
  if (!packets?.length) return;
  const out = [];
  const transfer = [];
  for (const pkt of packets) {
    const copy = new Uint8Array(pkt.data);
    out.push(copy);
    transfer.push(copy.buffer);
  }
  metrics.snapshotsSent += out.length;
  self.postMessage({ type: 'packets', packets: out }, transfer);
}

self.onmessage = async (event) => {
  const msg = event.data;
  try {
    if (msg.type === 'init') {
      if (workerHandle) {
        workerHandle.close();
        workerHandle = null;
      }
      const tickHz = msg.tickHz ?? 60;
      const tickPeriodMs = 1000 / tickHz;
      const bots = msg.bots ?? 8;
      const seed = BigInt(msg.seed ?? '0x52414d53484f4f54');
      const matchId = BigInt(msg.matchId ?? 1);
      const desiredTeam = msg.desiredTeam ?? 0;
      const desiredClass = msg.desiredClass ?? 0;
      const playerName = msg.playerName ?? 'BrowserPilot';

      const binding = await load(await fetch(new URL('./server_sdk/compute.wasm', import.meta.url)));
      let nextTickMs = 0;
      let fowCounter = 0;
      let admission = null;
      let initialStatus = null;

      const opened = openComputeWorker({
        ingressCapacity: 128,
        maxPacketBytes: 1536,
        entropyBytes: 64,
        open(start, entropy) {
          const startNs = msToNs(start.monotonicMs);
          const cfg = {
            match_id: matchId,
            seed,
            zone: 'browser-solo',
            tick_hz: tickHz,
            shards: 1n,
            bind_addr: { ip: { tag: 'V4', values: [127, 0, 0, 1] }, port: 0 },
            udp_buffer_bytes: 2_097_152,
            cookie_k0: readU64Be(entropy, 0),
            cookie_k1: readU64Be(entropy, 8),
            ticket_key: new Uint8Array(entropy.subarray(16, 48)),
            enable_fow: true,
            max_slots_per_source: 8,
            friendly_fire: { tag: 'FriendlyOff' },
          };
          const out = binding.open.modules.server.entries.match_core_open(cfg, startNs, LIMITS);
          if (out.tag !== 'Returned') return out;
          const machine = out.value;
          serverMachine = machine;
          const step = machine.step.modules.server.entries;
          if (bots > 0) {
            const ok = unwrap(step.match_core_fill_bots(bots, LIMITS), 'match_core_fill_bots');
            if (!ok) throw new Error(`match_core_fill_bots(${bots}) returned false`);
          }
          const clientNonce = readU64Be(entropy, 48);
          admission = unwrap(
            step.match_core_admit_local(LOCAL_PEER, clientNonce, desiredTeam, desiredClass, playerName, startNs, LIMITS),
            'match_core_admit_local',
          );
          if (!admission.accepted) {
            throw new Error(`match_core_admit_local rejected (${admission.reject_reason})`);
          }
          initialStatus = unwrap(
            machine.view.modules.server.entries.match_core_status(LIMITS),
            'match_core_status',
          );
          nextTickMs = start.monotonicMs;
          return out;
        },
        step(machine, wake) {
          const stepApi = machine.step.modules.server.entries;
          const nowNs = msToNs(wake.monotonicMs);
          for (const pkt of wake.packets) {
            const replies = unwrap(
              stepApi.match_core_ingest_plain(LOCAL_PEER, pkt, nowNs, LIMITS),
              'match_core_ingest_plain',
            );
            metrics.inputsIngested++;
            emitPackets(replies);
          }
          if (wake.lateByMs === undefined) {
            return wake.deadlineMs;
          }
          if (wake.monotonicMs - nextTickMs > STALL_SNAP_MS) {
            nextTickMs = wake.monotonicMs;
          }
          let ran = 0;
          while (nextTickMs <= wake.monotonicMs + 0.25 && ran < MAX_CATCHUP_TICKS) {
            const t0 = performance.now();
            const tickNs = msToNs(nextTickMs);
            const res = unwrap(stepApi.match_core_step_tick(tickNs, LIMITS), 'match_core_step_tick');
            fowCounter++;
            if ((fowCounter & 1) === 0) {
              unwrap(stepApi.match_core_step_fow(BigInt(Math.floor(nextTickMs)), LIMITS), 'match_core_step_fow');
            }
            const dt = performance.now() - t0;
            metrics.ticks++;
            metrics.tickTotalMs += dt;
            if (dt > metrics.tickMaxMs) metrics.tickMaxMs = dt;
            metrics.lastTick = res.report.server_tick;
            metrics.activePlayers = res.report.active_players;
            emitPackets(res.packets);
            nextTickMs += tickPeriodMs;
            ran++;
          }
          return nextTickMs;
        },
        shutdown() {
          serverMachine = null;
        },
      });

      workerHandle = unwrap(opened, 'openComputeWorker');
      self.postMessage({
        type: 'ready',
        admission: {
          match_epoch: admission.match_epoch.toString(),
          tick_hz: admission.tick_hz,
          life_sequence: admission.life_sequence,
          client_id: admission.client_id,
          conn_id: admission.conn_id,
          server_tick: admission.server_tick,
          map_seed: admission.map_seed.toString(),
          team: admission.team,
          class_id: admission.class_id,
        },
        status: initialStatus,
        workerEpoch: clockEpoch('ramshoot-match'),
      });
    } else if (msg.type === 'packet') {
      if (workerHandle) {
        const st = workerHandle.receive(msg.data instanceof Uint8Array ? msg.data : new Uint8Array(msg.data));
        if (st !== 'accepted') metrics.packetsDropped++;
      }
    } else if (msg.type === 'suspend') {
      workerHandle?.suspend();
    } else if (msg.type === 'resume') {
      workerHandle?.resume();
    } else if (msg.type === 'stats') {
      let status = null;
      if (serverMachine && !serverMachine.retired) {
        status = unwrap(serverMachine.view.modules.server.entries.match_core_status(LIMITS), 'match_core_status');
      }
      self.postMessage({
        type: 'stats',
        id: msg.id,
        metrics: {
          ...metrics,
          avgTickMs: metrics.ticks > 0 ? metrics.tickTotalMs / metrics.ticks : 0,
        },
        status,
      });
    } else if (msg.type === 'close') {
      workerHandle?.close();
      workerHandle = null;
      serverMachine = null;
      self.postMessage({ type: 'closed' });
    }
  } catch (err) {
    self.postMessage({ type: 'error', message: String(err && err.stack || err) });
  }
};
