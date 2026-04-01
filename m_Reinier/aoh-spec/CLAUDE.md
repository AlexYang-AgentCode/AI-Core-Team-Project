# aoh-spec: Android-to-OpenHarmony Specification Engine

## What This Project Is

A self-verifying specification engine. A typed directed graph of nodes (APIs, rules, patterns, modules) and edges (relationships) loaded from XML files in `spec/elements/`. The TypeScript engine is generic -- zero domain knowledge in code. All domain rules are invariant nodes in the graph itself.

## Commands You Can Run

All commands run from the project root (`/mnt/e/andriod_oh/aoh-spec`).

```bash
# Validate the spec (integrity check + 42 invariants)
npm run validate

# Query the graph
npm run query -- runtime         # List runtime-resident APIs
npm run query -- delegated       # List OH-delegated APIs
npm run query -- unclassified    # List APIs missing classification
npm run query -- invariants      # List all invariants
npm run query -- stats           # Node/edge counts by kind

# Coverage report
npm run report

# Run tests
npm test

# Build TypeScript
npm run build
```

Run these commands proactively when the user asks you to add, modify, or check spec elements. Do not wait for the user to run them manually.

## How to Add an API to the Spec

### Step 1: Research

When the user identifies an Android API, research it:
- What does the API do? Full signature.
- What is the OpenHarmony equivalent?
- Is it a simple case (direct/trap/callback) or hard case (session/async/protocol)?
- Threading model, error semantics, data transforms.

### Step 2: Classify

Every Android API is either:
- **Runtime-resident**: AOSP code runs as-is. One `android-api` node + one `classified-as` edge to a `runtime-module`.
- **OH-delegated**: Runtime traps and routes to OH. Needs `android-api` + `oh-api` + `translation-rule` nodes + `delegates-to`, `produces`, `instance-of` edges.

### Step 3: Write XML

Create or edit a file in `spec/elements/`. Group by Android subsystem:
- `rules-lifecycle.xml`, `rules-storage.xml`, `rules-network.xml`, etc.

Follow existing file conventions. See `rules-storage.xml` and `rules-lifecycle.xml` for examples.

### Step 4: Validate

Run `npm run validate` after writing XML. Fix any invariant violations. Re-validate until clean.

### Step 5: Verify

Run `npm run query -- stats` and `npm run report` to confirm the graph grew correctly.

## Node ID Conventions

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

## Edge ID Convention

`{DOMAIN}-E-{DESCRIPTOR}`, e.g. `NET-E-DEL`, `SESS-CAM-E1`.

## Translation Patterns

Every translation rule must be `instance-of` one of these:

| ID | Pattern | When |
|----|---------|------|
| `P-DIRECT` | Direct Equivalence | OH API has identical signature |
| `P-TRAP` | Trap and Call | Runtime adapts arguments, calls OH |
| `P-LIFECYCLE` | Lifecycle Mapping | State machine to state machine |
| `P-CALLBACK` | Callback Rewiring | Listener to event handler |
| `P-IPC` | IPC Translation | Binder to RPC/DataShare |
| `P-RESOURCE` | Resource Lookup | R.x.y to $r('app.x.y') |
| `P-SURFACE` | Surface Delegation | Drawing into ArkUI XComponent |
| `P-PASSTHROUGH` | Runtime Passthrough | AOSP code runs as-is, no OH |
| `P-GAP` | Gap | No equivalent, stub with degradation |

## Hard Case Node Kinds

When an API is more than a simple translation, add these alongside the translation rule:

- **session**: Stateful multi-call API with state machines on both sides. Must have `android_states`, `oh_states`, `state_map`, `transitions`. Must `governs` at least one `android-api`.
- **async-boundary**: Sync/async mismatch. Must have `android_model`, `oh_model`, `bridge_strategy`. Must `bridges` at least one `translation-rule`.
- **threading-contract**: Threading model difference. Must have `android_threading`, `oh_threading`, `guarantees_preserved`. Must `constrains` at least one rule or session.
- **wrapper**: Object model mismatch. Must have `android_interface`, `oh_delegate`, `lifecycle`. Must `wraps` at least one `translation-rule`.
- **protocol**: Multi-step interaction. Must have `steps`, serialization fields. Must be linked via `implements-protocol`.
- **ordering-constraint**: Event ordering guarantee. Must describe `android_guarantee`, `preserved`, and `mitigation` if not preserved.

## Key Invariants to Know

These are the ones most likely to fail when adding new spec elements:

- **AOH-INV-ALL-CLASSIFIED**: Every `android-api` must have a `classified-as` or `delegates-to` edge.
- **AOH-INV-NO-DUAL-CLASS**: Cannot have both `classified-as` and `delegates-to`.
- **AOH-INV-RULE-HAS-PATTERN**: Every non-gap `translation-rule` must be `instance-of` a pattern.
- **AOH-INV-RULE-HAS-SOURCE**: Every `translation-rule` must have an incoming `delegates-to` edge.
- **AOH-INV-RULE-HAS-TARGET**: Every non-gap rule must `produces` at least one `oh-api`.
- **AOH-INV-GRAPHICS-RUNTIME**: Graphics-category APIs must be `classified-as` a runtime module.
- **AOH-INV-SESSION-HAS-STATES**: Sessions must have both state lists.
- **AOH-INV-SESSION-HAS-TRANSITIONS**: Sessions must define transitions.
- **AOH-INV-DAG**: `depends-on` and `requires` edges must form a DAG.

## File Layout

```
src/                    # Generic graph engine (TypeScript, zero domain knowledge)
spec/elements/          # All domain knowledge (XML nodes and edges)
docs/                   # Documentation
test/                   # Vitest tests
```

## What NOT to Do

- Do not put domain logic in TypeScript code. Add invariant nodes to XML instead.
- Do not create a translation rule without all three edges: `delegates-to` (incoming), `produces` (outgoing), `instance-of` (to pattern).
- Do not classify a graphics API as OH-delegated. Graphics stays in the runtime.
- Do not forget to validate after every change.
