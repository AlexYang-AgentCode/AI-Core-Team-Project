# Compile-Time Transformations: Do They Break the Single-Layer Runtime?

## Question

The hard translation cases document identified "compile-time-only transformations" (reflection, dynamic class loading, layout inflation, JNI) as things that cannot happen at runtime. Does this mean the single-layer direct-translation idea breaks down, making CRAFT's shim approach more suitable?

## Answer: No. The single-layer architecture holds.

The key insight: we're building a **custom Android runtime**. The "direct translation" idea means no shim layer *at runtime*. But we always control what goes into the runtime itself. The question is where each transformation happens.

## Analysis Per Case

### Reflection (`Class.forName()`, `Method.invoke()`)

**Not a blocker.**

Our custom Android runtime ships ART (or a modified ART). ART natively supports reflection because it has full runtime type metadata from the DEX files. The APK's DEX bytecode contains all class/method/field descriptors. Reflection works within the runtime because the runtime IS an Android runtime with real class loading.

It only fails in CRAFT because CRAFT is a TypeScript interpreter that doesn't carry full type metadata. This is a non-issue for a real ART-based runtime.

### Dynamic Class Loading (`DexClassLoader`)

**Partially a blocker, solvable.**

`DexClassLoader` loads DEX files from the filesystem at runtime. Our custom runtime can support this because it runs ART, which natively handles DEX loading.

The issue would only arise if dynamically loaded code tries to call OH-delegated APIs that the runtime hasn't prepared replacement classes for. Solution: the runtime's class loader intercepts ALL class resolution, including dynamically loaded classes. Same trap mechanism, applied dynamically.

### Layout Inflation (`LayoutInflater.inflate()`)

**Not a blocker at all.**

`LayoutInflater` parses binary XML from the APK's resources and instantiates View objects. Since all Views are runtime-resident (they run as AOSP code in our runtime, drawing into the ArkUI frame), layout inflation works exactly as it does on stock Android. The inflater creates View objects, the View system lays them out, and they draw into the surface. No OH involvement needed.

### JNI / Native Libraries (`.so` files)

**This IS a potential blocker, but it's a runtime build decision, not an APK modification.**

Android `.so` files are compiled for Android's libc/bionic. Our runtime on OH needs either:
- A bionic compatibility layer (so existing `.so` files can load)
- Or recompilation of native libraries against OH's musl/libc

This is a **build-time decision about the runtime itself**, not about individual APKs. If the runtime ships a bionic-compatible linker, existing JNI libraries work. If not, apps with native code need their native libraries recompiled (but the APK's DEX bytecode is untouched).

The spec engine should model this as a runtime-module dependency, not a per-API translation.

## Why CRAFT's Approach Fails Here

CRAFT is a TypeScript bytecode interpreter. It doesn't have:
- A real class loader (so reflection can't work)
- ART's type metadata (so `Class.forName()` has no data to query)
- Native code execution (so JNI is impossible)
- Binary XML parsing (so layout inflation is stubbed)

These aren't "shim layer" problems. They're problems of CRAFT being an interpreter rather than a real Android runtime. The single-layer runtime, being based on actual ART/AOSP code, sidesteps all of them.

## What the Spec Engine Needs

The compile-time cases don't need new node kinds. They're either:
- **Solved by the runtime being real ART** (reflection, layout inflation) -- model as runtime-module nodes with the ART dependency
- **Build-time runtime decisions** (bionic compatibility, JNI linker) -- model as runtime-module configuration, not per-API translation

The spec engine should distinguish:
- **Runtime-module capabilities**: what the runtime must ship to support a class of APIs (e.g., "ART with full reflection support", "bionic-compatible linker")
- **Runtime-module configuration**: build-time choices about the runtime itself

This is expressible with the current node vocabulary by adding properties to runtime-module nodes. No new node kinds needed for this category.

## The Actually Hard Problems

The compile-time cases are a distraction. The real challenges for the spec engine are:

1. **Stateful sessions** (Camera2, MediaCodec, database transactions)
2. **Sync-to-async boundaries** (SQLite, SharedPreferences)
3. **Concurrency model translation** (synchronized, ThreadLocal, j.u.concurrent)
4. **Protocol translations** (Binder IPC, Parcelable serialization)
5. **Resource lifecycle mismatches** (buffer ownership, pool management)
6. **Ordered event guarantees** (broadcast ordering, lifecycle sequencing)

These are the ones that need the spec engine to grow new vocabulary (sessions, state machines, async boundaries, protocols, wrappers, ordering constraints).

## Summary

| Category | Blocker? | Why not | What handles it |
|----------|----------|---------|-----------------|
| Reflection | No | ART has full type metadata from DEX | Runtime ships ART |
| Dynamic class loading | Partial | ART handles DEX loading; trap mechanism applies dynamically | Runtime class loader |
| Layout inflation | No | Views are runtime-resident; inflation is pure AOSP code | Runtime ships View system |
| JNI / native libs | Potential | Build-time decision about bionic compatibility | Runtime configuration |

None of these require a shim layer. None resurrect CRAFT's architecture. The single-layer runtime handles them by being a real Android runtime, not an interpreter.
