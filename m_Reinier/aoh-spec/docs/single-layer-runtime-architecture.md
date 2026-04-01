# Single-Layer Runtime Architecture

## Decision

The team decided against having a shim/translation layer. The Android runtime itself is the single layer that traps API calls, executes runtime-resident ones directly, and pipes OH-delegated ones directly into OH code.

## Architecture

```
┌─────────────────────────────────────────────────┐
│  Android App (DEX bytecode)                     │
│  calls: SharedPreferences.getString(key, def)   │
└──────────────────────┬──────────────────────────┘
                       │ method resolution
┌──────────────────────▼──────────────────────────┐
│  Android Runtime (single layer)                 │
│                                                 │
│  Class loader resolves "SharedPreferences" to:  │
│                                                 │
│  ┌─────────────────┐  ┌─────────────────────┐  │
│  │ RUNTIME-RESIDENT│  │ OH-DELEGATED        │  │
│  │                 │  │                     │  │
│  │ View.draw()     │  │ SharedPreferences   │  │
│  │ Canvas.drawText │  │  → resolves to a    │  │
│  │ MotionEvent     │  │    class that calls │  │
│  │ (actual AOSP    │  │    @ohos.data.      │  │
│  │  code runs)     │  │    preferences      │  │
│  │                 │  │    directly          │  │
│  └────────┬────────┘  └─────────┬───────────┘  │
│           │                     │               │
│     draws into            calls directly        │
│           │                     │               │
└───────────┼─────────────────────┼───────────────┘
            ▼                     ▼
     ArkUI XComponent      OH native APIs
     (empty frame)         (@ohos.data.*, etc.)
```

There is no middle layer. The runtime **is** the translation. When the class loader encounters an OH-delegated API, it resolves it to an implementation class that *is* the OH call. Not a shim that wraps the OH call -- the class implementation itself calls OH directly.

This is exactly how WINE works. When a Windows app calls `CreateFile()`, WINE's `kernel32.dll` directly calls Linux `open()`. There's no "shim layer" between them -- the DLL implementation IS the translation.

## What Makes It Feasible

**Runtime-resident APIs:** The runtime ships the actual AOSP code. `View.draw()`, `Canvas`, layout, text rendering -- these execute as real Android code inside the runtime. They draw into the ArkUI-provided frame. Nothing to translate.

**OH-delegated APIs:** The runtime provides replacement class implementations. When the app loads `android.content.SharedPreferences`, the class loader returns a class whose `getString()` method body calls `@ohos.data.preferences` directly. The app never knows. From the bytecode's perspective, it called an Android API and got the right answer back.

**The class loader is the trap:** This is the key insight. You don't need a separate interception mechanism. The runtime already controls what code runs when a class is resolved. For runtime-resident classes, load the AOSP implementation. For OH-delegated classes, load the OH-calling implementation.

## The Hard Parts

**1. Data type boundaries.** When the app passes an `android.os.Bundle` to `onCreate()`, and that Bundle later needs to become an OH `Want` for an OH API call -- where does the conversion happen? In the single-layer model, the Bundle object itself needs to be dual-natured: it *is* a Bundle (the app can call `getInt()` on it) AND it can export its data as a Want when the runtime needs to make an OH call. This means the runtime's replacement classes carry more internal complexity.

**2. Lifecycle state machine compression.** Android has 6 lifecycle states, OH has 4. The runtime needs to synthesize `onStart()`+`onResume()` when OH fires `onForeground()`. This logic lives in the runtime's lifecycle manager -- which is fine, but it's not "zero translation logic." The logic is baked into the runtime rather than sitting in a separate layer.

**3. Cross-cutting concerns.** Threading model differences (Android Looper/Handler vs OH TaskDispatcher), permission models, error semantics. These aren't per-API translations -- they're systemic. The runtime itself needs to bridge these, which makes the runtime more complex.

## Transform Types (Post-Decision)

| Transform | Meaning |
|-----------|---------|
| `direct` | OH API has identical signature, runtime class just calls it |
| `trap-and-call` | Runtime class adapts arguments and calls OH |
| `trap-and-transform` | Runtime class does structural transformation before calling OH |
| `surface-delegate` | Frame handoff to ArkUI XComponent |
| `gap` | No OH equivalent, mitigation required |

## Impact on Spec Engine

The core model -- classify every API as runtime-resident or OH-delegated -- is unchanged. The graph structure, validation pipeline (V1-V6), and self-spec are all unaffected. Changes are vocabulary-level:

1. `transform: 'shim'` removed, replaced by `trap-and-call` and `trap-and-transform`
2. `P-SHIM` pattern renamed to `P-TRAP` (runtime traps the call and routes to OH)
3. Translation rules gain `implementation_class` field -- what class the runtime loads
4. Pipe concept simplified -- always the runtime's internal call path, not separate infrastructure
