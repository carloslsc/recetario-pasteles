// Prueba los endpoints de Supabase que usa la app, con un usuario real.
// Solo crea registros con id "prueba-…" y los borra al final.
// La lista de compras se restaura a como estaba.
//
// Uso (Node 18+), sin escribir la contraseña en ningún archivo:
//   RECETARIO_CORREO=... RECETARIO_CONTRASENA=... node tools/probar_api.mjs
import { readFileSync } from 'node:fs';

const config = readFileSync(new URL('../app/lib/core/config.dart', import.meta.url), 'utf8');
const URL_BASE = config.match(/https:\/\/[^']+/)[0];
const CLAVE = config.match(/sb_publishable_[^']+/)[0];
const { RECETARIO_CORREO: email, RECETARIO_CONTRASENA: password } = process.env;
if (!email || !password) throw new Error('Faltan RECETARIO_CORREO y RECETARIO_CONTRASENA.');

let fallos = 0;
const ok = (nombre, bien, detalle = '') => {
  console.log(`${bien ? 'ok   ' : 'FALLA'} ${nombre}${bien ? '' : ' → ' + JSON.stringify(detalle)}`);
  if (!bien) fallos++;
};
const pedir = async (metodo, ruta, { token, cuerpo, prefer } = {}) => {
  const r = await fetch(URL_BASE + ruta, {
    method: metodo,
    headers: {
      apikey: CLAVE,
      'Content-Type': 'application/json',
      ...(token && { Authorization: `Bearer ${token}` }),
      ...(prefer && { Prefer: prefer }),
    },
    body: cuerpo && JSON.stringify(cuerpo),
    signal: AbortSignal.timeout(20000),
  });
  const t = await r.text();
  return { status: r.status, datos: t ? JSON.parse(t) : null };
};

const login = '/auth/v1/token?grant_type=password';
const malo = await pedir('POST', login, { cuerpo: { email, password: password + 'x' } });
ok('sesión: rechaza contraseña incorrecta', malo.status === 400, malo);
const s = await pedir('POST', login, { cuerpo: { email, password } });
ok('sesión: entra', s.status === 200, s.datos);
if (s.status !== 200) process.exit(1);
const token = s.datos.access_token;
const yo = (m, r, o = {}) => pedir(m, r, { token, ...o });
const upsert = 'resolution=merge-duplicates,return=representation';

const id = `prueba-${Date.now()}`;
const receta = {
  id, nombre: 'Prueba API', porciones: 8, origen: 'manual',
  ingredientes: [{ nombre: 'Harina', cantidad: 1.5, unidad: 'taza' }],
};
const R = '/rest/v1/recetas', D = '/rest/v1/despensa', C = '/rest/v1/compras';
const comprasAntes = (await yo('GET', `${C}?select=*`)).datos;
let r;
try {
  r = await yo('POST', `${R}?on_conflict=usuario_id,id`, { cuerpo: [receta], prefer: upsert });
  ok('recetas: crear', r.status === 201 && r.datos[0].usuario_id === s.datos.user.id, r);
  r = await yo('GET', `${R}?id=eq.${id}`);
  ok('recetas: leer', r.datos?.length === 1 && r.datos[0].ingredientes[0].cantidad === 1.5, r);
  r = await yo('POST', `${R}?on_conflict=usuario_id,id`, { cuerpo: [{ ...receta, nombre: 'Prueba editada', favorita: true }], prefer: upsert });
  ok('recetas: editar', r.datos?.[0]?.nombre === 'Prueba editada' && r.datos[0].favorita, r);

  const invalidas = {
    'nombre de 1 letra (RN-REC-01)': { nombre: 'a' },
    '0 porciones (RN-REC-03)': { porciones: 0 },
    'horno a 300 °C (RN-REC-04)': { temperatura_c: 300 },
    'horneado mayor al total (RN-REC-04)': { tiempo_total_min: 10, horneado_min: 20 },
    'sin ingredientes (RN-REC-06)': { ingredientes: [] },
    'cantidad 0 (RN-REC-06)': { ingredientes: [{ nombre: 'Harina', cantidad: 0 }] },
    'costo negativo (RN-REC-09)': { costo_aprox: -1 },
  };
  for (const [n, x] of Object.entries(invalidas)) {
    r = await yo('POST', R, { cuerpo: [{ ...receta, id: `${id}-x`, ...x }] });
    ok(`recetas: rechaza ${n}`, r.datos?.code === '23514', r);
  }
  r = await yo('POST', R, { cuerpo: [{ ...receta, id: `${id}-y`, usuario_id: '00000000-0000-0000-0000-000000000001' }] });
  ok('seguridad: no deja guardar a nombre de otro usuario', r.datos?.code === '42501', r);

  const item = { id, nombre: 'Harina de prueba', tipo: 'masa', cantidad_base: 500, precio_por_unidad_base: 0.03 };
  r = await yo('POST', `${D}?on_conflict=usuario_id,id`, { cuerpo: [item], prefer: upsert });
  ok('despensa: crear', r.status === 201, r);
  r = await yo('POST', `${D}?on_conflict=usuario_id,id`, { cuerpo: [{ ...item, cantidad_base: 0 }], prefer: upsert });
  ok('despensa: editar (0 = agotado)', r.datos?.[0]?.cantidad_base === 0, r);
  r = await yo('POST', D, { cuerpo: [{ ...item, id: `${id}-x`, cantidad_base: -1 }] });
  ok('despensa: rechaza cantidad negativa', r.datos?.code === '23514', r);

  r = await yo('POST', `${C}?on_conflict=usuario_id`, { cuerpo: [{ pasteles: { [id]: 2 }, comprados: ['harina|masa'] }], prefer: upsert });
  ok('compras: guardar lista', r.datos?.[0]?.pasteles[id] === 2, r);
  r = await yo('GET', C);
  ok('compras: leer lista', r.datos?.length === 1 && r.datos[0].comprados[0] === 'harina|masa', r);

  r = await yo('POST', '/rest/v1/compartidos?on_conflict=usuario_id,receta_id', { cuerpo: [{ receta_id: id }], prefer: upsert });
  ok('compartir: crea enlace', r.status === 201, r);
  const clave = r.datos?.[0]?.token;
  r = await pedir('POST', '/rest/v1/rpc/receta_compartida', { cuerpo: { clave } });
  ok('compartir: el cliente solo ve lo permitido', Object.keys(r.datos ?? {}).sort().join() === 'alergenos,descripcion,imagen,marca,modelo,nombre,precio', r);
  r = await yo('DELETE', `/rest/v1/compartidos?receta_id=eq.${id}`);
  r = await pedir('POST', '/rest/v1/rpc/receta_compartida', { cuerpo: { clave } });
  ok('compartir: enlace desactivado', r.status === 200 && r.datos === null, r);

  for (const [n, ruta] of Object.entries({ recetas: R, despensa: D, compras: C, compartidos: '/rest/v1/compartidos', ajustes: '/rest/v1/ajustes', modelos: '/rest/v1/modelos_3d' })) {
    r = await pedir('GET', ruta);
    ok(`seguridad: sin sesión no se lee ${n}`, r.status === 401, r);
  }
  r = await pedir('POST', R, { cuerpo: [receta] });
  ok('seguridad: sin sesión no se escribe', r.status === 401, r);
} finally {
  const ret = { prefer: 'return=representation' };
  r = await yo('DELETE', `${R}?id=like.${id}*`, ret);
  ok('recetas: borrar', r.datos?.length === 1, r);
  r = await yo('DELETE', `${D}?id=like.${id}*`, ret);
  ok('despensa: borrar', r.datos?.length === 1, r);
  r = comprasAntes.length
    ? await yo('POST', `${C}?on_conflict=usuario_id`, { cuerpo: comprasAntes, prefer: upsert })
    : await yo('DELETE', `${C}?usuario_id=eq.${s.datos.user.id}`, ret);
  ok('compras: queda como estaba', r.status < 300, r);
  r = await yo('POST', '/auth/v1/logout?scope=local');
  ok('sesión: salir', r.status === 204, r);
}
console.log(fallos ? `\n${fallos} fallas` : '\nTodo correcto');
process.exit(fallos ? 1 : 0);
