-- =============================================================================
-- StideGym · 05 · Bucket de fotos de producto (S-48).
-- Lectura pública; escritura solo con privado.es_admin(). 2 MB por archivo y
-- solo JPEG, PNG y WebP (sin SVG ni HTML). Las rutas de public.imagenes.ruta
-- son relativas a este bucket; el panel genera nombres UUID.
-- Si el esquema storage no existe (Postgres sin Supabase), no hace nada.
-- =============================================================================
do $$
begin
  if to_regclass('storage.buckets') is null or to_regclass('storage.objects') is null then
    raise notice 'Sin Supabase Storage: se omite el bucket de productos.';
    return;
  end if;

  insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  values ('productos', 'productos', true, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
  on conflict (id) do update
    set public = excluded.public,
        file_size_limit = excluded.file_size_limit,
        allowed_mime_types = excluded.allowed_mime_types;

  execute $p$drop policy if exists productos_fotos_admin_insert on storage.objects$p$;
  execute $p$drop policy if exists productos_fotos_admin_update on storage.objects$p$;
  execute $p$drop policy if exists productos_fotos_admin_delete on storage.objects$p$;

  execute $p$
    create policy productos_fotos_admin_insert on storage.objects
      for insert to authenticated
      with check (bucket_id = 'productos' and (select privado.es_admin()))
  $p$;
  execute $p$
    create policy productos_fotos_admin_update on storage.objects
      for update to authenticated
      using (bucket_id = 'productos' and (select privado.es_admin()))
      with check (bucket_id = 'productos' and (select privado.es_admin()))
  $p$;
  execute $p$
    create policy productos_fotos_admin_delete on storage.objects
      for delete to authenticated
      using (bucket_id = 'productos' and (select privado.es_admin()))
  $p$;
  -- La lectura de un bucket público no necesita política de select.
end;
$$;
