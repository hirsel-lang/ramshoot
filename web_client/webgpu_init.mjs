// Resilient WebGPU adapter/device acquisition and browser-support diagnostics
// layered over pinned hgfx_webgpu.js without requiring upstream patches.

const REQUIRED_FEATURE = 'indirect-first-instance';

export class WebGpuUnavailableError extends Error {
  constructor(code, message, detail = '') {
    super(message);
    this.name = 'WebGpuUnavailableError';
    this.code = code;
    this.detail = detail;
  }
}

export function isWebGpuUnavailableError(err) {
  return err instanceof WebGpuUnavailableError || err?.name === 'WebGpuUnavailableError';
}

export function describeWebGpuIssue(err) {
  const code = isWebGpuUnavailableError(err) ? err.code : 'no-adapter';
  if (code === 'no-gpu') {
    return {
      title: 'WebGPU is unavailable in this browser',
      body: 'This browser does not expose WebGPU, which Ramshoot needs to render in the browser.',
      hint: 'Use a WebGPU-capable browser (on Linux Chrome/Chromium, enable Vulkan and WebGPU in chrome://flags), or install the native desktop app.',
    };
  }
  if (code === 'missing-feature') {
    return {
      title: 'WebGPU adapter lacks a required feature',
      body: `This browser's WebGPU adapter does not support ${REQUIRED_FEATURE}, which Ramshoot's renderer requires.`,
      hint: 'Update your browser or GPU driver, or install the native desktop app.',
    };
  }
  if (code === 'device-failed' || code === 'no-canvas-context') {
    return {
      title: 'WebGPU could not initialize in this browser',
      body: 'WebGPU was detected, but starting a graphics device or canvas context failed.',
      hint: 'Check GPU/Vulkan settings in chrome://flags, restart your browser, or install the native desktop app.',
    };
  }
  return {
    title: 'WebGPU is unavailable in this browser',
    body: 'No WebGPU graphics adapter was available (hardware or software fallback).',
    hint: 'On Linux Chrome/Chromium, enable Vulkan/WebGPU in chrome://flags (#enable-vulkan, #enable-unsafe-webgpu), or use the native desktop app.',
  };
}

/**
 * Acquire a usable WebGPU adapter with resilient fallbacks:
 *   1. { powerPreference: 'high-performance' }
 *   2. default requestAdapter() (no options)
 *   3. { forceFallbackAdapter: true } (software fallback, with console notice)
 */
export async function requestWebGpuAdapter(gpu = globalThis.navigator?.gpu) {
  if (!gpu || typeof gpu.requestAdapter !== 'function') {
    throw new WebGpuUnavailableError(
      'no-gpu',
      'WebGPU is not available in this browser (navigator.gpu is missing).',
    );
  }

  const attempts = [
    { mode: 'high-performance', options: { powerPreference: 'high-performance' } },
    { mode: 'default', options: undefined },
    { mode: 'fallback', options: { forceFallbackAdapter: true } },
  ];

  let missingFeatureAdapter = null;
  let lastAttemptError = '';

  for (const { mode, options } of attempts) {
    let adapter = null;
    try {
      adapter = options ? await gpu.requestAdapter(options) : await gpu.requestAdapter();
    } catch (err) {
      lastAttemptError = err?.message || String(err);
      continue;
    }
    if (!adapter) continue;
    if (adapter.features?.has(REQUIRED_FEATURE)) {
      if (mode === 'fallback') {
        console.info(
          'Ramshoot WebGPU: using software fallback adapter (forceFallbackAdapter: true); ' +
          'performance may be lower than hardware WebGPU.',
        );
      }
      return { adapter, mode, isFallback: mode === 'fallback' };
    }
    missingFeatureAdapter ??= adapter;
  }

  if (missingFeatureAdapter) {
    throw new WebGpuUnavailableError(
      'missing-feature',
      `WebGPU adapter lacks ${REQUIRED_FEATURE}`,
    );
  }

  throw new WebGpuUnavailableError('no-adapter', 'no WebGPU adapter', lastAttemptError);
}

/**
 * Clamp requested features and limits safely against adapter.features / adapter.limits.
 */
export function clampDeviceDescriptor(adapter, desc = {}) {
  const features = Array.isArray(desc.requiredFeatures)
    ? [...new Set(desc.requiredFeatures.filter(f => adapter.features?.has(f)))]
    : [];

  const adapterLimits = adapter.limits || {};
  const clampedLimits = {};
  if (desc.requiredLimits && typeof desc.requiredLimits === 'object') {
    for (const [key, raw] of Object.entries(desc.requiredLimits)) {
      if (typeof raw !== 'number' || !Number.isFinite(raw)) continue;
      const supported = adapterLimits[key];
      if (typeof supported !== 'number' || !Number.isFinite(supported)) continue;
      if (key.startsWith('min')) {
        clampedLimits[key] = Math.max(raw, supported);
      } else {
        const clamped = Math.min(raw, supported);
        if (clamped > 0) clampedLimits[key] = clamped;
      }
    }
  }

  // WebGPU requires maxStorageBufferBindingSize <= maxBufferSize.
  if (
    typeof clampedLimits.maxStorageBufferBindingSize === 'number' &&
    typeof clampedLimits.maxBufferSize === 'number' &&
    clampedLimits.maxStorageBufferBindingSize > clampedLimits.maxBufferSize
  ) {
    clampedLimits.maxStorageBufferBindingSize = clampedLimits.maxBufferSize;
  }

  const out = { ...desc, requiredFeatures: features };
  if (Object.keys(clampedLimits).length > 0) {
    out.requiredLimits = clampedLimits;
  } else {
    delete out.requiredLimits;
  }
  return out;
}

/**
 * Request a GPUDevice with clamped limits and automatic fallback if strict limits
 * (e.g. maxImmediateSize or full adapter maxBufferSize) or optional features are
 * rejected by Linux/Wayland/Mesa/RADV/Intel drivers.
 */
export async function requestWebGpuDevice(adapter, desc = {}, origRequestDevice = adapter.requestDevice) {
  const primary = clampDeviceDescriptor(adapter, desc);
  const candidates = [primary];

  if (primary.requiredLimits && 'maxImmediateSize' in primary.requiredLimits) {
    const withoutImmediate = { ...primary, requiredLimits: { ...primary.requiredLimits } };
    delete withoutImmediate.requiredLimits.maxImmediateSize;
    if (Object.keys(withoutImmediate.requiredLimits).length === 0) {
      delete withoutImmediate.requiredLimits;
    }
    candidates.push(withoutImmediate);
  }

  if (primary.requiredLimits) {
    const baselineLimits = { ...primary };
    delete baselineLimits.requiredLimits;
    candidates.push(baselineLimits);
  }

  if (primary.requiredFeatures.some(f => f !== REQUIRED_FEATURE)) {
    const minimal = {
      ...primary,
      requiredFeatures: primary.requiredFeatures.filter(f => f === REQUIRED_FEATURE),
    };
    delete minimal.requiredLimits;
    candidates.push(minimal);
  }

  const seen = new Set();
  let lastErr = null;
  for (let i = 0; i < candidates.length; i++) {
    const candidate = candidates[i];
    const sig = JSON.stringify({
      f: candidate.requiredFeatures,
      l: candidate.requiredLimits || null,
    });
    if (seen.has(sig)) continue;
    seen.add(sig);
    try {
      const device = await origRequestDevice.call(adapter, candidate);
      if (i > 0) {
        console.info(
          'Ramshoot WebGPU: acquired device using fallback limits/features after strict requestDevice failed:',
          lastErr?.message || String(lastErr),
        );
      }
      return device;
    } catch (err) {
      lastErr = err;
    }
  }

  throw new WebGpuUnavailableError(
    'device-failed',
    'WebGPU device initialization failed.',
    lastErr?.message || String(lastErr || ''),
  );
}

function classifyHgfxError(err, hgfx) {
  if (isWebGpuUnavailableError(err)) return err;
  const msg = String(err?.message || err || '');
  if (err?.code === hgfx.ERR_UNSUPPORTED || /no WebGPU adapter|navigator\.gpu|indirect-first-instance|no webgpu context/i.test(msg)) {
    if (/navigator\.gpu/i.test(msg)) return new WebGpuUnavailableError('no-gpu', msg);
    if (/indirect-first-instance/i.test(msg)) return new WebGpuUnavailableError('missing-feature', msg);
    if (/no webgpu context/i.test(msg)) return new WebGpuUnavailableError('no-canvas-context', msg);
    return new WebGpuUnavailableError('no-adapter', msg);
  }
  return err;
}

function temporarilyOverride(obj, key, value) {
  const prev = Object.getOwnPropertyDescriptor(obj, key);
  try {
    Object.defineProperty(obj, key, {
      value,
      configurable: true,
      writable: true,
    });
  } catch {
    return () => {};
  }
  return () => {
    try {
      if (prev) Object.defineProperty(obj, key, prev);
      else delete obj[key];
    } catch {
      // Ignore cleanup failures on locked-down host objects.
    }
  };
}

/**
 * Lightweight menu probe that checks whether a usable WebGPU adapter can be acquired
 * without allocating a GPUDevice or rendering arena.
 */
export async function probeWebGpuSupport(gpu = globalThis.navigator?.gpu) {
  try {
    const pick = await requestWebGpuAdapter(gpu);
    return { ok: true, mode: pick.mode, isFallback: pick.isFallback };
  } catch (err) {
    return {
      ok: false,
      error: isWebGpuUnavailableError(err)
        ? err
        : new WebGpuUnavailableError('no-adapter', err?.message || String(err)),
    };
  }
}

/**
 * Create an hgfx WebGPU context using resilient adapter selection and clamped
 * device creation, translating WebGPU unavailability into WebGpuUnavailableError.
 */
export async function createHgfxContext(hgfx, opts, preselected = null) {
  const pick = preselected || await requestWebGpuAdapter();
  const { adapter } = pick;
  const gpu = globalThis.navigator?.gpu;
  const origRequestDevice = adapter.requestDevice;

  const restoreAdapter = gpu
    ? temporarilyOverride(gpu, 'requestAdapter', async () => adapter)
    : () => {};
  const restoreDevice = typeof origRequestDevice === 'function'
    ? temporarilyOverride(adapter, 'requestDevice', desc => requestWebGpuDevice(adapter, desc, origRequestDevice))
    : () => {};

  try {
    return await hgfx.create(opts);
  } catch (err) {
    throw classifyHgfxError(err, hgfx);
  } finally {
    restoreDevice();
    restoreAdapter();
  }
}
