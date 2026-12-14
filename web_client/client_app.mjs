// Thin Ramshoot Browser Client Shell over hgfx_webgpu.js + BrowserClient Wasm32 + MatchCore Worker.
// Contains zero duplicated simulation, physics, netcode, meshing, or shader logic.

import * as hgfx from './hgfx_webgpu.js';
import { load as loadClientSdk } from './client_sdk/index.js';
import { domCodeToEvdev, domButtonToBindCode, BIND_MOUSE } from './input_map.mjs';
import { createWebAudio } from './web_audio.mjs';
import { openOnlineMatch } from './online_match.mjs';
import {
  createHgfxContext,
  isWebGpuUnavailableError,
  requestWebGpuAdapter,
} from './webgpu_init.mjs';

const LIMITS = Object.freeze({ bytes: 240_000_000n, steps: 20_000_000_000n });
const STORAGE_UPLOAD = hgfx.USAGE_STORAGE | hgfx.USAGE_HOST_RING;
const INDEX_UPLOAD = hgfx.USAGE_INDEX | hgfx.USAGE_HOST_RING;

// Buffer capacities matching client_app/gpu_bridge.hirsel 1:1.
const DEFAULT_PAGE_CAPACITY = 2048;
const PAGE_BYTES = 4096;
const BLOCK_DESC_CAP_BLOCKS = 8192;
const BLOCK_DESC_BYTES = 48;
const DRAW_INDIRECT_ARGS_BYTES = 20;
const CULL_UBO_BYTES = 128;
const CAMERA_UBO_BYTES = 256;
const MAX_RIG_ACTOR_BYTES = 605 * 96;
const MAX_RIG_POSE_BYTES = 4177 * 48;
const FX_SLOTS = 2048;
const MAX_SDF_DECALS = 16;
const SDF_DECAL_BYTES = 80;
const HUD_QUAD_CAP = 24576;
const GLASS_DRAW_CAP = 4096;
const GLASS_RECORD_BYTES = 16;
const OCC_L0_BYTES = 524288;
const ROOF_HEIGHTS_BYTES = 65536;
const MATERIAL_LUT_BYTES = 256;
const STENCIL_ATLAS_WIDTH = 1024;
const STENCIL_ATLAS_HEIGHT = 256;
const TYPE_ATLAS_WIDTH = 1024;
const TYPE_ATLAS_HEIGHT = 436;

function unwrap(outcome, label) {
  if (outcome.tag === 'Returned') return outcome.value;
  throw new Error(`${label} failed: ${JSON.stringify(outcome, (_, v) => typeof v === 'bigint' ? v.toString() : v)}`);
}

function checkOk(rc, ctx, label) {
  if (rc !== hgfx.OK) {
    throw new Error(`${label} returned ${rc}: ${ctx.lastError}`);
  }
}

function mustHandle(h, ctx, label) {
  if (!h) throw new Error(`${label} failed: ${ctx.lastError}`);
  return h;
}

function msToNs(ms) {
  return BigInt(Math.max(0, Math.round(ms * 1e6)));
}

async function fetchShaderLibrary() {
  const manifestResp = await fetch('./shaders/manifest.json');
  if (!manifestResp.ok) throw new Error(`Failed to fetch shaders/manifest.json (${manifestResp.status})`);
  const manifest = await manifestResp.json();
  const files = [...new Set(Object.values(manifest.entries).map(r => r.file))];
  const texts = await Promise.all(files.map(async file => {
    const r = await fetch(`./shaders/${file}`);
    if (!r.ok) throw new Error(`Failed to fetch shaders/${file} (${r.status})`);
    return [file, await r.text()];
  }));
  return { manifest, sources: Object.fromEntries(texts) };
}

async function createAllPipelines(ctx, colorFmt, samples) {
  const depthFlags = hgfx.PSO_DEPTH_TEST | hgfx.PSO_DEPTH_WRITE | hgfx.PSO_REVERSE_Z;
  const blendDepthFlags = hgfx.PSO_DEPTH_TEST | hgfx.PSO_REVERSE_Z | hgfx.PSO_BLEND_ENABLE;
  const sunFlags = hgfx.PSO_DEPTH_TEST | hgfx.PSO_DEPTH_WRITE;

  const gp = async (vs, fs, color, depth, samp, flags, pushBytes) =>
    mustHandle(
      await ctx.createGraphicsPipeline(vs, fs, [0, color, depth, samp, flags, pushBytes, 0, 0]),
      ctx,
      `createGraphicsPipeline(${vs}+${fs})`,
    );

  return {
    voxelCull: mustHandle(await ctx.createComputePipeline('cs_voxel_cull', [], 32), ctx, 'createComputePipeline(cs_voxel_cull)'),
    voxelSun: await gp('vs_voxel_sun', 'fs_sun_depth', hgfx.FORMAT_R32_FLOAT, hgfx.FORMAT_D32_FLOAT, 1, sunFlags, 32),
    meshSun: await gp('vs_mesh_sun', 'fs_sun_depth', hgfx.FORMAT_R32_FLOAT, hgfx.FORMAT_D32_FLOAT, 1, sunFlags, 32),
    voxelOpaque: await gp('vs_voxel_main', 'fs_voxel_main', colorFmt, hgfx.FORMAT_D32_FLOAT, samples, depthFlags, 32),
    meshes: await gp('vs_mesh_main', 'fs_mesh_main', colorFmt, hgfx.FORMAT_D32_FLOAT, samples, depthFlags, 32),
    sky: await gp('vs_sky', 'fs_sky', colorFmt, hgfx.FORMAT_D32_FLOAT, samples, 0, 32),
    clouds: await gp('vs_clouds', 'fs_clouds', colorFmt, hgfx.FORMAT_D32_FLOAT, samples, depthFlags, 32),
    water: await gp('vs_water', 'fs_water', colorFmt, hgfx.FORMAT_D32_FLOAT, samples, depthFlags, 32),
    fxSolid: await gp('vs_fx', 'fs_fx', colorFmt, hgfx.FORMAT_D32_FLOAT, samples, depthFlags, 32),
    fxAlpha: await gp('vs_fx', 'fs_fx', colorFmt, hgfx.FORMAT_D32_FLOAT, samples, blendDepthFlags, 32),
    glass: await gp('vs_glass', 'fs_glass', colorFmt, hgfx.FORMAT_D32_FLOAT, samples, blendDepthFlags, 32),
    post: await gp('vs_post', 'fs_post', colorFmt, 0, 1, 0, 32),
    ui: await gp('vs_ui', 'fs_ui_srgb', colorFmt, 0, 1, hgfx.PSO_BLEND_ENABLE, 20),
  };
}

function createTargets(ctx, width, height, colorFmt, samples) {
  const w = Math.max(1, width >>> 0);
  const h = Math.max(1, height >>> 0);
  const msaaFlag = samples === 4 ? hgfx.TEX_MSAA_4X : 0;
  const color = msaaFlag
    ? mustHandle(ctx.createTexture([w, h, 1, 1, colorFmt, hgfx.TEX_RT | hgfx.TEX_MEMORYLESS | msaaFlag, samples]), ctx, 'msaa_color')
    : null;
  const depth = mustHandle(
    ctx.createTexture([w, h, 1, 1, hgfx.FORMAT_D32_FLOAT, hgfx.TEX_DEPTH | hgfx.TEX_MEMORYLESS | msaaFlag, samples]),
    ctx,
    'msaa_depth',
  );
  const scene = mustHandle(
    ctx.createTexture([w, h, 1, 1, colorFmt, hgfx.TEX_RT | hgfx.TEX_SAMPLED, 1]),
    ctx,
    'scene',
  );
  return { color, depth, scene, width: w, height: h };
}

function destroyTargets(targets) {
  if (!targets) return;
  targets.color?.destroy();
  targets.depth?.destroy();
  targets.scene?.destroy();
}

function buildResourceIds(psos, shared, frame, targets) {
  return {
    quad_pool_buf_id: shared.quadPool.id,
    blocks_buf_id: frame.blocks.id,
    visible_buf_id: frame.visible.id,
    indirect_buf_id: frame.indirect.id,
    cull_ubo_buf_id: frame.cull.id,
    camera_ubo_buf_id: frame.camera.id,
    camera_ubo_offset: 0,
    quad_index_buf_id: shared.quadIndex.id,
    mesh_vertex_buf_id: shared.meshVertex.id,
    light_buf_id: frame.lights.id,
    fx_buf_id: frame.fxRecords.id,
    fx_indices_id: frame.fxIndices.id,
    fx_contacts_id: frame.fxContacts.id,
    pso_fx_solid: psos.fxSolid.id,
    pso_fx_alpha: psos.fxAlpha.id,
    pose_buf_id: frame.poses.id,
    instance_buf_id: frame.instances.id,
    mesh_index_buf_id: shared.meshIndex.id,
    material_lut_buf_id: shared.palette.id,
    decal_buf_id: frame.decals.id,
    ui_vertex_buf_id: frame.uiVertex.id,
    ui_index_buf_id: frame.uiIndex.id,
    msaa_color_tex_id: targets.color ? targets.color.id : hgfx.TEX_ID_NONE,
    msaa_depth_tex_id: targets.depth.id,
    output_tex_id: hgfx.TEX_ID_SWAPCHAIN,
    scene_tex_id: targets.scene.id,
    sdf_decal_atlas_tex_id: shared.decalAtlas.id,
    ui_font_tex_id: shared.font.id,
    ui_solid_tex_id: shared.solid.id,
    linear_sampler_id: 0,
    nearest_sampler_id: 0,
    pso_voxel_cull: psos.voxelCull.id,
    pso_voxel_opaque: psos.voxelOpaque.id,
    pso_instanced_mesh: psos.meshes.id,
    frame_buf_id: frame.frame.id,
    sun_blocks_buf_id: frame.sunBlocks.id,
    occupancy_buf_id: shared.occupancy.id,
    roof_buf_id: shared.roof.id,
    sign_masks_buf_id: shared.signMasks.id,
    clouds_buf_id: shared.clouds.id,
    shadow_tex_id: frame.shadow.id,
    shadow_depth_id: frame.shadowDepth.id,
    pso_voxel_sun: psos.voxelSun.id,
    pso_mesh_sun: psos.meshSun.id,
    pso_sky: psos.sky.id,
    pso_clouds: psos.clouds.id,
    pso_water: psos.water.id,
    pso_ui_im: psos.ui.id,
    pso_glass: psos.glass.id,
    glass_buf_id: frame.glass.id,
    pso_post: psos.post.id,
  };
}

export function createRamshootBrowserApp({
  canvas,
  onStatus = () => {},
  onWebGpuUnavailable = null,
  onEnd = () => {},
}) {
  const audio = createWebAudio();
  const errors = [];
  let ctx = null;
  let worker = null;
  let online = null;
  let clientMachine = null;
  let psos = null;
  let shared = null;
  let frame = null;
  let targets = null;
  let video = { samples: 4, shadow_px: 2048, scale_pct: 100, brightness: 1.0 };
  let colorFmt = hgfx.FORMAT_BGRA8_SRGB;

  let running = false;
  let rafId = 0;
  let activeFrame;
  let sessionTimer = 0;
  let attempt;
  let stopping;
  let nextGeneration = 0;
  let lastSnapshotAt = 0;
  let syntheticLock = null;
  let inboundPackets = [];
  let pendingKeys = [];
  let pendingButtons = [];
  let pendingDxFp16 = 0n;
  let pendingDyFp16 = 0n;
  let prevButtonsMask = 0;
  let pendingCapture = null;
  let readbackCanvas = null;
  let readbackCtx = null;
  let workerStatsReqId = 0;
  const workerStatsPending = new Map();

  const initialState = () => ({
    framesRendered: 0,
    snapshotsIngested: 0,
    inputsEmitted: 0,
    pageUploadsTotal: 0,
    occUploadsTotal: 0,
    roofUploadsTotal: 0,
    audioEventsTotal: 0,
    lastCamera: null,
    lastHud: null,
    lastCmdBytes: 0,
    lastFrameMs: 0,
    frameTotalMs: 0,
    admission: null,
    deadSinceMs: null,
  });
  let state = initialState();

  // game_rules.LIFE_DEAD; the deploy map follows the death camera's look at the killer.
  const LIFE_DEAD = 2;
  const DEATH_CAMERA_MS = 2500;

  // The audio scene for this frame, as desktop: the deploy map (dead past the death camera)
  // silences the battlefield, a released pointer (the pause menu) ducks it, play is full.
  function audioScene(lifeState, nowMs) {
    if (lifeState === LIFE_DEAD) {
      state.deadSinceMs ??= nowMs;
      if (nowMs - state.deadSinceMs >= DEATH_CAMERA_MS) return 'deploy';
    } else {
      state.deadSinceMs = null;
    }
    return isLocked() ? 'match' : 'paused';
  }

  function recordError(err) {
    const msg = String(err && err.stack || err);
    errors.push(msg);
    if (isWebGpuUnavailableError(err) && onWebGpuUnavailable) {
      onWebGpuUnavailable(err);
    } else {
      onStatus(err.message || String(err), true);
    }
  }

  function failMatch(err) {
    if (!attempt || attempt.controller.signal.aborted) return;
    recordError(err);
    stop().then(onEnd);
  }

  function isLocked() {
    if (syntheticLock !== null) return syntheticLock;
    return document.pointerLockElement === canvas;
  }

  function attachDomListeners() {
    const editable = (t) => t && (t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName));

    const onKeyDown = (e) => {
      if (e.repeat || editable(e.target)) return;
      const evdev = domCodeToEvdev(e.code);
      if (!evdev) return;
      if (isLocked() && (e.code === 'Tab' || e.code === 'Space')) e.preventDefault();
      pendingKeys.push({ key: evdev, down: true });
    };
    const onKeyUp = (e) => {
      if (editable(e.target)) return;
      const evdev = domCodeToEvdev(e.code);
      if (!evdev) return;
      pendingKeys.push({ key: evdev, down: false });
    };
    const onPointerMove = (e) => {
      if (!isLocked()) return;
      const list = e.getCoalescedEvents?.() ?? [];
      for (const c of (list.length ? list : [e])) {
        if (c.movementX || c.movementY) {
          pendingDxFp16 += BigInt(Math.round(c.movementX * 65536));
          pendingDyFp16 += BigInt(Math.round(c.movementY * 65536));
        }
      }
      syncButtons(e.buttons, e.timeStamp);
    };
    const onPointerDown = (e) => {
      audio.unlock();
      if (document.pointerLockElement !== canvas && syntheticLock === null) {
        ctx?.setCursorLocked(true);
      }
      syncButtons(e.buttons, e.timeStamp);
    };
    const onPointerUp = (e) => syncButtons(e.buttons, e.timeStamp);
    const onContextMenu = (e) => e.preventDefault();
    const onVisibility = () => {
      audio.setHidden(document.visibilityState === 'hidden');
      if (!worker) return;
      if (document.visibilityState === 'hidden') {
        worker.postMessage({ type: 'suspend' });
      } else {
        worker.postMessage({ type: 'resume' });
      }
    };
    const onPageHide = () => {
      audio.setHidden(true);
      worker?.postMessage({ type: 'suspend' });
    };
    const onBlur = () => {
      prevButtonsMask = 0;
    };

    function syncButtons(mask, timeStampMs) {
      const changed = (mask ^ prevButtonsMask) & 0xFF;
      if (!changed) return;
      const tNs = msToNs(timeStampMs);
      for (let i = 0; i < 8; i++) {
        if (!(changed & (1 << i))) continue;
        const down = ((mask >> i) & 1) !== 0;
        pendingButtons.push({ code: BIND_MOUSE + i, down, host_time_ns: { tag: 'Some', value: tNs } });
      }
      prevButtonsMask = mask & 0xFF;
    }

    document.addEventListener('keydown', onKeyDown);
    document.addEventListener('keyup', onKeyUp);
    canvas.addEventListener('pointermove', onPointerMove);
    canvas.addEventListener('pointerdown', onPointerDown);
    window.addEventListener('pointerup', onPointerUp);
    canvas.addEventListener('contextmenu', onContextMenu);
    document.addEventListener('visibilitychange', onVisibility);
    window.addEventListener('pagehide', onPageHide);
    window.addEventListener('blur', onBlur);

    return () => {
      document.removeEventListener('keydown', onKeyDown);
      document.removeEventListener('keyup', onKeyUp);
      canvas.removeEventListener('pointermove', onPointerMove);
      canvas.removeEventListener('pointerdown', onPointerDown);
      window.removeEventListener('pointerup', onPointerUp);
      canvas.removeEventListener('contextmenu', onContextMenu);
      document.removeEventListener('visibilitychange', onVisibility);
      window.removeEventListener('pagehide', onPageHide);
      window.removeEventListener('blur', onBlur);
    };
  }

  let detachDom = null;

  async function rebuildTargetsForResize() {
    checkOk(await ctx.waitIdle(), ctx, 'waitIdle(resize)');
    destroyTargets(targets);
    targets = createTargets(ctx, ctx.width, ctx.height, colorFmt, video.samples);
    const resIds = buildResourceIds(psos, shared, frame, targets);
    unwrap(
      clientMachine.step.modules.client_render.entries.browser_client_set_resources(resIds, video, LIMITS),
      'browser_client_set_resources',
    );
  }

  function uploadNonEmpty(buf, off, bytes, label) {
    if (!bytes || bytes.length === 0) return;
    checkOk(ctx.uploadU8(buf, off, bytes), ctx, label);
  }

  function drainPendingInputs() {
    const keys = pendingKeys;
    pendingKeys = [];
    const buttons = pendingButtons;
    pendingButtons = [];
    const dx = pendingDxFp16;
    const dy = pendingDyFp16;
    pendingDxFp16 = 0n;
    pendingDyFp16 = 0n;
    const inbound = online ? online.receive() : inboundPackets;
    inboundPackets = [];
    return { keys, buttons, dx, dy, inbound };
  }

  function acceptSessionOutput(out) {
    for (const pkt of out.outbound_packets) {
      if (online) {
        online.send(pkt);
      } else {
        const copy = new Uint8Array(pkt);
        worker?.postMessage({ type: 'packet', data: copy }, [copy.buffer]);
      }
    }
    if (out.snapshots_ingested > 0n) lastSnapshotAt = performance.now();
    state.snapshotsIngested += Number(out.snapshots_ingested);
    state.inputsEmitted += Number(out.inputs_emitted);
  }

  function stepSessionOnly() {
    if (!running || !clientMachine || clientMachine.retired) return;
    try {
      const { keys, buttons, dx, dy, inbound } = drainPendingInputs();
      const out = unwrap(
        clientMachine.step.modules.client_render.entries.browser_client_step_session(
          {
            now_ns: msToNs(performance.now()),
            locked: isLocked(),
            settings_bytes: { tag: 'None' },
            key_events: keys,
            button_events: buttons,
            pointer_dx_fp16: dx,
            pointer_dy_fp16: dy,
            inbound_packets: inbound,
            loadout_request_bytes: { tag: 'None' },
          },
          LIMITS,
        ),
        'browser_client_step_session',
      );
      if (out.error.tag === 'Some') {
        throw new Error(`BrowserClient session error: ${out.error.value}`);
      }
      acceptSessionOutput(out);
      if (online && performance.now() - lastSnapshotAt > 5000) {
        throw new Error('The match stopped sending snapshots. Choose Online Play to rejoin.');
      }
      audio.setScene(audioScene(state.lastHud?.life_state, performance.now()));
      if (out.audio_events.length > 0) {
        state.audioEventsTotal += out.audio_events.length;
        audio.playEvents(out.audio_events, state.lastCamera);
      }
    } catch (err) {
      failMatch(err);
    }
  }

  async function tickFrame() {
    if (!running || !ctx || !clientMachine) return;
    const t0 = performance.now();
    try {
      const timing = new Float64Array(7);
      let beginRc = ctx.tryFrameBegin(timing);
      if (beginRc === hgfx.STATUS_RECREATE) {
        beginRc = await ctx.frameBegin(timing);
        if (!running) return;
      }
      if (beginRc === hgfx.STATUS_RESIZED) {
        await rebuildTargetsForResize();
        if (!running) return;
        beginRc = await ctx.frameBegin(timing);
        if (!running) return;
      }
      if (beginRc === hgfx.STATUS_OCCLUDED || beginRc === hgfx.STATUS_BUSY) {
        if (running) scheduleFrame();
        return;
      }
      checkOk(beginRc, ctx, 'frameBegin');

      const { keys, buttons, dx, dy, inbound } = drainPendingInputs();

      const nowNs = msToNs(performance.now());
      const stepApi = clientMachine.step.modules.client_render.entries;
      const out = unwrap(
        stepApi.browser_client_step_frame(
          {
            now_ns: nowNs,
            viewport_w: Math.max(1, Math.min(65535, targets.width)),
            viewport_h: Math.max(1, Math.min(65535, targets.height)),
            locked: isLocked(),
            settings_bytes: { tag: 'None' },
            key_events: keys,
            button_events: buttons,
            pointer_dx_fp16: dx,
            pointer_dy_fp16: dy,
            inbound_packets: inbound,
            loadout_request_bytes: { tag: 'None' },
          },
          LIMITS,
        ),
        'browser_client_step_frame',
      );
      if (out.error.tag === 'Some') {
        throw new Error(`BrowserClient frame error: ${out.error.value}`);
      }

      // Forward outbound client input/loadout packets to the MatchCore worker.
      acceptSessionOutput(out);

      // Upload voxel chunk pages, occupancy, and roof tiles emitted in this compute frame.
      for (const u of out.page_uploads) {
        uploadNonEmpty(shared.quadPool, Number(u.dst_byte_offset), u.data, 'upload(quad_pool)');
        state.pageUploadsTotal++;
      }
      for (const u of out.occ_uploads) {
        uploadNonEmpty(shared.occupancy, Number(u.dst_byte_offset), u.data, 'upload(occupancy)');
        state.occUploadsTotal++;
      }
      for (const u of out.roof_uploads) {
        uploadNonEmpty(shared.roof, Number(u.dst_byte_offset), u.data, 'upload(roof)');
        state.roofUploadsTotal++;
      }

      // Upload per-frame uniforms, scene geometry instances, decals, and HUD draw lists.
      uploadNonEmpty(frame.frame, 0, out.frame_bytes, 'upload(frame)');
      uploadNonEmpty(frame.sunBlocks, 0, out.sun_blocks_bytes, 'upload(sun_blocks)');
      uploadNonEmpty(frame.blocks, 0, out.block_desc_bytes, 'upload(blocks)');
      uploadNonEmpty(frame.cull, 0, out.cull_ubo_bytes, 'upload(cull)');
      uploadNonEmpty(frame.instances, 0, out.rig_instance_bytes, 'upload(instances)');
      uploadNonEmpty(frame.poses, 0, out.rig_pose_bytes, 'upload(poses)');
      uploadNonEmpty(frame.decals, 0, out.decal_bytes, 'upload(decals)');
      uploadNonEmpty(frame.glass, 0, out.glass_bytes, 'upload(glass)');
      uploadNonEmpty(frame.uiVertex, 0, out.ui_vertex_bytes, 'upload(ui_vertex)');
      uploadNonEmpty(frame.uiIndex, 0, out.ui_index_bytes, 'upload(ui_index)');

      checkOk(ctx.frameEncode(out.cmd_bytes), ctx, 'frameEncode');

      const camBytes = out.camera_ubo_bytes;
      const camF32 = new Float32Array(camBytes.buffer, camBytes.byteOffset, camBytes.byteLength / 4);
      checkOk(ctx.latchAndSubmit(frame.camera, 0, camF32), ctx, 'latchAndSubmit');

      audio.setScene(audioScene(out.hud_summary.life_state, performance.now()));
      if (out.audio_events.length > 0) {
        state.audioEventsTotal += out.audio_events.length;
        audio.playEvents(out.audio_events, out.camera);
      }

      state.framesRendered++;
      state.lastCamera = out.camera;
      state.lastHud = {
        ...out.hud_summary,
        snapshots: Number(out.hud_summary.snapshots),
      };
      state.lastCmdBytes = out.cmd_bytes.length;
      const frameMs = performance.now() - t0;
      state.lastFrameMs = frameMs;
      state.frameTotalMs += frameMs;

      if (pendingCapture) {
        const cap = pendingCapture;
        pendingCapture = null;
        try {
          if (!readbackCanvas || readbackCanvas.width !== canvas.width || readbackCanvas.height !== canvas.height) {
            readbackCanvas = document.createElement('canvas');
            readbackCanvas.width = canvas.width;
            readbackCanvas.height = canvas.height;
            readbackCtx = readbackCanvas.getContext('2d', { willReadFrequently: true });
          }
          readbackCtx.drawImage(canvas, 0, 0);
          const img = readbackCtx.getImageData(0, 0, readbackCanvas.width, readbackCanvas.height);
          cap.resolve({ width: img.width, height: img.height, data: img.data });
        } catch (err) {
          cap.reject(err);
        }
      }
    } catch (err) {
      failMatch(err);
      if (pendingCapture) {
        pendingCapture.reject(err);
        pendingCapture = null;
      }
      return;
    }

    if (running) scheduleFrame();
  }

  function scheduleFrame() {
    rafId = requestAnimationFrame(() => { activeFrame = tickFrame(); });
  }

  function start(options = {}) {
    if (stopping) return stopping.then(() => start(options));
    if (attempt) return attempt.ready;
    const current = { controller: new AbortController(), generation: ++nextGeneration };
    attempt = current;
    current.ready = startMatch(options, current.controller.signal).catch(error => {
      failMatch(error);
      throw error;
    });
    return current.ready;
  }

  function startOffline(signal, init) {
    worker = new Worker(new URL('./server_worker.mjs', import.meta.url), { type: 'module' });
    return new Promise((resolve, reject) => {
      const abort = () => reject(signal.reason);
      signal.addEventListener('abort', abort, { once: true });
      worker.onmessage = ({ data: msg }) => {
        if (signal.aborted) return;
        if (msg.type === 'ready') {
          signal.removeEventListener('abort', abort);
          resolve(msg.admission);
        } else if (msg.type === 'packets') {
          inboundPackets.push(...msg.packets);
        } else if (msg.type === 'stats') {
          workerStatsPending.get(msg.id)?.resolve(msg);
          workerStatsPending.delete(msg.id);
        } else if (msg.type === 'error') {
          const error = new Error(`ServerWorker: ${msg.message}`);
          if (running) failMatch(error);
          else reject(error);
        }
      };
      worker.onerror = event => {
        const error = new Error(`ServerWorker crashed: ${event.message}`);
        if (running) failMatch(error);
        else reject(error);
      };
      worker.postMessage({ type: 'init', ...init, desiredTeam: 0, desiredClass: 0 });
    });
  }

  async function startMatch({
    mode = 'offline', bots = 8, tickHz = 60, seed = '0x52414d53484f4f54',
    playerName = 'BrowserPilot', samples = 4, shadowPx = 2048, certificateHashes,
    target = { kind: 'quick' },
  }, signal) {
    state = initialState();
    errors.length = 0;
    onStatus('Initializing WebGPU & Wasm32 modules...');
    video = { samples, shadow_px: shadowPx, scale_pct: 100, brightness: 1.0 };

    const adapterPick = await requestWebGpuAdapter();
    signal.throwIfAborted();

    const [localAdmission, clientBinding, shaderLib, stencilBuf] = await Promise.all([
      mode === 'offline' ? startOffline(signal, { bots, tickHz, seed, playerName }) : null,
      fetch('./client_sdk/compute.wasm', { signal }).then(response => loadClientSdk(response)),
      fetchShaderLibrary(),
      fetch('./stencil_atlas.bin').then(r => {
        if (!r.ok) throw new Error(`Failed to fetch stencil_atlas.bin (${r.status})`);
        return r.arrayBuffer();
      }),
    ]);

    signal.throwIfAborted();
    ctx = await createHgfxContext(hgfx, { canvas, flags: hgfx.FLAG_VALIDATION }, adapterPick);
    signal.throwIfAborted();
    checkOk(await ctx.loadShaderLibrary(shaderLib), ctx, 'loadShaderLibrary');
    psos = await createAllPipelines(ctx, colorFmt, video.samples);
    targets = createTargets(ctx, ctx.width, ctx.height, colorFmt, video.samples);

    // 2. Allocate per-frame and shared GPU buffers/textures (matching gpu_bridge.hirsel 1:1).
    frame = {
      blocks: mustHandle(ctx.createBuffer(BLOCK_DESC_CAP_BLOCKS * BLOCK_DESC_BYTES, STORAGE_UPLOAD), ctx, 'blocks'),
      visible: mustHandle(ctx.createBuffer(BLOCK_DESC_CAP_BLOCKS * 32, hgfx.USAGE_STORAGE | hgfx.USAGE_DEVICE_ONLY), ctx, 'visible'),
      indirect: mustHandle(ctx.createBuffer(DRAW_INDIRECT_ARGS_BYTES, hgfx.USAGE_STORAGE | hgfx.USAGE_INDIRECT | hgfx.USAGE_DEVICE_ONLY), ctx, 'indirect'),
      cull: mustHandle(ctx.createBuffer(CULL_UBO_BYTES, STORAGE_UPLOAD), ctx, 'cull'),
      camera: mustHandle(ctx.createBuffer(CAMERA_UBO_BYTES, STORAGE_UPLOAD | hgfx.USAGE_UNIFORM), ctx, 'camera'),
      instances: mustHandle(ctx.createBuffer(MAX_RIG_ACTOR_BYTES, STORAGE_UPLOAD), ctx, 'instances'),
      poses: mustHandle(ctx.createBuffer(MAX_RIG_POSE_BYTES, STORAGE_UPLOAD), ctx, 'poses'),
      lights: mustHandle(ctx.createBuffer(256, STORAGE_UPLOAD), ctx, 'lights'),
      fxRecords: mustHandle(ctx.createBuffer(FX_SLOTS * 64, STORAGE_UPLOAD), ctx, 'fx_records'),
      fxIndices: mustHandle(ctx.createBuffer(FX_SLOTS * 4, STORAGE_UPLOAD), ctx, 'fx_indices'),
      fxContacts: mustHandle(ctx.createBuffer(FX_SLOTS * 8, STORAGE_UPLOAD), ctx, 'fx_contacts'),
      decals: mustHandle(ctx.createBuffer(MAX_SDF_DECALS * SDF_DECAL_BYTES, STORAGE_UPLOAD), ctx, 'decals'),
      uiVertex: mustHandle(ctx.createBuffer(HUD_QUAD_CAP * 4 * 24, STORAGE_UPLOAD), ctx, 'ui_vertex'),
      uiIndex: mustHandle(ctx.createBuffer(HUD_QUAD_CAP * 6 * 4, INDEX_UPLOAD), ctx, 'ui_index'),
      shadow: mustHandle(ctx.createTexture([video.shadow_px, video.shadow_px, 1, 1, hgfx.FORMAT_R32_FLOAT, hgfx.TEX_RT | hgfx.TEX_SAMPLED, 1]), ctx, 'shadow'),
      shadowDepth: mustHandle(ctx.createTexture([video.shadow_px, video.shadow_px, 1, 1, hgfx.FORMAT_D32_FLOAT, hgfx.TEX_DEPTH | hgfx.TEX_MEMORYLESS, 1]), ctx, 'shadow_depth'),
      frame: mustHandle(ctx.createBuffer(160, STORAGE_UPLOAD), ctx, 'frame'),
      sunBlocks: mustHandle(ctx.createBuffer(BLOCK_DESC_CAP_BLOCKS * BLOCK_DESC_BYTES, STORAGE_UPLOAD), ctx, 'sun_blocks'),
      glass: mustHandle(ctx.createBuffer(GLASS_DRAW_CAP * GLASS_RECORD_BYTES, STORAGE_UPLOAD), ctx, 'glass'),
    };
    checkOk(ctx.uploadU8(frame.lights, 0, new Uint8Array(256)), ctx, 'upload(lights)');

    // 3. Open BrowserClient first with placeholder shared IDs? No — create static textures/buffers first,
    //    except meshVertex/meshIndex whose exact size comes from BrowserClient, so allocate shared fixed buffers now,
    //    open BrowserClient, pull static assets, allocate meshVertex/meshIndex, upload all static assets, then set_resources!
    shared = {
      quadPool: mustHandle(ctx.createBuffer(DEFAULT_PAGE_CAPACITY * PAGE_BYTES, STORAGE_UPLOAD), ctx, 'quad_pool'),
      quadIndex: mustHandle(ctx.createBuffer(12, INDEX_UPLOAD), ctx, 'quad_index'),
      meshVertex: null,
      meshIndex: null,
      palette: mustHandle(ctx.createBuffer(MATERIAL_LUT_BYTES, STORAGE_UPLOAD), ctx, 'palette'),
      occupancy: mustHandle(ctx.createBuffer(2 * OCC_L0_BYTES, STORAGE_UPLOAD), ctx, 'occupancy'),
      roof: mustHandle(ctx.createBuffer(ROOF_HEIGHTS_BYTES, STORAGE_UPLOAD), ctx, 'roof'),
      signMasks: mustHandle(ctx.createBuffer(512, STORAGE_UPLOAD), ctx, 'sign_masks'),
      clouds: mustHandle(ctx.createBuffer(4096, STORAGE_UPLOAD), ctx, 'clouds'),
      decalAtlas: mustHandle(ctx.createTexture([STENCIL_ATLAS_WIDTH, STENCIL_ATLAS_HEIGHT, 1, 1, hgfx.FORMAT_R8_UNORM, hgfx.TEX_SAMPLED, 1]), ctx, 'decal_atlas'),
      font: mustHandle(ctx.createTexture([TYPE_ATLAS_WIDTH, TYPE_ATLAS_HEIGHT, 1, 1, hgfx.FORMAT_R8_UNORM, hgfx.TEX_SAMPLED, 1]), ctx, 'font'),
      solid: mustHandle(ctx.createTexture([1, 1, 1, 1, hgfx.FORMAT_RGBA8_UNORM, hgfx.TEX_SAMPLED, 1]), ctx, 'solid'),
    };
    checkOk(ctx.uploadU8(shared.quadIndex, 0, new Uint8Array([0, 0, 1, 0, 2, 0, 0, 0, 2, 0, 3, 0])), ctx, 'upload(quad_index)');
    checkOk(ctx.uploadTexture(shared.decalAtlas, 0, 0, new Uint8Array(stencilBuf)), ctx, 'upload(decal_atlas)');
    checkOk(ctx.uploadTexture(shared.solid, 0, 0, new Uint8Array([255, 255, 255, 255])), ctx, 'upload(solid)');

    // Temporary dummy IDs for meshVertex/meshIndex until we fetch their exact byte lengths.
    shared.meshVertex = { id: 1 };
    shared.meshIndex = { id: 1 };
    const initResIds = buildResourceIds(psos, shared, frame, targets);
    if (mode === 'online') {
      onStatus('Connecting to the online match…');
      online = await openOnlineMatch({
        binding: clientBinding, resources: initResIds, video, limits: LIMITS,
        parentSignal: signal, playerName, certificateHashes, target, onStatus,
        nowNs: () => msToNs(performance.now()), onLost: failMatch,
      });
      signal.throwIfAborted();
      clientMachine = online.machine;
      state.admission = {
        ...online.admission,
        match_epoch: String(online.admission.match_epoch),
        map_seed: String(online.admission.map_seed),
      };
    } else {
      const admission = {
        ...localAdmission,
        match_epoch: BigInt(localAdmission.match_epoch),
        map_seed: BigInt(localAdmission.map_seed),
      };
      clientMachine = unwrap(
        clientBinding.open.modules.client_render.entries.browser_client_open(
          { admission, resources: initResIds, video, now_ns: msToNs(performance.now()) }, LIMITS,
        ),
        'browser_client_open',
      );
      state.admission = localAdmission;
    }

    const viewApi = clientMachine.view.modules.client_render.entries;
    const assets = unwrap(viewApi.browser_client_static_assets(LIMITS), 'browser_client_static_assets');

    shared.meshVertex = mustHandle(ctx.createBuffer(Math.max(assets.mesh_vertex_bytes.length, 64), STORAGE_UPLOAD), ctx, 'mesh_vertex');
    shared.meshIndex = mustHandle(ctx.createBuffer(Math.max(assets.mesh_index_bytes.length, 16), INDEX_UPLOAD), ctx, 'mesh_index');
    uploadNonEmpty(shared.meshVertex, 0, assets.mesh_vertex_bytes, 'upload(mesh_vertex)');
    uploadNonEmpty(shared.meshIndex, 0, assets.mesh_index_bytes, 'upload(mesh_index)');
    uploadNonEmpty(shared.palette, 0, assets.palette_bytes, 'upload(palette)');
    checkOk(ctx.uploadTexture(shared.font, 0, 0, assets.font_atlas_bytes), ctx, 'upload(font)');
    uploadNonEmpty(shared.clouds, 0, assets.clouds_bytes, 'upload(clouds)');
    uploadNonEmpty(shared.signMasks, 0, assets.sign_masks_bytes, 'upload(sign_masks)');

    const finalResIds = buildResourceIds(psos, shared, frame, targets);
    unwrap(
      clientMachine.step.modules.client_render.entries.browser_client_set_resources(finalResIds, video, LIMITS),
      'browser_client_set_resources',
    );

    detachDom = attachDomListeners();
    lastSnapshotAt = performance.now();
    running = true;
    const hz = state.admission.tick_hz;
    onStatus(`${online ? 'Online match' : `Practice with ${bots} bots`} at ${hz} Hz. Click to aim.`);
    sessionTimer = setInterval(stepSessionOnly, Math.max(8, Math.floor(1000 / hz)));
    scheduleFrame();
    return state.admission;
  }

  async function workerStats() {
    if (!worker) return null;
    const id = ++workerStatsReqId;
    return new Promise((resolve) => {
      workerStatsPending.set(id, { resolve });
      worker.postMessage({ type: 'stats', id });
    });
  }

  function capturePixels() {
    if (!running) return Promise.reject(new Error('App is not running'));
    return new Promise((resolve, reject) => {
      pendingCapture = { resolve, reject };
    });
  }

  function stop() {
    if (stopping) return stopping;
    if (!attempt) return Promise.resolve();
    running = false;
    online?.close();
    attempt.controller.abort();
    if (sessionTimer) clearInterval(sessionTimer);
    sessionTimer = 0;
    if (rafId) cancelAnimationFrame(rafId);
    rafId = 0;
    detachDom?.();
    detachDom = null;
    if (document.pointerLockElement === canvas) document.exitPointerLock();
    stopping = finishStop(attempt).finally(() => { stopping = undefined; });
    return stopping;
  }

  async function finishStop(ended) {
    await ended.ready.catch(() => {});
    await activeFrame;
    activeFrame = undefined;
    audio.close();
    pendingCapture?.reject(new Error('Match closed'));
    pendingCapture = null;
    inboundPackets = [];
    pendingKeys = [];
    pendingButtons = [];
    pendingDxFp16 = 0n;
    pendingDyFp16 = 0n;
    prevButtonsMask = 0;
    syntheticLock = null;
    if (worker) {
      worker.postMessage({ type: 'close' });
      worker.terminate();
      worker = null;
    }
    for (const { resolve } of workerStatsPending.values()) resolve(null);
    workerStatsPending.clear();
    if (online) {
      online.close();
      online = null;
    } else if (clientMachine && !clientMachine.retired) {
      clientMachine.close();
    }
    clientMachine = null;
    if (ctx) {
      ctx.destroy();
      ctx = null;
    }
    attempt = undefined;
  }

  return {
    start,
    stop,
    capturePixels,
    workerStats,
    // The room or squad code a friend can join this online match with, or null.
    invite() {
      return running && online ? online.invite : null;
    },
    setLocked(val) {
      syntheticLock = val === null ? null : !!val;
    },
    injectKey(code, down) {
      const evdev = typeof code === 'number' ? code : domCodeToEvdev(code);
      if (evdev) pendingKeys.push({ key: evdev, down: !!down });
    },
    injectButton(domButton, down) {
      const code = domButtonToBindCode(domButton);
      if (code >= BIND_MOUSE) {
        pendingButtons.push({
          code,
          down: !!down,
          host_time_ns: { tag: 'Some', value: msToNs(performance.now()) },
        });
      }
    },
    injectLook(dxPx, dyPx) {
      pendingDxFp16 += BigInt(Math.round(dxPx * 65536));
      pendingDyFp16 += BigInt(Math.round(dyPx * 65536));
    },
    stats() {
      return {
        running,
        framesRendered: state.framesRendered,
        avgFrameMs: state.framesRendered > 0 ? state.frameTotalMs / state.framesRendered : 0,
        lastFrameMs: state.lastFrameMs,
        snapshotsIngested: state.snapshotsIngested,
        inputsEmitted: state.inputsEmitted,
        pageUploadsTotal: state.pageUploadsTotal,
        occUploadsTotal: state.occUploadsTotal,
        roofUploadsTotal: state.roofUploadsTotal,
        audioEventsTotal: state.audioEventsTotal,
        lastCmdBytes: state.lastCmdBytes,
        lastCamera: state.lastCamera,
        lastHud: state.lastHud,
        admission: state.admission,
        generation: attempt?.generation ?? null,
        transport: online ? { ...online.stats } : null,
        canvasSize: [canvas.width, canvas.height],
        validationErrors: ctx ? [...ctx.validationErrors] : [],
        errors: [...errors],
        audio: audio.stats(),
      };
    },
  };
}
