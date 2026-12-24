// Orden de los renglones (RN-ESC-14) y apuntes al margen (RN-ESC-17). Se ejecuta con `node --test`.
import assert from 'node:assert/strict';
import test from 'node:test';
import { aLineas, deLado, seguridad } from './renglones.js';

const texto = (text, x, y, ancho, score = 0.99) => ({ text, score, poly: [[x, y], [x + ancho, y], [x + ancho, y + 30], [x, y + 30]] });
const girar = (items, grados) => {
  const a = (grados * Math.PI) / 180;
  return items.map((i) => ({ ...i, poly: i.poly.map(([x, y]) => [x * Math.cos(a) - y * Math.sin(a), x * Math.sin(a) + y * Math.cos(a)]) }));
};
const leido = (items) => aLineas(items).map((l) => l.map((p) => p.t).join(' '));
const tabla = [
  texto('Harina', 60, 100, 90), texto('300 gramos', 500, 100, 150),
  texto('Polvo para hornear', 60, 136, 230), texto('3 cucharaditas', 500, 136, 190),
  texto('Aceite', 60, 172, 80), texto('3/4 taza', 500, 172, 110),
];
const esperado = ['Harina 300 gramos', 'Polvo para hornear 3 cucharaditas', 'Aceite 3/4 taza'];

test('cada cantidad queda con su ingrediente aunque la hoja esté inclinada', () => {
  for (const g of [0, 3, -5, 10, -10]) assert.deepEqual(leido(girar(tabla, g)), esperado, `${g}°`);
});

test('un apunte al margen no parte el renglón', () => {
  const parrafo = [0, 1, 2, 3, 4, 5].map((n) => texto(`renglón ${n}`, 100, 100 + n * 36, 600));
  assert.deepEqual(leido([...parrafo, texto('Vel. 4', 20, 172, 60)]), [0, 1, 2, 3, 4, 5].map((n) => `renglón ${n}`).concat('Vel. 4'));
});

test('hoja de lado y seguridad', () => {
  const lado = tabla.map((i) => ({ ...i, poly: i.poly.map(([x, y]) => [y, x]) }));
  assert.equal(deLado(tabla), false);
  assert.equal(deLado(lado.map((i) => ({ ...i, poly: [i.poly[0], i.poly[3], i.poly[2], i.poly[1]] }))), true);
  assert.equal(seguridad([]), 0);
  assert.deepEqual(aLineas([]), []);
});
