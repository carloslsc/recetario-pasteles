// Lectura de fotos en el navegador (RN-ESC-05). La foto no se envía a ningún servidor.
// Lee con PaddleOCR (carpeta paddle/, la arma tool/lector-ocr/preparar.sh). Si no se puede, con Tesseract.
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

  // Dibuja cada página del PDF como imagen JPEG (RN-ESC-12). El archivo no sale del dispositivo.
  window.recetarioPdfAImagenes = async function (bytes, maximo) {
    const pdfjs = await import(base + 'pdf.min.mjs');
    pdfjs.GlobalWorkerOptions.workerSrc = base + 'pdf.worker.min.mjs';
    // Copia: pdf.js se queda con el arreglo que recibe.
    const tarea = pdfjs.getDocument({ data: new Uint8Array(bytes), isEvalSupported: false });
    try {
      const pdf = await tarea.promise;
      const paginas = [];
      for (let n = 1; n <= Math.min(pdf.numPages, maximo); n++) {
        const pagina = await pdf.getPage(n);
        const t = pagina.getViewport({ scale: 1 });
        const escala = Math.min(1600 / Math.min(t.width, t.height), 3200 / Math.max(t.width, t.height));
        const viewport = pagina.getViewport({ scale: escala });
        const lienzo = document.createElement('canvas');
        lienzo.width = Math.round(viewport.width);
        lienzo.height = Math.round(viewport.height);
        await pagina.render({ canvasContext: lienzo.getContext('2d'), viewport, background: 'white' }).promise;
        const blob = await new Promise((ok) => lienzo.toBlob(ok, 'image/jpeg', 0.92));
        paginas.push(new Uint8Array(await blob.arrayBuffer()));
      }
      return { paginas, total: pdf.numPages };
    } finally {
      await tarea.destroy();
    }
  };

  // Copia ligera de una foto para guardarla: JPEG de máx. 1600 px (RN-ESC-06).
  window.recetarioReducir = async function (bytes) {
    const foto = await createImageBitmap(new Blob([bytes]), { imageOrientation: 'from-image' });
    const escala = Math.min(1, 1600 / Math.max(foto.width, foto.height));
    const lienzo = document.createElement('canvas');
    lienzo.width = Math.round(foto.width * escala);
    lienzo.height = Math.round(foto.height * escala);
    lienzo.getContext('2d').drawImage(foto, 0, 0, lienzo.width, lienzo.height);
    foto.close();
    const blob = await new Promise((ok) => lienzo.toBlob(ok, 'image/jpeg', 0.75));
    return new Uint8Array(await blob.arrayBuffer());
  };

  async function puntos(bytes) {
    const foto = await createImageBitmap(new Blob([bytes]), { imageOrientation: 'from-image' });
    const escala = Math.min(1, 2400 / Math.max(foto.width, foto.height));
    const lienzo = document.createElement('canvas');
    lienzo.width = Math.round(foto.width * escala);
    lienzo.height = Math.round(foto.height * escala);
    const ctx = lienzo.getContext('2d', { willReadFrequently: true });
    ctx.drawImage(foto, 0, 0, lienzo.width, lienzo.height);
    foto.close();
    return ctx.getImageData(0, 0, lienzo.width, lienzo.height);
  }

  async function leerConPaddle(paginas, avisar) {
    const obrero = new Worker(base + 'paddle/worker.js', { type: 'module' });
    // Sin límite, un teléfono sin memoria dejaría la pantalla esperando para siempre.
    const pedir = (imagen, segundos) => new Promise((ok, mal) => {
      const reloj = setTimeout(() => mal(new Error('El lector tardó demasiado.')), segundos * 1000);
      obrero.onmessage = ({ data }) => {
        clearTimeout(reloj);
        if (data.error) mal(new Error(data.error));
        else ok(data.lineas);
      };
      obrero.onerror = () => { clearTimeout(reloj); mal(new Error('No se pudo iniciar el lector.')); };
      obrero.postMessage({ imagen }, imagen ? [imagen.data.buffer] : []);
    });
    try {
      await pedir(null, 300); // La primera vez descarga unos 22 MB: con datos móviles puede tardar minutos.
      const salida = [];
      for (const bytes of paginas) {
        avisar(salida.length + 1);
        salida.push(await pedir(await puntos(bytes), 150));
      }
      return salida;
    } finally {
      obrero.terminate(); // Libera la memoria.
    }
  }

  // Devuelve JSON: páginas → líneas → palabras { t: texto, c: confianza 0–100 }.
  // `avisar` recibe el número de la página que se está leyendo; 0, mientras se prepara el lector.
  window.recetarioLeerPaginas = async function (paginas, avisar) {
    avisar(0);
    try {
      return JSON.stringify(await leerConPaddle(paginas, avisar));
    } catch (e) {
      console.warn('PaddleOCR no disponible; se lee con Tesseract.', e);
      return leerConTesseract(paginas, avisar);
    }
  };

  async function leerConTesseract(paginas, avisar) {
    avisar(0);
    await cargarTesseract();
    const lector = await Tesseract.createWorker('spa', 1, {
      workerPath: base + 'worker.min.js', corePath: base, langPath: base, workerBlobURL: false,
    });
    try {
      await lector.setParameters({ tessedit_pageseg_mode: '6', user_defined_dpi: '300' });
      const salida = [];
      for (const bytes of paginas) {
        avisar(salida.length + 1);
        const { data } = await lector.recognize(await preparar(bytes));
        salida.push(data.lines.map((l) => l.words.map((p) => ({ t: p.text, c: Math.round(p.confidence) }))));
      }
      return JSON.stringify(salida);
    } finally {
      await lector.terminate();
    }
  }
})();
