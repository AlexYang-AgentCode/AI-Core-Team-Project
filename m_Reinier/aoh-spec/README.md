# aoh-spec

A self-verifying specification engine that serves as the authoritative blueprint for building a custom Android runtime on OpenHarmony. For every Android API, it answers two questions:

1. **Does it stay in the runtime** (runtime-resident) **or get piped to OH** (OH-delegated)?
2. **For everything piped to OH, how exactly does it translate?** -- the rule, pattern, threading contract, async boundary, protocol, and wrapper lifecycle.

All domain knowledge lives in XML specification files. The TypeScript engine is a generic graph loader and invariant evaluator with **zero domain knowledge baked into code**. Adding a validation rule means adding an XML node, not changing code.

## Architecture

**Single-layer runtime** -- no shim layer, no APK modification. The runtime traps API calls via class loading:

- **Runtime-resident**: Load the real AOSP implementation. It runs as actual Android code, drawing into an ArkUI-provided empty frame.
- **OH-delegated**: Load a replacement class whose methods call OH directly. The class implementation *is* the translation (analogous to WINE's `kernel32.dll` calling Linux syscalls).

## Quick Start

```bash
# Install dependencies
npm install

# Run the full validation pipeline (integrity + 42 invariants)
npm run validate

# Query the graph
npm run query -- runtime         # List runtime-resident APIs
npm run query -- delegated       # List OH-delegated APIs
npm run query -- unclassified    # List unclassified APIs
npm run query -- invariants      # List all invariants
npm run query -- stats           # Node/edge counts by kind

# Coverage report
npm run report

# Run tests
npm test
```

### Example Output

```
╔══════════════════════════════════════════╗
║     aoh-spec Validation Pipeline         ║
╚══════════════════════════════════════════╝

  Graph: 107 nodes, 52 edges
  Invariants: 42 defined

  ✓ integrity: 0 errors, 0 warnings
  ✓ invariants: 0 errors, 0 warnings

  Result: ALL INVARIANTS HOLD
```

## Project Structure

```
aoh-spec/
├── src/
│   ├── graph/
│   │   ├── types.ts             # SpecNode/SpecEdge interfaces (generic property bags)
│   │   ├── graph.ts             # TranslationGraph (adjacency, closure, cycle detection)
│   │   └── loader.ts            # XML parser -> generic nodes/edges
│   ├── evaluate/
│   │   └── evaluator.ts         # Invariant predicate parser and evaluator
│   ├── validate/
│   │   └── pipeline.ts          # Two-stage pipeline: integrity -> invariants
│   ├── cli.ts                   # CLI: validate / query / report
│   └── index.ts                 # Public API exports
│
├── spec/elements/               # All domain knowledge lives here (XML)
│   ├── patterns.xml             # 9 translation patterns
│   ├── runtime-graphics.xml     # 8 runtime modules + graphics APIs
│   ├── surfaces.xml             # Frames, pipes, OH APIs
│   ├── rules-lifecycle.xml      # Activity -> UIAbility (6 APIs, 4 rules)
│   ├── rules-storage.xml        # Storage APIs (4 APIs, 4 rules)
│   ├── rules-surface-apis.xml   # Surface/input/GMS classification
│   ├── gaps.xml                 # 3 gaps with mitigation strategies
│   ├── invariants.xml           # 17 base invariants
│   └── invariants-hard-cases.xml # 25 hard-case invariants
│
├── docs/
│   ├── ENGINE_DESCRIPTION.md    # Engine overview and vocabulary
│   ├── MANUAL.md                # Workflow guide and predicate reference
│   ├── single-layer-runtime-architecture.md
│   ├── hard-translation-cases.md
│   └── compile-time-analysis.md
│
└── test/
    ├── graph.test.ts            # Graph structure and queries
    ├── evaluator.test.ts        # Invariant evaluation
    └── loader.test.ts           # XML parsing
```

## Core Concepts

### The Graph

The specification is a typed directed graph. Nodes represent things (APIs, rules, patterns, modules) and edges represent relationships between them.

#### Node Kinds

**Simple case (~60% of APIs):**

| Kind | Represents |
|------|------------|
| `android-api` | Android API surface to classify |
| `oh-api` | OpenHarmony API the runtime calls |
| `runtime-module` | AOSP subsystem staying in the runtime |
| `translation-rule` | How the runtime traps an Android call and routes it to OH |
| `pipe` | Runtime's internal call path to OH |
| `pattern` | Recurring translation shape (reduces 40K APIs to ~10 categories) |
| `gap` | Untranslatable API with mitigation strategy |
| `invariant` | Validation rule evaluated by the engine |

**Hard case (~40% of APIs):**

| Kind | Represents |
|------|------------|
| `session` | Multi-call stateful interaction with state machines on both sides |
| `async-boundary` | Sync/async conversion boundary with bridge strategy |
| `threading-contract` | Threading model and preserved guarantees |
| `protocol` | Multi-step interaction pattern (Binder IPC, MediaCodec buffers, etc.) |
| `wrapper` | Long-lived adapter object maintained across calls |
| `ordering-constraint` | Event ordering guarantee and whether it is preserved |

#### Edge Kinds

| Edge | From -> To | Meaning |
|------|------------|---------|
| `classified-as` | android-api -> runtime-module | API stays in the runtime |
| `delegates-to` | android-api -> translation-rule | API is trapped and routed to OH |
| `produces` | translation-rule -> oh-api | What OH API the rule calls |
| `routed-through` | translation-rule -> pipe | The call path used |
| `instance-of` | translation-rule -> pattern | Which pattern this rule follows |
| `depends-on` | any -> any | Ordering prerequisite (must form DAG) |
| `requires` | runtime-module -> runtime-module | Runtime dependency |
| `mitigates` | gap -> translation-rule or runtime-module | Gap mitigation |
| `governs` | session -> android-api | Which APIs participate in this session |
| `bridges` | async-boundary -> translation-rule | Which rules cross this boundary |
| `constrains` | threading-contract -> translation-rule or session | Threading applies to |
| `implements-protocol` | translation-rule -> protocol | Rule implements this protocol |
| `wraps` | wrapper -> translation-rule | Which rules use this wrapper |
| `orders` | ordering-constraint -> translation-rule or session | Ordering applies to |

### Translation Patterns

Every translation rule must be an `instance-of` one of 9 patterns:

| Pattern | ID | When to use |
|---------|----|-------------|
| Direct Equivalence | `P-DIRECT` | OH API has identical signature |
| Trap and Call | `P-TRAP` | Runtime adapts arguments and calls OH |
| Lifecycle Mapping | `P-LIFECYCLE` | Android state machine -> OH state machine |
| Callback Rewiring | `P-CALLBACK` | Android listener -> OH event handler |
| IPC Translation | `P-IPC` | Binder/ContentProvider -> RPC/DataShare |
| Resource Lookup | `P-RESOURCE` | `R.x.y` -> `$r('app.x.y')` |
| Surface Delegation | `P-SURFACE` | Drawing into ArkUI XComponent |
| Runtime Passthrough | `P-PASSTHROUGH` | API stays entirely in runtime, AOSP code runs as-is |
| Gap | `P-GAP` | No OH equivalent, stub with graceful degradation |

### Invariants

42 invariants defined as XML nodes in the graph itself. The engine evaluates them using a built-in predicate language. Examples:

- **AOH-INV-ALL-CLASSIFIED** -- Every `android-api` must be classified as runtime-resident or OH-delegated
- **AOH-INV-NO-DUAL-CLASS** -- An API cannot be both runtime and OH-delegated
- **AOH-INV-GRAPHICS-RUNTIME** -- Graphics APIs must stay in the runtime
- **AOH-INV-RULE-HAS-PATTERN** -- Every non-gap translation rule must follow a pattern
- **AOH-INV-SESSION-HAS-STATES** -- Every session must define both Android and OH state machines
- **AOH-INV-DAG** -- `depends-on` and `requires` edges must form a DAG

### Predicate Language

Invariants are expressed in a predicate language evaluated by the engine:

```
forall n in graph.nodes WHERE n.kind == "android-api":
  count(outEdges(n, "classified-as")) > 0 OR count(outEdges(n, "delegates-to")) > 0

forall e in graph.edges WHERE e.kind == "classified-as":
  source.kind == "android-api" AND target.kind == "runtime-module"

no-cycles(graph, edge-kinds: [depends-on, requires])
```

Supported constructs:
- `forall` quantifiers over nodes and edges with `WHERE` filters
- Property checks: `==`, `!=`, `IN [...]`, `IS NOT EMPTY`
- Edge queries: `count(outEdges(node, kind))`, `count(inEdges(node, kind))`
- Boolean logic: `AND`, `OR`
- Cycle detection: `no-cycles`

## Validation Pipeline

Two stages, run sequentially:

```
Stage 1: integrity    Dangling edge detection (the single hard-coded check)
Stage 2: invariants   Evaluate all 42 invariant nodes against the graph
```

Stage 1 must pass before Stage 2 runs -- invariant evaluation resolves edge source/target nodes, so dangling edges would crash the evaluator.

## Workflow

The engine is designed for an **engineer + LLM** iteration loop:

1. **Identify** an Android API or subsystem to specify
2. **Research** -- ask the LLM to investigate the Android API and its OH equivalent
3. **Author** -- add XML nodes and edges to `spec/elements/`
4. **Validate** -- run `npm run validate`
5. **Fix** -- resolve any invariant violations
6. **Repeat**

### Adding a Simple API

```xml
<!-- Android API -->
<node id="AA-PREF-GET" kind="android-api">
  <name>SharedPreferences.getString(String, String)</name>
  <signature>android.content.SharedPreferences.getString(String, String)</signature>
  <category>storage</category>
</node>

<!-- OH API -->
<node id="OH-PREF-GET" kind="oh-api">
  <name>@ohos.data.preferences</name>
  <signature>preferences.Preferences.getString(key, defValue)</signature>
  <module>@ohos.data.preferences</module>
</node>

<!-- Translation Rule -->
<node id="TR-PREF-GET" kind="translation-rule">
  <name>getString -> getString</name>
  <transform>trap-and-call</transform>
  <implementation-class>com.aoh.runtime.content.SharedPreferencesImpl</implementation-class>
  <source-pattern>SharedPreferences.getString(key, defValue)</source-pattern>
  <target-pattern>preferences.Preferences.getString(key, defValue)</target-pattern>
</node>

<!-- Edges: classify, produce, assign pattern -->
<edge id="E-DEL"  kind="delegates-to" source="AA-PREF-GET" target="TR-PREF-GET"/>
<edge id="E-PROD" kind="produces"     source="TR-PREF-GET" target="OH-PREF-GET"/>
<edge id="E-PAT"  kind="instance-of"  source="TR-PREF-GET" target="P-TRAP"/>
```

### Adding a Hard Case (Session)

```xml
<node id="SESS-CAMERA2" kind="session">
  <name>Camera2 Capture Session</name>
  <android_states>CLOSED, OPENED, SESSION_CONFIGURED, CAPTURING</android_states>
  <oh_states>RELEASED, CONFIGURED, RUNNING, STOPPED</oh_states>
  <state_map>CLOSED -> RELEASED; OPENED -> RELEASED; SESSION_CONFIGURED -> CONFIGURED</state_map>
  <transitions>CLOSED -[openCamera]-> OPENED; OPENED -[createSession]-> SESSION_CONFIGURED</transitions>
</node>

<edge id="SESS-CAM-E1" kind="governs" source="SESS-CAMERA2" target="AA-OPEN-CAMERA"/>
```

### Node ID Conventions

| Prefix | Kind |
|--------|------|
| `AA-*` | android-api |
| `OH-*` | oh-api |
| `RT-*` | runtime-module |
| `TR-*` | translation-rule |
| `P-*` | pattern |
| `PIPE-*` | pipe |
| `GAP-*` | gap |
| `AOH-INV-*` | invariant |
| `SESS-*` | session |
| `AB-*` | async-boundary |
| `TC-*` | threading-contract |
| `PROTO-*` | protocol |
| `WRAP-*` | wrapper |
| `ORD-*` | ordering-constraint |

## Current State

```
Android APIs:      20  (9 runtime, 11 OH-delegated, 0 unclassified)
OH APIs:           11
Translation rules:  9
Patterns:           9
Pipes:              5
Runtime modules:    8
Gaps:               3
Invariants:        42  (17 base + 25 hard-case)
Total nodes:      107
Total edges:       52
Tests:             21 passing
```

## Development

```bash
# Build TypeScript
npm run build

# Run tests
npm test

# Watch mode
npm run test:watch
```

### Dependencies

Zero runtime dependencies. Dev only:

- **typescript** -- type safety
- **tsx** -- run TypeScript directly (no build step for CLI)
- **vitest** -- test framework
- **fast-xml-parser** -- parse spec XML files

### Tests

21 tests across three files:

- **graph.test.ts** -- node/edge storage, adjacency, transitive closure, cycle detection (Tarjan's SCC)
- **evaluator.test.ts** -- forall predicates, edge constraints, boolean expressions, no-cycles
- **loader.test.ts** -- XML parsing, property flattening, multi-file loading

## Further Reading

- [Engine Description](docs/ENGINE_DESCRIPTION.md) -- detailed vocabulary and invariant system
- [Manual](docs/MANUAL.md) -- workflow guide, predicate language reference, LLM prompts
- [Single-Layer Runtime Architecture](docs/single-layer-runtime-architecture.md) -- design decision
- [Hard Translation Cases](docs/hard-translation-cases.md) -- the 40% of APIs needing complex modeling
- [Compile-Time Analysis](docs/compile-time-analysis.md) -- reflection, JNI, and layout inflation
