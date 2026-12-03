-- ════════════════════════════════════════════════════════════════════
-- 0084 (seed) — Social Media: reporte de Certificaciones y Warrant & Barcos
-- ════════════════════════════════════════════════════════════════════
-- 3 dic 2026, a pedido de Delfina Palmero: las cuentas «Certificaciones» y
-- «Warrant & Barcos» (CU Latinoamérica) son CU Argentina, así que su botón
-- «Ver reportes» abre el reporte «CU Latinoamérica · Argentina» del sitio
-- de reportes.
-- Aplicado ese día con el conector y verificado (la tabla y
-- get_public_social_account devuelven el link). Solo completa si estaba
-- vacío: se puede volver a correr sin pisar un link cambiado en el Hub.
-- ════════════════════════════════════════════════════════════════════

update public.social_accounts
set report_url = 'https://mar-comms-reports.vercel.app/s/tmtYrrQCkYCY1OqDs5TbWX/'
where key in ('cu-latam-certificaciones', 'cu-latam-warrant-barcos') and report_url is null;
