import { resolve } from 'path';
import { TranslationGraph } from './graph/graph.js';
import { loadAllSpecElements } from './graph/loader.js';
import { runValidationPipeline, formatResult } from './validate/pipeline.js';

const SPEC_DIR = resolve(import.meta.dirname ?? '.', '..', 'spec', 'elements');

function loadGraph(): TranslationGraph {
  const graph = new TranslationGraph();
  const elements = loadAllSpecElements(SPEC_DIR);
  graph.addElements(elements);
  return graph;
}

const command = process.argv[2];

switch (command) {
  case 'validate': {
    const graph = loadGraph();
    const result = runValidationPipeline(graph);
    console.log(formatResult(result, graph));
    process.exit(result.passed ? 0 : 1);
    break;
  }

  case 'query': {
    const graph = loadGraph();
    const sub = process.argv[3];
    switch (sub) {
      case 'runtime':
        console.log('Runtime-resident APIs:');
        for (const node of graph.nodesByKind('android-api')) {
          if (graph.outEdges(node.id, 'classified-as').length > 0) {
            console.log(`  ${node.id}: ${node.name}`);
          }
        }
        break;
      case 'delegated':
        console.log('OH-delegated APIs:');
        for (const node of graph.nodesByKind('android-api')) {
          if (graph.outEdges(node.id, 'delegates-to').length > 0) {
            console.log(`  ${node.id}: ${node.name}`);
          }
        }
        break;
      case 'unclassified':
        console.log('Unclassified APIs:');
        for (const node of graph.nodesByKind('android-api')) {
          const c = graph.outEdges(node.id, 'classified-as').length;
          const d = graph.outEdges(node.id, 'delegates-to').length;
          if (c === 0 && d === 0) console.log(`  ${node.id}: ${node.name}`);
        }
        break;
      case 'invariants':
        console.log('Invariants defined in spec:');
        for (const inv of graph.nodesByKind('invariant')) {
          console.log(`  ${inv.id}: ${inv.name ?? inv.description}`);
        }
        break;
      case 'stats': {
        const kinds = new Map<string, number>();
        for (const n of graph.allNodes()) {
          kinds.set(n.kind, (kinds.get(n.kind) ?? 0) + 1);
        }
        console.log('Graph statistics:');
        for (const [kind, count] of [...kinds.entries()].sort()) {
          console.log(`  ${kind}: ${count}`);
        }
        console.log(`  edges: ${graph.edgeCount()}`);
        break;
      }
      default:
        console.log('Usage: aoh-spec query [runtime|delegated|unclassified|invariants|stats]');
    }
    break;
  }

  case 'report': {
    const graph = loadGraph();
    const apis = graph.nodesByKind('android-api');
    const runtime = apis.filter(n => graph.outEdges(n.id, 'classified-as').length > 0);
    const delegated = apis.filter(n => graph.outEdges(n.id, 'delegates-to').length > 0);
    const unclassified = apis.filter(n =>
      graph.outEdges(n.id, 'classified-as').length === 0 &&
      graph.outEdges(n.id, 'delegates-to').length === 0
    );

    console.log('═══ aoh-spec Coverage Report ═══\n');
    console.log(`Android APIs:    ${apis.length}`);
    console.log(`  Runtime:       ${runtime.length}`);
    console.log(`  OH-delegated:  ${delegated.length}`);
    console.log(`  Unclassified:  ${unclassified.length}`);
    console.log(`  Gaps:          ${graph.nodesByKind('gap').length}`);
    console.log('');
    console.log(`OH APIs:         ${graph.nodesByKind('oh-api').length}`);
    console.log(`Rules:           ${graph.nodesByKind('translation-rule').length}`);
    console.log(`Patterns:        ${graph.nodesByKind('pattern').length}`);
    console.log(`Pipes:           ${graph.nodesByKind('pipe').length}`);
    console.log(`Runtime modules: ${graph.nodesByKind('runtime-module').length}`);
    console.log(`Invariants:      ${graph.nodesByKind('invariant').length}`);
    break;
  }

  default:
    console.log('aoh-spec - Android-to-OpenHarmony Translation Specification Engine');
    console.log('');
    console.log('Usage:');
    console.log('  npm run validate   Evaluate all invariants against the graph');
    console.log('  npm run query      Query the translation graph');
    console.log('  npm run report     Generate coverage report');
}
