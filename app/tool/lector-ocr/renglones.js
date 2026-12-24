// Ordena en renglones los textos que encontró el lector (RN-ESC-14). Sin dependencias: se prueba con Node.

const promedio = (v) => v.reduce((a, b) => a + b, 0) / v.length;

/** Caja de un texto: centro, ancho, alto e inclinación. `poly` son 4 esquinas desde arriba a la izquierda. */
function caja({ poly, text, score }) {
  const [a, b, c, d] = poly;
  const dx = (b[0] - a[0] + c[0] - d[0]) / 2, dy = (b[1] - a[1] + c[1] - d[1]) / 2;
  return {
    x: promedio(poly.map((p) => p[0])), y: promedio(poly.map((p) => p[1])),
    ancho: Math.hypot(dx, dy), alto: Math.hypot(d[0] - a[0] + c[0] - b[0], d[1] - a[1] + c[1] - b[1]) / 2,
    angulo: Math.atan2(dy, dx), texto: text, seguro: score,
  };
}

/** Inclinación de la hoja: la del texto típico, donde pesan más los textos largos (su ángulo es más exacto). */
function inclinacion(cajas) {
  const largas = cajas.filter((c) => c.ancho > c.alto * 2.5).sort((a, b) => a.angulo - b.angulo);
  let falta = largas.reduce((s, c) => s + c.ancho, 0) / 2;
  for (const c of largas) if ((falta -= c.ancho) <= 0) return c.angulo;
  return 0;
}

/** Seguridad media (0–1), donde pesan más los textos largos. Con la hoja de cabeza ronda 0.4; bien puesta, 0.95. */
export function seguridad(items) {
  const letras = items.reduce((s, i) => s + i.text.length, 0);
  return letras ? items.reduce((s, i) => s + i.score * i.text.length, 0) / letras : 0;
}

/** Si la hoja está de lado: la mayor parte del texto corre de arriba a abajo. */
export function deLado(items) {
  let lado = 0, normal = 0;
  for (const { poly: [a, b, , d] } of items) {
    const ancho = Math.hypot(b[0] - a[0], b[1] - a[1]), alto = Math.hypot(d[0] - a[0], d[1] - a[1]);
    if (alto > ancho * 1.5) lado += alto;
    else normal += ancho;
  }
  return lado > normal;
}

/**
 * Apuntes al margen izquierdo («Vel. 4»): pasan al final para no partir el renglón que tienen al lado.
 * Lo son si terminan antes de donde empieza la mayoría de los renglones y hay pocos.
 */
function apartarMargen(filas) {
  const izquierda = (c) => c.x - c.ancho / 2;
  const inicio = filas.map((f) => izquierda(f[0])).sort((a, b) => a - b)[filas.length >> 1];
  const conApunte = filas.filter((f) => f.length > 1 && f[0].x + f[0].ancho / 2 < inicio && izquierda(f[1]) > inicio - f[1].alto);
  if (!conApunte.length || conApunte.length > filas.length * 0.2) return filas;
  return [...filas, ...conApunte.map((f) => [f.shift()])];
}

/** Devuelve los renglones de arriba a abajo; cada uno, sus textos de izquierda a derecha. */
export function renglones(items) {
  const cajas = items.map(caja);
  const g = inclinacion(cajas), cos = Math.cos(g), sen = Math.sin(g);
  for (const c of cajas) [c.x, c.y] = [c.x * cos + c.y * sen, c.y * cos - c.x * sen];
  // De izquierda a derecha, cada texto sigue al renglón cuyo último texto está a su altura.
  // Comparar con el último, y no con todo el renglón, tolera hojas curvas.
  const filas = [];
  for (const c of cajas.sort((a, b) => a.x - b.x)) {
    let mejor, menor = Infinity;
    for (const f of filas) {
      const u = f[f.length - 1], salto = Math.abs(c.y - u.y);
      const encimado = u.x + u.ancho / 2 - (c.x - c.ancho / 2) > Math.min(u.ancho, c.ancho) * 0.4;
      if (!encimado && salto < Math.min(u.alto, c.alto) * 0.55 && salto < menor) [mejor, menor] = [f, salto];
    }
    if (mejor) mejor.push(c);
    else filas.push([c]);
  }
  return apartarMargen(filas.sort((a, b) => a[0].y - b[0].y));
}

/**
 * Formato que espera la app: líneas de palabras { t: texto, c: confianza 0–100 }.
 * PaddleOCR casi siempre da más de 0.85, aun con errores; se estira para que valgan los mismos límites que con Tesseract.
 */
export const aLineas = (items) => renglones(items).map((f) => f.flatMap((c) =>
  c.texto.trim().split(/\s+/).filter(Boolean).map((t) => ({ t, c: Math.max(0, Math.round(c.seguro * 200 - 100)) }))));
