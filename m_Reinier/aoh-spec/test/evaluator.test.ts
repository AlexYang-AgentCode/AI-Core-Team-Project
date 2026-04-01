import { describe, it, expect } from 'vitest';
import { TranslationGraph } from '../src/graph/graph.js';
import { evaluateInvariants } from '../src/evaluate/evaluator.js';

function graphWith(...args: Parameters<TranslationGraph['addElements']>) {
  const g = new TranslationGraph();
  g.addElements(args[0]);
  return g;
}

describe('Invariant Evaluator', () => {
  it('evaluates a passing forall-nodes invariant', () => {
    const g = graphWith({
      nodes: [
        { id: 'INV-1', kind: 'invariant', name: 'test',
          predicate: 'forall node in graph.nodes WHERE node.kind == android-api: count(outEdges(node, classified-as)) > 0',
          severity: 'error' },
        { id: 'AA-1', kind: 'android-api', name: 'api' },
        { id: 'RT-1', kind: 'runtime-module', name: 'mod' },
      ],
      edges: [{ id: 'E1', kind: 'classified-as', source: 'AA-1', target: 'RT-1' }],
    });
    const issues = evaluateInvariants(g);
    const errors = issues.filter(i => i.severity === 'error');
    expect(errors).toHaveLength(0);
  });

  it('evaluates a failing forall-nodes invariant', () => {
    const g = graphWith({
      nodes: [
        { id: 'INV-1', kind: 'invariant', name: 'all classified',
          predicate: 'forall node in graph.nodes WHERE node.kind == android-api: count(outEdges(node, classified-as)) > 0 OR count(outEdges(node, delegates-to)) > 0',
          severity: 'error' },
        { id: 'AA-1', kind: 'android-api', name: 'orphan' },
      ],
      edges: [],
    });
    const issues = evaluateInvariants(g);
    expect(issues.some(i => i.invariantId === 'INV-1' && i.severity === 'error')).toBe(true);
    expect(issues[0].violations).toContain('AA-1');
  });

  it('evaluates edge constraint invariants', () => {
    const g = graphWith({
      nodes: [
        { id: 'INV-1', kind: 'invariant', name: 'edge check',
          predicate: 'forall edge in graph.edges WHERE edge.kind == classified-as: source.kind == android-api AND target.kind == runtime-module',
          severity: 'error' },
        { id: 'OH-1', kind: 'oh-api' },
        { id: 'RT-1', kind: 'runtime-module' },
        // oh-api → runtime-module via classified-as is illegal
      ],
      edges: [{ id: 'E1', kind: 'classified-as', source: 'OH-1', target: 'RT-1' }],
    });
    const issues = evaluateInvariants(g);
    expect(issues.some(i => i.severity === 'error')).toBe(true);
  });

  it('evaluates no-cycles invariant', () => {
    const g = graphWith({
      nodes: [
        { id: 'INV-1', kind: 'invariant', name: 'dag',
          predicate: 'no-cycles(graph, edge-kinds: [requires])',
          severity: 'error' },
        { id: 'A', kind: 'runtime-module' },
        { id: 'B', kind: 'runtime-module' },
      ],
      edges: [
        { id: 'E1', kind: 'requires', source: 'A', target: 'B' },
        { id: 'E2', kind: 'requires', source: 'B', target: 'A' },
      ],
    });
    const issues = evaluateInvariants(g);
    expect(issues.some(i => i.severity === 'error')).toBe(true);
  });

  it('evaluates no-dual-classification invariant', () => {
    const g = graphWith({
      nodes: [
        { id: 'INV-1', kind: 'invariant', name: 'no dual',
          predicate: 'forall node in graph.nodes WHERE node.kind == android-api: count(outEdges(node, classified-as)) == 0 OR count(outEdges(node, delegates-to)) == 0',
          severity: 'error' },
        { id: 'AA-1', kind: 'android-api' },
        { id: 'RT-1', kind: 'runtime-module' },
        { id: 'TR-1', kind: 'translation-rule' },
      ],
      edges: [
        { id: 'E1', kind: 'classified-as', source: 'AA-1', target: 'RT-1' },
        { id: 'E2', kind: 'delegates-to', source: 'AA-1', target: 'TR-1' },
      ],
    });
    const issues = evaluateInvariants(g);
    expect(issues.some(i => i.severity === 'error')).toBe(true);
    expect(issues[0].violations).toContain('AA-1');
  });

  it('evaluates property IN list filter', () => {
    const g = graphWith({
      nodes: [
        { id: 'INV-1', kind: 'invariant', name: 'impl class',
          predicate: 'forall node in graph.nodes WHERE node.kind == translation-rule AND node.transform IN [trap-and-call, trap-and-transform]: node.implementation_class IS NOT EMPTY',
          severity: 'warning' },
        { id: 'TR-1', kind: 'translation-rule', transform: 'trap-and-call', implementation_class: 'com.example.Impl' },
        { id: 'TR-2', kind: 'translation-rule', transform: 'trap-and-call' },  // missing impl class
        { id: 'TR-3', kind: 'translation-rule', transform: 'direct' },  // not in scope
      ],
      edges: [],
    });
    const issues = evaluateInvariants(g);
    // TR-2 should fail (no impl class), TR-1 should pass, TR-3 out of scope
    expect(issues).toHaveLength(1);
    expect(issues[0].violations).toContain('TR-2');
    expect(issues[0].severity).toBe('warning');
  });

  it('respects warning severity', () => {
    const g = graphWith({
      nodes: [
        { id: 'INV-1', kind: 'invariant', name: 'soft check',
          predicate: 'forall node in graph.nodes WHERE node.kind == pattern: count(inEdges(node, instance-of)) > 0',
          severity: 'warning' },
        { id: 'P-1', kind: 'pattern', name: 'lonely' },
      ],
      edges: [],
    });
    const issues = evaluateInvariants(g);
    expect(issues).toHaveLength(1);
    expect(issues[0].severity).toBe('warning');
  });

  it('skips invariant nodes when evaluating domain invariants', () => {
    const g = graphWith({
      nodes: [
        { id: 'INV-1', kind: 'invariant', name: 'test',
          predicate: 'forall node in graph.nodes WHERE node.kind == android-api: count(outEdges(node, classified-as)) > 0',
          severity: 'error' },
        // No android-api nodes -- the invariant should trivially pass
        // and NOT try to evaluate itself (the invariant node) as an android-api
      ],
      edges: [],
    });
    const issues = evaluateInvariants(g);
    expect(issues.filter(i => i.severity === 'error')).toHaveLength(0);
  });
});
