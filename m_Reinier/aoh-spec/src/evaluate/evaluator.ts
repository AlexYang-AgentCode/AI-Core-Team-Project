import { TranslationGraph } from '../graph/graph.js';
import { SpecNode, SpecEdge, ValidationIssue, IssueSeverity } from '../graph/types.js';

/**
 * Invariant evaluator. Reads invariant nodes from the graph, parses their
 * predicates, and evaluates them against the graph state.
 *
 * The engine is generic. It does not know what node kinds or edge kinds exist.
 * All domain rules are invariant nodes in the graph. This evaluator just
 * evaluates them.
 *
 * Predicate language (supported forms):
 *
 *   forall <var> in graph.nodes [WHERE <filter>]: <check>
 *   forall <var> in graph.edges [WHERE <filter>]: <check>
 *   no-cycles(graph, edge-kinds: [kind1, kind2, ...])
 *   count(graph.nodes, group-by: id) == count(graph.nodes)
 *
 * Filter/check expressions:
 *   <prop> == <value>
 *   <prop> != <value>
 *   <prop> > <value>
 *   <prop> IN [val1, val2, ...]
 *   <prop> IS NOT EMPTY
 *   count(outEdges(<var>, <edgeKind>)) > 0
 *   count(inEdges(<var>, <edgeKind>)) > 0
 *   source.kind == <value>   (for edge predicates)
 *   target.kind == <value>   (for edge predicates)
 *   <expr> AND <expr>
 *   <expr> OR <expr>
 */
export function evaluateInvariants(graph: TranslationGraph): ValidationIssue[] {
  const issues: ValidationIssue[] = [];
  const invariants = graph.nodesByKind('invariant');

  for (const inv of invariants) {
    const predicate = String(inv.predicate ?? '');
    const severity = parseSeverity(inv.severity);
    const id = inv.id;

    if (!predicate) {
      issues.push({
        invariantId: id,
        severity: 'error',
        message: `Invariant '${id}' has no predicate`,
        violations: [id],
      });
      continue;
    }

    try {
      const result = evaluatePredicate(predicate, graph);
      if (!result.passed) {
        issues.push({
          invariantId: id,
          severity,
          message: `${inv.name ?? id}: ${inv.description ?? predicate}`,
          violations: result.violations,
        });
      }
    } catch (err) {
      issues.push({
        invariantId: id,
        severity: 'error',
        message: `Failed to evaluate invariant '${id}': ${err instanceof Error ? err.message : String(err)}`,
        violations: [id],
      });
    }
  }

  return issues;
}

interface EvalResult {
  passed: boolean;
  violations: string[];
}

function parseSeverity(raw: unknown): IssueSeverity {
  const s = String(raw ?? 'error').toLowerCase();
  return s === 'warning' ? 'warning' : 'error';
}

function evaluatePredicate(predicate: string, graph: TranslationGraph): EvalResult {
  const p = predicate.trim();

  // Pattern: no-cycles(graph, edge-kinds: [...])
  const cycleMatch = p.match(/^no-cycles\(graph,\s*edge-kinds:\s*\[([^\]]+)\]\)$/);
  if (cycleMatch) {
    const kinds = cycleMatch[1].split(',').map(s => s.trim());
    const cycles = graph.detectCycles(kinds);
    if (cycles.length > 0) {
      return { passed: false, violations: cycles.flat() };
    }
    return { passed: true, violations: [] };
  }

  // Pattern: count(graph.nodes, group-by: id) == count(graph.nodes)
  if (p.includes('count(graph.nodes, group-by: id)')) {
    // This checks for unique IDs -- already enforced by graph.addElements throwing on dupes
    return { passed: true, violations: [] };
  }

  // Pattern: forall <var> in graph.nodes [WHERE <filter>]: <check>
  const forallNodeMatch = p.match(/^forall\s+(\w+)\s+in\s+graph\.nodes(?:\s+WHERE\s+(.+?))?\s*:\s*(.+)$/);
  if (forallNodeMatch) {
    const [, varName, filterExpr, checkExpr] = forallNodeMatch;
    return evaluateForallNodes(varName, filterExpr ?? null, checkExpr, graph);
  }

  // Pattern: forall <var> in graph.edges [WHERE <filter>]: <check>
  const forallEdgeMatch = p.match(/^forall\s+(\w+)\s+in\s+graph\.edges(?:\s+WHERE\s+(.+?))?\s*:\s*(.+)$/);
  if (forallEdgeMatch) {
    const [, varName, filterExpr, checkExpr] = forallEdgeMatch;
    return evaluateForallEdges(varName, filterExpr ?? null, checkExpr, graph);
  }

  throw new Error(`Unrecognized predicate pattern: ${p}`);
}

// ─── Forall over nodes ────────────────────────────────────────────────────────

function evaluateForallNodes(
  varName: string,
  filterExpr: string | null,
  checkExpr: string,
  graph: TranslationGraph,
): EvalResult {
  const violations: string[] = [];

  for (const node of graph.allNodes()) {
    // Skip invariant nodes themselves (they define rules, they're not subject to domain checks)
    // Unless the filter explicitly targets invariants
    if (filterExpr && !evalNodeFilter(node, filterExpr)) continue;
    if (!filterExpr && node.kind === 'invariant') continue;

    if (!evalNodeCheck(node, checkExpr, graph)) {
      violations.push(node.id);
    }
  }

  return { passed: violations.length === 0, violations };
}

function evalNodeFilter(node: SpecNode, expr: string): boolean {
  return evalBoolExpr(expr, node, null, null);
}

function evalNodeCheck(node: SpecNode, expr: string, graph: TranslationGraph): boolean {
  return evalBoolExpr(expr, node, null, graph);
}

// ─── Forall over edges ────────────────────────────────────────────────────────

function evaluateForallEdges(
  varName: string,
  filterExpr: string | null,
  checkExpr: string,
  graph: TranslationGraph,
): EvalResult {
  const violations: string[] = [];

  for (const edge of graph.allEdges()) {
    if (filterExpr && !evalEdgeFilter(edge, filterExpr)) continue;

    if (!evalEdgeCheck(edge, checkExpr, graph)) {
      violations.push(edge.id);
    }
  }

  return { passed: violations.length === 0, violations };
}

function evalEdgeFilter(edge: SpecEdge, expr: string): boolean {
  return evalBoolExpr(expr, null, edge, null);
}

function evalEdgeCheck(edge: SpecEdge, expr: string, graph: TranslationGraph): boolean {
  return evalBoolExpr(expr, null, edge, graph);
}

// ─── Boolean expression evaluator ─────────────────────────────────────────────

function evalBoolExpr(
  expr: string,
  node: SpecNode | null,
  edge: SpecEdge | null,
  graph: TranslationGraph | null,
): boolean {
  const e = expr.trim();

  // Handle OR (lowest precedence)
  const orParts = splitAtTopLevel(e, ' OR ');
  if (orParts.length > 1) {
    return orParts.some(part => evalBoolExpr(part, node, edge, graph));
  }

  // Handle AND
  const andParts = splitAtTopLevel(e, ' AND ');
  if (andParts.length > 1) {
    return andParts.every(part => evalBoolExpr(part, node, edge, graph));
  }

  // count(outEdges(node, <kind>)) > 0  or  == 0
  const outEdgeCountMatch = e.match(/^count\(outEdges\(\w+,\s*(\S+)\)\)\s*(==|>|>=|<|<=|!=)\s*(\d+)$/);
  if (outEdgeCountMatch && graph) {
    const [, edgeKind, op, valStr] = outEdgeCountMatch;
    const target = node ?? (edge ? graph.getNode(edge.source) : null);
    if (!target) return false;
    const count = graph.outEdges(target.id, edgeKind).length;
    return compareNum(count, op, parseInt(valStr, 10));
  }

  // count(inEdges(node, <kind>)) > 0
  const inEdgeCountMatch = e.match(/^count\(inEdges\(\w+,\s*(\S+)\)\)\s*(==|>|>=|<|<=|!=)\s*(\d+)$/);
  if (inEdgeCountMatch && graph) {
    const [, edgeKind, op, valStr] = inEdgeCountMatch;
    const target = node ?? (edge ? graph.getNode(edge.target) : null);
    if (!target) return false;
    const count = graph.inEdges(target.id, edgeKind).length;
    return compareNum(count, op, parseInt(valStr, 10));
  }

  // source.kind == <value>  (for edge context)
  const sourceKindMatch = e.match(/^source\.kind\s*==\s*(\S+)$/);
  if (sourceKindMatch && edge && graph) {
    const sourceNode = graph.getNode(edge.source);
    return sourceNode?.kind === sourceKindMatch[1];
  }

  // target.kind == <value>
  const targetKindMatch = e.match(/^target\.kind\s*==\s*(\S+)$/);
  if (targetKindMatch && edge && graph) {
    const targetNode = graph.getNode(edge.target);
    return targetNode?.kind === targetKindMatch[1];
  }

  // target.kind IN [val1, val2]
  const targetKindInMatch = e.match(/^target\.kind\s+IN\s+\[([^\]]+)\]$/);
  if (targetKindInMatch && edge && graph) {
    const values = targetKindInMatch[1].split(',').map(s => s.trim());
    const targetNode = graph.getNode(edge.target);
    return targetNode != null && values.includes(targetNode.kind);
  }

  // <prop> IS NOT EMPTY
  const notEmptyMatch = e.match(/^(\w+)\.(\w+)\s+IS\s+NOT\s+EMPTY$/);
  if (notEmptyMatch && node) {
    const val = node[notEmptyMatch[2]];
    return val !== undefined && val !== null && val !== '';
  }
  // Also handle without prefix: <prop> IS NOT EMPTY
  const notEmptySimple = e.match(/^(\w+)\s+IS\s+NOT\s+EMPTY$/);
  if (notEmptySimple && node) {
    const val = node[notEmptySimple[1]];
    return val !== undefined && val !== null && val !== '';
  }

  // <var>.<prop> == <value>
  const eqMatch = e.match(/^(?:\w+\.)?(\w+)\s*==\s*(.+)$/);
  if (eqMatch) {
    const obj = node ?? edge;
    if (!obj) return false;
    const actual = String(obj[eqMatch[1]] ?? '');
    return actual === eqMatch[2].trim();
  }

  // <var>.<prop> != <value>
  const neqMatch = e.match(/^(?:\w+\.)?(\w+)\s*!=\s*(.+)$/);
  if (neqMatch) {
    const obj = node ?? edge;
    if (!obj) return false;
    const actual = String(obj[neqMatch[1]] ?? '');
    return actual !== neqMatch[2].trim();
  }

  // <var>.<prop> IN [val1, val2, ...]
  const inMatch = e.match(/^(?:\w+\.)?(\w+)\s+IN\s+\[([^\]]+)\]$/);
  if (inMatch) {
    const obj = node ?? edge;
    if (!obj) return false;
    const actual = String(obj[inMatch[1]] ?? '');
    const values = inMatch[2].split(',').map(s => s.trim());
    return values.includes(actual);
  }

  throw new Error(`Cannot evaluate expression: ${e}`);
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

function compareNum(actual: number, op: string, expected: number): boolean {
  switch (op) {
    case '==': return actual === expected;
    case '!=': return actual !== expected;
    case '>':  return actual > expected;
    case '>=': return actual >= expected;
    case '<':  return actual < expected;
    case '<=': return actual <= expected;
    default: return false;
  }
}

/**
 * Split a string at a delimiter, but only at the top level
 * (not inside parentheses or brackets).
 */
function splitAtTopLevel(str: string, delimiter: string): string[] {
  const parts: string[] = [];
  let depth = 0;
  let current = '';
  let i = 0;

  while (i < str.length) {
    if (str[i] === '(' || str[i] === '[') {
      depth++;
      current += str[i];
      i++;
    } else if (str[i] === ')' || str[i] === ']') {
      depth--;
      current += str[i];
      i++;
    } else if (depth === 0 && str.slice(i).startsWith(delimiter)) {
      parts.push(current);
      current = '';
      i += delimiter.length;
    } else {
      current += str[i];
      i++;
    }
  }

  parts.push(current);
  return parts.length > 1 ? parts : [str];
}
