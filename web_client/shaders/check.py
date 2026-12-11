#!/usr/bin/env python3
"""Validate all Ramshoot WGSL shaders for hgfx_webgpu.js.

Checks:
  1. Stage parity against `client_app/build_assets.py` (all 22 stages / 13 pipelines).
  2. Source freshness: every `client_app/shaders/*.slang` matches `manifest.json["sources_sha256"]`.
  3. Output integrity & static WGSL contract: SHA-256, derivative_uniformity prelude,
     push_bytes <= 64, legal Group 0 heap bindings (0..13), and VS/FS `@location` +
     `@interpolate` interface matching across all 12 graphics pipelines.
  4. Real Chrome for Testing WebGPU validation (`~/.local/share/hirsel-browser/current/chrome`,
     never `--no-sandbox`):
     - `createShaderModule` + `getCompilationInfo()` on all 22 WGSL shaders (0 errors, 0 warnings).
     - `createComputePipelineAsync` / `createRenderPipelineAsync` for all 13 Ramshoot pipelines
       (15 variants: compute cull, R32F sun shadows, 1x/4x MSAA scene, BGRA8/RGBA8 post, UI).
     - Live GPU execution smoke: dispatches `cs_voxel_cull` into an atomic indirect buffer,
       renders `vs_sky`+`fs_sky` -> `vs_post`+`fs_post`, reads back sunlit sky pixels, and
       asserts zero WebGPU validation errors.
  5. Optional `--gfx <checkout>`: also validates `hgfx_webgpu.js` `loadShaderLibrary`,
     all 13 pipelines via `createComputePipeline`/`createGraphicsPipeline`, and all 8 Ramshoot
     texture formats (including R32_FLOAT shadow map and 4x MSAA targets).
"""

from __future__ import annotations

import argparse
import hashlib
import http.server
import json
import os
import re
import socket
import subprocess
import sys
import threading
import time
import urllib.request
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build as wgsl_build  # noqa: E402

DEFAULT_OUT = Path(__file__).resolve().with_name("out")
DEFAULT_CHROME = Path.home() / ".local/share/hirsel-browser/current/chrome"
DEFAULT_DRIVER = Path.home() / ".local/share/hirsel-browser/current/chromedriver"

WGSL_PRELUDE = "diagnostic(off, derivative_uniformity);\n"
MAX_IMMEDIATE_BYTES = 64

# All 12 graphics pipelines + 1 compute pipeline used by client_app/gpu_bridge.hirsel.
# Each graphics pipeline names (label, vs_stage, fs_stage, color_fmt, depth_fmt, samples, flags, push_bytes).
GRAPHICS_PIPELINES = [
    ("voxel_sun", "voxel_sun_vs", "sun_depth_fs", "r32float", "depth32float", 1, "sun", 32),
    ("mesh_sun", "mesh_sun_vs", "sun_depth_fs", "r32float", "depth32float", 1, "sun", 32),
    ("voxel_opaque_1x", "voxel_main_vs", "voxel_main_fs", "bgra8unorm-srgb", "depth32float", 1, "depth", 32),
    ("voxel_opaque_4x", "voxel_main_vs", "voxel_main_fs", "bgra8unorm-srgb", "depth32float", 4, "depth", 32),
    ("meshes_4x", "mesh_main_vs", "mesh_main_fs", "bgra8unorm-srgb", "depth32float", 4, "depth", 32),
    ("sky_4x", "sky_vs", "sky_fs", "bgra8unorm-srgb", "depth32float", 4, "none", 32),
    ("clouds_4x", "clouds_vs", "clouds_fs", "bgra8unorm-srgb", "depth32float", 4, "depth", 32),
    ("water_4x", "water_vs", "water_fs", "bgra8unorm-srgb", "depth32float", 4, "depth", 32),
    ("fx_solid_4x", "fx_vs", "fx_fs", "bgra8unorm-srgb", "depth32float", 4, "depth", 32),
    ("fx_alpha_4x", "fx_vs", "fx_fs", "bgra8unorm-srgb", "depth32float", 4, "blend_depth", 32),
    ("glass_4x", "glass_vs", "glass_fs", "bgra8unorm-srgb", "depth32float", 4, "blend_depth", 32),
    ("post_bgra", "post_vs", "post_fs", "bgra8unorm-srgb", None, 1, "none", 32),
    ("post_rgba", "post_vs", "post_fs", "rgba8unorm-srgb", None, 1, "none", 32),
    ("ui_bgra", "ui_vs", "ui_srgb_fs", "bgra8unorm-srgb", None, 1, "blend", 20),
]

LOC_RE = re.compile(
    r"(?:@interpolate\(([^)]+)\)\s*)?@location\((\d+)\)\s+\w+\s*:\s*([^,\s]+)"
)
BIND_RE = re.compile(r"@binding\((\d+)\)\s+@group\((\d+)\)")


def parse_stage_interface(text: str, stage: str) -> dict[int, tuple[str, str]]:
    """Return {location: (type, interpolate)} for VS outputs or FS inputs."""
    if stage == "vertex":
        m = re.search(r"@vertex\s+fn\s+\w+\([^\n]*\)\s*->\s*(\w+)", text)
        if not m:
            return {}
        struct_name = m.group(1)
    else:
        m = re.search(r"@fragment\s+fn\s+\w+\(([^\n]*)\)", text)
        if not m:
            return {}
        params = m.group(1)
        sm = re.search(r":\s*(\w+)", params)
        if not sm or sm.group(1).startswith("vec"):
            return {}
        struct_name = sm.group(1)
    body = re.search(rf"struct\s+{re.escape(struct_name)}\s*\{{([^}}]*)\}}", text)
    if not body:
        return {}
    out: dict[int, tuple[str, str]] = {}
    for line in body.group(1).splitlines():
        lm = LOC_RE.search(line)
        if lm:
            interp = (lm.group(1) or "perspective").strip()
            loc = int(lm.group(2))
            ty = lm.group(3).rstrip(",")
            out[loc] = (ty, interp)
    return out


def check_static(out_dir: Path) -> dict:
    wgsl_build.check_desktop_parity()
    manifest_path = out_dir / "manifest.json"
    if not manifest_path.is_file():
        raise SystemExit(f"error: missing {manifest_path}")
    manifest = json.loads(manifest_path.read_text())

    # 1. Source freshness check against client_app/shaders/*.slang.
    recorded_sources = manifest.get("sources_sha256")
    current_sources = wgsl_build.current_source_hashes()
    if recorded_sources != current_sources:
        raise SystemExit(
            "error: client_app/shaders/*.slang changed since WGSL build "
            "(rerun web_client/shaders/build.py)"
        )

    # 2. Exact stage table coverage.
    entries = manifest.get("entries") or {}
    expected_names = sorted(wgsl_build.ALL_STAGES.keys())
    actual_names = sorted(entries.keys())
    if actual_names != expected_names:
        raise SystemExit(f"error: manifest entries mismatch: {actual_names} != {expected_names}")

    texts: dict[str, str] = {}
    for name, (_, exp_stage, exp_entry) in wgsl_build.ALL_STAGES.items():
        rec = entries[name]
        if rec["stage"] != exp_stage or rec["entry"] != exp_entry:
            raise SystemExit(f"error: {name} stage/entry mismatch in manifest: {rec}")
        if rec["push_bytes"] > MAX_IMMEDIATE_BYTES:
            raise SystemExit(f"error: {name} push_bytes {rec['push_bytes']} > {MAX_IMMEDIATE_BYTES}")
        wgsl_path = out_dir / rec["file"]
        if not wgsl_path.is_file():
            raise SystemExit(f"error: missing {wgsl_path}")
        text = wgsl_path.read_text()
        digest = hashlib.sha256(text.encode()).hexdigest()
        if digest != rec["sha256"]:
            raise SystemExit(f"error: {wgsl_path} sha256 mismatch ({digest} != {rec['sha256']})")
        if not text.startswith(WGSL_PRELUDE):
            raise SystemExit(f"error: {wgsl_path} missing diagnostic(off, derivative_uniformity) prelude")
        allowed_bindings = set(range(14)) if exp_stage == "compute" else set(range(13))
        for bm in BIND_RE.finditer(text):
            b, g = int(bm.group(1)), int(bm.group(2))
            if g != 0 or b not in allowed_bindings:
                raise SystemExit(f"error: {wgsl_path} illegal binding @group({g}) @binding({b})")
        texts[name] = text

    # 3. Cross-stage VS -> FS interface matching.
    seen_pairs: set[tuple[str, str]] = set()
    for label, vs_name, fs_name, *_ in GRAPHICS_PIPELINES:
        if (vs_name, fs_name) in seen_pairs:
            continue
        seen_pairs.add((vs_name, fs_name))
        vs_if = parse_stage_interface(texts[vs_name], "vertex")
        fs_if = parse_stage_interface(texts[fs_name], "fragment")
        for loc, want in fs_if.items():
            got = vs_if.get(loc)
            if got != want:
                raise SystemExit(
                    f"error: pipeline {label} ({vs_name}->{fs_name}) @location({loc}) mismatch: "
                    f"VS emits {got}, FS expects {want}"
                )

    return manifest


PAGE_HTML = """<!doctype html><meta charset="utf-8"><script type="module">
const PIPELINES = __PIPELINES__;
const HAS_HGFX = __HAS_HGFX__;

function makeHeapLayouts(device) {
  const S = GPUShaderStage;
  const shared = vis => [
    { binding: 1, visibility: vis, buffer: { type: 'read-only-storage' } },
    { binding: 2, visibility: vis, buffer: { type: 'read-only-storage' } },
    ...Array.from({ length: 8 }, (_, i) => ({ binding: 3 + i, visibility: vis, texture: { sampleType: 'float' } })),
    { binding: 11, visibility: vis, sampler: { type: 'filtering' } },
    { binding: 12, visibility: vis, sampler: { type: 'filtering' } },
  ];
  const gfxLayout = device.createBindGroupLayout({
    label: 'hgfx_heap_graphics',
    entries: [{ binding: 0, visibility: S.VERTEX | S.FRAGMENT, buffer: { type: 'read-only-storage' } }, ...shared(S.VERTEX | S.FRAGMENT)],
  });
  const cmpLayout = device.createBindGroupLayout({
    label: 'hgfx_heap_compute',
    entries: [
      { binding: 0, visibility: S.COMPUTE, buffer: { type: 'storage' } },
      ...shared(S.COMPUTE),
      { binding: 13, visibility: S.COMPUTE, buffer: { type: 'storage' } },
    ],
  });
  return { gfxLayout, cmpLayout };
}

window.runValidation = async () => {
  const manifest = await (await fetch('/wgsl/manifest.json')).json();
  const sources = {};
  for (const rec of Object.values(manifest.entries)) {
    sources[rec.file] = await (await fetch('/wgsl/' + rec.file)).text();
  }
  const adapter = await navigator.gpu.requestAdapter();
  if (!adapter) throw new Error('no WebGPU adapter');
  if (!adapter.features.has('indirect-first-instance')) throw new Error('missing indirect-first-instance');
  const L = adapter.limits;
  if (!(L.maxImmediateSize >= 32)) throw new Error('maxImmediateSize too small: ' + L.maxImmediateSize);
  const features = ['indirect-first-instance'];
  if (adapter.features.has('float32-filterable')) features.push('float32-filterable');
  const device = await adapter.requestDevice({
    requiredFeatures: features,
    requiredLimits: {
      maxImmediateSize: L.maxImmediateSize,
      maxStorageBufferBindingSize: L.maxStorageBufferBindingSize,
      maxBufferSize: L.maxBufferSize,
    },
  });
  const validationErrors = [];
  device.addEventListener('uncapturederror', e => validationErrors.push(e.error.message));

  const out = {
    adapter: {
      maxImmediateSize: device.limits.maxImmediateSize,
      float32Filterable: device.features.has('float32-filterable'),
      features: [...device.features],
    },
    modules: {},
    pipelines: {},
    smoke: {},
    hgfx: null,
    validationErrors,
  };

  // 1. Compile every WGSL module and collect all diagnostics (errors + warnings).
  const mods = {};
  for (const [name, rec] of Object.entries(manifest.entries)) {
    const mod = device.createShaderModule({ label: name, code: sources[rec.file] });
    const info = await mod.getCompilationInfo();
    out.modules[name] = info.messages.map(m => ({ type: m.type, line: m.lineNum, col: m.linePos, msg: m.message }));
    mods[name] = mod;
  }

  // 2. Link all 13 Ramshoot pipelines (15 variants) against the exact hgfx Group 0 layouts.
  const { gfxLayout, cmpLayout } = makeHeapLayouts(device);
  const cullRec = manifest.entries.voxel_cull;
  const cullPso = await device.createComputePipelineAsync({
    label: 'voxel_cull',
    layout: device.createPipelineLayout({ bindGroupLayouts: [cmpLayout], immediateSize: Math.max(32, cullRec.push_bytes) }),
    compute: { module: mods.voxel_cull, entryPoint: cullRec.entry },
  });
  out.pipelines.voxel_cull = 'ok';

  const blend = {
    color: { srcFactor: 'src-alpha', dstFactor: 'one-minus-src-alpha', operation: 'add' },
    alpha: { srcFactor: 'one', dstFactor: 'one-minus-src-alpha', operation: 'add' },
  };
  const compiled = {};
  for (const [label, vsName, fsName, colorFmt, depthFmt, samples, mode, pushBytes] of PIPELINES) {
    const vsRec = manifest.entries[vsName];
    const fsRec = manifest.entries[fsName];
    const imm = Math.max(pushBytes, vsRec.push_bytes, fsRec.push_bytes);
    const desc = {
      label,
      layout: device.createPipelineLayout({ bindGroupLayouts: [gfxLayout], immediateSize: imm }),
      vertex: { module: mods[vsName], entryPoint: vsRec.entry },
      fragment: {
        module: mods[fsName],
        entryPoint: fsRec.entry,
        targets: [{ format: colorFmt, blend: (mode === 'blend' || mode === 'blend_depth') ? blend : undefined }],
      },
      primitive: { topology: 'triangle-list', frontFace: 'ccw', cullMode: 'none' },
      multisample: { count: samples },
    };
    if (depthFmt) {
      const test = mode === 'depth' || mode === 'blend_depth' || mode === 'sun';
      const write = mode === 'depth' || mode === 'sun';
      const rev = mode === 'depth' || mode === 'blend_depth';
      desc.depthStencil = {
        format: depthFmt,
        depthWriteEnabled: write,
        depthCompare: test ? (rev ? 'greater-equal' : 'less-equal') : 'always',
      };
    }
    compiled[label] = await device.createRenderPipelineAsync(desc);
    out.pipelines[label] = 'ok';
  }

  // 3. Live GPU execution smoke: dispatch cs_voxel_cull + draw sky -> post -> readback.
  const B = GPUBufferUsage;
  const generalBytes = 65536;
  const atomicBytes = 4096;
  const arena = device.createBuffer({ size: generalBytes + atomicBytes, usage: B.STORAGE | B.INDEX | B.INDIRECT | B.COPY_SRC | B.COPY_DST });
  const bufBase = device.createBuffer({ size: 64, usage: B.STORAGE | B.COPY_DST });
  const texSlot = device.createBuffer({ size: 64, usage: B.STORAGE | B.COPY_DST });
  // Buffers: 1=blocks(0), 2=cull(256), 3=visible(512), 4=indirect(atomic 0), 5=camera(1024), 6=frame(1536), 7=quad_index(2048)
  device.queue.writeBuffer(bufBase, 0, new Uint32Array([generalBytes, 0, 256, 512, 0x80000000 >>> 0, 1024, 1536, 2048]));
  device.queue.writeBuffer(texSlot, 0, new Uint32Array([0, 0])); // tex id 1 -> slot 0
  // One visible BlockDesc at offset 0: aabb [0,0,0]..[4,4,4], quad_offset=0, count=2, dir=6 (mixed), origin=[0,0,0]
  const blk = new ArrayBuffer(48);
  const bdv = new DataView(blk);
  bdv.setFloat32(0, -1, true); bdv.setFloat32(4, -1, true); bdv.setFloat32(8, -1, true); bdv.setUint32(12, 0, true);
  bdv.setFloat32(16, 1, true); bdv.setFloat32(20, 1, true); bdv.setFloat32(24, 1, true); bdv.setUint32(28, 2 | (6 << 8), true);
  device.queue.writeBuffer(arena, 0, blk);
  // CullUniforms at offset 256: 6 planes all (0,0,0,1) so every AABB is inside, block_count=1
  const cull = new ArrayBuffer(128);
  const cdv = new DataView(cull);
  for (let i = 0; i < 6; i++) cdv.setFloat32(i * 16 + 12, 1.0, true);
  cdv.setUint32(112, 1, true);
  device.queue.writeBuffer(arena, 256, cull);
  // CameraUbo256 at offset 1024: identity inv_view_proj, cam_eye=(0,0,2,1) -> looking along -Z toward horizon/sky
  const cam = new Float32Array(64);
  for (let m = 0; m < 3; m++) { cam[m*16+0]=1; cam[m*16+5]=1; cam[m*16+10]=1; cam[m*16+15]=1; }
  cam[62] = 2.0; cam[63] = 1.0;
  device.queue.writeBuffer(arena, 1024, cam);
  // FrameUbo160 at offset 1536: sun_dir=(0.48, 0.78, 0.40) normalized
  const frm = new Float32Array(40);
  const slen = Math.hypot(0.48, 0.78, 0.40);
  frm[20] = 0.48 / slen; frm[21] = 0.78 / slen; frm[22] = 0.40 / slen; frm[23] = 100.0;
  device.queue.writeBuffer(arena, 1536, frm);
  // Quad indices at offset 2048
  device.queue.writeBuffer(arena, 2048, new Uint16Array([0, 1, 2, 0, 2, 3]));

  const placeholder = device.createTexture({ size: [1, 1], format: 'rgba8unorm', usage: GPUTextureUsage.TEXTURE_BINDING }).createView();
  const sceneTex = device.createTexture({ size: [16, 16], format: 'rgba8unorm-srgb', usage: GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.TEXTURE_BINDING });
  const sceneDepth = device.createTexture({ size: [16, 16], format: 'depth32float', usage: GPUTextureUsage.RENDER_ATTACHMENT });
  const outTex = device.createTexture({ size: [16, 16], format: 'rgba8unorm-srgb', usage: GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC });
  const sky1x = await device.createRenderPipelineAsync({
    label: 'sky_1x_smoke',
    layout: device.createPipelineLayout({ bindGroupLayouts: [gfxLayout], immediateSize: 32 }),
    vertex: { module: mods.sky_vs, entryPoint: 'vs_sky' },
    fragment: { module: mods.sky_fs, entryPoint: 'fs_sky', targets: [{ format: 'rgba8unorm-srgb' }] },
    primitive: { topology: 'triangle-list' },
    depthStencil: { format: 'depth32float', depthWriteEnabled: false, depthCompare: 'always' },
  });
  const sampLin = device.createSampler({ magFilter: 'linear', minFilter: 'linear' });
  const sampNear = device.createSampler({ magFilter: 'nearest', minFilter: 'nearest' });
  const sharedEntries = t0 => [
    { binding: 1, resource: { buffer: bufBase } },
    { binding: 2, resource: { buffer: texSlot } },
    { binding: 3, resource: t0 },
    ...Array.from({ length: 7 }, (_, i) => ({ binding: 4 + i, resource: placeholder })),
    { binding: 11, resource: sampLin },
    { binding: 12, resource: sampNear },
  ];
  const cmpGroup = device.createBindGroup({
    layout: cmpLayout,
    entries: [
      { binding: 0, resource: { buffer: arena, offset: 0, size: generalBytes } },
      ...sharedEntries(placeholder),
      { binding: 13, resource: { buffer: arena, offset: generalBytes, size: atomicBytes } },
    ],
  });
  const gfxGroupSky = device.createBindGroup({
    layout: gfxLayout,
    entries: [{ binding: 0, resource: { buffer: arena } }, ...sharedEntries(placeholder)],
  });
  const gfxGroupPost = device.createBindGroup({
    layout: gfxLayout,
    entries: [{ binding: 0, resource: { buffer: arena } }, ...sharedEntries(sceneTex.createView())],
  });

  const enc = device.createCommandEncoder();
  enc.clearBuffer(arena, generalBytes, 20);
  const cp = enc.beginComputePass();
  cp.setBindGroup(0, cmpGroup);
  cp.setPipeline(cullPso);
  cp.setImmediates(0, new Uint32Array([1, 2, 3, 4, 1, 0, 0, 0]));
  cp.dispatchWorkgroups(1, 1, 1);
  cp.end();

  const rp1 = enc.beginRenderPass({
    colorAttachments: [{ view: sceneTex.createView(), loadOp: 'clear', storeOp: 'store', clearValue: [0, 0, 0, 1] }],
    depthStencilAttachment: { view: sceneDepth.createView(), depthLoadOp: 'clear', depthStoreOp: 'discard', depthClearValue: 0.0 },
  });
  rp1.setBindGroup(0, gfxGroupSky);
  rp1.setPipeline(sky1x);
  rp1.setImmediates(0, new Uint32Array([5, 6, 0, 0, 0, 0, 0, 0]));
  rp1.setIndexBuffer(arena, 'uint16', 2048, 12);
  rp1.drawIndexed(3, 1, 0, 0, 0);
  rp1.end();

  const rp2 = enc.beginRenderPass({
    colorAttachments: [{ view: outTex.createView(), loadOp: 'clear', storeOp: 'store', clearValue: [0, 0, 0, 1] }],
  });
  rp2.setBindGroup(0, gfxGroupPost);
  rp2.setPipeline(compiled.post_rgba);
  const f1 = new Uint32Array(new Float32Array([1.0]).buffer)[0];
  rp2.setImmediates(0, new Uint32Array([0, 0, 1, 0, 0, 0, 0, f1]));
  rp2.setIndexBuffer(arena, 'uint16', 2048, 12);
  rp2.drawIndexed(3, 1, 0, 0, 0);
  rp2.end();

  const readInd = device.createBuffer({ size: 20, usage: B.MAP_READ | B.COPY_DST });
  const readPix = device.createBuffer({ size: 256 * 16, usage: B.MAP_READ | B.COPY_DST });
  enc.copyBufferToBuffer(arena, generalBytes, readInd, 0, 20);
  enc.copyTextureToBuffer({ texture: outTex }, { buffer: readPix, bytesPerRow: 256, rowsPerImage: 16 }, [16, 16]);
  device.queue.submit([enc.finish()]);
  await device.queue.onSubmittedWorkDone();

  await readInd.mapAsync(GPUMapMode.READ);
  const indWords = [...new Uint32Array(readInd.getMappedRange())];
  readInd.unmap();
  await readPix.mapAsync(GPUMapMode.READ);
  const px = new Uint8Array(readPix.getMappedRange());
  const centerOff = 8 * 256 + 8 * 4;
  const centerRgba = [px[centerOff], px[centerOff + 1], px[centerOff + 2], px[centerOff + 3]];
  readPix.unmap();
  out.smoke = { indirectWords: indWords, centerSkyRgba: centerRgba };
  device.destroy();

  // 4. Optional full hgfx_webgpu.js integration check when --gfx is supplied.
  if (HAS_HGFX) {
    const hgfx = await import('/gfx/hgfx_webgpu.js');
    const ctx = await hgfx.create({ width: 64, height: 64, flags: hgfx.FLAG_HEADLESS | hgfx.FLAG_VALIDATION });
    const hOut = { loadRc: await ctx.loadShaderLibrary({ manifest, sources }), loadErr: ctx.lastError, pipelines: {}, textures: {}, validationErrors: [] };
    const cp2 = await ctx.createComputePipeline('cs_voxel_cull', [], 32);
    hOut.pipelines.voxel_cull = cp2 ? 'ok' : ('FAIL: ' + ctx.lastError);
    const FMT = {
      'r32float': hgfx.FORMAT_R32_FLOAT, 'depth32float': hgfx.FORMAT_D32_FLOAT,
      'bgra8unorm-srgb': hgfx.FORMAT_BGRA8_SRGB, 'rgba8unorm-srgb': hgfx.FORMAT_RGBA8_SRGB,
    };
    const FLAGS = {
      sun: hgfx.PSO_DEPTH_TEST | hgfx.PSO_DEPTH_WRITE,
      depth: hgfx.PSO_DEPTH_TEST | hgfx.PSO_DEPTH_WRITE | hgfx.PSO_REVERSE_Z,
      blend_depth: hgfx.PSO_DEPTH_TEST | hgfx.PSO_REVERSE_Z | hgfx.PSO_BLEND_ENABLE,
      blend: hgfx.PSO_BLEND_ENABLE,
      none: 0,
    };
    for (const [label, vsName, fsName, colorFmt, depthFmt, samples, mode, pushBytes] of PIPELINES) {
      const p = await ctx.createGraphicsPipeline(
        manifest.entries[vsName].entry,
        manifest.entries[fsName].entry,
        [0, FMT[colorFmt], depthFmt ? FMT[depthFmt] : 0, samples, FLAGS[mode], pushBytes, 0, 0],
      );
      hOut.pipelines[label] = p ? 'ok' : ('FAIL: ' + ctx.lastError);
    }
    const texSpecs = [
      ['decal_atlas', [1024, 256, 1, 1, hgfx.FORMAT_R8_UNORM, hgfx.TEX_SAMPLED, 1]],
      ['font', [512, 512, 1, 1, hgfx.FORMAT_R8_UNORM, hgfx.TEX_SAMPLED, 1]],
      ['solid', [1, 1, 1, 1, hgfx.FORMAT_RGBA8_UNORM, hgfx.TEX_SAMPLED, 1]],
      ['shadow', [2048, 2048, 1, 1, hgfx.FORMAT_R32_FLOAT, hgfx.TEX_RT | hgfx.TEX_SAMPLED, 1]],
      ['shadow_depth', [2048, 2048, 1, 1, hgfx.FORMAT_D32_FLOAT, hgfx.TEX_DEPTH | hgfx.TEX_MEMORYLESS, 1]],
      ['scene', [64, 64, 1, 1, hgfx.FORMAT_BGRA8_SRGB, hgfx.TEX_RT | hgfx.TEX_SAMPLED, 1]],
      ['msaa_color', [64, 64, 1, 1, hgfx.FORMAT_BGRA8_SRGB, hgfx.TEX_RT | hgfx.TEX_MEMORYLESS | hgfx.TEX_MSAA_4X, 4]],
      ['msaa_depth', [64, 64, 1, 1, hgfx.FORMAT_D32_FLOAT, hgfx.TEX_DEPTH | hgfx.TEX_MEMORYLESS | hgfx.TEX_MSAA_4X, 4]],
    ];
    for (const [label, desc] of texSpecs) {
      const t = ctx.createTexture(desc);
      hOut.textures[label] = t ? 'ok' : ('FAIL: ' + ctx.lastError);
    }
    await ctx.waitIdle();
    hOut.validationErrors = ctx.validationErrors;
    ctx.destroy();
    out.hgfx = hOut;
  }

  return out;
};
window.ready = true;
</script>"""


def free_port() -> int:
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def wd(base: str, method: str, path: str, body=None, timeout: int = 120):
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(
        base + path, data=data, method=method, headers={"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.load(r)["value"]


def run_chrome_check(out_dir: Path, chrome: Path, driver: Path, gfx_dir: Path | None) -> dict:
    if not chrome.is_file() or not driver.is_file():
        raise SystemExit(f"error: Chrome for Testing / chromedriver not found at {chrome} / {driver}")
    gfx_web = (gfx_dir / "web").resolve() if gfx_dir else None
    if gfx_web and not (gfx_web / "hgfx_webgpu.js").is_file():
        raise SystemExit(f"error: {gfx_web / 'hgfx_webgpu.js'} not found")

    html = (
        PAGE_HTML
        .replace("__PIPELINES__", json.dumps(GRAPHICS_PIPELINES))
        .replace("__HAS_HGFX__", "true" if gfx_web else "false")
        .encode()
    )

    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            path = self.path.split("?")[0]
            if path == "/":
                data, ct = html, "text/html"
            elif path.startswith("/wgsl/"):
                p = (out_dir / path[len("/wgsl/"):]).resolve()
                if not str(p).startswith(str(out_dir.resolve())) or not p.is_file():
                    self.send_error(404)
                    return
                data = p.read_bytes()
                ct = "application/json" if p.suffix == ".json" else "text/plain"
            elif gfx_web and path.startswith("/gfx/"):
                p = (gfx_web / path[len("/gfx/"):]).resolve()
                if not str(p).startswith(str(gfx_web)) or not p.is_file():
                    self.send_error(404)
                    return
                data = p.read_bytes()
                ct = "application/wasm" if p.suffix == ".wasm" else "text/javascript"
            else:
                self.send_error(404)
                return
            self.send_response(200)
            self.send_header("Content-Type", ct)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def log_message(self, *args):
            pass

    hp = free_port()
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", hp), Handler)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    wp = free_port()
    proc = subprocess.Popen([str(driver), f"--port={wp}"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    base = f"http://127.0.0.1:{wp}"
    sess = None
    try:
        for _ in range(100):
            try:
                wd(base, "GET", "/status", timeout=2)
                break
            except Exception:
                time.sleep(0.1)
        caps = {
            "capabilities": {
                "alwaysMatch": {
                    "browserName": "chrome",
                    "goog:chromeOptions": {
                        "binary": str(chrome),
                        "args": [
                            "--headless=new",
                            "--enable-unsafe-webgpu",
                            "--enable-unsafe-swiftshader",
                            "--use-vulkan=swiftshader",
                            "--enable-features=Vulkan",
                            "--use-angle=vulkan",
                        ],
                    },
                }
            }
        }
        sess = wd(base, "POST", "/session", caps)["sessionId"]
        s = f"/session/{sess}"
        wd(base, "POST", s + "/url", {"url": f"http://127.0.0.1:{hp}/"})
        for _ in range(100):
            if wd(base, "POST", s + "/execute/sync", {"script": "return !!window.ready", "args": []}):
                break
            time.sleep(0.05)
        res = wd(
            base,
            "POST",
            s + "/execute/async",
            {
                "script": """
                    const done = arguments[arguments.length - 1];
                    window.runValidation().then(done, e => done({ error: String(e && e.stack || e) }));
                """,
                "args": [],
            },
        )
    finally:
        if sess:
            try:
                wd(base, "DELETE", f"/session/{sess}", timeout=15)
            except Exception:
                pass
        proc.terminate()
        proc.wait(timeout=15)
        srv.shutdown()

    if "error" in res:
        raise SystemExit(f"error: Chrome WebGPU validation failed: {res['error']}")
    return res


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default=DEFAULT_OUT, type=Path, help="WGSL output directory")
    ap.add_argument("--chrome", default=DEFAULT_CHROME, type=Path, help="Chrome for Testing binary")
    ap.add_argument("--driver", default=DEFAULT_DRIVER, type=Path, help="Matching chromedriver binary")
    ap.add_argument("--gfx", default=None, type=Path, help="Optional hirsel-lang/gfx checkout for hgfx_webgpu.js check")
    ap.add_argument("--static-only", action="store_true", help="Skip Chrome WebGPU validation")
    args = ap.parse_args()

    manifest = check_static(args.out)
    n_shaders = len(manifest["entries"])
    print(f"static check ok: {n_shaders} WGSL shaders match client_app/build_assets.py & client_app/shaders/*.slang")

    if args.static_only:
        return 0

    res = run_chrome_check(args.out, args.chrome, args.driver, args.gfx)
    failures: list[str] = []

    for name, msgs in sorted(res["modules"].items()):
        if msgs:
            failures.append(f"module {name} diagnostics: {msgs}")
    for name, status in sorted(res["pipelines"].items()):
        if status != "ok":
            failures.append(f"pipeline {name}: {status}")
    if res["validationErrors"]:
        failures.append(f"WebGPU validation errors: {res['validationErrors']}")

    # Verify compute cull produced [index_count=6, instance_count=64, 0, 0, 0] and sky+post drew blue sky.
    ind = res["smoke"].get("indirectWords") or []
    sky = res["smoke"].get("centerSkyRgba") or []
    if ind[:2] != [6, 64]:
        failures.append(f"cs_voxel_cull smoke indirect args {ind}, want [6, 64, ...]")
    if len(sky) != 4 or sky[3] != 255 or not (sky[2] > sky[0] > 0):
        failures.append(f"sky+post smoke center pixel {sky}, want sunlit blue sky RGBA")

    if res["hgfx"] is not None:
        h = res["hgfx"]
        if h["loadRc"] != 0:
            failures.append(f"hgfx.loadShaderLibrary rc={h['loadRc']} ({h['loadErr']})")
        for name, status in sorted(h["pipelines"].items()):
            if status != "ok":
                failures.append(f"hgfx pipeline {name}: {status}")
        for name, status in sorted(h["textures"].items()):
            if status != "ok":
                failures.append(f"hgfx texture {name}: {status}")
        if h["validationErrors"]:
            failures.append(f"hgfx validation errors: {h['validationErrors']}")

    if failures:
        for f in failures:
            sys.stderr.write(f"FAIL: {f}\n")
        return 1

    hgfx_note = " + hgfx_webgpu.js" if res["hgfx"] is not None else ""
    print(
        f"Chrome WebGPU ok{hgfx_note}: {len(res['modules'])}/22 modules (0 errors, 0 warnings), "
        f"{len(res['pipelines'])} pipeline variants linked, cull={ind[:2]}, sky_px={sky}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
