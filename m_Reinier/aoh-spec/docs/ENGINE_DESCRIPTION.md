# aoh-spec: Android-to-OpenHarmony Specification and Verification Engine

## What It Is

A self-verifying specification engine that serves as the authoritative blueprint for building a custom Android runtime on OpenHarmony. It answers, for every Android API: does it stay in the runtime, or does it get piped to OH? And for everything that gets piped, it specifies exactly how -- the translation rule, the pattern it follows, the threading contract, the async boundary, the protocol, and the wrapper lifecycle.

## What It Does

The engine loads a graph of typed nodes and edges from XML files, then evaluates invariant nodes defined in that same graph against the graph state. All domain knowledge -- what node kinds exist, what edge constraints are legal, what fields are required, what architectural rules apply -- lives in the XML as invariant nodes. The TypeScript code is a generic graph loader and predicate evaluator with zero domain knowledge. Adding a new validation rule means adding an XML node, not changing code.

## The Single Hard-Coded Check

Dangling edge detection. The engine must verify that every edge points to existing nodes before it can evaluate invariants, because invariant evaluation resolves source/target nodes. This is the bootstrap check. Everything else is invariant-driven.

## The Graph Vocabulary

### Node kinds for the simple case (~60% of APIs)

| Kind | What it represents |
|------|--------------------|
| `android-api` | An Android API surface to be classified |
| `oh-api` | An OpenHarmony API that the runtime calls |
| `runtime-module` | An AOSP subsystem that stays in the runtime |
| `translation-rule` | How the runtime traps an Android call and routes it to OH |
| `pipe` | The runtime's internal call path to OH |
| `pattern` | A recurring translation shape (reduces 40K APIs to ~10 categories) |
| `gap` | An untranslatable API with mitigation strategy |
| `invariant` | A validation rule evaluated by the engine |

### Node kinds for the hard case (~40% of APIs)

| Kind | What it represents |
|------|--------------------|
| `session` | Multi-call stateful interaction with Android and OH state machines |
| `async-boundary` | Where sync Android meets async OH (or vice versa), with bridge strategy |
| `threading-contract` | Threading model on each side, what guarantees are preserved |
| `protocol` | Multi-step interaction pattern (Binder IPC, MediaCodec buffers, GATT) |
| `wrapper` | Long-lived adapter object the runtime maintains across calls |
| `ordering-constraint` | Event ordering guarantee, whether it's preserved, and mitigation if not |

### Edge kinds

| Edge | From → To | Meaning |
|------|-----------|---------|
| `classified-as` | android-api → runtime-module | API stays in the runtime |
| `delegates-to` | android-api → translation-rule | API is trapped and routed to OH |
| `produces` | translation-rule → oh-api | What OH API the rule calls |
| `routed-through` | translation-rule → pipe | The call path used |
| `instance-of` | translation-rule → pattern | Which pattern this rule follows |
| `depends-on` | any → any | Ordering prerequisite (must form DAG) |
| `requires` | runtime-module → runtime-module | Runtime dependency |
| `mitigates` | gap → translation-rule or runtime-module | Gap mitigation |
| `governs` | session → android-api | Which APIs are part of this session |
| `bridges` | async-boundary → translation-rule | Which rules cross this boundary |
| `constrains` | threading-contract → translation-rule or session | Threading applies to |
| `implements-protocol` | translation-rule → protocol | Rule implements this protocol |
| `wraps` | wrapper → translation-rule | Which rules use this wrapper |
| `orders` | ordering-constraint → translation-rule or session | Ordering applies to |
| `verifies` | any → any | Verification linkage |

## The Invariant System

42 invariants defined in XML. Examples:

- **AOH-INV-ALL-CLASSIFIED**: Every android-api must be classified as runtime-resident or OH-delegated. No API left unaddressed.
- **AOH-INV-NO-DUAL-CLASS**: An android-api cannot be both runtime and OH-delegated.
- **AOH-INV-GRAPHICS-RUNTIME**: All graphics APIs must be runtime-resident. Android draws into the ArkUI-provided frame.
- **AOH-INV-RULE-HAS-PATTERN**: Every non-gap translation-rule must follow a pattern.
- **AOH-INV-SESSION-HAS-STATES**: Every session must define both Android and OH state machines.
- **AOH-INV-WRAPPER-HAS-LIFECYCLE**: Every wrapper must describe creation, usage, and destruction.
- **AOH-INV-ORDERING-LOST-MITIGATED**: Lost ordering guarantees should have a mitigation strategy.
- **AOH-INV-EDGE-GOVERNS**: governs edges must go from session to android-api.
- **AOH-INV-ASYNC-BRIDGED**: Every async boundary must be linked to at least one translation-rule.
- **AOH-INV-PROTOCOL-HAS-SERIALIZATION**: Every protocol must specify serialization formats on both sides.

## The Architectural Decisions It Encodes

- **Single-layer runtime**: No shim layer. The runtime traps API calls via class loading. Replacement classes call OH directly. The APK is never modified.
- **Graphics stay in the runtime**: All rendering happens in AOSP code drawing into an ArkUI-provided empty frame (XComponent surface).
- **Translation types**: `direct` (identical signature), `trap-and-call` (adapt arguments), `trap-and-transform` (structural transformation), `surface-delegate` (frame handoff), `gap` (no equivalent).
- **Implementation class**: Every trap-and-call/trap-and-transform rule names the class the runtime loads (e.g., `com.aoh.runtime.content.SharedPreferencesImpl`).
- **APK is untouched**: The APK is an opaque input. All translation happens inside the custom Android runtime. The runtime is what we build; the APK is what the developer ships unchanged.

## The Pipeline

```
Stage 1: integrity    Check dangling edges (the one built-in check)
Stage 2: invariants   Evaluate all 42 invariant nodes against the graph
```

If any error-severity invariant fails, the pipeline halts and reports violations.

## Current Graph State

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

## File Structure

```
aoh-spec/
├── src/
│   ├── graph/types.ts               -- Generic SpecNode/SpecEdge (property bags)
│   ├── graph/graph.ts               -- TranslationGraph (queries, cycles, closure)
│   ├── graph/loader.ts              -- XML → generic property bags
│   ├── evaluate/evaluator.ts        -- Invariant predicate parser and evaluator
│   ├── validate/pipeline.ts         -- integrity → invariants pipeline
│   ├── index.ts
│   └── cli.ts                       -- validate / query / report commands
├── spec/elements/
│   ├── patterns.xml                 -- 9 translation patterns
│   ├── runtime-graphics.xml         -- 8 runtime modules + 6 graphics APIs
│   ├── surfaces.xml                 -- Frame/surface contracts (pipes + OH APIs)
│   ├── rules-lifecycle.xml          -- Activity→UIAbility (6 APIs, 4 rules)
│   ├── rules-storage.xml            -- Storage APIs (4 APIs, 4 rules)
│   ├── rules-surface-apis.xml       -- Surface/input/GMS classification
│   ├── gaps.xml                     -- 3 gaps + GMS stub
│   ├── invariants.xml               -- 17 base invariants
│   └── invariants-hard-cases.xml    -- 25 hard-case invariants
├── docs/
│   ├── ENGINE_DESCRIPTION.md        -- This document
│   ├── single-layer-runtime-architecture.md
│   ├── hard-translation-cases.md
│   └── compile-time-analysis.md
└── test/
    ├── graph.test.ts
    ├── evaluator.test.ts
    └── loader.test.ts
```
