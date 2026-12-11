// DOM KeyboardEvent.code -> Linux evdev keycode mapping matching client_core/controls.hirsel.
// Zero game logic: purely translates browser key/button identifiers to the evdev & BIND_MOUSE
// codes consumed by client_core.capture_key and client_core.capture_button.

export const BIND_MOUSE = 512;

export const CODE_TO_EVDEV = Object.freeze({
  Escape: 1,
  Digit1: 2,
  Digit2: 3,
  Digit3: 4,
  Digit4: 5,
  Digit5: 6,
  Digit6: 7,
  Digit7: 8,
  Digit8: 9,
  Digit9: 10,
  Digit0: 11,
  Minus: 12,
  Equal: 13,
  Backspace: 14,
  Tab: 15,
  KeyQ: 16,
  KeyW: 17,
  KeyE: 18,
  KeyR: 19,
  KeyT: 20,
  KeyY: 21,
  KeyU: 22,
  KeyI: 23,
  KeyO: 24,
  KeyP: 25,
  BracketLeft: 26,
  BracketRight: 27,
  Enter: 28,
  ControlLeft: 29,
  KeyA: 30,
  KeyS: 31,
  KeyD: 32,
  KeyF: 33,
  KeyG: 34,
  KeyH: 35,
  KeyJ: 36,
  KeyK: 37,
  KeyL: 38,
  Semicolon: 39,
  Quote: 40,
  Backquote: 41,
  ShiftLeft: 42,
  Backslash: 43,
  KeyZ: 44,
  KeyX: 45,
  KeyC: 46,
  KeyV: 47,
  KeyB: 48,
  KeyN: 49,
  KeyM: 50,
  Comma: 51,
  Period: 52,
  Slash: 53,
  ShiftRight: 54,
  AltLeft: 56,
  Space: 57,
  CapsLock: 58,
  F1: 59,
  F2: 60,
  F3: 61,
  F4: 62,
  F5: 63,
  F6: 64,
  F7: 65,
  F8: 66,
  F9: 67,
  F10: 68,
  F11: 87,
  F12: 88,
  ControlRight: 97,
  AltRight: 100,
  ArrowUp: 103,
  ArrowLeft: 105,
  ArrowRight: 106,
  ArrowDown: 108,
});

export function domCodeToEvdev(code) {
  return CODE_TO_EVDEV[code] ?? 0;
}

// DOM PointerEvent.button (0=left, 1=middle, 2=right, 3=back, 4=forward) ->
// client_core BIND_MOUSE + bitIndex (0=primary/fire, 1=secondary/aim, 2=auxiliary, 3=back, 4=fwd).
export function domButtonToBindCode(button) {
  switch (button) {
    case 0: return BIND_MOUSE + 0;
    case 2: return BIND_MOUSE + 1;
    case 1: return BIND_MOUSE + 2;
    case 3: return BIND_MOUSE + 3;
    case 4: return BIND_MOUSE + 4;
    default: return -1;
  }
}
