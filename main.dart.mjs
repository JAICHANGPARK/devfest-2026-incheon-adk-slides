// Compiles a dart2wasm-generated main module from `source` which can then
// be instantiated via the `instantiate` method.
//
// `source` needs to be a `Response` object (or promise thereof) e.g. created
// via the `fetch()` JS API.
export async function compileStreaming(source) {
  const builtins = {builtins: ['js-string'], importedStringConstants: ''};
  return new CompiledApp(
      await _compileStreaming(source, builtins), builtins);
}

// Compiles a dart2wasm-generated wasm module from `bytes` which is then
// instantiable via the `instantiate` method.
export async function compile(bytes) {
  const builtins = {builtins: ['js-string'], importedStringConstants: ''};
  return new CompiledApp(await WebAssembly.compile(bytes, builtins), builtins);
}

let _isCompileStreamingSupported;
async function _compileStreaming(source, builtins) {
  _isCompileStreamingSupported ??= WebAssembly.compileStreaming(
    new Response(
      new Uint8Array([0,97,115,109,1,0,0,0,1,4,1,96,0,0,2,23,1,14,119,97,115,109,58,106,115,45,115,116,114,105,110,103,4,99,97,115,116,0,0]),
      {headers: {'Content-Type': 'application/wasm'}},
    ),
    builtins,
  ).then(() => false, (e) => e instanceof WebAssembly.CompileError);
  if (await _isCompileStreamingSupported) {
    return WebAssembly.compileStreaming(source, builtins);
  }
  return WebAssembly.compile(await (await source).arrayBuffer(), builtins);
}

class CompiledApp {
  constructor(module, builtins) {
    this.module = module;
    this.builtins = builtins;
  }

  // The second argument is an options object containing:
  // `loadDeferredModules` is a JS function that takes an array of module names
  //   matching wasm files produced by the dart2wasm compiler. It also takes a
  //   callback that should be invoked for each loaded module with 2 arguments:
  //   (1) the module name, (2) the loaded module in a format supported by
  //   `WebAssembly.compile` or `WebAssembly.compileStreaming`. The callback
  //   returns a Promise that resolves when the module is instantiated.
  //   loadDeferredModules should return a Promise that resolves when all the
  //   modules have been loaded and the callback promises have resolved.
  // `loadDeferredId` is a JS function that takes load ID produced by the
  //   compiler when the `use-load-ids` option is passed. Each load ID maps to
  //   one or more wasm files as specified in the emitted JSON file. It also
  //   takes a callback that should be invoked for each loaded module with 2
  //   arguments: (1) the module name, (2) the loaded module in a format
  //   supported by `WebAssembly.compile` or `WebAssembly.compileStreaming`.
  //   The callback returns a Promise that resolves when the module is
  //   instantiated.
  //   loadDeferredId should return a Promise that resolves when all the
  //   modules have been loaded and the callback promises have resolved.
  async instantiate(additionalImports, {loadDeferredModules, loadDeferredId} = {}) {
    let dartInstance;

    // Prints to the console
    function printToConsole(value) {
      if (typeof dartPrint == "function") {
        dartPrint(value);
        return;
      }
      if (typeof console == "object" && typeof console.log != "undefined") {
        console.log(value);
        return;
      }
      if (typeof print == "function") {
        print(value);
        return;
      }

      throw "Unable to print message: " + value;
    }

    // A special symbol attached to functions that wrap Dart functions.
    const jsWrappedDartFunctionSymbol = Symbol("JSWrappedDartFunction");

    function finalizeWrapper(dartFunction, wrapped) {
      wrapped.dartFunction = dartFunction;
      wrapped[jsWrappedDartFunctionSymbol] = true;
      return wrapped;
    }

    // Imports
    const dart2wasm = {
            AB: x0 => new Int16Array(x0),
      AC: (o, start, length) => new Uint8ClampedArray(o.buffer, o.byteOffset + start, length),
      AD: x0 => x0.width,
      AE: (o, p) => p in o,
      AF: x0 => x0.key,
      AG: (x0,x1) => x0.go(x1),
      AH: x0 => x0.clipboard,
      AI: () => globalThis.WeakRef,
      AJ: x0 => x0.close(),
      AK: (x0,x1,x2,x3,x4,x5,x6,x7,x8,x9,x10) => x0.compressedTexSubImage3D(x1,x2,x3,x4,x5,x6,x7,x8,x9,x10),
      AL: (x0,x1,x2,x3,x4,x5,x6,x7,x8) => x0.copyTexSubImage2D(x1,x2,x3,x4,x5,x6,x7,x8),
      AM: (x0,x1,x2,x3,x4,x5) => x0.uniformMatrix3fv(x1,x2,x3,x4,x5),
      AN: x0 => x0.metaKey,
      B: s => printToConsole(s),
      BB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI16ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      BC: (o, start, length) => new Uint8Array(o.buffer, o.byteOffset + start, length),
      BD: x0 => x0.screen,
      BE: (x0,x1) => { x0.textContent = x1 },
      BF: x0 => x0.identifier,
      BG: (x0,x1) => x0.querySelectorAll(x1),
      BH: (x0,x1) => x0.writeText(x1),
      BI: (a, i) => a.splice(i, 1),
      BJ: (o, p, v) => o[p] = v,
      BK: (x0,x1,x2,x3,x4,x5,x6,x7,x8) => x0.compressedTexSubImage2D(x1,x2,x3,x4,x5,x6,x7,x8),
      BL: (x0,x1) => x0.deleteFramebuffer(x1),
      BM: (x0,x1,x2,x3,x4) => x0.uniform1fv(x1,x2,x3,x4),
      BN: x0 => x0.altKey,
      C: Function.prototype.call.bind(Number.prototype.toString),
      CB: x0 => new Uint16Array(x0),
      CC: (o, start, length) => new Int8Array(o.buffer, o.byteOffset + start, length),
      CD: o => {
        if (o === null || o === undefined) return 0;
        if (typeof(o) === 'string') return 1;
        return 2;
      },
      CE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      CF: x0 => x0.touches,
      CG: (x0,x1) => x0.requestAnimationFrame(x1),
      CH: x0 => x0.unlock(),
      CI: a => a.pop(),
      CJ: x0 => x0.height,
      CK: (x0,x1,x2,x3,x4,x5,x6,x7,x8,x9,x10,x11) => x0.texSubImage3D(x1,x2,x3,x4,x5,x6,x7,x8,x9,x10,x11),
      CL: (x0,x1) => x0.deleteTexture(x1),
      CM: (x0,x1,x2,x3,x4) => x0.uniform2fv(x1,x2,x3,x4),
      CN: x0 => x0.ctrlKey,
      D: Function.prototype.call.bind(BigInt.prototype.toString),
      DB: x0 => new Int32Array(x0),
      DC: (x0,x1) => x0.querySelector(x1),
      DD: x0 => x0.tabIndex,
      DE: x0 => x0.matches,
      DF: x0 => x0.pressure,
      DG: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      DH: (x0,x1) => x0.lock(x1),
      DI: (a, i) => a.splice(i, 1)[0],
      DJ: x0 => x0.width,
      DK: (x0,x1,x2,x3,x4,x5,x6,x7,x8,x9) => x0.texSubImage2D(x1,x2,x3,x4,x5,x6,x7,x8,x9),
      DL: (x0,x1) => x0.enable(x1),
      DM: (x0,x1,x2,x3,x4) => x0.uniform3fv(x1,x2,x3,x4),
      DN: x0 => x0.isComposing,
      E: (exn) => {
        let stackString = exn.toString();
        let frames = stackString.split('\n');
        let drop = 4;
        if (frames[0].startsWith('Error')) {
            drop += 1;
        }
        return frames.slice(drop).join('\n');
      },
      EB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI32ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      EC: (x0,x1) => x0.item(x1),
      ED: (x0,x1) => x0.contains(x1),
      EE: (x0,x1) => x0.matchMedia(x1),
      EF: x0 => x0.tiltY,
      EG: x0 => x0.now(),
      EH: x0 => x0.orientation,
      EI: (o, offsetInBytes, lengthInBytes) => {
        var dst = new ArrayBuffer(lengthInBytes);
        new Uint8Array(dst).set(new Uint8Array(o, offsetInBytes, lengthInBytes));
        return new DataView(dst);
      },
      EJ: (x0,x1,x2,x3,x4,x5) => x0.createImageBitmap(x1,x2,x3,x4,x5),
      EK: (x0,x1) => x0.activeTexture(x1),
      EL: x0 => x0.createProgram(),
      EM: (x0,x1,x2,x3,x4) => x0.uniform4fv(x1,x2,x3,x4),
      EN: x0 => x0.code,
      F: () => new Error().stack,
      FB: x0 => new Uint32Array(x0),
      FC: x0 => x0.length,
      FD: x0 => x0.activeElement,
      FE: x0 => x0.matches,
      FF: x0 => x0.tiltX,
      FG: x0 => x0.performance,
      FH: (x0,x1) => x0.querySelector(x1),
      FI: (a, s, e) => a.slice(s, e),
      FJ: (x0,x1,x2) => x0.createImageBitmap(x1,x2),
      FK: (x0,x1,x2) => x0.bindTexture(x1,x2),
      FL: x0 => x0.createVertexArray(),
      FM: (x0,x1,x2) => x0.uniform1f(x1,x2),
      FN: x0 => x0.repeat,
      G: s => JSON.stringify(s),
      GB: x0 => new Float32Array(x0),
      GC: (x0,x1) => x0.querySelectorAll(x1),
      GD: x0 => x0.parentNode,
      GE: o => typeof o === 'function' && o[jsWrappedDartFunctionSymbol] === true,
      GF: x0 => x0.pointerType,
      GG: (d, digits) => d.toFixed(digits),
      GH: (x0,x1) => { x0.title = x1 },
      GI: () => {
        return typeof process != "undefined" &&
               Object.prototype.toString.call(process) == "[object process]" &&
               process.platform == "win32"
      },
      GJ: (x0,x1) => x0.createImageBitmap(x1),
      GK: (x0,x1) => x0.getParameter(x1),
      GL: (x0,x1,x2) => x0.attachShader(x1,x2),
      GM: (x0,x1,x2,x3) => x0.bindBufferBase(x1,x2,x3),
      GN: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      H: Function.prototype.call.bind(Number.prototype.toString),
      HB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmF32ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      HC: (x0,x1) => x0.getAttribute(x1),
      HD: x0 => x0.tagName,
      HE: f => f.dartFunction,
      HF: x0 => x0.pointerId,
      HG: x0 => x0.maxHeight,
      HH: (x0,x1) => x0.vibrate(x1),
      HI: () => {
        // On browsers return `globalThis.location.href`
        if (globalThis.location != null) {
          return globalThis.location.href;
        }
        return null;
      },
      HJ: x0 => new Blob(x0),
      HK: (o, t) => typeof o === t,
      HL: (x0,x1) => x0.linkProgram(x1),
      HM: (x0,x1) => x0.deleteProgram(x1),
      HN: x0 => x0.extraAssets,
      I: Function.prototype.call.bind(String.prototype.indexOf),
      IB: x0 => new Float64Array(x0),
      IC: x0 => x0.remove(),
      ID: x0 => x0.target,
      IE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      IF: x0 => x0.getCoalescedEvents(),
      IG: x0 => x0.maxWidth,
      IH: x0 => x0.arrayBuffer(),
      II: x0 => x0.pop(),
      IJ: x0 => x0.close(),
      IK: x0 => x0.createTexture(),
      IL: (x0,x1,x2) => x0.getProgramParameter(x1,x2),
      IM: (x0,x1,x2) => x0.getUniformBlockIndex(x1,x2),
      IN: x0 => x0.fontManifest,
      J: (s, p, i) => s.lastIndexOf(p, i),
      JB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmF64ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      JC: (x0,x1) => x0.appendChild(x1),
      JD: x0 => x0.clientY,
      JE: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      JF: s => s.trimLeft(),
      JG: x0 => x0.minHeight,
      JH: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof ArrayBuffer) return 1;
        if (globalThis.SharedArrayBuffer !== undefined &&
            o instanceof SharedArrayBuffer) {
          return 2;
        }
        return 3;
      },
      JI: x0 => x0.abort(),
      JJ: x0 => x0.naturalHeight,
      JK: (x0,x1,x2,x3,x4,x5,x6) => x0.texStorage3D(x1,x2,x3,x4,x5,x6),
      JL: (x0,x1) => x0.getProgramInfoLog(x1),
      JM: (x0,x1,x2,x3) => x0.uniformBlockBinding(x1,x2,x3),
      JN: x0 => x0.assetManifest,
      K: (exn) => {
        if (exn instanceof Error) {
          return exn.stack;
        } else {
          return null;
        }
      },
      KB: x0 => new ArrayBuffer(x0),
      KC: (x0,x1) => x0.append(x1),
      KD: x0 => x0.clientX,
      KE: (p, s, f) => p.then(s, (e) => f(e, e === undefined)),
      KF: (x0,x1) => x0[x1],
      KG: x0 => x0.minWidth,
      KH: x0 => x0.status,
      KI: () => new AbortController(),
      KJ: x0 => x0.naturalWidth,
      KK: (x0,x1,x2,x3,x4,x5) => x0.texStorage2D(x1,x2,x3,x4,x5),
      KL: (x0,x1,x2) => x0.getUniformLocation(x1,x2),
      KM: (x0,x1,x2,x3) => x0.getActiveUniformBlockParameter(x1,x2,x3),
      KN: x0 => x0.buildConfig,
      L: o => o === undefined,
      LB: (x0,x1,x2) => new Uint8Array(x0,x1,x2),
      LC: (x0,x1,x2,x3) => x0.setProperty(x1,x2,x3),
      LD: (x0,x1,x2) => x0.addEventListener(x1,x2),
      LE: (o, i) => o[i],
      LF: x0 => x0.index,
      LG: (x0,x1) => x0.removeProperty(x1),
      LH: (x0,x1) => x0.fetch(x1),
      LI: (x0,x1,x2,x3,x4,x5) => ({method: x0,headers: x1,body: x2,credentials: x3,redirect: x4,signal: x5}),
      LJ: (x0,x1) => { x0.src = x1 },
      LK: (x0,x1,x2,x3) => x0.texParameteri(x1,x2,x3),
      LL: x0 => x0.height,
      LM: (x0,x1,x2,x3) => x0.bindAttribLocation(x1,x2,x3),
      LN: x0 => x0.length,
      M: o => String(o),
      MB: (x0,x1,x2) => new DataView(x0,x1,x2),
      MC: x0 => x0.style,
      MD: (x0,x1,x2) => x0.setAttribute(x1,x2),
      ME: o => o.length,
      MF: s => s.toUpperCase(),
      MG: (x0,x1) => x0.add(x1),
      MH: x0 => x0.content,
      MI: (x0,x1) => globalThis.fetch(x0,x1),
      MJ: x0 => x0.displayHeight,
      MK: x0 => x0.createRenderbuffer(),
      ML: x0 => x0.width,
      MM: (x0,x1) => x0.cullFace(x1),
      MN: x0 => x0.getReader(),
      N: (c) =>
      queueMicrotask(() => dartInstance.exports.$invokeCallback(c)),
      NB: (o, p) => o[p],
      NC: x0 => x0.debugShowSemanticsNodes,
      ND: (x0,x1) => x0.closest(x1),
      NE: o => {
        if (o === undefined) return 1;
        var type = typeof o;
        if (type === 'boolean') return 2;
        if (type === 'number') return 3;
        if (type === 'string') return 4;
        if (o instanceof Array) return 5;
        if (ArrayBuffer.isView(o)) {
          if (o instanceof Int8Array) return 6;
          if (o instanceof Uint8Array) return 7;
          if (o instanceof Uint8ClampedArray) return 8;
          if (o instanceof Int16Array) return 9;
          if (o instanceof Uint16Array) return 10;
          if (o instanceof Int32Array) return 11;
          if (o instanceof Uint32Array) return 12;
          if (o instanceof Float32Array) return 13;
          if (o instanceof Float64Array) return 14;
          if (o instanceof DataView) return 15;
        }
        if (o instanceof ArrayBuffer) return 16;
        // Feature check for `SharedArrayBuffer` before doing a type-check.
        if (globalThis.SharedArrayBuffer !== undefined &&
            o instanceof SharedArrayBuffer) {
            return 17;
        }
        if (o instanceof Promise) return 18;
        return 19;
      },
      NF: x0 => x0.flags,
      NG: x0 => x0.data,
      NH: x0 => x0.document,
      NI: (x0,x1) => x0.get(x1),
      NJ: x0 => x0.displayWidth,
      NK: (x0,x1,x2) => x0.bindRenderbuffer(x1,x2),
      NL: (x0,x1) => ({premultiplyAlpha: x0,colorSpaceConversion: x1}),
      NM: (x0,x1) => x0.frontFace(x1),
      NN: x0 => x0.value,
      O: (x0,x1) => x0.didCreateEngineInitializer(x1),
      OB: (o) => new DataView(o.buffer, o.byteOffset, o.byteLength),
      OC: o => o,
      OD: (ms, c) =>
      setTimeout(() => dartInstance.exports.$invokeCallback(c),ms),
      OE: x0 => x0.language,
      OF: (a, s) => a.join(s),
      OG: (x0,x1) => x0.removeAttribute(x1),
      OH: () => typeof dartUseDateNowForTicks !== "undefined",
      OI: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1,x2) { return wasmFunction(f,arguments.length,x0,x1,x2) }),
      OJ: x0 => x0.duration,
      OK: (x0,x1,x2,x3,x4,x5) => x0.renderbufferStorageMultisample(x1,x2,x3,x4,x5),
      OL: (x0,x1) => { x0.resizeQuality = x1 },
      OM: (x0,x1,x2,x3,x4) => x0.clearColor(x1,x2,x3,x4),
      ON: x0 => x0.done,
      P: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      PB: Function.prototype.call.bind(Object.getOwnPropertyDescriptor(DataView.prototype, 'byteLength').get),
      PC: o => {
        if (o === undefined || o === null) return 0;
        if (typeof o === 'boolean') return 1;
        return 2;
      },
      PD: (handle) => clearTimeout(handle),
      PE: (x0,x1,x2,x3) => x0.register(x1,x2,x3),
      PF: (x0,x1) => x0.error(x1),
      PG: (x0,x1) => { x0.value = x1 },
      PH: () => Date.now(),
      PI: (x0,x1) => x0.forEach(x1),
      PJ: (x0,x1) => ({frameIndex: x0,completeFramesOnly: x1}),
      PK: (x0,x1) => new OffscreenCanvas(x0,x1),
      PL: (x0,x1) => { x0.resizeHeight = x1 },
      PM: (x0,x1) => x0.depthMask(x1),
      PN: x0 => x0.read(),
      Q: (wasmFunction,f) => finalizeWrapper(f, function() { return wasmFunction(f,arguments.length) }),
      QB: o => o.byteOffset,
      QC: (x0,x1) => x0.warn(x1),
      QD: x0 => x0.maxTouchPoints,
      QE: () => globalThis.window.FinalizationRegistry,
      QF: () => globalThis.console,
      QG: (x0,x1) => { x0.value = x1 },
      QH: () => 1000 * performance.now(),
      QI: x0 => x0.name,
      QJ: (x0,x1) => x0.decode(x1),
      QK: (x0,x1,x2,x3,x4,x5) => ({alpha: x0,depth: x1,stencil: x2,antialias: x3,preserveDrawingBuffer: x4,powerPreference: x5}),
      QL: (x0,x1) => { x0.resizeWidth = x1 },
      QM: (x0,x1) => x0.clearDepth(x1),
      QN: x0 => x0.body,
      R: (x0,x1) => ({initializeEngine: x0,autoStart: x1}),
      RB: o => o.buffer,
      RC: x0 => x0.console,
      RD: x0 => x0.platform,
      RE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      RF: s => s.trimRight(),
      RG: x0 => x0.value,
      RH: x0 => new Uint8Array(x0),
      RI: x0 => x0.statusText,
      RJ: x0 => x0.image,
      RK: (x0,x1,x2) => x0.getContext(x1,x2),
      RL: (x0,x1,x2) => x0.insertBefore(x1,x2),
      RM: (x0,x1) => x0.stencilMask(x1),
      RN: x0 => x0.assetBase,
      S: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      SB: Function.prototype.call.bind(DataView.prototype.getUint8),
      SC: () => globalThis.window,
      SD: s => new Date(s * 1000).getTimezoneOffset() * 60,
      SE: x0 => new window.FinalizationRegistry(x0),
      SF: x0 => x0.blur(),
      SG: x0 => x0.selectionDirection,
      SH: (x0,x1,x2) => x0.slice(x1,x2),
      SI: x0 => x0.url,
      SJ: x0 => x0.close(),
      SK: (x0,x1) => x0.getExtension(x1),
      SL: x0 => x0.id,
      SM: (x0,x1) => x0.clearStencil(x1),
      SN: x0 => x0.loader,
      T: x0 => new Promise(x0),
      TB: (b, o) => new DataView(b, o),
      TC: (o, c) => o instanceof c,
      TD: Date.now,
      TE: (x0,x1) => x0.unregister(x1),
      TF: x0 => x0.button,
      TG: x0 => x0.selectionStart,
      TH: (x0,x1) => x0.decode(x1),
      TI: x0 => x0.status,
      TJ: (x0,x1,x2,x3,x4) => ({type: x0,data: x1,premultiplyAlpha: x2,colorSpaceConversion: x3,preferAnimation: x4}),
      TK: (x0,x1,x2) => x0.pixelStorei(x1,x2),
      TL: x0 => x0.offsetHeight,
      TM: (x0,x1) => x0.clear(x1),
      TN: () => globalThis._flutter,
      U: (x0,x1,x2) => x0.call(x1,x2),
      UB: (b, o, l) => new DataView(b, o, l),
      UC: (x0,x1) => x0.exec(x1),
      UD: (x0,x1) => x0.contains(x1),
      UE: x0 => x0.preventDefault(),
      UF: (x0,x1) => x0.prepend(x1),
      UG: x0 => x0.selectionEnd,
      UH: (x0,x1) => x0.adoptText(x1),
      UI: x0 => x0.cancel(),
      UJ: x0 => new window.ImageDecoder(x0),
      UK: (x0,x1,x2) => x0.clipControlEXT(x1,x2),
      UL: x0 => x0.offsetWidth,
      UM: (x0,x1,x2,x3,x4,x5) => x0.framebufferTextureLayer(x1,x2,x3,x4,x5),
      V: (constructor, args) => {
        const factoryFunction = constructor.bind.apply(
            constructor, [null, ...args]);
        return new factoryFunction();
      },
      VB: Function.prototype.call.bind(DataView.prototype.getFloat64),
      VC: x0 => x0.length,
      VD: (decoder, codeUnits) => decoder.decode(codeUnits),
      VE: x0 => x0.parent,
      VF: x0 => x0.parentElement,
      VG: x0 => x0.value,
      VH: x0 => x0.first(),
      VI: x0 => x0.getReader(),
      VJ: x0 => x0.name,
      VK: (x0,x1) => x0.createShader(x1),
      VL: x0 => x0.stopPropagation(),
      VM: (x0,x1,x2,x3,x4) => x0.framebufferRenderbuffer(x1,x2,x3,x4),
      W: x0 => new Array(x0),
      WB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Float64Array) return 1;
        return 2;
      },
      WC: (x0,x1) => { x0.lastIndex = x1 },
      WD: () => new TextDecoder("utf-8", {fatal: true}),
      WE: x0 => x0.timeStamp,
      WF: x0 => x0.innerHeight,
      WG: x0 => x0.selectionDirection,
      WH: x0 => x0.next(),
      WI: x0 => x0.read(),
      WJ: x0 => x0.repetitionCount,
      WK: (x0,x1,x2) => x0.shaderSource(x1,x2),
      WL: x0 => x0.disabled,
      WM: (x0,x1) => x0.checkFramebufferStatus(x1),
      X: o => [o],
      XB: Function.prototype.call.bind(DataView.prototype.setFloat64),
      XC: (s, m) => {
        try {
          return new RegExp(s, m);
        } catch (e) {
          return String(e);
        }
      },
      XD: () => new TextDecoder("utf-8", {fatal: false}),
      XE: (x0,x1) => x0.hasAttribute(x1),
      XF: x0 => x0.innerWidth,
      XG: x0 => x0.selectionStart,
      XH: x0 => x0.current(),
      XI: x0 => x0.value,
      XJ: x0 => x0.frameCount,
      XK: (x0,x1) => x0.compileShader(x1),
      XL: (x0,x1) => { x0.min = x1 },
      XM: (x0,x1,x2,x3,x4) => x0.drawArraysInstanced(x1,x2,x3,x4),
      Y: (o0, o1) => [o0, o1],
      YB: Function.prototype.call.bind(DataView.prototype.setUint8),
      YC: o => o instanceof RegExp,
      YD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmI8ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      YE: x0 => x0.type,
      YF: x0 => x0.height,
      YG: x0 => x0.selectionEnd,
      YH: (x0,x1) => new Intl.v8BreakIterator(x0,x1),
      YI: x0 => x0.done,
      YJ: x0 => x0.selectedTrack,
      YK: (x0,x1) => x0.deleteShader(x1),
      YL: (x0,x1) => { x0.max = x1 },
      YM: (x0,x1,x2) => x0.getAttribLocation(x1,x2),
      Z: (o0, o1, o2) => [o0, o1, o2],
      ZB: (t, s) => t.set(s),
      ZC: (string, times) => string.repeat(times),
      ZD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmI16ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      ZE: (x0,x1) => x0.getModifierState(x1),
      ZF: x0 => x0.width,
      ZG: (x0,x1) => { x0.name = x1 },
      ZH: x0 => x0.v8BreakIterator,
      ZI: x0 => x0.body,
      ZJ: x0 => x0.completed,
      ZK: (x0,x1,x2) => x0.getShaderParameter(x1,x2),
      ZL: (x0,x1) => { x0.disabled = x1 },
      ZM: (x0,x1) => x0.enableVertexAttribArray(x1),
      a: (o0, o1, o2, o3) => [o0, o1, o2, o3],
      aB: Function.prototype.call.bind(DataView.prototype.setFloat32),
      aC: x0 => x0.dotAll,
      aD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmI32ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      aE: x0 => x0.buttons,
      aF: x0 => x0.clientHeight,
      aG: (x0,x1) => { x0.placeholder = x1 },
      aH: () => globalThis.Intl,
      aI: x0 => x0.headers,
      aJ: x0 => x0.ready,
      aK: (x0,x1) => x0.getShaderInfoLog(x1),
      aL: (x0,x1) => { x0.scrollLeft = x1 },
      aM: (x0,x1,x2,x3,x4,x5,x6) => x0.vertexAttribPointer(x1,x2,x3,x4,x5,x6),
      b: (x0,x1,x2) => { x0[x1] = x2 },
      bB: Function.prototype.call.bind(DataView.prototype.getFloat32),
      bC: x0 => x0.unicode,
      bD: (s) => +s,
      bE: x0 => x0.ctrlKey,
      bF: x0 => x0.clientWidth,
      bG: (x0,x1) => { x0.autocomplete = x1 },
      bH: (x0,x1) => x0.segment(x1),
      bI: x0 => x0.signal,
      bJ: x0 => x0.tracks,
      bK: (x0,x1) => x0.getShaderSource(x1),
      bL: (x0,x1) => { x0.spellcheck = x1 },
      bM: (x0,x1) => x0.deleteVertexArray(x1),
      c: o => o,
      cB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Float32Array) return 1;
        return 2;
      },
      cC: x0 => x0.ignoreCase,
      cD: s => {
        if (!/^\s*[+-]?(?:Infinity|NaN|(?:\.\d+|\d+(?:\.\d*)?)(?:[eE][+-]?\d+)?)\s*$/.test(s)) {
          return NaN;
        }
        return parseFloat(s);
      },
      cE: x0 => x0.getBoundingClientRect(),
      cF: x0 => x0.isConnected,
      cG: (x0,x1) => { x0.type = x1 },
      cH: x0 => x0.index,
      cI: (x0,x1) => x0.createElement(x1),
      cJ: () => globalThis.window.ImageDecoder,
      cK: x0 => ({cache: x0}),
      cL: (x0,x1) => { x0.disabled = x1 },
      cM: (x0,x1,x2,x3,x4,x5) => x0.vertexAttribIPointer(x1,x2,x3,x4,x5),
      d: (o, p) => o[p],
      dB: Function.prototype.call.bind(DataView.prototype.setUint32),
      dC: x0 => x0.multiline,
      dD: s => s.trim(),
      dE: x0 => x0.y,
      dF: x0 => x0.head,
      dG: (x0,x1) => { x0.name = x1 },
      dH: x0 => x0.next(),
      dI: (x0,x1) => x0.append(x1),
      dJ: (x0,x1,x2,x3) => x0.putImageData(x1,x2,x3),
      dK: (x0,x1,x2) => x0.fetch(x1,x2),
      dL: x0 => x0.canvasKitMaximumSurfaces,
      dM: (x0,x1,x2) => x0.vertexAttribDivisor(x1,x2),
      e: () => globalThis,
      eB: Function.prototype.call.bind(DataView.prototype.getUint32),
      eC: (string, token) => string.split(token),
      eD: x0 => x0.classList,
      eE: x0 => x0.x,
      eF: (x0,x1) => { x0.content = x1 },
      eG: (x0,x1) => { x0.placeholder = x1 },
      eH: x0 => x0.value,
      eI: (x0,x1,x2) => x0.insertRule(x1,x2),
      eJ: x0 => x0.arrayBuffer(),
      eK: x0 => x0.arrayBuffer(),
      eL: x0 => x0.nextSibling,
      eM: (x0,x1,x2,x3,x4,x5) => x0.drawElementsInstanced(x1,x2,x3,x4,x5),
      f: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      fB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Uint32Array) return 1;
        return 2;
      },
      fC: o => o instanceof Array,
      fD: x0 => x0.relatedTarget,
      fE: x0 => x0.top,
      fF: (x0,x1) => { x0.name = x1 },
      fG: (x0,x1) => { x0.scrollTop = x1 },
      fH: x0 => x0.done,
      fI: (x0,x1) => x0.add(x1),
      fJ: (x0,x1) => x0.transferFromImageBitmap(x1),
      fK: x0 => x0.ok,
      fL: (x0,x1) => x0.debug(x1),
      fM: (x0,x1,x2,x3,x4) => x0.drawElements(x1,x2,x3,x4),
      g: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      gB: Function.prototype.call.bind(DataView.prototype.setInt32),
      gC: (a, i, v) => a[i] = v,
      gD: x0 => x0.hasFocus(),
      gE: x0 => x0.left,
      gF: (x0,x1) => x0.removeChild(x1),
      gG: (x0,x1,x2) => x0.setSelectionRange(x1,x2),
      gH: (o, m, a) => o[m].apply(o, a),
      gI: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      gJ: x0 => x0.rasterEndMilliseconds,
      gK: () => globalThis.window,
      gL: x0 => x0.clearMarks(),
      gM: (x0,x1) => x0.depthFunc(x1),
      h: (x0,x1) => ({addView: x0,removeView: x1}),
      hB: Function.prototype.call.bind(DataView.prototype.getInt32),
      hC: (a, i) => a[i],
      hD: x0 => x0.shiftKey,
      hE: x0 => x0.scrollTop,
      hF: x0 => x0.firstChild,
      hG: (x0,x1,x2) => x0.setSelectionRange(x1,x2),
      hH: x0 => x0.iterator,
      hI: (x0,x1,x2) => x0.addEventListener(x1,x2),
      hJ: x0 => x0.rasterStartMilliseconds,
      hK: (wasmFunction,f) => finalizeWrapper(f, function() { return wasmFunction(f,arguments.length) }),
      hL: x0 => x0.clearMeasures(),
      hM: (x0,x1,x2,x3,x4) => x0.scissor(x1,x2,x3,x4),
      i: (l, r) => l === r,
      iB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Int32Array) return 1;
        return 2;
      },
      iC: a => a.length,
      iD: x0 => x0.body,
      iE: x0 => x0.offsetTop,
      iF: x0 => x0.viewConstraints,
      iG: s => {
        if (/[[\]{}()*+?.\\^$|]/.test(s)) {
            s = s.replace(/[[\]{}()*+?.\\^$|]/g, '\\$&');
        }
        return s;
      },
      iH: () => globalThis.Symbol,
      iI: x0 => x0.preventDefault(),
      iJ: x0 => x0.imageBitmaps,
      iK: (o) => {
        const typeofValue = typeof o;
        return (typeofValue === 'object') ||
            typeofValue === 'function';
      },
      iL: (x0,x1) => x0.parse(x1),
      iM: (x0,x1,x2) => x0.blendEquationSeparate(x1,x2),
      j: x0 => x0.random(),
      jB: o => o instanceof Uint16Array,
      jC: (x0,x1) => x0.test(x1),
      jD: x0 => x0.visibilityState,
      jE: x0 => x0.scrollLeft,
      jF: x0 => x0.hostElement,
      jG: x0 => x0.keyCode,
      jH: (x0,x1) => new Intl.Segmenter(x0,x1),
      jI: x0 => x0.createRange(),
      jJ: (x0,x1) => { x0.height = x1 },
      jK: (x0,x1,x2,x3) => x0.bufferSubData(x1,x2,x3),
      jL: (x0,x1,x2) => x0.mark(x1,x2),
      jM: (x0,x1,x2,x3,x4) => x0.blendFuncSeparate(x1,x2,x3,x4),
      k: o => o,
      kB: Function.prototype.call.bind(DataView.prototype.setUint16),
      kC: x0 => x0.userAgent,
      kD: (x0,x1,x2) => x0.removeEventListener(x1,x2),
      kE: x0 => x0.offsetLeft,
      kF: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      kG: (x0,x1) => x0.scrollIntoView(x1),
      kH: x0 => x0.Segmenter,
      kI: (x0,x1) => x0.selectNode(x1),
      kJ: (x0,x1) => { x0.width = x1 },
      kK: (x0,x1) => x0.bindVertexArray(x1),
      kL: (x0,x1,x2,x3) => x0.measure(x1,x2,x3),
      kM: (x0,x1,x2) => x0.depthRange(x1,x2),
      l: o => {
        if (o === undefined || o === null) return 0;
        if (typeof o === 'number') return 1;
        return 2;
      },
      lB: Function.prototype.call.bind(DataView.prototype.getUint16),
      lC: x0 => x0.navigator,
      lD: x0 => x0.disconnect(),
      lE: x0 => x0.offsetParent,
      lF: x0 => ({runApp: x0}),
      lG: x0 => x0.multiViewEnabled,
      lH: x0 => x0.buffer,
      lI: x0 => x0.getSelection(),
      lJ: x0 => x0.convertToBlob(),
      lK: (x0,x1,x2) => x0.bindBuffer(x1,x2),
      lL: () => globalThis.JSON,
      lM: (x0,x1,x2,x3,x4) => x0.stencilFuncSeparate(x1,x2,x3,x4),
      m: () => globalThis.Math,
      mB: o => o instanceof Int16Array,
      mC: Function.prototype.call.bind(String.prototype.toLowerCase),
      mD: x0 => new Intl.Locale(x0),
      mE: x0 => x0.offsetY,
      mF: Function.prototype.call.bind(DataView.prototype.getBigInt64),
      mG: (x0,x1) => x0.replaceWith(x1),
      mH: x0 => x0.wasmMemory,
      mI: x0 => x0.removeAllRanges(),
      mJ: (x0,x1,x2) => new ImageData(x0,x1,x2),
      mK: x0 => x0.createBuffer(),
      mL: x0 => x0.clearMarks,
      mM: (x0,x1,x2,x3,x4) => x0.stencilOpSeparate(x1,x2,x3,x4),
      n: (x0,x1,x2,x3) => x0.addEventListener(x1,x2,x3),
      nB: Function.prototype.call.bind(DataView.prototype.setInt16),
      nC: Object.is,
      nD: x0 => x0.region,
      nE: x0 => x0.offsetX,
      nF: Function.prototype.call.bind(DataView.prototype.setBigInt64),
      nG: (x0,x1) => { x0.className = x1 },
      nH: () => globalThis.window._flutter_skwasmInstance,
      nI: (x0,x1) => x0.addRange(x1),
      nJ: (x0,x1) => x0.getContext(x1),
      nK: (x0,x1,x2,x3) => x0.bufferData(x1,x2,x3),
      nL: x0 => x0.clearMeasures,
      nM: (x0,x1,x2) => x0.stencilMaskSeparate(x1,x2),
      o: b => !!b,
      oB: Function.prototype.call.bind(DataView.prototype.getInt16),
      oC: x0 => x0.vendor,
      oD: x0 => x0.script,
      oE: (o, p, r) => o.replace(p, () => r),
      oF: (o, start, length) => new BigInt64Array(o.buffer, o.byteOffset + start, length),
      oG: (x0,x1) => { x0.tabIndex = x1 },
      oH: () => new TextDecoder(),
      oI: () => globalThis.window,
      oJ: (x0,x1) => new OffscreenCanvas(x0,x1),
      oK: x0 => new Blob(x0),
      oL: x0 => x0.mark,
      oM: (x0,x1) => x0.deleteRenderbuffer(x1),
      p: () => globalThis.document,
      pB: o => o instanceof Uint8ClampedArray,
      pC: (x0,x1) => x0.createTextNode(x1),
      pD: x0 => x0.language,
      pE: (o, p, r) => o.replaceAll(p, () => r),
      pF: (x0,x1,x2,x3) => x0.pushState(x1,x2,x3),
      pG: (x0,x1) => { x0.action = x1 },
      pH: (map, o, v) => map.set(o, v),
      pI: (x0,x1) => { x0.innerText = x1 },
      pJ: x0 => x0.allocationSize(),
      pK: (x0,x1,x2) => x0.createImageBitmap(x1,x2),
      pL: x0 => x0.measure,
      pM: x0 => x0.transferToImageBitmap(),
      q: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      qB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Uint8Array) return 1;
        return 2;
      },
      qC: (x0,x1) => { x0.id = x1 },
      qD: x0 => x0.languages,
      qE: x0 => x0.deltaMode,
      qF: x0 => x0.history,
      qG: (x0,x1) => { x0.method = x1 },
      qH: (map, o) => map.get(o),
      qI: x0 => x0.offsetY,
      qJ: (x0,x1) => x0.copyTo(x1),
      qK: x0 => x0.close(),
      qL: () => globalThis.performance,
      qM: (x0,x1,x2,x3,x4) => x0.colorMask(x1,x2,x3,x4),
      r: (x0,x1) => x0.focus(x1),
      rB: Function.prototype.call.bind(DataView.prototype.setInt8),
      rC: (x0,x1) => { x0.nonce = x1 },
      rD: (x0,x1) => x0.observe(x1),
      rE: x0 => x0.deltaY,
      rF: x0 => x0.search,
      rG: (x0,x1) => { x0.noValidate = x1 },
      rH: () => new WeakMap(),
      rI: x0 => x0.offsetX,
      rJ: (x0,x1) => { x0.height = x1 },
      rK: x0 => x0.createFramebuffer(),
      rL: (x0,x1,x2) => x0.fenceSync(x1,x2),
      rM: (x0,x1) => { x0.height = x1 },
      s: () => ({}),
      sB: Function.prototype.call.bind(DataView.prototype.getInt8),
      sC: x0 => x0.nonce,
      sD: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      sE: x0 => x0.deltaX,
      sF: x0 => x0.location,
      sG: x0 => x0.click(),
      sH: x0 => x0.debugSkipFontRetryDelay,
      sI: x0 => x0.button,
      sJ: (x0,x1) => { x0.width = x1 },
      sK: (x0,x1) => x0.isEnabled(x1),
      sL: x0 => x0.flush(),
      sM: x0 => x0.height,
      t: (o, p, v) => o[p] = v,
      tB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Int8Array) return 1;
        return 2;
      },
      tC: () => globalThis.window.flutterConfiguration,
      tD: x0 => new ResizeObserver(x0),
      tE: x0 => x0.wheelDeltaY,
      tF: x0 => x0.pathname,
      tG: (x0,x1) => x0.getElementsByClassName(x1),
      tH: (x0,x1,x2) => x0.set(x1,x2),
      tI: x0 => x0.classList,
      tJ: (x0,x1) => x0.toDataURL(x1),
      tK: (x0,x1) => x0.disable(x1),
      tL: (x0,x1,x2,x3) => x0.clientWaitSync(x1,x2,x3),
      tM: (x0,x1) => { x0.width = x1 },
      u: () => [],
      uB: (o, start, length) => new Float64Array(o.buffer, o.byteOffset + start, length),
      uC: (x0,x1) => x0.attachShadow(x1),
      uD: (x0,x1) => x0.getPropertyValue(x1),
      uE: x0 => x0.wheelDeltaX,
      uF: (x0,x1,x2,x3) => x0.replaceState(x1,x2,x3),
      uG: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmF32ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      uH: x0 => x0.fontFallbackBaseUrl,
      uI: (x0,x1) => { x0.height = x1 },
      uJ: (x0,x1,x2,x3) => x0.drawImage(x1,x2,x3),
      uK: (x0,x1) => x0.useProgram(x1),
      uL: (x0,x1) => x0.deleteSync(x1),
      uM: x0 => x0.width,
      v: (a, i) => a.push(i),
      vB: (o, start, length) => new Float32Array(o.buffer, o.byteOffset + start, length),
      vC: (x0,x1) => x0.createElement(x1),
      vD: x0 => globalThis.parseFloat(x0),
      vE: x0 => x0.bottom,
      vF: o => {
        const proto = Object.getPrototypeOf(o);
        return proto === Object.prototype || proto === null;
      },
      vG: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmF64ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      vH: (handle) => clearInterval(handle),
      vI: (x0,x1) => { x0.width = x1 },
      vJ: (x0,x1,x2,x3,x4,x5,x6,x7,x8,x9) => x0.drawImage(x1,x2,x3,x4,x5,x6,x7,x8,x9),
      vK: (x0,x1,x2) => x0.uniform1i(x1,x2),
      vL: (x0,x1,x2,x3,x4,x5,x6,x7,x8,x9,x10) => x0.blitFramebuffer(x1,x2,x3,x4,x5,x6,x7,x8,x9,x10),
      vM: (a, l) => a.length = l,
      w: x0 => new Int8Array(x0),
      wB: (o, start, length) => new Uint32Array(o.buffer, o.byteOffset + start, length),
      wC: x0 => x0.scale,
      wD: (x0,x1) => x0.getComputedStyle(x1),
      wE: x0 => x0.right,
      wF: o => Object.keys(o),
      wG: (x0,x1) => x0.dispatchEvent(x1),
      wH: (ms, c) =>
      setInterval(() => dartInstance.exports.$invokeCallback(c), ms),
      wI: x0 => x0.style,
      wJ: (x0,x1) => x0.getContext(x1),
      wK: (x0,x1,x2) => x0.bindFramebuffer(x1,x2),
      wL: (x0,x1,x2,x3) => x0.texParameterf(x1,x2,x3),
      wM: (x0,x1) => x0.deleteBuffer(x1),
      x: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI8ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      xB: (o, start, length) => new Int32Array(o.buffer, o.byteOffset + start, length),
      xC: x0 => x0.visualViewport,
      xD: x0 => x0.documentElement,
      xE: x0 => x0.clientY,
      xF: x0 => x0.state,
      xG: (x0,x1) => x0.createEvent(x1),
      xH: () => Date.now(),
      xI: x0 => x0.sheet,
      xJ: x0 => x0.format,
      xK: (x0,x1,x2,x3,x4,x5) => x0.framebufferTexture2D(x1,x2,x3,x4,x5),
      xL: (x0,x1,x2,x3,x4,x5) => x0.bindBufferRange(x1,x2,x3,x4,x5),
      xM: x0 => x0.hostElement,
      y: x0 => new Uint8Array(x0),
      yB: (o, start, length) => new Uint16Array(o.buffer, o.byteOffset + start, length),
      yC: x0 => x0.devicePixelRatio,
      yD: x0 => x0.computedStyleMap(),
      yE: x0 => x0.clientX,
      yF: x0 => x0.hash,
      yG: (x0,x1,x2,x3) => x0.initEvent(x1,x2,x3),
      yH: x0 => new WeakRef(x0),
      yI: x0 => x0.head,
      yJ: (x0,x1,x2,x3,x4) => x0.getImageData(x1,x2,x3,x4),
      yK: (x0,x1,x2,x3,x4) => x0.viewport(x1,x2,x3,x4),
      yL: (x0,x1,x2,x3,x4,x5) => x0.uniformMatrix4fv(x1,x2,x3,x4,x5),
      yM: x0 => x0.location,
      z: x0 => new Uint8ClampedArray(x0),
      zB: (o, start, length) => new Int16Array(o.buffer, o.byteOffset + start, length),
      zC: x0 => x0.height,
      zD: (x0,x1) => x0.get(x1),
      zE: x0 => x0.changedTouches,
      zF: x0 => x0.state,
      zG: x0 => x0.readText(),
      zH: x0 => x0.deref(),
      zI: () => globalThis.document,
      zJ: x0 => x0.data,
      zK: (x0,x1,x2,x3) => x0.drawArrays(x1,x2,x3),
      zL: (x0,x1,x2,x3,x4,x5) => x0.uniformMatrix2fv(x1,x2,x3,x4,x5),
      zM: (x0,x1) => x0.getModifierState(x1),

    };

    const baseImports = {
      _: dart2wasm,
      Math: Math,
      Date: Date,
      Object: Object,
      Array: Array,
      Reflect: Reflect,
      WebAssembly: {
        JSTag: WebAssembly.JSTag,
      },
      "": new Proxy({}, { get(_, prop) { return prop; } }),

    };

    

    dartInstance = await WebAssembly.instantiate(this.module, {
      ...baseImports,
      ...additionalImports,
      
    });

    return new InstantiatedApp(this, dartInstance);
  }
}

class InstantiatedApp {
  constructor(compiledApp, instantiatedModule) {
    this.compiledApp = compiledApp;
    this.instantiatedModule = instantiatedModule;
  }

  // Call the main function with the given arguments.
  invokeMain(...args) {
    this.instantiatedModule.exports.$invokeMain(args);
  }
}
