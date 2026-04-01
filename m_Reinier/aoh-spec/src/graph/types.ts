// ─── Generic Graph Types ──────────────────────────────────────────────────────
// The engine knows NOTHING about specific node kinds, edge kinds, categories,
// transforms, etc. Nodes are property bags. Edges are typed connections.
// All domain knowledge lives in invariant nodes in the XML spec.

export interface SpecNode {
  id: string;
  kind: string;
  [key: string]: unknown;  // All properties are dynamic
}

export interface SpecEdge {
  id: string;
  kind: string;
  source: string;
  target: string;
  label?: string;
}

export type IssueSeverity = 'error' | 'warning';

export interface ValidationIssue {
  invariantId: string;
  severity: IssueSeverity;
  message: string;
  violations: string[];  // Node or edge IDs that violated the predicate
}

export interface SpecElements {
  nodes: SpecNode[];
  edges: SpecEdge[];
}
