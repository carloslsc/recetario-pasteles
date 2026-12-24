// Página de prueba de PaddleOCR en el navegador (pendiente P10). No forma parte del recetario.
import { PaddleOCR } from '@paddleocr/paddleocr-js';

const $ = (id) => document.getElementById(id);
const aqui = (ruta) => new URL(ruta, document.baseURI).href;
const seg = (ms) => (ms / 1000).toFixed(1) + ' s';
let lector;
let cargaMs = 0;

function preparar() {
  const inicio = performance.now();
  lector ??= PaddleOCR.create({
    textDetectionModelName: 'PP-OCRv6_small_det',
    textDetectionModelAsset: { url: aqui('modelos/det.tar') },
    textRecognitionModelName: 'latin_PP-OCRv5_mobile_rec',
    textRecognitionModelAsset: { url: aqui('modelos/rec.tar') },
    ortOptions: { backend: 'wasm', wasmPaths: aqui('ort/'), numThreads: 1, simd: true },
  }).then((l) => {
    cargaMs = performance.now() - inicio;
    return l;
  }).catch((e) => {
    lector = undefined;
    throw e;
  });
  return lector;
}

// Junta en un renglón lo que está a la misma altura, de izquierda a derecha.
function renglones(items) {
  const cajas = items.map((i) => {
    const xs = i.poly.map((p) => (Array.isArray(p) ? p[0] : p.x));
    const ys = i.poly.map((p) => (Array.isArray(p) ? p[1] : p.y));
    return { x: Math.min(...xs), y: (Math.min(...ys) + Math.max(...ys)) / 2, alto: Math.max(...ys) - Math.min(...ys), texto: i.text, seguro: i.score };
  }).sort((a, b) => a.y - b.y);
  const filas = [];
  for (const c of cajas) {
    const fila = filas[filas.length - 1];
    if (fila && c.y - fila[0].y < fila[0].alto * 0.6) fila.push(c);
    else filas.push([c]);
  }
  return filas.map((f) => f.sort((a, b) => a.x - b.x).map((c) => c.texto + (c.seguro < 0.9 ? ' (?)' : '')).join('  |  '));
}

$('foto').addEventListener('change', async () => {
  const archivo = $('foto').files[0];
  if (!archivo) return;
  $('foto').disabled = true;
  $('resultado').hidden = true;
  $('vista').src = URL.createObjectURL(archivo);
  $('vista').hidden = false;
  try {
    $('estado').textContent = 'Preparando el lector…';
    const l = await preparar();
    $('estado').textContent = 'Leyendo la foto… La pantalla puede no responder unos segundos.';
    await new Promise((ok) => setTimeout(ok, 50));
    // Las fotos del teléfono son enormes: se reducen antes de leer.
    const foto = await createImageBitmap(archivo, { imageOrientation: 'from-image' });
    const escala = Math.min(1, 2000 / Math.max(foto.width, foto.height));
    const lienzo = document.createElement('canvas');
    lienzo.width = Math.round(foto.width * escala);
    lienzo.height = Math.round(foto.height * escala);
    lienzo.getContext('2d').drawImage(foto, 0, 0, lienzo.width, lienzo.height);
    foto.close();
    const inicio = performance.now();
    const [r] = await l.predict(lienzo, { textDetLimitSideLen: 736, textDetLimitType: 'min', textDetMaxSideLimit: 2000 });
    const lectura = performance.now() - inicio;
    const lineas = renglones(r.items);
    $('datos').textContent = [
      'Preparar el lector: ' + seg(cargaMs),
      'Leer la foto: ' + seg(lectura),
      'Textos encontrados: ' + r.items.length,
      'Foto: ' + lienzo.width + ' x ' + lienzo.height,
      'Equipo: ' + navigator.userAgent,
    ].join('\n');
    $('texto').textContent = lineas.join('\n') || 'No se encontró texto.';
    $('resultado').hidden = false;
    $('estado').textContent = 'Listo en ' + seg(lectura) + '.';
  } catch (e) {
    console.error(e);
    $('estado').textContent = 'No se pudo leer en este equipo: ' + (e?.message ?? e);
  } finally {
    $('foto').disabled = false;
    $('foto').value = '';
  }
});

$('copiar').addEventListener('click', async () => {
  try {
    await navigator.clipboard.writeText($('datos').textContent + '\n\n' + $('texto').textContent);
    $('copiar').textContent = 'Copiado';
  } catch {
    $('copiar').textContent = 'No se pudo copiar; haz una captura';
  }
});

$('estado').textContent = '';
$('foto').disabled = false;
