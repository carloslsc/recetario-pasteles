// Página para clientes (P-CLI). Solo lectura: pide un pastel con la clave del enlace.
// La clave va después de «#», así no llega a los registros del servidor.
const API = 'https://upkmmndnnjavkdqcpltw.supabase.co';
const CLAVE_PUBLICA = 'sb_publishable_vh0eroXgrnh76knZ-7I5NQ_0sbGGN_h';
const $ = (id) => document.getElementById(id);

const archivo = (almacen, ruta) =>
  API + '/storage/v1/object/public/' + almacen + '/' + ruta.split('/').map(encodeURIComponent).join('/');
const FUENTES = ['bricolage', 'inter', 'playfair', 'lora', 'dancing', 'pacifico', 'vibes', 'lobster'];

const pesos = (n) => n == null ? '' : new Intl.NumberFormat('es-MX', {
  style: 'currency', currency: 'MXN', minimumFractionDigits: Number.isInteger(n) ? 0 : 2,
}).format(n);

function mostrarMarca(m) {
  const { empresa = '', fuente, color, logo } = m ?? {};
  $('marca').hidden = !empresa && !logo;
  $('empresa').hidden = !empresa;
  $('empresa').textContent = empresa;
  if (FUENTES.includes(fuente)) $('empresa').style.fontFamily = 'marca-' + fuente + ', system-ui, sans-serif';
  if (/^#[0-9A-F]{6}$/.test(color)) $('empresa').style.color = color;
  $('logo').hidden = !logo;
  if (logo) {
    $('logo').onerror = () => { $('logo').hidden = true; };
    $('logo').alt = empresa ? '' : 'Logo';
    $('logo').src = archivo('fotos', logo);
  }
}

// El visor pesa casi 1 MB: solo se descarga si hay modelo, y con foto solo si el cliente lo pide.
function abrir3d(p) {
  const s = document.createElement('script');
  s.type = 'module';
  s.src = 'assets/packages/model_viewer_plus/assets/model-viewer.min.js';
  document.head.appendChild(s);
  const v = document.createElement('model-viewer');
  v.id = 'visor';
  for (const [k, x] of Object.entries({
    src: archivo('modelos', p.modelo), alt: 'Modelo 3D de ' + p.nombre, 'camera-controls': '', 'auto-rotate': '',
    'shadow-intensity': '1', 'touch-action': 'pan-y', ar: '', 'ar-modes': 'webxr scene-viewer quick-look',
  })) v.setAttribute(k, x);
  const fallo = () => {
    $('espacio3d').replaceChildren();
    $('ayuda').hidden = true;
    $('foto').hidden = !p.imagen;
  };
  v.addEventListener('error', fallo);
  s.onerror = fallo;
  $('foto').hidden = true;
  $('ver3d').hidden = true;
  $('ayuda').hidden = false;
  $('espacio3d').replaceChildren(v);
}

async function mostrar() {
  const avisar = (t) => { $('pastel').hidden = true; $('aviso').hidden = false; $('aviso').textContent = t; };
  const noDisponible = 'Este enlace ya no está disponible. Pide uno nuevo a tu pastelería.';
  const clave = location.hash.slice(1);
  if (!/^[0-9a-f-]{36}$/i.test(clave)) return avisar(noDisponible);
  let p;
  try {
    const r = await fetch(API + '/rest/v1/rpc/receta_compartida', {
      method: 'POST',
      headers: { apikey: CLAVE_PUBLICA, 'Content-Type': 'application/json' },
      body: JSON.stringify({ clave }),
    });
    if (!r.ok) throw new Error(r.status);
    p = await r.json();
  } catch {
    return avisar('No se pudo cargar. Revisa tu conexión y vuelve a abrir el enlace.');
  }
  if (!p) return avisar(noDisponible);

  // Siempre textContent: lo escrito en la receta nunca se interpreta como código.
  document.title = p.nombre + (p.marca?.empresa ? ' · ' + p.marca.empresa : '');
  recetarioIcono(p.marca?.logo ? archivo('fotos', p.marca.logo) : null); // RN-MAR-06
  $('nombre').textContent = p.nombre;
  $('descripcion').textContent = p.descripcion;
  // Con varios tamaños se ve una lista con el precio de cada uno (RN-TAM-05).
  const tamanos = p.tamanos ?? [];
  $('precio').hidden = p.precio == null || tamanos.length > 0;
  $('precio').textContent = pesos(p.precio);
  $('tamanos').hidden = !tamanos.length;
  $('tamanos').replaceChildren(...tamanos.map((t) => {
    const fila = document.createElement('div'), nombre = document.createElement('dt'), precio = document.createElement('dd');
    nombre.textContent = t.nombre;
    nombre.append(Object.assign(document.createElement('span'), { textContent: t.porciones + (t.porciones === 1 ? ' porción' : ' porciones') }));
    precio.textContent = pesos(t.precio);
    fila.append(nombre, precio);
    return fila;
  }));
  $('alergenos').replaceChildren(...p.alergenos.map((a) => Object.assign(document.createElement('li'), { textContent: a })));
  $('nota').textContent = p.alergenos.length
    ? 'Si tienes otra alergia, pregunta antes de pedir.'
    : 'No hay alérgenos registrados. Si tienes alguna alergia, pregunta antes de pedir.';
  $('foto').hidden = !p.imagen;
  if (p.imagen) {
    $('foto').onerror = () => { $('foto').hidden = true; };
    $('foto').alt = 'Foto de ' + p.nombre;
    $('foto').src = archivo('fotos', p.imagen);
  }
  mostrarMarca(p.marca);
  $('espacio3d').replaceChildren();
  $('ayuda').hidden = true;
  $('ver3d').hidden = !(p.modelo && p.imagen);
  $('ver3d').onclick = () => abrir3d(p);
  if (p.modelo && !p.imagen) abrir3d(p);
  $('aviso').hidden = true;
  $('pastel').hidden = false;
}
addEventListener('hashchange', mostrar);
mostrar();
