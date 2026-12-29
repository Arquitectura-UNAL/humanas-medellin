// Para agregar una carrera: id, nombre, colores, texto, url y su logo en public/img/logo-<id>.webp. Sin url, la tarjeta muestra «Pronto».
export const completo = (c) => c.nombre;

// El orden de esta lista es el orden en que salen en la web
export const CARRERAS = [
  { id: 'politica', nombre: 'Ciencia Política', fondo: '#1B1E38', acento: '#818CF8', url: '', texto: 'Estado, democracia, teorías políticas, gobierno y políticas públicas contemporáneas.' },
  { id: 'economia', nombre: 'Economía', fondo: '#2D1B0E', acento: '#F59E0B', url: '', texto: 'Teoría económica, econometría, economía aplicada y análisis del desarrollo regional.' },
  { id: 'historia', nombre: 'Historia', fondo: '#2B1418', acento: '#FB7185', url: '', texto: 'Investigación histórica, fuentes documentales, archivo, patrimonio y memoria.' },
];
