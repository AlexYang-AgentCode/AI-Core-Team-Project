import { SpecNode, SpecEdge, SpecElements } from './types.js';

/**
 * Generic translation graph. Stores nodes and edges as untyped property bags.
 * Provides structural queries. Contains ZERO domain knowledge.
 */
export class TranslationGraph {
  private nodes = new Map<string, SpecNode>();
  private edges = new Map<string, SpecEdge>();
  private outIdx = new Map<string, SpecEdge[]>();
  private inIdx = new Map<string, SpecEdge[]>();
  private dirty = true;

  addElements(elements: SpecElements): void {
    for (const node of elements.nodes) {
      if (this.nodes.has(node.id)) {
        throw new Error(`Duplicate node ID: ${node.id}`);
      }
      this.nodes.set(node.id, node);
    }
    for (const edge of elements.edges) {
      if (this.edges.has(edge.id)) {
        throw new Error(`Duplicate edge ID: ${edge.id}`);
      }
      this.edges.set(edge.id, edge);
    }
    this.dirty = true;
  }

  // ─── Queries ──────────────────────────────────────────────────────────

  getNode(id: string): SpecNode | undefined {
    return this.nodes.get(id);
  }

  hasNode(id: string): boolean {
    return this.nodes.has(id);
  }

  getEdge(id: string): SpecEdge | undefined {
    return this.edges.get(id);
  }

  allNodes(): SpecNode[] {
    return [...this.nodes.values()];
  }

  allEdges(): SpecEdge[] {
    return [...this.edges.values()];
  }

  nodesByKind(kind: string): SpecNode[] {
    return this.allNodes().filter(n => n.kind === kind);
  }

  edgesByKind(kind: string): SpecEdge[] {
    return this.allEdges().filter(e => e.kind === kind);
  }

  outEdges(nodeId: string, kind?: string): SpecEdge[] {
    this.rebuildIndex();
    const edges = this.outIdx.get(nodeId) ?? [];
    return kind ? edges.filter(e => e.kind === kind) : edges;
  }

  inEdges(nodeId: string, kind?: string): SpecEdge[] {
    this.rebuildIndex();
    const edges = this.inIdx.get(nodeId) ?? [];
    return kind ? edges.filter(e => e.kind === kind) : edges;
  }

  nodeCount(): number {
    return this.nodes.size;
  }

  edgeCount(): number {
    return this.edges.size;
  }

  /** Compute transitive closure via edges of a given kind from a starting node */
  closure(startId: string, edgeKind: string, visited = new Set<string>()): Set<string> {
    if (visited.has(startId)) return visited;
    visited.add(startId);
    for (const edge of this.outEdges(startId, edgeKind)) {
      this.closure(edge.target, edgeKind, visited);
    }
    return visited;
  }

  /** Detect cycles in edges of specified kinds using Tarjan's SCC algorithm */
  detectCycles(edgeKinds: string[]): string[][] {
    this.rebuildIndex();
    const index = new Map<string, number>();
    const lowlink = new Map<string, number>();
    const onStack = new Set<string>();
    const stack: string[] = [];
    const sccs: string[][] = [];
    let idx = 0;

    const relevantNodes = new Set<string>();
    for (const edge of this.allEdges()) {
      if (edgeKinds.includes(edge.kind)) {
        relevantNodes.add(edge.source);
        relevantNodes.add(edge.target);
      }
    }

    const strongconnect = (v: string) => {
      index.set(v, idx);
      lowlink.set(v, idx);
      idx++;
      stack.push(v);
      onStack.add(v);

      for (const edge of this.outEdges(v)) {
        if (!edgeKinds.includes(edge.kind)) continue;
        const w = edge.target;
        if (!index.has(w)) {
          strongconnect(w);
          lowlink.set(v, Math.min(lowlink.get(v)!, lowlink.get(w)!));
        } else if (onStack.has(w)) {
          lowlink.set(v, Math.min(lowlink.get(v)!, index.get(w)!));
        }
      }

      if (lowlink.get(v) === index.get(v)) {
        const scc: string[] = [];
        let w: string;
        do {
          w = stack.pop()!;
          onStack.delete(w);
          scc.push(w);
        } while (w !== v);
        if (scc.length > 1) sccs.push(scc);
      }
    };

    for (const v of relevantNodes) {
      if (!index.has(v)) strongconnect(v);
    }
    return sccs;
  }

  // ─── Index ────────────────────────────────────────────────────────────

  private rebuildIndex(): void {
    if (!this.dirty) return;
    this.outIdx.clear();
    this.inIdx.clear();
    for (const edge of this.edges.values()) {
      let out = this.outIdx.get(edge.source);
      if (!out) { out = []; this.outIdx.set(edge.source, out); }
      out.push(edge);
      let inp = this.inIdx.get(edge.target);
      if (!inp) { inp = []; this.inIdx.set(edge.target, inp); }
      inp.push(edge);
    }
    this.dirty = false;
  }
}
