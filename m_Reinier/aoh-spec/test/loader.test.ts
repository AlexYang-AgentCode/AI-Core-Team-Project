import { describe, it, expect } from 'vitest';
import { loadAllSpecElements } from '../src/graph/loader.js';
import { TranslationGraph } from '../src/graph/graph.js';
import { runValidationPipeline } from '../src/validate/pipeline.js';
import { resolve } from 'path';

const SPEC_DIR = resolve(import.meta.dirname, '..', 'spec', 'elements');

describe('Spec Element Loading', () => {
  it('loads all XML spec files without parse errors', () => {
    const elements = loadAllSpecElements(SPEC_DIR);
    expect(elements.nodes.length).toBeGreaterThan(0);
    expect(elements.edges.length).toBeGreaterThan(0);
  });

  it('loads into a graph without duplicate IDs', () => {
    const elements = loadAllSpecElements(SPEC_DIR);
    const graph = new TranslationGraph();
    expect(() => graph.addElements(elements)).not.toThrow();
  });

  it('loads invariant nodes from invariants.xml', () => {
    const elements = loadAllSpecElements(SPEC_DIR);
    const invariants = elements.nodes.filter(n => n.kind === 'invariant');
    expect(invariants.length).toBeGreaterThan(10);
    // Every invariant must have a predicate
    for (const inv of invariants) {
      expect(inv.predicate, `Invariant ${inv.id} missing predicate`).toBeTruthy();
    }
  });

  it('loads nodes as generic property bags', () => {
    const elements = loadAllSpecElements(SPEC_DIR);
    const rule = elements.nodes.find(n => n.kind === 'translation-rule');
    expect(rule).toBeDefined();
    // Properties should be available as dynamic keys
    expect(rule!.transform).toBeDefined();
  });
});

describe('Full Pipeline on Real Spec', () => {
  it('passes integrity check (no dangling edges)', () => {
    const elements = loadAllSpecElements(SPEC_DIR);
    const graph = new TranslationGraph();
    graph.addElements(elements);
    const result = runValidationPipeline(graph);

    const integrity = result.stages.find(s => s.stage === 'integrity');
    expect(integrity).toBeDefined();
    expect(integrity!.issues.filter(i => i.severity === 'error')).toHaveLength(0);
  });

  it('evaluates invariants from the spec', () => {
    const elements = loadAllSpecElements(SPEC_DIR);
    const graph = new TranslationGraph();
    graph.addElements(elements);
    const result = runValidationPipeline(graph);

    const invStage = result.stages.find(s => s.stage === 'invariants');
    expect(invStage).toBeDefined();
    // Report what we got
    const errors = invStage!.issues.filter(i => i.severity === 'error');
    const warnings = invStage!.issues.filter(i => i.severity === 'warning');
    console.log(`  Invariant evaluation: ${errors.length} errors, ${warnings.length} warnings`);
  });
});
