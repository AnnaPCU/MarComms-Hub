-- ════════════════════════════════════════════════════════════════════
-- 0082 — Social Media · link del cliente: pedidos con 3 días de anticipación
-- ════════════════════════════════════════════════════════════════════
-- 30 nov 2026, a pedido de Delfina Palmero (corrige la 0081): no se puede
-- pedir para hoy ni para los dos días siguientes; recién se habilita el
-- cuarto día (pedido el lunes 30/11 → desde el jueves 3/12). Días corridos,
-- hora de Argentina. Al editar un pedido, la fecha que ya tenía se puede
-- dejar; una fecha nueva sigue la misma regla.
-- El link usa CLIENT_REQUEST_LEAD_DAYS = 3 (src/constants/socialPosts.js).
--
-- Solo cambian submit_public_social_post y update_public_social_post
-- (create or replace, mismo contrato). Se puede correr más de una vez.
-- ════════════════════════════════════════════════════════════════════

-- 1) Alta del pedido (igual que la 0081, con 3 días)
create or replace function public.submit_public_social_post(p_token uuid, p_post jsonb)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_account   public.social_accounts%rowtype;
  v_name      text := btrim(coalesce(p_post->>'requestedBy', ''));
  v_type      text := coalesce(p_post->>'postType', '');
  v_copy      text := btrim(coalesce(p_post->>'copy', ''));
  v_title     text := btrim(coalesce(p_post->>'title', ''));
  v_theme     text := nullif(btrim(coalesce(p_post->>'theme', '')), '');
  v_link      text := nullif(btrim(coalesce(p_post->>'link', '')), '');
  v_notes     text := nullif(btrim(coalesce(p_post->>'requestNotes', '')), '');
  v_date      date;
  v_week      date;
  v_networks  text[];
  v_media     jsonb := coalesce(p_post->'media', '[]'::jsonb);
  v_id        uuid;
begin
  select * into v_account from public.social_accounts where public_token = p_token and active;
  if not found then raise exception 'link inválido'; end if;

  begin
    v_date := (p_post->>'publishDate')::date;
  exception when others then
    raise exception 'fecha inválida';
  end;
  if v_date is null then raise exception 'falta la fecha de publicación'; end if;
  -- 3 días de anticipación: hoy y los dos días siguientes no se pueden pedir
  if v_date < (now() at time zone 'America/Argentina/Buenos_Aires')::date + 3 then
    raise exception 'la fecha de publicación necesita 3 días de anticipación';
  end if;

  select coalesce(array_agg(distinct n), '{}') into v_networks
  from jsonb_array_elements_text(coalesce(p_post->'networks', '[]'::jsonb)) n
  where n in ('linkedin', 'instagram');

  if v_name = '' or length(v_name) > 120 then raise exception 'falta el nombre'; end if;
  if cardinality(v_networks) = 0 then raise exception 'falta la red social'; end if;
  if v_type not in ('webinar', 'evento', 'informativo', 'articulo_linkedin', 'otros') then raise exception 'tipo de posteo inválido'; end if;
  if v_copy = '' then raise exception 'falta el copy'; end if;
  if length(v_copy) > 3000 then raise exception 'copy demasiado largo'; end if;
  if length(coalesce(v_link, '')) > 1000 or length(coalesce(v_notes, '')) > 3000 then raise exception 'texto demasiado largo'; end if;
  if v_title = '' then v_title := left(v_copy, 80); end if;
  v_title := left(v_title, 160);

  if jsonb_typeof(v_media) <> 'array' or jsonb_array_length(v_media) > 10 then raise exception 'archivos inválidos'; end if;
  if exists (
    select 1 from jsonb_array_elements(v_media) m
    where coalesce(m->>'path', '') not like p_token::text || '/%'
  ) then raise exception 'archivos inválidos'; end if;

  v_week := date_trunc('week', v_date)::date; -- lunes (ISO)

  insert into public.social_posts (
    account_id, week_start, month_key, title, theme, status, publish_date, link,
    source, requested_by, requested_at, networks, post_type, copy, request_notes, media, created_by
  ) values (
    v_account.id, v_week, to_char(v_week + 3, 'YYYY-MM'), v_title, v_theme, 'en_proceso', v_date, v_link,
    'cliente', v_name, now(), v_networks, v_type, v_copy, v_notes, v_media, v_name
  ) returning id into v_id;

  return json_build_object('id', v_id);
end;
$$;

revoke all on function public.submit_public_social_post(uuid, jsonb) from public;
grant execute on function public.submit_public_social_post(uuid, jsonb) to anon, authenticated;

-- 2) Edición del pedido por el cliente (igual que la 0081, con 3 días)
create or replace function public.update_public_social_post(p_token uuid, p_id uuid, p_post jsonb)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_account   public.social_accounts%rowtype;
  v_post      public.social_posts%rowtype;
  v_type      text := coalesce(p_post->>'postType', '');
  v_copy      text := btrim(coalesce(p_post->>'copy', ''));
  v_title     text := btrim(coalesce(p_post->>'title', ''));
  v_theme     text := nullif(btrim(coalesce(p_post->>'theme', '')), '');
  v_link      text := nullif(btrim(coalesce(p_post->>'link', '')), '');
  v_notes     text := nullif(btrim(coalesce(p_post->>'requestNotes', '')), '');
  v_date      date;
  v_week      date;
  v_networks  text[];
  v_media     jsonb := coalesce(p_post->'media', '[]'::jsonb);
begin
  select * into v_account from public.social_accounts where public_token = p_token and active;
  if not found then raise exception 'link inválido'; end if;

  select * into v_post from public.social_posts
  where id = p_id and account_id = v_account.id and source = 'cliente'
  for update;
  if not found then raise exception 'pedido no encontrado'; end if;
  if v_post.status <> 'en_proceso' then raise exception 'pedido no editable'; end if;

  begin
    v_date := (p_post->>'publishDate')::date;
  exception when others then
    raise exception 'fecha inválida';
  end;
  if v_date is null then raise exception 'falta la fecha de publicación'; end if;
  -- Una fecha nueva necesita 3 días de anticipación; la que ya tenía se puede dejar
  if v_date is distinct from v_post.publish_date
     and v_date < (now() at time zone 'America/Argentina/Buenos_Aires')::date + 3 then
    raise exception 'la fecha de publicación necesita 3 días de anticipación';
  end if;

  select coalesce(array_agg(distinct n), '{}') into v_networks
  from jsonb_array_elements_text(coalesce(p_post->'networks', '[]'::jsonb)) n
  where n in ('linkedin', 'instagram');

  if cardinality(v_networks) = 0 then raise exception 'falta la red social'; end if;
  if v_type not in ('webinar', 'evento', 'informativo', 'articulo_linkedin', 'otros') then raise exception 'tipo de posteo inválido'; end if;
  if v_copy = '' then raise exception 'falta el copy'; end if;
  if length(v_copy) > 3000 then raise exception 'copy demasiado largo'; end if;
  if length(coalesce(v_link, '')) > 1000 or length(coalesce(v_notes, '')) > 3000 then raise exception 'texto demasiado largo'; end if;
  if v_title = '' then v_title := v_post.title; end if;
  v_title := left(v_title, 160);

  if jsonb_typeof(v_media) <> 'array' or jsonb_array_length(v_media) > 10 then raise exception 'archivos inválidos'; end if;
  if exists (
    select 1 from jsonb_array_elements(v_media) m
    where coalesce(m->>'path', '') not like p_token::text || '/%'
  ) then raise exception 'archivos inválidos'; end if;

  v_week := date_trunc('week', v_date)::date;

  update public.social_posts set
    week_start = v_week,
    month_key = to_char(v_week + 3, 'YYYY-MM'),
    title = v_title,
    theme = v_theme,
    publish_date = v_date,
    link = v_link,
    networks = v_networks,
    post_type = v_type,
    copy = v_copy,
    request_notes = v_notes,
    media = v_media,
    client_edited_at = now(),
    updated_at = now()
  where id = v_post.id;

  return json_build_object('id', v_post.id);
end;
$$;

revoke all on function public.update_public_social_post(uuid, uuid, jsonb) from public;
grant execute on function public.update_public_social_post(uuid, uuid, jsonb) to anon, authenticated;
