// Genera un modelo 3D de demostración (pastel de 3 capas) en formato GLB.
// Uso: node tools/generar_pastel_glb.mjs app/assets/models/pastel_demo.glb
// No necesita dependencias. Las medidas están en metros (diámetro 23 cm, altura ~12 cm).
import { writeFileSync, mkdirSync } from 'node:fs';
import { dirname } from 'node:path';

const out = process.argv[2] ?? 'app/assets/models/pastel_demo.glb';

function cilindro(r, y0, y1, seg = 64) {
  const p = [], n = [], idx = [];
  // Lateral
  for (let i = 0; i <= seg; i++) {
    const a = (i / seg) * Math.PI * 2, x = Math.cos(a), z = Math.sin(a);
    p.push(r * x, y0, r * z, r * x, y1, r * z);
    n.push(x, 0, z, x, 0, z);
  }
  for (let i = 0; i < seg; i++) {
    const a = i * 2, b = a + 1, c = a + 2, d = a + 3;
    idx.push(a, b, c, b, d, c);
  }
  // Tapas
  for (const [y, ny] of [[y1, 1], [y0, -1]]) {
    const centro = p.length / 3;
    p.push(0, y, 0); n.push(0, ny, 0);
    for (let i = 0; i <= seg; i++) {
      const a = (i / seg) * Math.PI * 2;
      p.push(r * Math.cos(a), y, r * Math.sin(a)); n.push(0, ny, 0);
    }
    for (let i = 0; i < seg; i++) {
      if (ny > 0) idx.push(centro, centro + 2 + i, centro + 1 + i);
      else idx.push(centro, centro + 1 + i, centro + 2 + i);
    }
  }
  return { p, n, idx };
}

function esfera(r, cx, cy, cz, lat = 12, lon = 18) {
  const p = [], n = [], idx = [];
  for (let i = 0; i <= lat; i++) {
    const t = (i / lat) * Math.PI;
    for (let j = 0; j <= lon; j++) {
      const f = (j / lon) * Math.PI * 2;
      const x = Math.sin(t) * Math.cos(f), y = Math.cos(t), z = Math.sin(t) * Math.sin(f);
      p.push(cx + r * x, cy + r * y, cz + r * z); n.push(x, y, z);
    }
  }
  for (let i = 0; i < lat; i++) for (let j = 0; j < lon; j++) {
    const a = i * (lon + 1) + j, b = a + lon + 1;
    idx.push(a, a + 1, b, b, a + 1, b + 1);
  }
  return { p, n, idx };
}

function unir(...ms) {
  const r = { p: [], n: [], idx: [] };
  for (const m of ms) {
    const off = r.p.length / 3;
    r.p.push(...m.p); r.n.push(...m.n); r.idx.push(...m.idx.map((i) => i + off));
  }
  return r;
}

const R = 0.115;
const partes = [
  { nombre: 'Plato', color: [0.9, 0.88, 0.86, 1], malla: cilindro(0.15, -0.006, 0, 64) },
  { nombre: 'Bizcocho', color: [0.36, 0.2, 0.13, 1], malla: unir(cilindro(R, 0, 0.03), cilindro(R, 0.038, 0.068), cilindro(R, 0.076, 0.106)) },
  { nombre: 'Relleno', color: [0.95, 0.85, 0.69, 1], malla: unir(cilindro(R - 0.001, 0.03, 0.038), cilindro(R - 0.001, 0.068, 0.076)) },
  { nombre: 'Cobertura', color: [0.97, 0.93, 0.9, 1], malla: cilindro(R + 0.002, 0.106, 0.118) },
  { nombre: 'Cerezas', color: [0.76, 0.09, 0.36, 1], malla: unir(...[0, 1, 2, 3, 4, 5].map((k) => { const a = (k / 6) * Math.PI * 2; return esfera(0.011, Math.cos(a) * 0.075, 0.129, Math.sin(a) * 0.075); })) }
];

// Construye buffer binario
const chunks = []; let byteOffset = 0;
const bufferViews = [], accessors = [], meshes = [], nodes = [], materials = [];
function push(typed, target) {
  const bytes = Buffer.from(typed.buffer, typed.byteOffset, typed.byteLength);
  const pad = (4 - (bytes.length % 4)) % 4;
  bufferViews.push({ buffer: 0, byteOffset, byteLength: bytes.length, target });
  chunks.push(bytes, Buffer.alloc(pad)); byteOffset += bytes.length + pad;
  return bufferViews.length - 1;
}
partes.forEach((parte, i) => {
  const { p, n, idx } = parte.malla;
  const min = [Infinity, Infinity, Infinity], max = [-Infinity, -Infinity, -Infinity];
  for (let k = 0; k < p.length; k += 3) for (let c = 0; c < 3; c++) { min[c] = Math.min(min[c], p[k + c]); max[c] = Math.max(max[c], p[k + c]); }
  const bvP = push(new Float32Array(p), 34962), bvN = push(new Float32Array(n), 34962), bvI = push(new Uint16Array(idx), 34963);
  accessors.push({ bufferView: bvP, componentType: 5126, count: p.length / 3, type: 'VEC3', min, max });
  accessors.push({ bufferView: bvN, componentType: 5126, count: n.length / 3, type: 'VEC3' });
  accessors.push({ bufferView: bvI, componentType: 5123, count: idx.length, type: 'SCALAR' });
  materials.push({ name: parte.nombre, pbrMetallicRoughness: { baseColorFactor: parte.color, metallicFactor: 0, roughnessFactor: 0.75 } });
  meshes.push({ name: parte.nombre, primitives: [{ attributes: { POSITION: i * 3, NORMAL: i * 3 + 1 }, indices: i * 3 + 2, material: i }] });
  nodes.push({ name: parte.nombre, mesh: i });
});
const bin = Buffer.concat(chunks);
const gltf = {
  asset: { version: '2.0', generator: 'recetario/generar_pastel_glb' },
  scene: 0, scenes: [{ nodes: nodes.map((_, i) => i) }], nodes, meshes, materials, accessors, bufferViews,
  buffers: [{ byteLength: bin.length }]
};
let json = Buffer.from(JSON.stringify(gltf));
json = Buffer.concat([json, Buffer.alloc((4 - (json.length % 4)) % 4, 0x20)]);
const header = Buffer.alloc(12);
header.writeUInt32LE(0x46546c67, 0); header.writeUInt32LE(2, 4);
header.writeUInt32LE(12 + 8 + json.length + 8 + bin.length, 8);
const jh = Buffer.alloc(8); jh.writeUInt32LE(json.length, 0); jh.writeUInt32LE(0x4e4f534a, 4);
const bh = Buffer.alloc(8); bh.writeUInt32LE(bin.length, 0); bh.writeUInt32LE(0x004e4942, 4);
mkdirSync(dirname(out), { recursive: true });
writeFileSync(out, Buffer.concat([header, jh, json, bh, bin]));
console.log(`Modelo generado: ${out} (${(12 + 16 + json.length + bin.length) / 1024 | 0} KB)`);
