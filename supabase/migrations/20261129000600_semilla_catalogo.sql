-- =============================================================================
-- StideGym · 06 · Semilla del catálogo: los 8 productos DISPONIBLES de
-- docs/marketing/productos-actuales.md con su precio de Wix (IVA incluido).
--
-- * Todos quedan NO publicados: no tienen registro sanitario ni aviso legal
--   (docs/legal/suplementos.md §3). El trigger impide publicarlos sin ellos.
-- * Existencias en 0: las reales las carga el gimnasio en el panel.
-- * Marca: Beyond para todos, según catalogo-propuesto.md §2 [VERIFICAR por
--   producto con el gimnasio]. Precios de Picolinato y Magnesio «(verificar)».
-- * Objetivos vacíos: los asigna un entrenador del gimnasio (ux.md, datos pendientes del cliente, punto 7).
-- * Fuera: los 7 agotados (sin precio) y «Precursor» (en espera de Legal).
-- Idempotente: se puede volver a aplicar sin duplicar filas.
-- =============================================================================

insert into public.categorias (slug, nombre, requiere_registro_sanitario, orden) values
  ('proteinas',             'Proteínas',             true,  10),
  ('creatina',              'Creatina',              true,  20),
  ('pre-entreno',           'Pre-entreno',           true,  30),
  ('quemadores',            'Quemadores',            true,  40),
  ('vitaminas-y-minerales', 'Vitaminas y minerales', true,  50),
  ('salud-digestiva',       'Salud digestiva',       true,  60),
  ('accesorios',            'Accesorios',            false, 70)
on conflict (slug) do nothing;

insert into public.marcas (slug, nombre) values ('beyond', 'Beyond')
on conflict (slug) do nothing;

with datos (slug, nombre, categoria, orden, etiquetas, sku, sabor, tamano, porciones, precio_centavos) as (
  values
    ('whey-protein-33-servidas',         'Whey Protein 33 Servidas',           'proteinas',             10, '{}'::text[],      'BEY-WHEY-33',       null::text,             '33 servidas',            33,  24000),
    ('nebula-hidrolized-2-2-kg',         'Nebula Hidrolized 2.2 kg',           'proteinas',             20, '{}'::text[],      'BEY-NEBULA-2200',   null,                   '2.2 kg · 57 servidas',   57,  39000),
    ('creatine-monohidratada-200-serv',  'Creatine Monohidratada 200 Serv.',   'creatina',              30, '{}'::text[],      'BEY-CREA-MONO-200', 'Natural',              '200 servidas',          200,  32000),
    ('creatine-beyond-160-serv',         'Creatine Beyond 160 Serv.',          'creatina',              40, '{nuevo}'::text[], 'BEY-CREA-160',      'Punch (verificar)',    '160 servidas',          160,  29000),
    ('shock-nitric-oxide-3-0',           'Shock Nitric Oxide 3.0',             'pre-entreno',           50, '{}'::text[],      'BEY-SHOCK-NO-80',   'Limonada',             '80 servidas',            80,  30000),
    ('abs-burner-65-servidas',           'ABS Burner 65 Servidas',             'quemadores',            60, '{}'::text[],      'BEY-ABS-65',        null,                   '65 servidas',            65,  43000),
    ('picolinato-de-cromo-60-caps',      'Picolinato de Cromo 60 caps',        'vitaminas-y-minerales', 70, '{}'::text[],      'BEY-CROMO-60',      null,                   '60 cápsulas',            60,  25000),
    ('citrato-de-magnesio-90-caps',      'Citrato de Magnesio 90 caps',        'vitaminas-y-minerales', 80, '{}'::text[],      'BEY-MAGNESIO-90',   null,                   '90 cápsulas',            90,  25000)
),
productos_insertados as (
  insert into public.productos (slug, nombre, marca_id, categoria_id, etiquetas, orden, publicado)
  select d.slug, d.nombre,
         (select id from public.marcas where slug = 'beyond'),
         (select id from public.categorias where slug = d.categoria),
         d.etiquetas, d.orden, false
  from datos d
  on conflict (slug) do nothing
  returning id, slug
)
insert into public.variantes (producto_id, sku, sabor, tamano, porciones, precio_centavos, existencias)
select coalesce(pi.id, p.id), d.sku, d.sabor, d.tamano, d.porciones, d.precio_centavos, 0
from datos d
left join productos_insertados pi on pi.slug = d.slug
left join public.productos p on p.slug = d.slug
where coalesce(pi.id, p.id) is not null
on conflict (sku) do nothing;
