import { XMLParser } from 'fast-xml-parser';
import { readFileSync, readdirSync, statSync } from 'fs';
import { join } from 'path';
import { SpecElements, SpecNode, SpecEdge } from './types.js';

const parser = new XMLParser({
  ignoreAttributes: false,
  attributeNamePrefix: '@_',
  isArray: (name) => ['node', 'edge'].includes(name),
});

/**
 * Generic XML loader. Loads nodes as property bags -- no type-specific parsing.
 * The engine does not know or care what fields a node has beyond id and kind.
 */
export function loadSpecElementsFromXML(filePath: string): SpecElements {
  const xml = readFileSync(filePath, 'utf-8');
  const parsed = parser.parse(xml);
  const root = parsed['spec-elements'];
  if (!root) {
    throw new Error(`Missing <spec-elements> root in ${filePath}`);
  }

  const nodes: SpecNode[] = [];
  const edges: SpecEdge[] = [];

  for (const raw of root.node ?? []) {
    nodes.push(parseNode(raw, filePath));
  }
  for (const raw of root.edge ?? []) {
    edges.push(parseEdge(raw, filePath));
  }

  return { nodes, edges };
}

export function loadAllSpecElements(dir: string): SpecElements {
  const allNodes: SpecNode[] = [];
  const allEdges: SpecEdge[] = [];

  const files = readdirSync(dir).filter(f => f.endsWith('.xml')).sort();
  for (const file of files) {
    const full = join(dir, file);
    if (!statSync(full).isFile()) continue;
    const { nodes, edges } = loadSpecElementsFromXML(full);
    allNodes.push(...nodes);
    allEdges.push(...edges);
  }

  return { nodes: allNodes, edges: allEdges };
}

/**
 * Parse a node from XML. Extracts id and kind from attributes,
 * then flattens all child elements and remaining attributes into
 * the node as properties. The engine treats nodes as generic property bags.
 */
function parseNode(raw: Record<string, unknown>, file: string): SpecNode {
  const id = raw['@_id'];
  if (typeof id !== 'string' && typeof id !== 'number') {
    throw new Error(`Missing required attribute 'id' on node in ${file}`);
  }
  const kind = raw['@_kind'];
  if (typeof kind !== 'string') {
    throw new Error(`Missing required attribute 'kind' on node id='${id}' in ${file}`);
  }

  const node: SpecNode = { id: String(id), kind: String(kind) };

  // Flatten all attributes (except id/kind which are already set)
  for (const [key, value] of Object.entries(raw)) {
    if (key === '@_id' || key === '@_kind') continue;
    if (key.startsWith('@_')) {
      node[key.slice(2)] = value;
    } else {
      // Child element -- use the tag name as property key, kebab→snake
      const propKey = key.replace(/-/g, '_');
      node[propKey] = value;
    }
  }

  return node;
}

function parseEdge(raw: Record<string, unknown>, file: string): SpecEdge {
  const id = raw['@_id'];
  if (typeof id !== 'string' && typeof id !== 'number') {
    throw new Error(`Missing required attribute 'id' on edge in ${file}`);
  }
  const kind = raw['@_kind'];
  if (typeof kind !== 'string') {
    throw new Error(`Missing required attribute 'kind' on edge id='${id}' in ${file}`);
  }
  const source = raw['@_source'];
  if (typeof source !== 'string') {
    throw new Error(`Missing required attribute 'source' on edge id='${id}' in ${file}`);
  }
  const target = raw['@_target'];
  if (typeof target !== 'string') {
    throw new Error(`Missing required attribute 'target' on edge id='${id}' in ${file}`);
  }

  return {
    id: String(id),
    kind: String(kind),
    source: String(source),
    target: String(target),
    label: typeof raw['@_label'] === 'string' ? raw['@_label'] : undefined,
  };
}
