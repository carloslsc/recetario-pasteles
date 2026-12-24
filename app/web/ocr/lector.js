// Lectura de fotos en el navegador (RN-ESC-05). La foto no se envía a ningún servidor.
(function () {
  const base = new URL('ocr/', document.baseURI).href;
  let carga;

  function cargarTesseract() {
    carga ??= new Promise((ok, mal) => {
      const s = document.createElement('script');
      s.src = base + 'tesseract.min.js';
      s.onload = ok;
      s.onerror = () => { carga = undefined; s.remove(); mal(new Error('No se pudo descargar el lector.')); };
      document.head.appendChild(s);
    });
    return carga;
  }

  // Quita sombras: divide cada punto entre el brillo medio de su alrededor y sube el contraste (RN-ESC-08).
  function limpiar(imagen) {
    const { data, width: w, height: h } = imagen;
    const n = w + 1, r = Math.round(w / 40);
    const gris = new Float32Array(w * h), suma = new Float64Array(n * (h + 1));
    for (let y = 0; y < h; y++) {
      let fila = 0;
      for (let x = 0; x < w; x++) {
        const i = y * w + x, p = i * 4;
        gris[i] = data[p] * 0.299 + data[p + 1] * 0.587 + data[p + 2] * 0.114;
        fila += gris[i];
        suma[(y + 1) * n + x + 1] = suma[y * n + x + 1] + fila;
      }
    }
    for (let y = 0; y < h; y++) {
      const a = Math.max(0, y - r), b = Math.min(h, y + r + 1);
      for (let x = 0; x < w; x++) {
        const c = Math.max(0, x - r), d = Math.min(w, x + r + 1), i = y * w + x;
        const media = (suma[b * n + d] - suma[a * n + d] - suma[b * n + c] + suma[a * n + c]) / ((b - a) * (d - c));
        const v = 255 * (gris[i] / Math.max(media, 1) - 0.55) / 0.4;
        data[i * 4] = data[i * 4 + 1] = data[i * 4 + 2] = v;
        data[i * 4 + 3] = 255;
      }
    }
    return imagen;
  }

  async function preparar(bytes) {
    const foto = await createImageBitmap(new Blob([bytes]), { imageOrientation: 'from-image' });
    const escala = Math.min(1300 / Math.min(foto.width, foto.height), 2600 / Math.max(foto.width, foto.height));
    const lienzo = document.createElement('canvas');
    lienzo.width = Math.round(foto.width * escala);
    lienzo.height = Math.round(foto.height * escala);
    const ctx = lienzo.getContext('2d', { willReadFrequently: true });
    ctx.imageSmoothingQuality = 'high';
    ctx.drawImage(foto, 0, 0, lienzo.width, lienzo.height);
    foto.close();
    ctx.putImageData(limpiar(ctx.getImageData(0, 0, lienzo.width, lienzo.height)), 0, 0);
    return lienzo;
  }

  // Devuelve JSON: páginas → líneas → palabras { t: texto, c: confianza 0–100 }.
  window.recetarioLeerPaginas = async function (paginas) {
    await cargarTesseract();
    const lector = await Tesseract.createWorker('spa', 1, {
      workerPath: base + 'worker.min.js', corePath: base, langPath: base, workerBlobURL: false,
    });
    try {
      await lector.setParameters({ tessedit_pageseg_mode: '6', user_defined_dpi: '300' });
      const salida = [];
      for (const bytes of paginas) {
        const { data } = await lector.recognize(await preparar(bytes));
        salida.push(data.lines.map((l) => l.words.map((p) => ({ t: p.text, c: Math.round(p.confidence) }))));
      }
      return JSON.stringify(salida);
    } finally {
      await lector.terminate();
    }
  };
})();
