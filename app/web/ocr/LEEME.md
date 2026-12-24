# Lector de texto (OCR)

Se sirve desde la propia página para que la foto no salga del dispositivo (RN-ESC-05).

- `lector.js`: código propio. Limpia la imagen y llama a Tesseract.
- `tesseract.min.js`, `worker.min.js`: tesseract.js 5.1.1.
- `tesseract-core-*.wasm.js`: tesseract.js-core 5.1.1.
- `spa.traineddata.gz`: español, `@tesseract.js-data/spa` (4.0.0_best_int).
- `pdf.min.mjs`, `pdf.worker.min.mjs`: pdfjs-dist 4.10.38, versión *legacy* (Apache 2.0, `LICENSE-pdfjs.txt`).

Tesseract y tesseract.js usan la licencia Apache 2.0 (`LICENSE.txt`).
