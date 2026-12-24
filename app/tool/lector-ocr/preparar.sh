#!/usr/bin/env bash
# Arma el lector PaddleOCR en web/ocr/paddle (RN-ESC-05). Se ejecuta ANTES de `flutter build web`.
# Las librerías y los modelos se descargan aquí, con versión fija y suma verificada, para no guardarlos en el
# repositorio. Sin este paso la app funciona, pero lee con Tesseract, que se equivoca más.
set -euo pipefail
cd "$(dirname "$0")"
destino=../../web/ocr/paddle
mkdir -p "$destino/ort" "$destino/modelos"

npm ci --no-audit --no-fund --ignore-scripts
node --test
# «onnxruntime-web/wasm» es la variante más chica (solo procesador). fs, path y crypto solo se usan fuera del navegador.
npx esbuild worker.js --bundle --format=esm --minify --outfile="$destino/worker.js" \
  --alias:onnxruntime-web=onnxruntime-web/wasm --external:fs --external:path --external:crypto
cp node_modules/onnxruntime-web/dist/ort-wasm-simd-threaded.{wasm,mjs} "$destino/ort/"

bajar() { # <nombre del modelo> <archivo> <sha256>
  local archivo="$destino/modelos/$2"
  echo "$3  $archivo" | sha256sum -c --status 2>/dev/null && return
  curl -fsSL --retry 5 --retry-all-errors --max-time 300 -o "$archivo" \
    "https://paddle-model-ecology.bj.bcebos.com/paddlex/official_inference_model/paddle3.0.0/$1_onnx_infer.tar"
  echo "$3  $archivo" | sha256sum -c -
}
bajar PP-OCRv6_small_det det.tar d218f6fbf0f1c23d2161bd6ac7f5eaa6104fa89955c09290497e31008e2618e4 &
det=$!
bajar latin_PP-OCRv5_mobile_rec rec.tar 0fd8634124d871d25492311da077517ba3b4277ea67a0dec9e46ce537978c7cb
wait $det
