# aoh-spec Manual

## How to Use the Android-to-OpenHarmony Specification and Verification Engine

This manual explains how to use aoh-spec to specify and verify the custom Android runtime that runs unmodified APKs on OpenHarmony. The engine is designed to be operated with the assistance of an LLM (Claude Code or similar), which reads Android API documentation, proposes spec elements, and iterates with the engineer until the graph passes all invariants.

---

## 1. The Core Workflow

The workflow is a loop:

```
1. Identify an Android API or subsystem to specify
2. Ask the LLM to research it and propose spec elements
3. Add the proposed XML nodes and edges to spec/elements/
4. Run the validator
5. Fix any invariant violations
6. Repeat
```

The engine enforces completeness. Every API must be classified. Every rule must follow a pattern. Every session must have a state machine. The invariants catch what you forget.

---

## 2. Setting Up

```bash
cd /mnt/e/andriod_oh/aoh-spec
npm install --no-bin-links
```

Three commands:

```bash
npm run validate     # Run the invariant pipeline
npm run query        # Query the graph
npm run report       # Coverage summary
```

Query subcommands:

```bash
npm run query -- runtime       # What stays in the runtime
npm run query -- delegated     # What gets piped to OH
npm run query -- unclassified  # What's missing classification
npm run query -- invariants    # List all invariants
npm run query -- stats         # Node/edge counts by kind
```

---

## 3. Adding a Simple API (The 60% Case)

Most Android APIs follow one of the simple patterns. Here's how to add one.

### Step 1: Ask the LLM to research the API

Prompt:

> Research `android.net.ConnectivityManager.getActiveNetwork()`. What does it do, what are its threading constraints, and what is the OpenHarmony equivalent?

The LLM reads AOSP docs, OH docs, and proposes the classification.

### Step 2: Create the spec elements

Based on the LLM's research, write the XML. For an OH-delegated API:

```xml
<!-- In spec/elements/rules-network.xml -->

<node id="AA-GET-ACTIVE-NETWORK" kind="android-api">
  <name>ConnectivityManager.getActiveNetwork()</name>
  <description>Returns the Network object for the current active network.</description>
  <signature>android.net.ConnectivityManager.getActiveNetwork()</signature>
  <category>network</category>
  <complexity>2</complexity>
</node>

<node id="OH-NET-CONNECTION" kind="oh-api">
  <name>@ohos.net.connection</name>
  <description>OH network connection management.</description>
  <signature>connection.getDefaultNet()</signature>
  <module>@ohos.net.connection</module>
  <category>network</category>
</node>

<node id="TR-GET-ACTIVE-NETWORK" kind="translation-rule">
  <name>getActiveNetwork → getDefaultNet</name>
  <description>Runtime's ConnectivityManager class calls OH's connection.getDefaultNet() directly.</description>
  <transform>trap-and-call</transform>
  <confidence>theoretical</confidence>
  <implementation_class>com.aoh.runtime.net.ConnectivityManagerImpl</implementation_class>
  <source_pattern>connectivityManager.getActiveNetwork()</source_pattern>
  <target_pattern>connection.getDefaultNet()</target_pattern>
  <data_transform>Android Network object → OH NetHandle</data_transform>
</node>

<edge id="NET-E-DEL" kind="delegates-to" source="AA-GET-ACTIVE-NETWORK" target="TR-GET-ACTIVE-NETWORK"/>
<edge id="NET-E-PRD" kind="produces" source="TR-GET-ACTIVE-NETWORK" target="OH-NET-CONNECTION"/>
<edge id="NET-E-PAT" kind="instance-of" source="TR-GET-ACTIVE-NETWORK" target="P-TRAP"/>
```

For a runtime-resident API:

```xml
<node id="AA-VIEW-SET-ALPHA" kind="android-api">
  <name>View.setAlpha(float)</name>
  <description>Sets the opacity of the view. Stays in the runtime -- AOSP code runs as-is.</description>
  <signature>android.view.View.setAlpha(float)</signature>
  <category>graphics</category>
  <complexity>1</complexity>
</node>

<edge id="GFX-E-ALPHA" kind="classified-as" source="AA-VIEW-SET-ALPHA" target="RT-VIEW-SYSTEM"/>
```

### Step 3: Run the validator

```bash
npm run validate
```

If you forgot an edge (e.g., no `instance-of` linking the rule to a pattern), the invariant `AOH-INV-RULE-HAS-PATTERN` catches it. Fix and re-run.

### Step 4: Ask the LLM to verify

> Does this spec for ConnectivityManager.getActiveNetwork() look correct? Are there threading considerations? Does getDefaultNet() return a synchronous result or a promise?

The LLM may flag that `getDefaultNet()` is async, which means you need an async-boundary node. The loop continues.

---

## 4. Adding a Hard Case

### 4.1 Sessions (Stateful Multi-Call APIs)

When an Android API is a sequence of calls with shared state (Camera2, database transactions, Bluetooth GATT), model it as a session.

Prompt for the LLM:

> Research the Android Camera2 capture session lifecycle. What states does it have? What are the transitions? What is the OH Camera Kit equivalent and how do its states map?

Then write:

```xml
<node id="SESS-CAMERA2" kind="session">
  <name>Camera2 Capture Session</name>
  <description>The Camera2 capture pipeline. App opens camera, creates session, issues capture requests, closes session.</description>
  <android_states>CLOSED, OPENED, SESSION_CONFIGURED, CAPTURING, SESSION_READY, DISCONNECTED</android_states>
  <oh_states>RELEASED, CONFIGURED, RUNNING, STOPPED</oh_states>
  <state_map>CLOSED -> RELEASED; OPENED -> RELEASED; SESSION_CONFIGURED -> CONFIGURED; CAPTURING -> RUNNING; SESSION_READY -> STOPPED; DISCONNECTED -> RELEASED</state_map>
  <transitions>CLOSED -[openCamera]-> OPENED; OPENED -[createCaptureSession]-> SESSION_CONFIGURED; SESSION_CONFIGURED -[setRepeatingRequest]-> CAPTURING; CAPTURING -[stopRepeating]-> SESSION_READY; SESSION_READY -[close]-> CLOSED; OPENED -[close]-> CLOSED</transitions>
  <intermediate_storage>Pending capture requests, surface list, active capture callbacks, camera characteristics cache</intermediate_storage>
</node>

<!-- Session governs these APIs -->
<edge id="SESS-CAM-E1" kind="governs" source="SESS-CAMERA2" target="AA-OPEN-CAMERA"/>
<edge id="SESS-CAM-E2" kind="governs" source="SESS-CAMERA2" target="AA-CREATE-SESSION"/>
<edge id="SESS-CAM-E3" kind="governs" source="SESS-CAMERA2" target="AA-SET-REPEATING"/>
```

The invariants enforce:
- `AOH-INV-SESSION-HAS-STATES`: Both state lists must be non-empty
- `AOH-INV-SESSION-HAS-MAP`: State mapping must be defined
- `AOH-INV-SESSION-HAS-TRANSITIONS`: Transition table must be defined
- `AOH-INV-SESSION-GOVERNED`: Must govern at least one android-api

### 4.2 Async Boundaries

When a sync Android API maps to an async OH API:

```xml
<node id="AB-SQLITE-QUERY" kind="async-boundary">
  <name>SQLite sync-to-async boundary</name>
  <description>Android SQLiteDatabase.rawQuery() is synchronous. OH RdbStore.querySql() returns a Promise. The runtime blocks the caller until the promise resolves.</description>
  <android_model>sync-blocking</android_model>
  <oh_model>promise</oh_model>
  <bridge_strategy>block-on-promise</bridge_strategy>
</node>

<edge id="AB-SQL-E1" kind="bridges" source="AB-SQLITE-QUERY" target="TR-SQLITE"/>
```

### 4.3 Wrappers

When the Android and OH sides have different object models:

```xml
<node id="WRAP-CURSOR" kind="wrapper">
  <name>Cursor → ResultSet Wrapper</name>
  <description>Wraps OH ResultSet in an Android Cursor interface. Created by query(), iterated by app, closed by app.</description>
  <android_interface>android.database.Cursor</android_interface>
  <oh_delegate>@ohos.data.relationalStore.ResultSet</oh_delegate>
  <methods_delegated>moveToNext() -> goToNextRow(); getString(col) -> getString(col); getInt(col) -> getLong(col); close() -> close()</methods_delegated>
  <methods_simulated>requery() -> re-execute query and hold new ResultSet; getCount() -> cache row count on first access; moveToPosition(pos) -> iterate from start</methods_simulated>
  <lifecycle>Created by: SQLiteDatabase.rawQuery() replacement class. Held by: calling code. Closed by: Cursor.close() which releases the underlying ResultSet. Finalize: log warning if not explicitly closed.</lifecycle>
</node>

<edge id="WRAP-CUR-E1" kind="wraps" source="WRAP-CURSOR" target="TR-SQLITE"/>
```

### 4.4 Protocols

When the translation involves a multi-step interaction pattern:

```xml
<node id="PROTO-BINDER" kind="protocol">
  <name>Binder IPC</name>
  <description>Android's kernel-level RPC mechanism. Proxy/stub pattern with Parcel serialization.</description>
  <steps>1. Client obtains proxy via ServiceManager or bindService 2. Client calls proxy method 3. Proxy marshals args into Parcel 4. Kernel transfers Parcel to server process 5. Stub unmarshals and calls real implementation 6. Result marshaled back via Parcel 7. Client receives result</steps>
  <android_transport>binder-ipc</android_transport>
  <oh_transport>rpc</oh_transport>
  <serialization_android>parcelable</serialization_android>
  <serialization_oh>message-parcel</serialization_oh>
  <proxy_lifecycle>Proxy created on first bind, cached per connection, destroyed on unbind or death notification</proxy_lifecycle>
  <ordering_guarantees>Transactions serialized per-connection. One-way calls fire-and-forget with no ordering. Death notifications delivered after all pending transactions complete.</ordering_guarantees>
</node>
```

### 4.5 Threading Contracts

```xml
<node id="TC-MAIN-THREAD" kind="threading-contract">
  <name>Main Thread UI Contract</name>
  <description>Android UI operations must happen on the main thread. OH similarly requires UI operations on the main thread.</description>
  <android_threading>main-thread-only</android_threading>
  <oh_threading>main-thread-only</oh_threading>
  <guarantees_preserved>Preserved: single-thread UI access. Both platforms enforce main-thread-only for UI mutations.</guarantees_preserved>
</node>

<edge id="TC-MAIN-E1" kind="constrains" source="TC-MAIN-THREAD" target="TR-LIFECYCLE-CREATE"/>
```

### 4.6 Ordering Constraints

```xml
<node id="ORD-LIFECYCLE-SEQUENCE" kind="ordering-constraint">
  <name>Activity lifecycle ordering</name>
  <description>Android guarantees onPause() before onStop() and onStop() before onDestroy().</description>
  <android_guarantee>onPause() is always called before onStop(). onStop() is always called before onDestroy().</android_guarantee>
  <preserved>yes</preserved>
  <oh_behavior>The runtime's lifecycle manager synthesizes both callbacks in sequence when OH fires onBackground/onDestroy. Ordering is preserved because the runtime controls the dispatch.</oh_behavior>
</node>

<node id="ORD-BROADCAST-ORDER" kind="ordering-constraint">
  <name>Ordered broadcast delivery</name>
  <description>Android delivers ordered broadcasts in descending priority order. Receivers can abort the broadcast.</description>
  <android_guarantee>Ordered broadcasts delivered sequentially by priority. Receivers can call abortBroadcast().</android_guarantee>
  <preserved>no</preserved>
  <oh_behavior>OH CommonEvent does not support ordered delivery. Receivers fire in undefined order. abortBroadcast() has no effect.</oh_behavior>
  <mitigation>Runtime implements its own ordered dispatch queue. When an ordered broadcast is sent, the runtime delivers to receivers sequentially by registered priority, checking abort flag between each delivery.</mitigation>
</node>
```

---

## 5. Working With the LLM

### 5.1 Research Prompts

Use the LLM to research APIs before specifying them:

> Research the Android `MediaCodec` buffer lifecycle. I need: 1) the state machine, 2) the OH equivalent (`AVCodec`), 3) how buffer ownership differs, 4) threading constraints.

> What Android APIs are in the `android.bluetooth.le` package? For each, tell me: is it directly mappable to OH `@ohos.bluetooth.ble`, does it need a wrapper, or is it a gap?

> Compare `android.content.ContentProvider.query()` with OH `DataShareExtensionAbility`. What are the serialization differences? What ordering guarantees does ContentProvider give that DataShare doesn't?

### 5.2 Spec Generation Prompts

Ask the LLM to generate XML:

> Generate aoh-spec XML nodes and edges for `android.location.LocationManager.requestLocationUpdates()`. It should delegate to `@ohos.geoLocationManager`. Include the async boundary (callback-based on both sides) and the threading contract.

> Generate a session node for `android.database.sqlite.SQLiteDatabase` transactions. The Android states are: IDLE, IN_TRANSACTION, COMMITTED, ROLLED_BACK. Map them to OH RdbStore transaction states.

### 5.3 Validation Loop

After adding spec elements, run validation and ask the LLM to help fix failures:

```bash
npm run validate
```

If it fails:

> The validator reports `AOH-INV-RULE-HAS-PATTERN` failed for `TR-LOCATION-UPDATES`. This rule needs an `instance-of` edge to a pattern. Which pattern does callback-based location updates follow?

The LLM suggests `P-CALLBACK` and you add the edge.

### 5.4 Coverage Analysis

Periodically check what's missing:

```bash
npm run query -- unclassified
npm run report
```

Then ask:

> Here are 15 unclassified Android APIs. For each, tell me: runtime-resident or OH-delegated? If delegated, which existing pattern does it follow?

### 5.5 Hard Case Discovery

Ask the LLM to identify hard cases proactively:

> I'm about to specify the `android.media` package. Which APIs in this package are stateful sessions? Which need async boundaries? Which have threading contracts that differ from OH?

The LLM identifies the hard cases before you write the spec, so you create the right node kinds from the start.

---

## 6. Predicate Language Reference

Invariants use a predicate language evaluated by the engine. Reference for writing new invariants:

### Quantifiers

```
forall <var> in graph.nodes [WHERE <filter>]: <check>
forall <var> in graph.edges [WHERE <filter>]: <check>
```

### Filters and Checks

```
node.kind == <value>                              # Property equality
node.kind != <value>                              # Property inequality
node.kind IN [val1, val2, val3]                   # Membership test
node.property IS NOT EMPTY                        # Non-null/non-empty
count(outEdges(node, <edgeKind>)) > 0             # Has outgoing edges
count(inEdges(node, <edgeKind>)) > 0              # Has incoming edges
count(outEdges(node, <edgeKind>)) == 0            # No outgoing edges
source.kind == <value>                            # Edge source's kind
target.kind == <value>                            # Edge target's kind
target.kind IN [val1, val2]                       # Edge target kind membership
<expr> AND <expr>                                 # Logical and
<expr> OR <expr>                                  # Logical or
```

### Special Predicates

```
no-cycles(graph, edge-kinds: [kind1, kind2])      # DAG check
```

### Example: Adding a New Invariant

To enforce that every `network` category API must be OH-delegated:

```xml
<node id="AOH-INV-NETWORK-DELEGATED" kind="invariant">
  <name>Network APIs must be OH-delegated</name>
  <description>All network APIs should use OH's network stack, not the Android runtime's.</description>
  <predicate>forall node in graph.nodes WHERE node.kind == android-api AND node.category == network: count(outEdges(node, delegates-to)) > 0</predicate>
  <severity>error</severity>
</node>
```

Add this to `spec/elements/invariants.xml` and run `npm run validate`. No code changes needed.

---

## 7. Patterns Reference

When adding a translation rule, link it to one of these patterns via `instance-of`:

| Pattern | ID | When to use |
|---------|-----|-------------|
| Direct Equivalence | `P-DIRECT` | OH API has identical signature, runtime class calls it directly |
| Trap and Call | `P-TRAP` | Runtime adapts arguments and calls OH |
| Lifecycle Mapping | `P-LIFECYCLE` | State machine mapping between Android and OH lifecycles |
| Callback Rewiring | `P-CALLBACK` | Android listener → OH event handler |
| IPC Translation | `P-IPC` | Cross-process communication (Binder → RPC) |
| Resource Lookup | `P-RESOURCE` | R.x.y → $r('app.x.y') |
| Surface Delegation | `P-SURFACE` | Drawing into ArkUI-provided frame |
| Runtime Passthrough | `P-PASSTHROUGH` | API stays in runtime, AOSP code runs as-is |
| Gap | `P-GAP` | No OH equivalent, stub with graceful degradation |

---

## 8. Conventions

### Node ID Prefixes

| Prefix | Kind |
|--------|------|
| `AA-` | android-api |
| `OH-` | oh-api |
| `RT-` | runtime-module |
| `TR-` | translation-rule |
| `P-` | pattern |
| `PIPE-` | pipe |
| `GAP-` | gap |
| `AOH-INV-` | invariant |
| `SESS-` | session |
| `AB-` | async-boundary |
| `TC-` | threading-contract |
| `PROTO-` | protocol |
| `WRAP-` | wrapper |
| `ORD-` | ordering-constraint |

### Edge ID Convention

`{DOMAIN}-E-{DESCRIPTOR}`, e.g., `NET-E-DEL` for a network delegation edge, `SESS-CAM-E1` for a camera session governs edge.

### File Organization

Group spec elements by Android subsystem:

```
spec/elements/
  rules-network.xml      # android.net.* APIs
  rules-media.xml        # android.media.* APIs
  rules-bluetooth.xml    # android.bluetooth.* APIs
  rules-location.xml     # android.location.* APIs
```

Keep invariants separate:

```
spec/elements/
  invariants.xml              # Base structural + classification rules
  invariants-hard-cases.xml   # Session, async, protocol, wrapper, ordering rules
  invariants-domain.xml       # Domain-specific rules (graphics-runtime, network-delegated)
```
