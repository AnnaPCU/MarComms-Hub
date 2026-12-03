// ════════════════════════════════════════════════════════════════════
// SOCIAL POSTS SERVICE — Cuentas y posteos de LinkedIn (Social Media)
// ════════════════════════════════════════════════════════════════════
// Conectado a Supabase: tablas `social_accounts` y `social_posts`
// (migration 0017). Mappers DB (snake_case) ↔ UI (camelCase).
//
// Cuenta (UI):  { id, key, group, name, plan, sortOrder, active }
// Posteo (UI):  { id, accountId, weekStart, monthKey, title, theme,
//                 status, publishDate, publishTime ('HH:MM'), scheduledOn
//                 ('hubspot' | 'linkedin', migration 0046), link, notes,
//                 createdBy, createdAt, updatedAt,
//                 + pedido del cliente (migration 0055): source ('cliente'),
//                 requestedBy, requestedAt, networks, postType, copy,
//                 requestNotes, media [{ path, name, type, size }] }
// Link de cada cuenta (/?social=<token>): getPublicSocialAccount,
// uploadClientMedia y submitClientRequest (RPCs security definer + bucket
// «social-requests»); mediaUrl arma la URL pública de un archivo.
// ════════════════════════════════════════════════════════════════════

import { supabase } from '@/lib/supabaseClient';
import { monthKeyOfWeek } from '@/utils/socialPosts';
import { SOCIAL_MEDIA_BUCKET } from '@/constants/socialPosts';

const ACCOUNTS = 'social_accounts';
const POSTS = 'social_posts';

// ── Mappers ──
export const accountFromRow = (row) => (row ? {
  id:        row.id,
  key:       row.key || null,
  group:     row.group_name || '',
  name:      row.name || '',
  plan:      row.plan || 'none',
  sortOrder: row.sort_order ?? 0,
  active:    row.active !== false,
  publicToken: row.public_token || null,
  reportUrl:      row.report_url || '',        // reporte de la cuenta (migration 0083)
  groupReportUrl: row.group_report_url || '',  // reporte general de su grupo
  createdAt: row.created_at || null,
  updatedAt: row.updated_at || null,
} : null);

export const accountToRow = (obj) => {
  const row = {};
  if (obj.key       !== undefined) row.key = obj.key || null;
  if (obj.group     !== undefined) row.group_name = obj.group;
  if (obj.name      !== undefined) row.name = obj.name;
  if (obj.plan      !== undefined) row.plan = obj.plan || 'none';
  if (obj.sortOrder !== undefined) row.sort_order = obj.sortOrder;
  if (obj.active    !== undefined) row.active = !!obj.active;
  if (obj.reportUrl !== undefined) row.report_url = obj.reportUrl || null;
  if (obj.groupReportUrl !== undefined) row.group_report_url = obj.groupReportUrl || null;
  return row;
};

export const postFromRow = (row) => (row ? {
  id:        row.id,
  accountId: row.account_id,
  weekStart: row.week_start || '',
  monthKey:  row.month_key || (row.week_start ? monthKeyOfWeek(row.week_start) : ''),
  title:     row.title || '',
  theme:     row.theme || '',
  status:    row.status || 'en_proceso',
  publishDate: row.publish_date || '',
  publishTime: row.publish_time ? String(row.publish_time).slice(0, 5) : '',
  scheduledOn: row.scheduled_on || '',
  link:      row.link || '',
  notes:     row.notes || '',
  source:       row.source || null,
  requestedBy:  row.requested_by || '',
  requestedAt:  row.requested_at || null,
  clientEditedAt: row.client_edited_at || null,
  networks:     row.networks || [],
  postType:     row.post_type || '',
  copy:         row.copy || '',
  requestNotes: row.request_notes || '',
  media:        Array.isArray(row.media) ? row.media : [],
  createdBy: row.created_by || '',
  createdAt: row.created_at || null,
  updatedAt: row.updated_at || null,
} : null);

export const postToRow = (obj) => {
  const row = {};
  if (obj.accountId !== undefined) row.account_id = obj.accountId;
  if (obj.weekStart !== undefined) {
    row.week_start = obj.weekStart;
    row.month_key = obj.monthKey || monthKeyOfWeek(obj.weekStart);
  }
  if (obj.title     !== undefined) row.title = obj.title || '';
  if (obj.theme     !== undefined) row.theme = obj.theme || null;
  if (obj.status    !== undefined) row.status = obj.status || 'en_proceso';
  if (obj.publishDate !== undefined) row.publish_date = obj.publishDate || null;
  if (obj.publishTime !== undefined) row.publish_time = obj.publishTime || null;
  if (obj.scheduledOn !== undefined) row.scheduled_on = obj.scheduledOn || null;
  if (obj.link      !== undefined) row.link = obj.link || null;
  if (obj.notes     !== undefined) row.notes = obj.notes || null;
  if (obj.createdBy !== undefined) row.created_by = obj.createdBy || null;
  return row;
};

// ── Cuentas ──
export const listAccounts = async () => {
  const { data, error } = await supabase.from(ACCOUNTS).select('*').order('sort_order', { ascending: true });
  if (error) throw error;
  return (data || []).map(accountFromRow);
};
export const createAccount = async (obj) => {
  const { data, error } = await supabase.from(ACCOUNTS).insert(accountToRow(obj)).select('*').single();
  if (error) throw error;
  return accountFromRow(data);
};
export const updateAccount = async (id, patch) => {
  const { data, error } = await supabase.from(ACCOUNTS).update(accountToRow(patch)).eq('id', id).select('*').single();
  if (error) throw error;
  return accountFromRow(data);
};
export const deleteAccount = async (id) => {
  const { error } = await supabase.from(ACCOUNTS).delete().eq('id', id);
  if (error) throw error;
  return true;
};

// ── Posteos ──
// Se traen todos (son pocos por mes, y las alertas miran mes actual y anterior).
export const listPosts = async () => {
  const { data, error } = await supabase.from(POSTS).select('*').order('week_start', { ascending: true });
  if (error) throw error;
  return (data || []).map(postFromRow);
};
export const createPost = async (obj) => {
  const { data, error } = await supabase.from(POSTS).insert(postToRow(obj)).select('*').single();
  if (error) throw error;
  return postFromRow(data);
};
export const updatePost = async (id, patch) => {
  const { data, error } = await supabase.from(POSTS).update(postToRow(patch)).eq('id', id).select('*').single();
  if (error) throw error;
  return postFromRow(data);
};
export const deletePost = async (id) => {
  const { error } = await supabase.from(POSTS).delete().eq('id', id);
  if (error) throw error;
  return true;
};

// ── Realtime (ambas tablas en un canal) ──
export const subscribeSocial = (onChange) => {
  const channel = supabase
    .channel('social-posts-realtime')
    .on('postgres_changes', { event: '*', schema: 'public', table: ACCOUNTS }, (p) => onChange({ table: ACCOUNTS, ...p }))
    .on('postgres_changes', { event: '*', schema: 'public', table: POSTS },    (p) => onChange({ table: POSTS, ...p }))
    .subscribe();
  return () => { supabase.removeChannel(channel); };
};

// ── Link de cada cuenta (/?social=<token>) ──
export const mediaUrl = (path) => supabase.storage.from(SOCIAL_MEDIA_BUCKET).getPublicUrl(path).data.publicUrl;

// Cuenta + sus posteos (sin notas internas); null si el token no existe o la cuenta está desactivada
export const getPublicSocialAccount = async (token) => {
  const { data, error } = await supabase.rpc('get_public_social_account', { p_token: token });
  if (error) throw error;
  if (!data) return null;
  const posts = (data.posts || []).map((p) => ({
    ...p,
    accountId: data.id,
    publishDate: p.publishDate || '',
    publishTime: p.publishTime || '',
    networks: p.networks || [],
    media: Array.isArray(p.media) ? p.media : [],
  }));
  return { id: data.id, name: data.name || '', group: data.group || '', reportUrl: data.reportUrl || '', groupReportUrl: data.groupReportUrl || '', posts };
};

// Sube un archivo a la carpeta del token (la política del bucket lo exige)
export const uploadClientMedia = async (path, file) => {
  const { error } = await supabase.storage.from(SOCIAL_MEDIA_BUCKET).upload(path, file, { contentType: file.type || undefined, upsert: false });
  if (error) throw error;
  return { path, name: file.name, type: file.type || '', size: file.size || 0 };
};

export const submitClientRequest = async (token, payload) => {
  const { data, error } = await supabase.rpc('submit_public_social_post', { p_token: token, p_post: payload });
  if (error) throw error;
  return data;
};

// El cliente edita su pedido (solo «En proceso»; si no, error «pedido no editable»)
export const updateClientRequest = async (token, id, payload) => {
  const { data, error } = await supabase.rpc('update_public_social_post', { p_token: token, p_id: id, p_post: payload });
  if (error) throw error;
  return data;
};
