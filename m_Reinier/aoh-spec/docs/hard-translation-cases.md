# Hard Translation Cases: What's Lurking Underneath

## Context

The current spec engine models the simple case well: one Android API maps to one OH API, stateless, same threading model. That covers ~60% of APIs via `direct`, `trap-and-call`, and `trap-and-transform`. This document covers what the engine **cannot currently express** -- the hard 40% that needs richer modeling primitives.

## Sources

- AI-Core-Team: 40,000+ API analysis, 1,805 APIs at difficulty 4-5 across 35 hard cases (H001-H035)
- CRAFT: Implementation experience revealing paradigm mismatches, serialization boundaries, lifecycle race conditions
- Eight root causes identified: R1 (Runtime model), R2 (Concurrency), R3 (UI architecture), R4 (System IPC), R5 (Security), R6 (Hardware), R7 (Storage), R8 (Third-party services)

---

## 1. Stateful Translation Sessions

Many Android APIs aren't single calls. They're **sessions** -- a sequence of calls that share mutable state:

```
// Android Camera2 -- this is a PROTOCOL, not an API call
cameraManager.openCamera(id, callback)     // → state: OPENED
camera.createCaptureSession(surfaces, cb)  // → state: SESSION_READY
session.setRepeatingRequest(request, cb)   // → state: CAPTURING
session.stopRepeating()                    // → state: SESSION_READY
session.close()                            // → state: CLOSED
camera.close()                             // → state: DISCONNECTED
```

The OH equivalent (Camera Kit) has a **different** state machine with different transitions. The runtime can't just trap individual calls -- it must maintain a **session object** that tracks where in the Android state machine the app is, and maps that to the correct position in the OH state machine.

**Affected APIs**: Camera2 (80 APIs), MediaCodec (60 APIs), AudioTrack/AudioRecord (30 APIs), Bluetooth GATT (60 APIs), USB Host (30 APIs), database transactions.

**What the spec engine needs**: Session nodes with state machines, transition maps, and intermediate state storage.

## 2. Sync-to-Async Boundaries

Android's `SQLiteDatabase.rawQuery()` is synchronous and returns a lazy `Cursor`. OH's `RdbStore.querySql()` returns a `Promise<ResultSet>`. The runtime must:

1. Block the calling thread until the promise resolves
2. Wrap the eager `ResultSet` in a lazy `Cursor`-compatible interface
3. Maintain the `Cursor` lifecycle (close, requery, move)

This isn't a simple call translation. It requires a **blocking bridge** and a **wrapper object** that lives across multiple subsequent calls. The same pattern hits SharedPreferences, file I/O, and network operations.

**Affected APIs**: SQLite (40 APIs), SharedPreferences (15 APIs), file I/O, all network operations.

**What the spec engine needs**: Async boundary contracts specifying how blocking/non-blocking semantics are bridged, and wrapper lifecycle descriptions.

## 3. Concurrency Model Translation

This is the deepest problem. Android uses shared-memory multithreading with `synchronized`, `volatile`, `ThreadLocal`, `ExecutorService`, `ConcurrentHashMap`. OH uses an actor model with Workers and message passing.

You can't trap a `synchronized` block -- it's a language keyword, not an API call. The runtime must either:
- Implement a lock/monitor system in its own runtime (since we ship AOSP code, this works for runtime-resident code)
- Or translate concurrent patterns to actor-based equivalents at the API boundary

When a thread that holds a `ConcurrentHashMap` crosses the runtime/OH boundary, the threading contract changes mid-call.

**Affected APIs**: 220 APIs at difficulty 4-5. synchronized (50 APIs), ThreadLocal (20 APIs), java.util.concurrent (150 APIs).

**What the spec engine needs**: Threading contracts on both sides of every translation rule, specifying threading model assumptions and guarantees.

## 4. Protocol-Level Translations (Binder/IPC)

Android Binder IPC isn't an API -- it's a **protocol** with:
- Proxy objects (client-side stubs)
- Binder objects (server-side implementations)
- Parcels (serialization format)
- Death recipients (lifecycle notifications)
- One-way calls (fire-and-forget)
- Transaction codes (method dispatch)

OH RPC has a different protocol. Translating means:
- Regenerating the IDL stubs
- Converting Parcelable field-by-field to MessageParcel
- Mapping death recipients to OH's connection lifecycle
- Preserving transaction ordering guarantees

**Affected APIs**: 320 APIs at difficulty 4-5. Binder/AIDL (60 APIs), ContentProvider (80 APIs), BroadcastReceiver (40 APIs), Notification/PendingIntent (60 APIs).

**What the spec engine needs**: Protocol contract nodes that describe multi-step interaction patterns, serialization formats, and ordering guarantees.

## 5. Compile-Time-Only Transformations

Some things **cannot happen at runtime**:
- **Reflection**: `Class.forName()`, `Method.invoke()` -- ArkTS has no runtime type metadata
- **Dynamic class loading**: `DexClassLoader` -- OH compiles everything statically
- **Layout inflation**: `LayoutInflater.inflate(R.layout.x)` -- OH layouts are compile-time

These need a **build-time pipeline** that transforms the APK before the runtime ever sees it. The spec engine currently has no concept of build-time vs runtime transformation.

**Affected APIs**: 280 APIs at difficulty 4-5. Native libraries/JNI (120 APIs), Reflection (80 APIs), Dynamic class loading (30 APIs), Layout inflation (40 APIs).

**What the spec engine needs**: Build-step nodes that flag compile-time transformations and describe the pre-processing pipeline.

## 6. Resource Lifecycle Mismatches

Android's `MediaCodec` uses a buffer lifecycle:
```
dequeueInputBuffer() → fill buffer → queueInputBuffer()
→ dequeueOutputBuffer() → consume → releaseOutputBuffer()
```

OH's `AVCodec` has different buffer ownership semantics. The runtime needs a **buffer pool adapter** that translates between the two ownership models. Similar patterns in Camera2 (CaptureRequest pipelines), AudioTrack (write buffers), and SurfaceTexture (texture ownership).

**What the spec engine needs**: Resource lifecycle contracts specifying ownership transfer, pool management, and cleanup semantics.

## 7. Ordered Event Guarantees

Android guarantees specific event orderings:
- `onPause` always before `onStop`
- Touch events always on the UI thread
- `BroadcastReceiver` ordered broadcasts delivered in priority order
- ContentObserver notifications after ContentProvider mutations

When piping through OH, some guarantees are lost. OH's `CommonEvent` doesn't support ordered broadcasts. The spec engine needs to model **ordering constraints** and flag when they can't be preserved.

**What the spec engine needs**: Ordering constraint nodes that document guarantees and flag when the OH side cannot preserve them.

---

## Proposed New Node Kinds for the Spec Engine

| Concept | What it models | Example |
|---------|---------------|---------|
| **session** | Multi-call stateful interaction with a state machine | Camera2 capture session, database transaction |
| **state-machine** | States and transitions for a session, with mapping to OH states | Android Activity (6 states) ↔ OH UIAbility (4 states) |
| **async-boundary** | Sync↔async conversion contract with blocking/wrapping semantics | SQLite sync query → RdbStore async promise |
| **threading-contract** | Threading model on each side of a translation | Main thread only, any thread, actor-isolated |
| **protocol** | Multi-step interaction pattern (not just one API call) | Binder IPC, MediaCodec buffer lifecycle |
| **build-step** | Compile-time transformation that must happen before runtime | Reflection target registry, layout pre-compilation |
| **wrapper** | Long-lived adapter object that maintains state across calls | Cursor wrapping ResultSet, Session wrapping CaptureSession |
| **ordering-constraint** | Event ordering guarantee that must be preserved or flagged | onPause before onStop, ordered broadcasts |

## Scale of the Problem

| Category | API Count | Difficulty | Current Engine Coverage |
|----------|-----------|------------|------------------------|
| Simple mapping (direct, trap-and-call) | ~24,000 | 1-2 | Fully modeled |
| Moderate adaptation (trap-and-transform) | ~13,600 | 3 | Partially modeled |
| Stateful sessions | ~260 | 4-5 | Not modeled |
| Sync/async boundaries | ~55 | 3-4 | Not modeled |
| Concurrency model | ~220 | 4-5 | Not modeled |
| Protocol translations | ~320 | 4-5 | Not modeled |
| Compile-time transformations | ~280 | 4-5 | Not modeled |
| Resource lifecycle | ~150 | 4-5 | Not modeled |
| Security/enterprise | ~100 | 4-5 | Not modeled |
| Third-party services (GMS) | ~120 | 5 | Modeled as gaps |
| Hard exclusions (no solution) | ~90 | 5 | Modeled as gaps |
