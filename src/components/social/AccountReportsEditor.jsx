// ════════════════════════════════════════════════════════════════════
// AccountReportsEditor — Links a los reportes de una cuenta (Social Media)
// ════════════════════════════════════════════════════════════════════
// Fila desplegable de «Cuentas y planes» (dic 2026, migration 0083): el
// link al reporte de la cuenta en el sitio de reportes
// (https://mar-comms-reports.vercel.app/s/…), que abre el botón «Ver
// reportes» del link del cliente. Se guarda al salir del campo; un link que
// no empieza con https:// se marca en rojo y no se guarda. (El reporte
// general del grupo, group_report_url, se dejó de usar en dic 2026.)
//
// Props: account, onUpdate(id, patch), disabled
// ════════════════════════════════════════════════════════════════════

import React, { useState } from 'react';
import { ExternalLink } from 'lucide-react';
import { isReportUrl } from '@/utils/socialClient';

const inputCls = 'flex-1 min-w-0 bg-white border px-2 py-1.5 rounded-lg text-[11px] font-mono text-slate-700 outline-none focus:ring-2 focus:ring-pink-300';

function UrlField({ label, hint, value, onSave, disabled }) {
  const [text, setText] = useState(value || '');
  const [bad, setBad] = useState(false);
  const save = () => {
    const v = text.trim();
    if (v && !isReportUrl(v)) { setBad(true); return; }
    setBad(false);
    if (v !== (value || '')) onSave(v);
  };
  return (
    <div className="space-y-0.5">
      <p className="text-[9px] font-black uppercase tracking-widest text-slate-400">{label}</p>
      <div className="flex items-center gap-1.5">
        <input
          value={text}
          disabled={disabled}
          onChange={(e) => { setText(e.target.value); setBad(false); }}
          onBlur={save}
          onKeyDown={(e) => { if (e.key === 'Enter') e.currentTarget.blur(); }}
          placeholder="https://mar-comms-reports.vercel.app/s/…"
          className={`${inputCls} ${bad ? 'border-red-400 ring-2 ring-red-100' : 'border-slate-200'}`}
        />
        {isReportUrl(value) && (
          <a href={value} target="_blank" rel="noopener noreferrer" className="text-slate-400 hover:text-pink-600 shrink-0" title="Abrir reporte"><ExternalLink className="w-3.5 h-3.5" /></a>
        )}
      </div>
      {bad ? <p className="text-[10px] font-bold text-red-600">El link tiene que empezar con https://</p> : hint && <p className="text-[10px] text-slate-400">{hint}</p>}
    </div>
  );
}

export default function AccountReportsEditor({ account, onUpdate, disabled }) {
  return (
    <div className="bg-pink-50/40 rounded-xl p-3">
      <UrlField
        key={`own-${account.reportUrl}`}
        label={`Reporte de ${account.name}`}
        hint="Es el que abre el botón «Ver reportes» del link del cliente."
        value={account.reportUrl}
        disabled={disabled}
        onSave={(url) => onUpdate(account.id, { reportUrl: url })}
      />
    </div>
  );
}
