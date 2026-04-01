import { TranslationGraph } from '../graph/graph.js';
import { ValidationIssue } from '../graph/types.js';
import { evaluateInvariants } from '../evaluate/evaluator.js';

export interface PipelineResult {
  stage: string;
  issues: ValidationIssue[];
  passed: boolean;
}

export interface FullValidationResult {
  stages: PipelineResult[];
  allIssues: ValidationIssue[];
  passed: boolean;
}

/**
 * Run the validation pipeline.
 *
 * Stage 1 (integrity): Check for dangling edges. This is the ONE structural
 * check the engine does in code, because invariant evaluation itself requires
 * a sound graph (you can't evaluate "source.kind == X" if the source doesn't exist).
 *
 * Stage 2 (invariants): Evaluate all invariant nodes in the graph.
 * ALL domain rules live here. The engine adds nothing.
 */
export function runValidationPipeline(graph: TranslationGraph): FullValidationResult {
  const stages: PipelineResult[] = [];
  const allIssues: ValidationIssue[] = [];

  // Stage 1: Structural integrity (the one hard-coded check)
  // We must verify edges point to existing nodes BEFORE we can evaluate
  // invariants, because invariant evaluation resolves source/target nodes.
  const integrityIssues = checkDanglingEdges(graph);
  const integrityPassed = integrityIssues.filter(i => i.severity === 'error').length === 0;
  stages.push({ stage: 'integrity', issues: integrityIssues, passed: integrityPassed });
  allIssues.push(...integrityIssues);

  if (!integrityPassed) {
    return { stages, allIssues, passed: false };
  }

  // Stage 2: Evaluate all invariant nodes in the graph
  const invariantIssues = evaluateInvariants(graph);
  const invariantErrors = invariantIssues.filter(i => i.severity === 'error');
  const invariantPassed = invariantErrors.length === 0;
  stages.push({ stage: 'invariants', issues: invariantIssues, passed: invariantPassed });
  allIssues.push(...invariantIssues);

  return {
    stages,
    allIssues,
    passed: stages.every(s => s.passed),
  };
}

/**
 * The single hard-coded structural check. Every edge must point to existing nodes.
 * This is required as a bootstrap -- invariant evaluation needs a sound graph.
 */
function checkDanglingEdges(graph: TranslationGraph): ValidationIssue[] {
  const issues: ValidationIssue[] = [];

  for (const edge of graph.allEdges()) {
    if (!graph.hasNode(edge.source)) {
      issues.push({
        invariantId: 'BUILTIN-DANGLING',
        severity: 'error',
        message: `Edge '${edge.id}' source '${edge.source}' does not exist`,
        violations: [edge.id],
      });
    }
    if (!graph.hasNode(edge.target)) {
      issues.push({
        invariantId: 'BUILTIN-DANGLING',
        severity: 'error',
        message: `Edge '${edge.id}' target '${edge.target}' does not exist`,
        violations: [edge.id],
      });
    }
  }

  return issues;
}

export function formatResult(result: FullValidationResult, graph: TranslationGraph): string {
  const lines: string[] = [];

  lines.push('╔══════════════════════════════════════════╗');
  lines.push('║     aoh-spec Validation Pipeline         ║');
  lines.push('╚══════════════════════════════════════════╝');
  lines.push('');
  lines.push(`  Graph: ${graph.nodeCount()} nodes, ${graph.edgeCount()} edges`);
  lines.push(`  Invariants: ${graph.nodesByKind('invariant').length} defined`);
  lines.push('');

  for (const stage of result.stages) {
    const errors = stage.issues.filter(i => i.severity === 'error').length;
    const warnings = stage.issues.filter(i => i.severity === 'warning').length;
    const icon = stage.passed ? '✓' : '✗';
    lines.push(`  ${icon} ${stage.stage}: ${errors} errors, ${warnings} warnings`);

    for (const issue of stage.issues) {
      const sev = issue.severity === 'error' ? 'ERR' : 'WRN';
      const viols = issue.violations.length > 0
        ? ` [${issue.violations.slice(0, 5).join(', ')}${issue.violations.length > 5 ? ', ...' : ''}]`
        : '';
      lines.push(`      [${sev}] ${issue.invariantId}: ${issue.message}${viols}`);
    }

    if (!stage.passed) {
      lines.push('');
      lines.push(`  ── Pipeline stopped at ${stage.stage} ──`);
      break;
    }
  }

  lines.push('');
  if (result.passed) {
    lines.push('  Result: ALL INVARIANTS HOLD');
  } else {
    const failedAt = result.stages.find(s => !s.passed)?.stage ?? '?';
    lines.push(`  Result: FAILED at ${failedAt}`);
  }

  return lines.join('\n');
}
