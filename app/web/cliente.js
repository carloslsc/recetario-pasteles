// Página para clientes (P-CLI). Solo lectura: pide un pastel con la clave del enlace.
// La clave va después de «#», así no llega a los registros del servidor.
const API = 'https://upkmmndnnjavkdqcpltw.supabase.co';
const CLAVE_PUBLICA = 'sb_publishable_vh0eroXgrnh76knZ-7I5NQ_0sbGGN_h';
const $ = (id) => document.getElementById(id);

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
  document.title = p.nombre;
  $('nombre').textContent = p.nombre;
  $('descripcion').textContent = p.descripcion;
  $('precio').hidden = p.precio == null;
  if (p.precio != null) {
    $('precio').textContent = new Intl.NumberFormat('es-MX', {
      style: 'currency', currency: 'MXN', minimumFractionDigits: Number.isInteger(p.precio) ? 0 : 2,
    }).format(p.precio);
  }
  $('alergenos').replaceChildren(...p.alergenos.map((a) => Object.assign(document.createElement('li'), { textContent: a })));
  $('nota').textContent = p.alergenos.length
    ? 'Si tienes otra alergia, pregunta antes de pedir.'
    : 'No hay alérgenos registrados. Si tienes alguna alergia, pregunta antes de pedir.';
  $('foto').hidden = !p.imagen;
  if (p.imagen) {
    $('foto').onerror = () => { $('foto').hidden = true; };
    $('foto').alt = 'Foto de ' + p.nombre;
    $('foto').src = API + '/storage/v1/object/public/fotos/' + p.imagen.split('/').map(encodeURIComponent).join('/');
  }
  $('aviso').hidden = true;
  $('pastel').hidden = false;
}
addEventListener('hashchange', mostrar);
mostrar();
