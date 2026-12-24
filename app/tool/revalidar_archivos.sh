#!/usr/bin/env bash
# Se ejecuta después de `flutter build web` (RN-NUB-04).
# El service worker de Flutter puede tomar un archivo viejo de la caché del navegador y guardarlo como si
# fuera el nuevo: se ve la versión nueva, pero sin los iconos nuevos. Con `no-cache` pregunta siempre al servidor.
set -euo pipefail
f="${1:-build/web}/flutter_service_worker.js"
sed -i "s/fetch(event\.request)\.then/fetch(event.request, {cache: 'no-cache'}).then/" "$f"
# Si Flutter cambia su plantilla, que la publicación falle en vez de perder el arreglo en silencio.
[ "$(grep -c "cache: 'no-cache'" "$f")" = 2 ]
