# Tutorial: Specifying an API with LLM Assistance

This document walks through a complete working session where an engineer uses Claude Code to add the `android.location.LocationManager.requestLocationUpdates()` API to the aoh-spec graph, then shows how the completed spec drives code implementation.

The session is presented as a transcript. Lines prefixed with `>` are what the engineer types in the Claude Code console. Everything else is Claude's response. The engineer never runs commands directly -- Claude reads files, writes XML, runs validation, and fixes problems autonomously.

---

## Part 1: The Working Session

### 1.1 Start with orientation

```
> I want to add location APIs to the spec. Where are we at right now?
```

Claude runs `npm run report` and `npm run query -- stats` on its own and responds:

---

Here's the current state of the spec:

```
Android APIs:    20  (9 runtime, 11 OH-delegated, 0 unclassified)
Translation rules: 9
Patterns:          9
Total nodes:     107
Total edges:      52
```

All 20 APIs are classified, zero unclassified. Ready to add location. Which API do you want to start with?

---

### 1.2 Research the Android API

```
> requestLocationUpdates from LocationManager. Research it and tell me
  what we need.
```

Claude searches AOSP documentation, OH documentation, and reads the existing spec files to understand conventions. It responds:

---

**android.location.LocationManager.requestLocationUpdates()**

**Signature:**
```java
void requestLocationUpdates(String provider, long minTimeMs, float minDistanceM,
                            LocationListener listener)
```

**What it does:** Registers for periodic location updates. The system calls `listener.onLocationChanged(Location)` whenever location changes beyond the specified thresholds. The listener stays registered until `removeUpdates()` is called.

**Threading:** By default, callbacks fire on the calling thread's Looper (usually main thread). There's an overload that accepts a `Looper` or `Executor` to control delivery thread.

**OH equivalent:** `@ohos.geoLocationManager`
```typescript
geoLocationManager.on('locationChange', requestInfo, callback)
```
where `requestInfo` specifies priority/interval and `callback` receives `geoLocationManager.Location`.

**Assessment:** This is a **callback rewiring** pattern (`P-CALLBACK`), not a simple trap-and-call. We need:

**Nodes:**

| ID | Kind | Purpose |
|----|------|---------|
| `AA-LOCATION-UPDATES` | android-api | The Android API being specified |
| `OH-GEO-LOCATION` | oh-api | The OH API it maps to |
| `TR-LOCATION-UPDATES` | translation-rule | How the runtime translates the call |
| `TC-LOCATION-THREAD` | threading-contract | Threading guarantee (main thread on both sides) |

**Edges:**

| ID | Kind | Source | Target |
|----|------|--------|--------|
| `LOC-E-DEL` | delegates-to | AA-LOCATION-UPDATES | TR-LOCATION-UPDATES |
| `LOC-E-PRD` | produces | TR-LOCATION-UPDATES | OH-GEO-LOCATION |
| `LOC-E-PAT` | instance-of | TR-LOCATION-UPDATES | P-CALLBACK |
| `TC-LOC-E1` | constrains | TC-LOCATION-THREAD | TR-LOCATION-UPDATES |

The `P-CALLBACK` pattern already exists. No new patterns needed. Want me to generate the XML and add it?

---

### 1.3 Generate and save the XML

```
> Yes, go ahead.
```

Claude creates the file `spec/elements/rules-location.xml`:

---

I've created `spec/elements/rules-location.xml` with the following content:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<spec-elements>

  <!-- ═══ OH-Delegated: Location APIs ═══
       Android location APIs trapped by the runtime and routed to OH.
       Callback-based: the runtime rewires Android LocationListener
       to OH geoLocationManager event subscription. -->

  <!-- ─── Android APIs ──────────────────────────────── -->

  <node id="AA-LOCATION-UPDATES" kind="android-api">
    <name>LocationManager.requestLocationUpdates()</name>
    <description>Registers for periodic location updates via a LocationListener
    callback. Listener remains active until removeUpdates() is called.</description>
    <signature>android.location.LocationManager.requestLocationUpdates(String,
    long, float, LocationListener)</signature>
    <category>location</category>
    <complexity>3</complexity>
    <api-level>1</api-level>
  </node>

  <!-- ─── OH APIs ──────────────────────────────────── -->

  <node id="OH-GEO-LOCATION" kind="oh-api">
    <name>@ohos.geoLocationManager</name>
    <description>OH location service. on('locationChange', request, callback)
    for continuous updates. off('locationChange', callback) to
    unregister.</description>
    <signature>geoLocationManager.on('locationChange', requestInfo,
    callback)</signature>
    <module>@ohos.geoLocationManager</module>
    <category>location</category>
  </node>

  <!-- ─── Translation Rules ────────────────────────── -->

  <node id="TR-LOCATION-UPDATES" kind="translation-rule">
    <name>requestLocationUpdates -> on('locationChange')</name>
    <description>Runtime's LocationManager class traps
    requestLocationUpdates(). Converts the Android LocationListener to
    an OH callback, maps minTime/minDistance to OH LocationRequest
    fields, and calls geoLocationManager.on(). The runtime maintains a
    map of Android listeners to OH callbacks so that removeUpdates()
    can call off().</description>
    <transform>trap-and-call</transform>
    <confidence>theoretical</confidence>
    <implementation-class>com.aoh.runtime.location.LocationManagerImpl</implementation-class>
    <source-pattern>locationManager.requestLocationUpdates(provider,
    minTimeMs, minDistanceM, listener)</source-pattern>
    <target-pattern>geoLocationManager.on('locationChange',
    { priority, timeInterval, distanceInterval }, callback)</target-pattern>
    <data-transform>provider string ignored (OH uses priority-based
    selection). minTimeMs -> timeInterval (ms). minDistanceM ->
    distanceInterval (m). Android Location -> OH Location: latitude,
    longitude, altitude, accuracy, time fields map directly. Speed,
    bearing map to speed, direction.</data-transform>
    <threading-model>Android: callback on caller's Looper (default main).
    OH: callback on main thread. Guarantee preserved for default
    case.</threading-model>
    <error-semantics>SecurityException if location permission not granted
    on either side.</error-semantics>
  </node>

  <!-- ─── Threading Contract ───────────────────────── -->

  <node id="TC-LOCATION-THREAD" kind="threading-contract">
    <name>Location callback threading</name>
    <description>Android delivers location callbacks on the registering
    thread's Looper (default: main thread). OH delivers on the main
    thread. For the default case, the guarantee is preserved.</description>
    <android_threading>caller-looper (default main)</android_threading>
    <oh_threading>main-thread</oh_threading>
    <guarantees_preserved>Preserved for the default (main thread) case.
    If the Android app explicitly specifies a background Looper, the
    runtime must post the OH callback result to that Looper. This
    requires the runtime to track per-listener delivery
    threads.</guarantees_preserved>
  </node>

  <!-- ─── Edges ────────────────────────────────────── -->

  <edge id="LOC-E-DEL" kind="delegates-to"
        source="AA-LOCATION-UPDATES" target="TR-LOCATION-UPDATES"/>
  <edge id="LOC-E-PRD" kind="produces"
        source="TR-LOCATION-UPDATES" target="OH-GEO-LOCATION"/>
  <edge id="LOC-E-PAT" kind="instance-of"
        source="TR-LOCATION-UPDATES" target="P-CALLBACK"/>
  <edge id="TC-LOC-E1" kind="constrains"
        source="TC-LOCATION-THREAD" target="TR-LOCATION-UPDATES"/>

</spec-elements>
```

Now let me validate.

---

### 1.4 Validate

Claude runs `npm run validate` automatically after writing the file:

---

```
╔══════════════════════════════════════════╗
║     aoh-spec Validation Pipeline         ║
╚══════════════════════════════════════════╝

  Graph: 112 nodes, 56 edges
  Invariants: 42 defined

  ✓ integrity: 0 errors, 0 warnings
  ✓ invariants: 0 errors, 0 warnings

  Result: ALL INVARIANTS HOLD
```

Clean pass. The graph grew from 107 to 112 nodes, 52 to 56 edges.

```
═══ aoh-spec Coverage Report ═══

Android APIs:    21
  Runtime:       9
  OH-delegated:  12
  Unclassified:  0
  Gaps:          3
```

Location is fully specified. `AA-LOCATION-UPDATES` now appears in the delegated list.

---

### 1.5 What if validation fails?

Let's say Claude had forgotten the `instance-of` edge. The validator would report:

```
  ✗ invariants: 1 error, 0 warnings

  FAILED INVARIANTS:

  [ERROR] AOH-INV-RULE-HAS-PATTERN
    Every non-gap translation-rule must be instance-of a pattern.
    Violating node: TR-LOCATION-UPDATES

  Result: INVARIANTS VIOLATED
```

Claude sees this, identifies the missing edge, adds it to the XML file, and re-validates -- all without the engineer intervening. The engineer sees:

---

Validation failed: `AOH-INV-RULE-HAS-PATTERN` for `TR-LOCATION-UPDATES`. The rule is missing an `instance-of` edge to a pattern. This is a callback rewiring, so it should link to `P-CALLBACK`. I've added the edge and re-validated. Clean pass now.

---

The engineer only intervenes if a decision is ambiguous (e.g., "is this a trap-and-call or a callback rewiring?"). Mechanical fixes are handled autonomously.

---

## Part 2: A Hard Case -- Adding a Stateful Session

Not all APIs are simple. Here's a shorter example showing how the same workflow handles a stateful API.

### 2.1 Research

```
> Specify android.media.MediaRecorder. It has a strict state machine.
```

Claude researches and responds:

---

MediaRecorder has a strict state machine: `INITIAL -> INITIALIZED -> DATASOURCE_CONFIGURED -> PREPARED -> RECORDING -> RELEASED`.

The OH equivalent is `@ohos.multimedia.media (AVRecorder)` with states: `IDLE -> CONFIGURED -> PREPARED -> STARTED -> STOPPED -> RELEASED`.

This is a **session** (stateful multi-call API) with an **async boundary** -- OH's `AVRecorder.prepare()`, `start()`, and `stop()` return promises while Android's `MediaRecorder` equivalents are synchronous.

I need to create:
- `android-api` node for MediaRecorder
- `oh-api` node for AVRecorder
- `translation-rule` node
- `session` node with both state machines and state map
- `async-boundary` node for the sync-to-promise bridge
- All required edges

Want me to generate the XML?

---

### 2.2 Generate and validate

```
> Yes.
```

Claude writes `spec/elements/rules-media.xml`, runs validation, and reports back. If an invariant fails (e.g., missing `<transitions>` in the session node), Claude fixes it autonomously and re-validates:

---

I've created `spec/elements/rules-media.xml` with the MediaRecorder session, async boundary, and translation rule.

First validation failed: `AOH-INV-SESSION-HAS-TRANSITIONS` -- I'd left the `<transitions>` element incomplete. I've added the full transition table and re-validated. Clean pass.

```
Android APIs:    22
  Runtime:       9
  OH-delegated:  13
  Unclassified:  0
```

---

The engineer's total input was two messages. Claude handled research, XML generation, validation, error fixing, and re-validation.

---

## Part 3: From Spec to Code

The spec does not generate code. It is the **contract** that code must satisfy. Here is how a completed spec entry drives implementation.

### 3.1 What the spec tells the implementor

Take the location translation rule we just created. It contains everything needed to write the runtime class:

| Spec field | What it tells you |
|------------|-------------------|
| `implementation-class` | **Which class to write**: `com.aoh.runtime.location.LocationManagerImpl` |
| `instance-of P-CALLBACK` | **Which pattern to follow**: callback rewiring (see pattern template) |
| `source-pattern` | **What the Android app calls**: `locationManager.requestLocationUpdates(provider, minTimeMs, minDistanceM, listener)` |
| `target-pattern` | **What the runtime class must call**: `geoLocationManager.on('locationChange', { priority, timeInterval, distanceInterval }, callback)` |
| `data-transform` | **How to convert arguments**: `minTimeMs` -> `timeInterval`, `minDistanceM` -> `distanceInterval`, `Location` field mapping |
| `threading-model` | **Threading contract**: deliver on caller's Looper by default, post from OH main thread if needed |
| `error-semantics` | **Error handling**: `SecurityException` if permission missing |

The `P-CALLBACK` pattern template adds:

> Runtime class resolves `setOnXListener()` by storing the callback, then registers with OH's event system. When OH fires the event, the runtime class invokes the stored Android callback.

### 3.2 Writing the implementation class

The engineer asks Claude to write the code, using the spec as the contract:

```
> Now write the Java class for LocationManagerImpl based on the spec
  you just created. Follow the P-CALLBACK pattern.
```

Claude reads the spec XML it just wrote, reads the `P-CALLBACK` pattern template from `patterns.xml`, and generates:

```java
package com.aoh.runtime.location;

import android.location.Location;
import android.location.LocationListener;
import android.os.Looper;

// This class is loaded by the runtime's class loader when
// the app calls android.location.LocationManager methods.
// It IS the translation -- no shim layer.

public class LocationManagerImpl {

    // Map Android listeners to OH callbacks for later removal
    private final Map<LocationListener, Callback> listenerMap = new HashMap<>();

    public void requestLocationUpdates(
            String provider,        // ignored -- OH uses priority-based selection
            long minTimeMs,
            float minDistanceM,
            LocationListener listener) {

        // 1. Convert Android parameters to OH request
        LocationRequest request = new LocationRequest();
        request.timeInterval = minTimeMs;          // spec: minTimeMs -> timeInterval
        request.distanceInterval = minDistanceM;    // spec: minDistanceM -> distanceInterval
        request.priority = LocationRequest.PRIORITY_BALANCED_POWER_ACCURACY;

        // 2. Store the Android listener, create OH callback (P-CALLBACK pattern)
        Looper deliveryLooper = Looper.myLooper();  // spec: threading-model
        Callback ohCallback = (ohLocation) -> {
            // 3. Convert OH Location -> Android Location (spec: data-transform)
            Location androidLocation = convertLocation(ohLocation);
            // 4. Deliver on the original Looper (spec: threading contract)
            new Handler(deliveryLooper).post(() ->
                listener.onLocationChanged(androidLocation)
            );
        };
        listenerMap.put(listener, ohCallback);

        // 5. Register with OH (spec: target-pattern)
        geoLocationManager.on("locationChange", request, ohCallback);
    }

    public void removeUpdates(LocationListener listener) {
        Callback ohCallback = listenerMap.remove(listener);
        if (ohCallback != null) {
            geoLocationManager.off("locationChange", ohCallback);
        }
    }

    private Location convertLocation(GeoLocation ohLoc) {
        Location loc = new Location("oh");
        loc.setLatitude(ohLoc.latitude);       // spec: fields map directly
        loc.setLongitude(ohLoc.longitude);
        loc.setAltitude(ohLoc.altitude);
        loc.setAccuracy(ohLoc.accuracy);
        loc.setTime(ohLoc.timeStamp);
        loc.setSpeed((float) ohLoc.speed);     // spec: speed -> speed
        loc.setBearing((float) ohLoc.direction); // spec: bearing -> direction
        return loc;
    }
}
```

Every line traces back to a spec field. The spec is the source of truth; the code is the realization.

### 3.3 The spec-to-code pipeline

```
┌─────────────────────┐
│   aoh-spec graph    │  The specification (XML)
│   (this project)    │  - What gets translated
│                     │  - How it gets translated
│                     │  - What contracts must hold
└────────┬────────────┘
         │
         │  Spec fields drive implementation:
         │  - implementation-class  ->  which file to create
         │  - instance-of pattern   ->  which code shape to follow
         │  - source/target-pattern ->  the method signatures
         │  - data-transform        ->  argument conversion logic
         │  - threading-model       ->  thread dispatch code
         │  - error-semantics       ->  exception handling
         │
         ▼
┌─────────────────────┐
│   Runtime classes    │  The implementation (Java)
│   (craft project)   │  - Loaded by the custom class loader
│                     │  - Each class IS the translation
│                     │  - No shim layer, no separate translator
└────────┬────────────┘
         │
         │  Class loader resolves android.location.LocationManager
         │  to com.aoh.runtime.location.LocationManagerImpl
         │
         ▼
┌─────────────────────┐
│   Running APK       │  The app (unmodified)
│   on OpenHarmony    │  - Calls LocationManager.requestLocationUpdates()
│                     │  - Gets location callbacks
│                     │  - Never knows it's on OH
└─────────────────────┘
```

### 3.4 The spec constrains code generation

The spec is designed to be machine-readable. Claude reads the spec XML directly and uses it as a structured contract when generating code. This is why the workflow scales:

1. The spec fields constrain what Claude can generate -- it cannot hallucinate API mappings because the `target-pattern`, `data-transform`, and `threading-model` are explicit.
2. The invariants guarantee the spec is internally consistent before code is generated.
3. Code review reduces to checking each decision against the corresponding spec field.

### 3.5 Verifying implementation against spec

After code is written, the spec remains the reference for review:

| Review question | Spec field to check |
|-----------------|---------------------|
| Does the class have the right package/name? | `implementation-class` |
| Does it call the right OH API? | `target-pattern`, `produces` edge |
| Does it convert arguments correctly? | `data-transform` |
| Does it handle threading correctly? | `threading-model`, threading-contract node |
| Does it follow the right structural pattern? | `instance-of` pattern, pattern `template` |
| Does it handle errors correctly? | `error-semantics` |

If the implementation diverges from the spec, either the code is wrong or the spec needs updating. There is no third option.

---

## Part 4: The Complete Loop

Here is the full cycle for each API. The engineer drives decisions; Claude handles execution.

```
1. IDENTIFY   ─  "What's unclassified? Show me the report."
                  Claude runs queries and reports current coverage.

2. RESEARCH   ─  "Research [API]. What does it do? What's the OH
                  equivalent? Simple or hard?"
                  Claude investigates both platforms and proposes
                  classification + node/edge plan.

3. APPROVE    ─  "Yes, go ahead." or "No, it should be runtime-
                  resident because [reason]."
                  Engineer makes the architectural call.

4. GENERATE   ─  Claude writes the XML file with all nodes and edges.
                  For hard cases, adds session/async-boundary/wrapper
                  nodes alongside the translation rule.

5. VALIDATE   ─  Claude runs npm run validate immediately after
                  writing. If invariants fail, Claude fixes the XML
                  and re-validates. Engineer only sees the result.

6. IMPLEMENT  ─  "Now write the Java class for [implementation-class]
                  based on the spec."
                  Claude reads the spec it just wrote and generates
                  code that traces every decision to a spec field.

7. REVIEW     ─  Engineer reviews code against spec fields.
                  Spec is the source of truth.
```

A typical API takes two messages from the engineer ("research X" and "go ahead") plus one optional message for code generation. The 42 invariants catch errors that both humans and LLMs miss. The spec accumulates into a complete, verified blueprint for the entire Android-to-OH translation.
