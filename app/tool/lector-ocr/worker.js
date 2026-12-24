// Lector PaddleOCR en segundo plano, para no congelar la pantalla (RN-ESC-05). La foto no sale del dispositivo.
// Recibe { imagen: ImageData } (null: solo prepararse) y responde { lineas } o { error }.
import { PaddleOCR } from '@paddleocr/paddleocr-js';
import { aLineas, deLado, seguridad } from './renglones.js';

const aqui = (ruta) => new URL(ruta, self.location.href).href;
let lector;

const preparar = () => (lector ??= PaddleOCR.create({
  textDetectionModelName: 'PP-OCRv6_small_det',
  textDetectionModelAsset: { url: aqui('modelos/det.tar') },
  textRecognitionModelName: 'latin_PP-OCRv5_mobile_rec',
  textRecognitionModelAsset: { url: aqui('modelos/rec.tar') },
  ortOptions: { backend: 'wasm', wasmPaths: aqui('ort/'), numThreads: 1, simd: true },
}));

// El texto se busca en una copia de 960 px (lo más lento con fotos grandes) y se lee a tamaño completo.
const leer = async (l, mat) =>
  (await l.predict(mat, { textDetLimitType: 'max', textDetLimitSideLen: 960 }))[0];

// Hoja de lado o de cabeza (RN-ESC-15): el lector solo entiende el texto de lado si mira hacia la izquierda.
function giroNecesario(cv, items) {
  if (!items.length) return null;
  const seLee = seguridad(items) >= 0.65;
  if (deLado(items)) return seLee ? cv.ROTATE_90_COUNTERCLOCKWISE : cv.ROTATE_90_CLOCKWISE;
  return seLee ? null : cv.ROTATE_180;
}

self.onmessage = async ({ data: { imagen } }) => {
  try {
    const l = await preparar();
    if (!imagen) return self.postMessage({});
    const mat = l.cv.matFromImageData(imagen);
    try {
      let r = await leer(l, mat);
      const giro = giroNecesario(l.cv, r.items);
      if (giro !== null) {
        l.cv.rotate(mat, mat, giro);
        const otra = await leer(l, mat);
        if (seguridad(otra.items) > seguridad(r.items) - 0.05) r = otra;
      }
      self.postMessage({ lineas: aLineas(r.items) });
    } finally {
      mat.delete();
    }
  } catch (e) {
    self.postMessage({ error: String(e?.message ?? e) });
  }
};
