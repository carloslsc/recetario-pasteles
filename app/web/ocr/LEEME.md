# Lector de texto (OCR)

Se sirve desde la propia página para que la foto no salga del dispositivo (RN-ESC-05).

- `lector.js`: código propio. Lee con PaddleOCR y, si no se puede, limpia la imagen y llama a Tesseract.
- `paddle/`: no está en el repositorio. La arma `tool/lector-ocr/preparar.sh`: PaddleOCR.js 0.4.2 y modelos
  PP-OCRv6/v5 (Apache 2.0), OpenCV.js (Apache 2.0) y ONNX Runtime Web 1.24.3 (MIT).
- `tesseract.min.js`, `worker.min.js`: tesseract.js 5.1.1.
- `tesseract-core-*.wasm.js`: tesseract.js-core 5.1.1.
- `spa.traineddata.gz`: español, `@tesseract.js-data/spa` (4.0.0_best_int).
- `pdf.min.mjs`, `pdf.worker.min.mjs`: pdfjs-dist 4.10.38, versión *legacy* (Apache 2.0, `LICENSE-pdfjs.txt`).

Tesseract y tesseract.js usan la licencia Apache 2.0 (`LICENSE.txt`).
