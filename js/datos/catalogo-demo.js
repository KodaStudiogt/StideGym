// Catálogo de DEMOSTRACIÓN. Solo lo lee js/modelos/catalogo.js mientras FUENTE_CATALOGO === 'demo'.
//
// La forma imita lo que devolverá Supabase (PostgREST con recursos embebidos):
//   productos?select=*,marca:marcas(nombre),categoria:categorias(slug,nombre),variantes(*)
// para que al cambiar de fuente solo cambie js/modelos/catalogo.js.
//
// Origen de los datos:
//   - 8 productos DISPONIBLES del gimnasio: nombres y precios de docs/marketing/productos-actuales.md
//     (tienda Wix, 2026-11-29). Precios en centavos de quetzal.
//       · Picolinato de Cromo y Citrato de Magnesio: Q250.00 «(verificar)», no se leía bien la captura.
//       · ABS Burner: su publicación está condicionada a la revisión de Legal (docs/marketing/catalogo-propuesto.md §7).
//       · Existencias: el gimnasio no las ha dado. null = sin dato (se tratan como disponibles, máximo 10 por pedido).
//   - 12 COMPLEMENTOS de docs/marketing/catalogo-propuesto.md §4.B: precio por definir con el proveedor (precio_centavos null),
//     sin compra en línea: solo «Consultar por WhatsApp». Presentaciones y sabores: los sugeridos en ese documento.
//   - Objetivos: asignación PROVISIONAL de Koda; la valida un entrenador del gimnasio (docs/diseno/ux.md §5 punto 7).
//   - Descripciones: textos neutros sin afirmaciones de salud; las fichas reales las redacta contenido-seo y revisa Legal.
//   - Imágenes: las capturas de Wix no sirven (docs/marketing/catalogo-propuesto.md §7.9), así que cada producto
//     lleva una ILUSTRACIÓN propia (recursos/productos/<slug>.svg, 400×400, etiqueta genérica y marca de agua
//     «Imagen ilustrativa»). Se sustituyen por las fotos reales en Supabase Storage. La forma imita la tabla
//     public.imagenes (ruta, alt, ancho, alto, orden); aquí la ruta es local y absoluta.

export const CATEGORIAS_DEMO = [
  { slug: 'proteinas', nombre: 'Proteínas', orden: 1 },
  { slug: 'creatinas', nombre: 'Creatinas', orden: 2 },
  { slug: 'pre-entrenos', nombre: 'Pre-entrenos', orden: 3 },
  { slug: 'aminoacidos', nombre: 'Aminoácidos', orden: 4 },
  { slug: 'vitaminas', nombre: 'Vitaminas y minerales', orden: 5 },
  { slug: 'quemadores', nombre: 'Quemadores', orden: 6 },
  { slug: 'snacks', nombre: 'Barras y snacks', orden: 7 },
  { slug: 'accesorios', nombre: 'Accesorios', orden: 8 },
];

const DESCRIPCION_GIMNASIO = 'Producto que hoy vende StideGym en su tienda. La descripción, el modo de uso y las advertencias se copiarán de la etiqueta del lote a la venta.';
const DESCRIPCION_COMPLEMENTO = 'Producto propuesto para ampliar el catálogo. Presentación, sabores y precio por confirmar con el proveedor del gimnasio. Escríbanos por WhatsApp y le avisamos cuándo llega y a qué precio.';
const imagen = (slug, alt) => ({ ruta: `/recursos/productos/${slug}.svg`, alt, ancho: 400, alto: 400, orden: 0 });

const AVISO_LEGAL = 'Este producto no sustituye una alimentación balanceada. Consulte a su médico si está embarazada, en período de lactancia o tiene alguna condición de salud.';

export const PRODUCTOS_DEMO = [
  // ---------- Productos del gimnasio (8, con precio real) ----------
  {
    id: 'e0e085bc-96de-4c39-8ec1-fbc541ed16e8', slug: 'whey-protein-33-servidas', nombre: 'Whey Protein 33 Servidas',
    marca: { nombre: 'Beyond' }, categoria: { slug: 'proteinas', nombre: 'Proteínas' },
    objetivos: ['ganar-masa', 'recuperacion'], etiquetas: [], orden: 1, publicado_en: '2026-11-01',
    resumen: '33 porciones', descripcion: DESCRIPCION_GIMNASIO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('whey-protein-33-servidas', 'Ilustración de Whey Protein 33 Servidas: bote grande de proteína en polvo')],
    variantes: [
      { id: '70d4570f-8aec-44bd-86c8-13cc7545f167', sku: 'BEY-WHEY-33', tamano: null, sabor: null, porciones: 33, precio_centavos: 24000, existencias: null },
    ],
  },
  {
    id: '59ecf3c1-a287-4e82-a502-49325661a819', slug: 'nebula-hidrolized-2-2-kg', nombre: 'Nebula Hidrolized 2.2 kg 57 Serv.',
    marca: { nombre: 'Beyond' }, categoria: { slug: 'proteinas', nombre: 'Proteínas' },
    objetivos: ['ganar-masa', 'recuperacion'], etiquetas: [], orden: 2, publicado_en: '2026-11-01',
    resumen: 'Proteína hidrolizada · 57 porciones', descripcion: DESCRIPCION_GIMNASIO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('nebula-hidrolized-2-2-kg', 'Ilustración de Nebula Hidrolized 2.2 kg: bolsa con cierre de proteína hidrolizada')],
    variantes: [
      { id: '3b0378cb-6aed-4417-a0d1-2dea186948ac', sku: 'BEY-NEBULA-22', tamano: '2.2 kg', sabor: null, porciones: 57, precio_centavos: 39000, existencias: null },
    ],
  },
  {
    id: '57930ab3-d65c-4f9c-9a90-4202534890b3', slug: 'creatine-monoh-200-serv', nombre: 'Creatine Monoh. 200 Serv.',
    marca: { nombre: 'Beyond' }, categoria: { slug: 'creatinas', nombre: 'Creatinas' },
    objetivos: ['ganar-masa'], etiquetas: [], orden: 3, publicado_en: '2026-11-01',
    resumen: 'Creatina monohidratada · 200 porciones', descripcion: DESCRIPCION_GIMNASIO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('creatine-monoh-200-serv', 'Ilustración de Creatine Monoh. 200 Serv.: bote mediano de creatina monohidratada')],
    variantes: [
      { id: '7cc74b16-e9ec-4875-b7b8-dfa61d2d22d3', sku: 'BEY-CREA-200', tamano: null, sabor: 'Natural', porciones: 200, precio_centavos: 32000, existencias: null },
    ],
  },
  {
    id: '4ed8a5da-27d6-401c-b4fc-f74ee96163a6', slug: 'creatine-beyond-160-serv', nombre: 'Creatine Beyond 160 Serv.',
    marca: { nombre: 'Beyond' }, categoria: { slug: 'creatinas', nombre: 'Creatinas' },
    objetivos: ['ganar-masa'], etiquetas: ['nuevo'], orden: 4, publicado_en: '2026-11-20',
    resumen: '160 porciones · sabores por confirmar', descripcion: DESCRIPCION_GIMNASIO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('creatine-beyond-160-serv', 'Ilustración de Creatine Beyond 160 Serv.: bote mediano de creatina')],
    variantes: [
      { id: 'e61a84e4-0354-49e7-b6c4-744d93fda3e0', sku: 'BEY-CREA-160', tamano: null, sabor: null, porciones: 160, precio_centavos: 29000, existencias: null },
    ],
  },
  {
    id: '6b37e694-19ae-40d0-820d-078f862a22a2', slug: 'shock-nitric-oxide-3-0', nombre: 'Shock Nitric Oxide 3.0',
    marca: { nombre: 'Beyond' }, categoria: { slug: 'pre-entrenos', nombre: 'Pre-entrenos' },
    objetivos: ['energia'], etiquetas: [], orden: 5, publicado_en: '2026-11-01',
    resumen: 'Pre-entreno · 80 porciones', descripcion: DESCRIPCION_GIMNASIO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('shock-nitric-oxide-3-0', 'Ilustración de Shock Nitric Oxide 3.0: bote mediano de pre-entreno')],
    variantes: [
      { id: '5445582e-d490-4705-a92e-545938b498a6', sku: 'BEY-SHOCK-80', tamano: null, sabor: 'Limonada', porciones: 80, precio_centavos: 30000, existencias: null },
    ],
  },
  {
    // Publicación condicionada a la revisión de Legal (nombre comercial y ficha).
    id: 'fc8ddc6b-7a6b-48f8-a92f-fef83a29de23', slug: 'abs-burner-65-servidas', nombre: 'ABS Burner 65 Servidas',
    marca: { nombre: 'Beyond' }, categoria: { slug: 'quemadores', nombre: 'Quemadores' },
    objetivos: ['definir'], etiquetas: [], orden: 6, publicado_en: '2026-11-01',
    resumen: '65 porciones', descripcion: DESCRIPCION_GIMNASIO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('abs-burner-65-servidas', 'Ilustración de ABS Burner 65 Servidas: bote mediano')],
    variantes: [
      { id: '28666992-ae01-4366-985c-6bdb9f1f7cba', sku: 'BEY-ABS-65', tamano: null, sabor: null, porciones: 65, precio_centavos: 43000, existencias: null },
    ],
  },
  {
    // Precio «(verificar)» en la captura de Wix.
    id: '02aead5b-5b0e-4be4-a634-b2e14c4a5561', slug: 'picolinato-de-cromo-60-caps', nombre: 'Picolinato de Cromo 60 caps',
    marca: { nombre: 'Marca por confirmar' }, categoria: { slug: 'vitaminas', nombre: 'Vitaminas y minerales' },
    objetivos: [], etiquetas: [], orden: 7, publicado_en: '2026-11-01',
    resumen: '60 cápsulas', descripcion: DESCRIPCION_GIMNASIO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('picolinato-de-cromo-60-caps', 'Ilustración de Picolinato de Cromo: frasco de 60 cápsulas')],
    variantes: [
      { id: '493a6084-7414-452f-b114-3b6b233915af', sku: 'CROMO-60', tamano: '60 cápsulas', sabor: null, porciones: null, precio_centavos: 25000, existencias: null },
    ],
  },
  {
    // Precio «(verificar)» en la captura de Wix.
    id: '3f2636e9-ed5e-4cd3-bcff-f9761067f6f4', slug: 'citrato-de-magnesio-90-caps', nombre: 'Citrato de Magnesio 90 caps',
    marca: { nombre: 'Marca por confirmar' }, categoria: { slug: 'vitaminas', nombre: 'Vitaminas y minerales' },
    objetivos: ['recuperacion'], etiquetas: [], orden: 8, publicado_en: '2026-11-01',
    resumen: '90 cápsulas', descripcion: DESCRIPCION_GIMNASIO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('citrato-de-magnesio-90-caps', 'Ilustración de Citrato de Magnesio: frasco de 90 cápsulas')],
    variantes: [
      { id: '57a62fe6-d29f-4f56-b127-86093c69e025', sku: 'MAGNESIO-90', tamano: '90 cápsulas', sabor: null, porciones: null, precio_centavos: 25000, existencias: null },
    ],
  },

  // ---------- Complementos propuestos (12, precio por definir) ----------
  {
    id: 'c5c1b085-0f6f-4712-8d53-78bd483dbe95', slug: 'iso100-hydrolyzed', nombre: 'ISO100 Hydrolyzed',
    marca: { nombre: 'Dymatize' }, categoria: { slug: 'proteinas', nombre: 'Proteínas' },
    objetivos: ['definir', 'recuperacion'], etiquetas: [], orden: 9, publicado_en: '2026-11-25',
    resumen: 'Proteína isolate', descripcion: DESCRIPCION_COMPLEMENTO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('iso100-hydrolyzed', 'Ilustración de ISO100 Hydrolyzed: bote grande de proteína isolate')],
    variantes: [
      { id: '30917221-ecad-4fa6-ba30-ee2fe25ec3ca', sku: 'DYM-ISO100-16-CHO', tamano: '1.6 lb', sabor: 'Gourmet Chocolate', porciones: null, precio_centavos: null, existencias: null },
      { id: '7002a9ee-eee3-4c8e-8918-8d7b17074617', sku: 'DYM-ISO100-5-CHO', tamano: '5 lb', sabor: 'Gourmet Chocolate', porciones: null, precio_centavos: null, existencias: null },
    ],
  },
  {
    id: 'd5e062a2-e6d5-42bf-9469-88f3a87e8443', slug: 'gold-standard-100-plant', nombre: 'Gold Standard 100% Plant',
    marca: { nombre: 'Optimum Nutrition' }, categoria: { slug: 'proteinas', nombre: 'Proteínas' },
    objetivos: ['ganar-masa', 'recuperacion'], etiquetas: [], orden: 10, publicado_en: '2026-11-25',
    resumen: 'Proteína vegetal', descripcion: DESCRIPCION_COMPLEMENTO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('gold-standard-100-plant', 'Ilustración de Gold Standard 100% Plant: bolsa con cierre de proteína vegetal')],
    variantes: [
      { id: 'a5ed8740-8e23-4222-8d6c-6334c18ec5ab', sku: 'ON-PLANT-16-CHO', tamano: '1.6 lb (aprox.)', sabor: 'Chocolate', porciones: null, precio_centavos: null, existencias: null },
    ],
  },
  {
    id: '5f95ec9d-5db3-4153-807f-061b29a3f14c', slug: 'essential-amino-energy', nombre: 'Essential Amino Energy',
    marca: { nombre: 'Optimum Nutrition' }, categoria: { slug: 'aminoacidos', nombre: 'Aminoácidos' },
    objetivos: ['energia'], etiquetas: [], orden: 11, publicado_en: '2026-11-25',
    resumen: 'Aminoácidos · contiene cafeína', descripcion: `${DESCRIPCION_COMPLEMENTO} Contiene cafeína: tómelo en cuenta si también usa un pre-entreno.`, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('essential-amino-energy', 'Ilustración de Essential Amino Energy: bote mediano de aminoácidos')],
    variantes: [
      { id: 'ec7657f9-0117-45c1-aafe-16d77b2115e0', sku: 'ON-AMINO-30-FF', tamano: '30 porciones', sabor: 'Fruit Fusion', porciones: 30, precio_centavos: null, existencias: null },
      { id: '79d84369-6365-4f44-9dd9-05a16bcbc184', sku: 'ON-AMINO-30-BR', tamano: '30 porciones', sabor: 'Blue Raspberry', porciones: 30, precio_centavos: null, existencias: null },
    ],
  },
  {
    id: 'a4a121da-0e57-4ed6-ac3f-191f16713552', slug: 'opti-men', nombre: 'Opti-Men',
    marca: { nombre: 'Optimum Nutrition' }, categoria: { slug: 'vitaminas', nombre: 'Vitaminas y minerales' },
    objetivos: ['recuperacion'], etiquetas: [], orden: 12, publicado_en: '2026-11-25',
    resumen: 'Multivitamínico', descripcion: DESCRIPCION_COMPLEMENTO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('opti-men', 'Ilustración de Opti-Men: frasco de 90 tabletas')],
    variantes: [
      { id: '23c7d310-daec-43bf-84dd-16799ab4bb4b', sku: 'ON-OPTIMEN-90', tamano: '90 tabletas', sabor: null, porciones: null, precio_centavos: null, existencias: null },
    ],
  },
  {
    id: '2f471dd7-83f7-4a0a-89f3-4542754a9a65', slug: 'opti-women', nombre: 'Opti-Women',
    marca: { nombre: 'Optimum Nutrition' }, categoria: { slug: 'vitaminas', nombre: 'Vitaminas y minerales' },
    objetivos: ['recuperacion'], etiquetas: [], orden: 13, publicado_en: '2026-11-25',
    resumen: 'Multivitamínico', descripcion: DESCRIPCION_COMPLEMENTO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('opti-women', 'Ilustración de Opti-Women: frasco de 60 cápsulas')],
    variantes: [
      { id: 'd166007e-cc17-45b2-9846-79c634b65821', sku: 'ON-OPTIWOMEN-60', tamano: '60 cápsulas', sabor: null, porciones: null, precio_centavos: null, existencias: null },
    ],
  },
  {
    id: 'e8005bc2-4b95-4025-84da-0fe019ed3323', slug: 'omega-3-aceite-de-pescado', nombre: 'Omega-3 (aceite de pescado)',
    marca: { nombre: 'Según distribuidor' }, categoria: { slug: 'vitaminas', nombre: 'Vitaminas y minerales' },
    objetivos: ['recuperacion'], etiquetas: [], orden: 14, publicado_en: '2026-11-25',
    resumen: 'Cápsulas blandas', descripcion: DESCRIPCION_COMPLEMENTO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('omega-3-aceite-de-pescado', 'Ilustración de Omega-3: frasco de cápsulas blandas')],
    variantes: [
      { id: '45ea5112-e172-4834-b5be-4fb47bc46fea', sku: 'OMEGA3-90', tamano: '90 a 120 cápsulas blandas', sabor: null, porciones: null, precio_centavos: null, existencias: null },
    ],
  },
  {
    id: 'ff169299-74ef-4a8a-8238-33a41ae20d47', slug: 'quest-bar', nombre: 'Quest Bar',
    marca: { nombre: 'Quest Nutrition' }, categoria: { slug: 'snacks', nombre: 'Barras y snacks' },
    objetivos: [], etiquetas: [], orden: 15, publicado_en: '2026-11-25',
    resumen: 'Barra de proteína', descripcion: DESCRIPCION_COMPLEMENTO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('quest-bar', 'Ilustración de Quest Bar: barra de proteína envuelta')],
    variantes: [
      { id: '284acaf5-89a8-4358-84ff-6838cac0e76d', sku: 'QUEST-1-CD', tamano: 'Unidad', sabor: 'Cookie Dough', porciones: 1, precio_centavos: null, existencias: null },
      { id: '8b1eb435-3181-4dd9-8bd0-7ec8729f645e', sku: 'QUEST-1-CC', tamano: 'Unidad', sabor: 'Cookies & Cream', porciones: 1, precio_centavos: null, existencias: null },
      { id: '18c3da4e-e727-458e-af8e-3f9e889d1659', sku: 'QUEST-1-BC', tamano: 'Unidad', sabor: 'Birthday Cake', porciones: 1, precio_centavos: null, existencias: null },
      { id: '15746a81-19a8-46c8-9cf3-3ac49eb01759', sku: 'QUEST-12-CD', tamano: 'Caja de 12', sabor: 'Cookie Dough', porciones: 12, precio_centavos: null, existencias: null },
      { id: '42ab31d0-0d6d-4d6c-bbde-31951bd7fdfb', sku: 'QUEST-12-CC', tamano: 'Caja de 12', sabor: 'Cookies & Cream', porciones: 12, precio_centavos: null, existencias: null },
      { id: '1a954bd5-5f41-47a1-8870-31093c3aea12', sku: 'QUEST-12-BC', tamano: 'Caja de 12', sabor: 'Birthday Cake', porciones: 12, precio_centavos: null, existencias: null },
    ],
  },
  {
    id: '83abfb58-96b3-47f4-9391-88bffc65b677', slug: 'protein-crisp-bar', nombre: 'Protein Crisp Bar',
    marca: { nombre: 'Optimum Nutrition' }, categoria: { slug: 'snacks', nombre: 'Barras y snacks' },
    objetivos: [], etiquetas: [], orden: 16, publicado_en: '2026-11-25',
    resumen: 'Barra de proteína crujiente', descripcion: DESCRIPCION_COMPLEMENTO, aviso_legal: AVISO_LEGAL,
    imagenes: [imagen('protein-crisp-bar', 'Ilustración de Protein Crisp Bar: barra de proteína envuelta')],
    variantes: [
      { id: 'e9427a01-da28-4a77-845c-21a7dad09d79', sku: 'ON-CRISP-1', tamano: 'Unidad', sabor: null, porciones: 1, precio_centavos: null, existencias: null },
      { id: '30a9bc10-2f05-4c33-8808-717e282ba990', sku: 'ON-CRISP-10', tamano: 'Caja de 10', sabor: null, porciones: 10, precio_centavos: null, existencias: null },
    ],
  },
  {
    id: '1833f106-c747-433c-a5ab-4c49c50ce870', slug: 'shaker-28-oz', nombre: 'Shaker 28 oz',
    marca: { nombre: 'Por confirmar' }, categoria: { slug: 'accesorios', nombre: 'Accesorios' },
    objetivos: [], etiquetas: [], orden: 17, publicado_en: '2026-11-25',
    resumen: 'Marca por confirmar (BlenderBottle o con el logo del gimnasio)', descripcion: DESCRIPCION_COMPLEMENTO, aviso_legal: null,
    imagenes: [imagen('shaker-28-oz', 'Ilustración de un shaker de 28 oz con tapa')],
    variantes: [
      { id: '99d9d413-29b8-4928-a923-81e634be91e8', sku: 'SHAKER-28', tamano: '28 oz', sabor: null, porciones: null, precio_centavos: null, existencias: null },
    ],
  },
  {
    id: '775e88ad-28af-496a-b8b9-27c12c41f95c', slug: 'guantes-de-entrenamiento', nombre: 'Guantes de entrenamiento',
    marca: { nombre: 'Harbinger o equivalente' }, categoria: { slug: 'accesorios', nombre: 'Accesorios' },
    objetivos: [], etiquetas: [], orden: 18, publicado_en: '2026-11-25',
    resumen: 'Tallas S a XL', descripcion: DESCRIPCION_COMPLEMENTO, aviso_legal: null,
    imagenes: [imagen('guantes-de-entrenamiento', 'Ilustración de un par de guantes de entrenamiento')],
    variantes: [
      { id: 'bf9d53e5-975f-4c93-9103-ee5153f6bb52', sku: 'GUANTES-S', tamano: 'Talla S', sabor: null, porciones: null, precio_centavos: null, existencias: null },
      { id: 'e46fded6-a4ba-419e-afbb-87478bb910c7', sku: 'GUANTES-M', tamano: 'Talla M', sabor: null, porciones: null, precio_centavos: null, existencias: null },
      { id: '8395da6b-d835-4319-bfc6-3034904cc399', sku: 'GUANTES-L', tamano: 'Talla L', sabor: null, porciones: null, precio_centavos: null, existencias: null },
      { id: 'e7dac510-2e9c-43d1-b6d1-822c71abd9bb', sku: 'GUANTES-XL', tamano: 'Talla XL', sabor: null, porciones: null, precio_centavos: null, existencias: null },
    ],
  },
  {
    id: '0276b762-b001-4a8b-a346-f6bfae5781b6', slug: 'straps-de-levantamiento', nombre: 'Straps de levantamiento',
    marca: { nombre: 'Harbinger o equivalente' }, categoria: { slug: 'accesorios', nombre: 'Accesorios' },
    objetivos: [], etiquetas: [], orden: 19, publicado_en: '2026-11-25',
    resumen: 'Par', descripcion: DESCRIPCION_COMPLEMENTO, aviso_legal: null,
    imagenes: [imagen('straps-de-levantamiento', 'Ilustración de un par de straps de levantamiento')],
    variantes: [
      { id: 'c149eb39-f627-4d6a-9e40-770e8c8c6f86', sku: 'STRAPS-PAR', tamano: 'Par', sabor: null, porciones: null, precio_centavos: null, existencias: null },
    ],
  },
  {
    id: '44f7ed07-0bde-4232-816e-7bcd524bc9e0', slug: 'bandas-de-resistencia', nombre: 'Bandas de resistencia',
    marca: { nombre: 'Según proveedor' }, categoria: { slug: 'accesorios', nombre: 'Accesorios' },
    objetivos: [], etiquetas: [], orden: 20, publicado_en: '2026-11-25',
    resumen: 'Juego de 3 a 5 intensidades', descripcion: DESCRIPCION_COMPLEMENTO, aviso_legal: null,
    imagenes: [imagen('bandas-de-resistencia', 'Ilustración de un juego de bandas de resistencia de varias intensidades')],
    variantes: [
      { id: '5e23fcb3-3378-4577-b1d8-178cf43fa933', sku: 'BANDAS-JUEGO', tamano: 'Juego de 3 a 5 intensidades', sabor: null, porciones: null, precio_centavos: null, existencias: null },
    ],
  },
];
