(() => {
  const scriptUrl = document.currentScript && document.currentScript.src
    ? document.currentScript.src : location.href;
  const asset = name => new URL(name, scriptUrl).toString();
  const esc = value => String(value ?? "—");
  const css = `
    #ashlynn-progress-ledger{max-width:980px;margin:34px auto 0;padding:22px 20px 28px;border-top:1px solid #34445f;color:#edf3ff;font:14px/1.55 system-ui,-apple-system,Segoe UI,sans-serif}
    #ashlynn-progress-ledger h2{font-size:18px;margin:0 0 6px}
    #ashlynn-progress-ledger h3{font-size:13px;text-transform:uppercase;letter-spacing:.08em;color:#a9bad5;margin:18px 0 8px}
    #ashlynn-progress-ledger .meta{color:#a9bad5;font-size:12px}
    #ashlynn-progress-ledger .entry{padding:9px 0;border-bottom:1px solid #26344e}
    #ashlynn-progress-ledger .entry:last-child{border:0}
    #ashlynn-progress-ledger .state{font-weight:700;margin-right:7px}
    #ashlynn-progress-ledger .verified{color:#6ee7b7}#ashlynn-progress-ledger .failed{color:#fca5a5}
    #ashlynn-progress-ledger .active,#ashlynn-progress-ledger .blocked,#ashlynn-progress-ledger .unverified{color:#fcd34d}
    #ashlynn-progress-ledger a{color:#9bc3ff}
  `;
  const style = document.createElement("style"); style.textContent = css; document.head.appendChild(style);
  let root = document.getElementById("ashlynn-progress-ledger");
  if (!root) { root = document.createElement("footer"); root.id = "ashlynn-progress-ledger"; root.setAttribute("aria-live","polite"); document.body.appendChild(root); }
  const el = (tag, cls, value) => { const n=document.createElement(tag); if(cls)n.className=cls; if(value!==undefined)n.textContent=value; return n; };
  const stateClass = s => ({verified:"verified",failed:"failed",active:"active",blocked:"blocked",unverified:"unverified",queued:"unverified"})[s] || "unverified";
  async function read(name){ const r=await fetch(asset(name)+"?v="+Date.now(),{cache:"no-store"}); if(!r.ok) throw new Error(name+" unavailable"); return r.json(); }
  function render(progress, live){
    root.replaceChildren();
    root.append(el("h2","","Ashlynn NSIS / M-311 — Granular Progress Ledger"));
    root.append(el("div","meta","Live CI feed refreshes every 30 seconds. Ledger entries change only when supported by a recorded commit, test, or kernel result."));
    const updated = live?.updated_at ? new Date(live.updated_at).toISOString().replace("T"," ").replace(".000Z"," UTC") : "No CI timestamp";
    root.append(el("div","meta","Ledger revision: "+esc(progress.revision)+" · CI last updated: "+updated));
    const ci = el("section"); ci.append(el("h3","","Latest CI verification"));
    const headline = [live?.conclusion || live?.status || "no published run", "run #"+esc(live?.run_number), "branch "+esc(live?.branch), "commit "+esc(live?.revision_full || live?.revision)].join(" · ");
    const line = el("div","entry"); line.append(el("span","state "+stateClass(live?.conclusion==="success"?"verified":live?.conclusion==="failure"?"failed":"active"),"● "+headline));
    if(live?.run_url){const a=el("a","","Open GitHub Actions run");a.href=live.run_url;a.target="_blank";a.rel="noreferrer";line.append(document.createTextNode(" — "));line.append(a);}
    ci.append(line);
    (live?.jobs||[]).forEach(job=>{
      ci.append(el("div","entry",job.name+" — "+(job.conclusion||job.status)));
      (job.steps||[]).forEach(step=>{
        const s=el("div","meta","   "+step.number+". "+step.name+" — "+(step.conclusion||step.status));
        ci.append(s);
      });
    });
    root.append(ci);
    (progress.sections||[]).forEach(section=>{
      const box=el("section"); box.append(el("h3","",section.title));
      (section.items||[]).forEach(item=>{
        const row=el("div","entry");
        row.append(el("span","state "+stateClass(item.state),"["+String(item.state||"unverified").toUpperCase()+"]"));
        row.append(document.createTextNode(item.label+" — "+item.detail));
        box.append(row);
      });
      root.append(box);
    });
    root.append(el("div","meta","Method: encode Boolean semantics first; preserve independent SAT/UNSAT checking; treat 100 lanes / 77-trillion logic as optional work organization, never theorem assumptions. Polynomial-time status is not claimed until a non-circular bound and complete SAT/UNSAT correctness are kernel-verified."));
  }
  async function refresh(){
    try { const [p,s]=await Promise.all([read("progress.json"),read("status.json")]); render(p,s); }
    catch(e){ root.replaceChildren(el("h2","","Ashlynn NSIS / M-311 — Progress Ledger"),el("div","meta","Live status feed unavailable; retrying automatically. "+e.message)); }
  }
  refresh(); setInterval(refresh,30000);
})();