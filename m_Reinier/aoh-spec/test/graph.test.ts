import { describe, it, expect } from 'vitest';
import { TranslationGraph } from '../src/graph/graph.js';

describe('TranslationGraph', () => {
  it('stores and retrieves nodes', () => {
    const g = new TranslationGraph();
    g.addElements({
      nodes: [{ id: 'AA-1', kind: 'android-api', name: 'Test API', description: 'test' }],
      edges: [],
    });
    expect(g.nodeCount()).toBe(1);
    expect(g.getNode('AA-1')?.name).toBe('Test API');
  });

  it('rejects duplicate node IDs', () => {
    const g = new TranslationGraph();
    g.addElements({ nodes: [{ id: 'DUP', kind: 'x' }], edges: [] });
    expect(() => g.addElements({ nodes: [{ id: 'DUP', kind: 'x' }], edges: [] })).toThrow('Duplicate');
  });

  it('queries nodes by kind', () => {
    const g = new TranslationGraph();
    g.addElements({
      nodes: [
        { id: 'A', kind: 'android-api' },
        { id: 'B', kind: 'oh-api' },
        { id: 'C', kind: 'android-api' },
      ],
      edges: [],
    });
    expect(g.nodesByKind('android-api')).toHaveLength(2);
    expect(g.nodesByKind('oh-api')).toHaveLength(1);
    expect(g.nodesByKind('gap')).toHaveLength(0);
  });

  it('builds adjacency indices for edge queries', () => {
    const g = new TranslationGraph();
    g.addElements({
      nodes: [{ id: 'A', kind: 'android-api' }, { id: 'B', kind: 'runtime-module' }],
      edges: [{ id: 'E1', kind: 'classified-as', source: 'A', target: 'B' }],
    });
    expect(g.outEdges('A')).toHaveLength(1);
    expect(g.outEdges('A', 'classified-as')).toHaveLength(1);
    expect(g.outEdges('A', 'delegates-to')).toHaveLength(0);
    expect(g.inEdges('B', 'classified-as')).toHaveLength(1);
  });

  it('computes closure', () => {
    const g = new TranslationGraph();
    g.addElements({
      nodes: [
        { id: 'A', kind: 'runtime-module' },
        { id: 'B', kind: 'runtime-module' },
        { id: 'C', kind: 'runtime-module' },
      ],
      edges: [
        { id: 'E1', kind: 'requires', source: 'A', target: 'B' },
        { id: 'E2', kind: 'requires', source: 'B', target: 'C' },
      ],
    });
    const c = g.closure('A', 'requires');
    expect(c.size).toBe(3);
    expect(c.has('C')).toBe(true);
  });

  it('detects cycles', () => {
    const g = new TranslationGraph();
    g.addElements({
      nodes: [{ id: 'A', kind: 'x' }, { id: 'B', kind: 'x' }],
      edges: [
        { id: 'E1', kind: 'requires', source: 'A', target: 'B' },
        { id: 'E2', kind: 'requires', source: 'B', target: 'A' },
      ],
    });
    expect(g.detectCycles(['requires'])).toHaveLength(1);
  });

  it('reports no cycles in a DAG', () => {
    const g = new TranslationGraph();
    g.addElements({
      nodes: [{ id: 'A', kind: 'x' }, { id: 'B', kind: 'x' }, { id: 'C', kind: 'x' }],
      edges: [
        { id: 'E1', kind: 'requires', source: 'A', target: 'B' },
        { id: 'E2', kind: 'requires', source: 'A', target: 'C' },
        { id: 'E3', kind: 'requires', source: 'B', target: 'C' },
      ],
    });
    expect(g.detectCycles(['requires'])).toHaveLength(0);
  });
});
