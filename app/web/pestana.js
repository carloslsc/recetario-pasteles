// Pone el logo como icono de la pestaña (RN-MAR-06). Lo usan la app y la página del cliente.
(function () {
  let original, turno = 0;
  window.recetarioIcono = async function (url) {
    const icono = document.querySelector('link[rel="icon"]');
    original ??= icono.href;
    const mio = ++turno;
    let destino = original;
    if (url) {
      try {
        const logo = new Image();
        logo.crossOrigin = 'anonymous';
        logo.src = url;
        await logo.decode();
        // Cuadrado y sin deformar: hay logos muy anchos.
        const lado = 128, escala = lado / Math.max(logo.width, logo.height);
        const lienzo = document.createElement('canvas');
        lienzo.width = lienzo.height = lado;
        const ctx = lienzo.getContext('2d');
        ctx.imageSmoothingQuality = 'high';
        ctx.drawImage(logo, (lado - logo.width * escala) / 2, (lado - logo.height * escala) / 2, logo.width * escala, logo.height * escala);
        destino = lienzo.toDataURL('image/png');
      } catch { /* Si el logo no carga, queda el icono del recetario. */ }
    }
    if (mio === turno) icono.href = destino;
  };
})();
