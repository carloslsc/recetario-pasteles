# 07 · Plan de trabajo

| Fase | Qué | Estado |
|---|---|---|
| 0 | Repositorio, documentación, CI | ✅ |
| 1 | **Frontend preliminar** en GitHub Pages con datos locales y servicios simulados | ✅ v0.1 |
| 2 | Supabase: tablas, Auth, Storage, RLS (ver [04](04-modelo-de-datos.md)) | ⏳ siguiente |
| 3 | API principal Node.js (Cloud Run o Render): CRUD, compras, despensa; la app deja `SharedPreferences` | ⏳ |
| 4 | Escaneo real: OCR en el dispositivo + `POST /escaneos` con Claude | ⏳ |
| 5 | Subir modelo 3D propio a Storage + conversión de formatos | ⏳ |
| 6 | Worker 3D: video → GLB/USDZ (Modal u Oracle Always Free) | ⏳ |
| 7 | Google Sheets, foto de hoja, compartir lista, apps en tiendas | ⏳ |

## Pendientes conocidos de la v0.1

- La lectura del escaneo es simulada (siempre devuelve «Pastel de elote»).
- Los modelos subidos y los videos no se guardan al recargar.
- Grabar video en web depende del navegador; en escritorio abre el selector de archivos.
- `.gltf` con archivos externos no se puede ver (usar `.glb`).
- GitHub Pages no permite uso comercial tipo SaaS: para producción, mover el frontend a otro hosting.
