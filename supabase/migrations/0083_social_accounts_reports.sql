-- ════════════════════════════════════════════════════════════════════
-- 0083 — Social Media · reportes de cada cuenta en el link del cliente
-- ════════════════════════════════════════════════════════════════════
-- Dic 2026, a pedido de Delfina Palmero. Cada cuenta puede tener dos
-- links al sitio de reportes (https://mar-comms-reports.vercel.app/s/…):
--   report_url        — el reporte de esa cuenta (ej. CU Latinoamérica · Perú)
--   group_report_url  — el reporte general de su grupo (ej. CU Latinoamérica)
-- El link del cliente (/?social=<token>) muestra los botones «Ver reporte»
-- y get_public_social_account los devuelve (reportUrl, groupReportUrl).
-- Se editan desde «Cuentas y planes» en el Hub.
--
-- Carga inicial con la lista de Delfi (3 dic 2026; cada link verificado:
-- el título de la página coincide con la vista). Sin reporte propio:
-- Certificaciones, Warrant & Barcos (CU Latinoamérica) y Academy (PS
-- Global): muestran solo el general de su grupo. El reporte «CU
-- Latinoamérica · Argentina» no tiene cuenta en Social Media: no se carga.
--
-- Sin DROP ni DELETE. Se puede correr más de una vez.
-- ════════════════════════════════════════════════════════════════════

alter table public.social_accounts
  add column if not exists report_url text,
  add column if not exists group_report_url text;

-- Reporte propio de cada cuenta
update public.social_accounts a set report_url = v.url
from (values
  ('cu-latam-chile',      'https://mar-comms-reports.vercel.app/s/SwGp9yyvT2VwCajfLpF7Kh/'),
  ('cu-latam-peru',       'https://mar-comms-reports.vercel.app/s/tjn7eF4hxi2dhKSRpGQpOI/'),
  ('cu-latam-tlr-peru',   'https://mar-comms-reports.vercel.app/s/MlqTnqEzEBDcoZ8Oygiqer/'),
  ('cu-latam-mexico',     'https://mar-comms-reports.vercel.app/s/jlV1MRgrUnNQOaMRBfd1oC/'),
  ('cu-latam-ecuador',    'https://mar-comms-reports.vercel.app/s/WFG2ML62IUb8fsFKSnUXiJ/'),
  ('cu-latam-brasil',     'https://mar-comms-reports.vercel.app/s/nSXGQ33uA1g0oMshcwOHvd/'),
  ('cu-norte-norte',      'https://mar-comms-reports.vercel.app/s/o4Md86h5URbO978UQd59VH/'),
  ('cu-na-usa',           'https://mar-comms-reports.vercel.app/s/teGUjjllW2H8h0X4l4xhtt/'),
  ('cu-na-canada',        'https://mar-comms-reports.vercel.app/s/KaaBQrmtiZkkIq0wkxoxw0/'),
  ('cu-es-espana',        'https://mar-comms-reports.vercel.app/s/in19rlMzvIBMr079S5q3ra/'),
  ('cu-pt-portugal',      'https://mar-comms-reports.vercel.app/s/r8ZN7DTcxqNVMPP0gJTIwD/'),
  ('ps-iberam-argentina', 'https://mar-comms-reports.vercel.app/s/TOdpcV7uU0H9ku5eD4vHID/'),
  ('ps-iberam-usa',       'https://mar-comms-reports.vercel.app/s/7OBpDVxlQMIGiaGT03jOLE/'),
  ('ps-iberam-brasil',    'https://mar-comms-reports.vercel.app/s/sMcRgN6cSNBGPHjzW5Ckqs/'),
  ('bel',                 'https://mar-comms-reports.vercel.app/s/v5P3TckIrwo7Q51zjw3TDm/')
) as v(key, url)
where a.key = v.key and a.report_url is null;

-- Reporte general del grupo
update public.social_accounts a set group_report_url = v.url
from (values
  ('cu-latam-chile',           'https://mar-comms-reports.vercel.app/s/DlyJHmsreSOtNBJMMHwxmM/'),
  ('cu-latam-peru',            'https://mar-comms-reports.vercel.app/s/DlyJHmsreSOtNBJMMHwxmM/'),
  ('cu-latam-mexico',          'https://mar-comms-reports.vercel.app/s/DlyJHmsreSOtNBJMMHwxmM/'),
  ('cu-latam-ecuador',         'https://mar-comms-reports.vercel.app/s/DlyJHmsreSOtNBJMMHwxmM/'),
  ('cu-latam-certificaciones', 'https://mar-comms-reports.vercel.app/s/DlyJHmsreSOtNBJMMHwxmM/'),
  ('cu-latam-warrant-barcos',  'https://mar-comms-reports.vercel.app/s/DlyJHmsreSOtNBJMMHwxmM/'),
  ('cu-latam-brasil',          'https://mar-comms-reports.vercel.app/s/DlyJHmsreSOtNBJMMHwxmM/'),
  ('cu-na-usa',                'https://mar-comms-reports.vercel.app/s/kT4GabT0UT3KQpZo17tnYd/'),
  ('cu-na-canada',             'https://mar-comms-reports.vercel.app/s/kT4GabT0UT3KQpZo17tnYd/'),
  ('ps-iberam-argentina',      'https://mar-comms-reports.vercel.app/s/mkAGhNVmhFzhZbLlxJr861/'),
  ('ps-iberam-usa',            'https://mar-comms-reports.vercel.app/s/mkAGhNVmhFzhZbLlxJr861/'),
  ('ps-iberam-brasil',         'https://mar-comms-reports.vercel.app/s/mkAGhNVmhFzhZbLlxJr861/'),
  ('ps-global-academy',        'https://mar-comms-reports.vercel.app/s/f71xr6NzqY0cVkHdTtgKE8/')
) as v(key, url)
where a.key = v.key and a.group_report_url is null;

-- Lectura del link externo (igual que la 0080 + reportUrl y groupReportUrl)
create or replace function public.get_public_social_account(p_token uuid)
returns json
language sql
stable
security definer
set search_path = public
as $$
  select json_build_object(
    'id', a.id,
    'name', a.name,
    'group', a.group_name,
    'reportUrl', a.report_url,
    'groupReportUrl', a.group_report_url,
    'posts', coalesce((
      select json_agg(json_build_object(
        'id', p.id,
        'title', p.title,
        'theme', p.theme,
        'status', p.status,
        'weekStart', p.week_start,
        'publishDate', p.publish_date,
        'publishTime', to_char(p.publish_time, 'HH24:MI'),
        'scheduledOn', p.scheduled_on,
        'source', p.source,
        'requestedBy', p.requested_by,
        'requestedAt', p.requested_at,
        'clientEditedAt', p.client_edited_at,
        'networks', p.networks,
        'postType', p.post_type,
        'copy', p.copy,
        'requestNotes', p.request_notes,
        'media', p.media,
        'link', case when p.source = 'cliente' then p.link else null end
      ) order by p.publish_date nulls last, p.week_start)
      from public.social_posts p
      where p.account_id = a.id
    ), '[]'::json)
  )
  from public.social_accounts a
  where a.public_token = p_token and a.active;
$$;

revoke all on function public.get_public_social_account(uuid) from public;
grant execute on function public.get_public_social_account(uuid) to anon, authenticated;
