#!/usr/bin/env bash
# Arma la página de prueba de PaddleOCR (pendiente P10) en <destino>, por defecto build/web/prueba-ocr.
# Las librerías y los modelos se descargan aquí, con versión fija, para no guardarlos en el repositorio.
set -euo pipefail
destino=$(mkdir -p "${1:-build/web/prueba-ocr}" && cd "${1:-build/web/prueba-ocr}" && pwd)
cd "$(dirname "$0")"

npm ci --no-audit --no-fund --ignore-scripts
# «onnxruntime-web/wasm» es la variante más chica (solo procesador). fs, path y crypto solo se usan fuera del navegador.
npx esbuild prueba.js --bundle --format=esm --minify --outfile="$destino/prueba.js" \
  --alias:onnxruntime-web=onnxruntime-web/wasm --external:fs --external:path --external:crypto
cp index.html "$destino/"
mkdir -p "$destino/ort" "$destino/modelos"
cp node_modules/onnxruntime-web/dist/ort-wasm-simd-threaded.wasm node_modules/onnxruntime-web/dist/ort-wasm-simd-threaded.mjs "$destino/ort/"

bajar() { # <nombre del modelo> <archivo> <sha256>
  curl -fsSL --retry 3 -o "$destino/modelos/$2" \
    "https://paddle-model-ecology.bj.bcebos.com/paddlex/official_inference_model/paddle3.0.0/$1_onnx_infer.tar"
  echo "$3  $destino/modelos/$2" | sha256sum -c -
}
bajar PP-OCRv6_small_det det.tar d218f6fbf0f1c23d2161bd6ac7f5eaa6104fa89955c09290497e31008e2618e4
bajar latin_PP-OCRv5_mobile_rec rec.tar 0fd8634124d871d25492311da077517ba3b4277ea67a0dec9e46ce537978c7cb
