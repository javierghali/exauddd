(()=>{
  "use strict";
  const $=(s,r=document)=>r.querySelector(s);
  function parseLine(line){const first=line.indexOf(":");if(first<0)return[line,"",""];const second=line.indexOf(":",first+1);if(second<0)return[line.slice(0,first),line.slice(first+1),""];return[line.slice(0,first),line.slice(first+1,second),line.slice(second+1)];}
  function formatLine(line,mode){const[c1,c2,c3]=parseLine(line);if(mode==="c1")return c1;if(mode==="c2")return c2;if(mode==="c3")return c3;if(mode==="c1c2")return`${c1}:${c2}`;if(mode==="c1c3")return`${c1}:${c3}`;if(mode==="mask")return`${c1}:x:${c3}`;return`${c1}:${c2}:${c3}`;}
  function ensureUI(){
    if($("#textSplitterDialog"))return;
    const style=document.createElement("style");style.textContent=`
#textSplitterDialog{padding:0;border:0;background:transparent;max-width:none;max-height:none;width:100vw;height:100dvh;margin:0;overflow:hidden}
#textSplitterDialog::backdrop{background:rgba(0,0,0,.78)}
#textSplitterDialog .splitter-modal{box-sizing:border-box;position:fixed;left:50%;top:50%;transform:translate(-50%,-50%);width:min(1040px,92vw);height:min(820px,90dvh);max-width:92vw;max-height:90dvh;overflow:auto;padding:24px;border:1px solid rgba(94,255,120,.22);border-radius:18px;background:#071109}
#textSplitterDialog textarea{box-sizing:border-box;min-height:160px;resize:vertical;font-size:15px;line-height:1.45;padding:12px}
#textSplitterDialog .splitter-modes{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px;margin-top:10px}
#textSplitterDialog .splitter-modes button{min-height:44px;white-space:normal;padding:9px 12px}
#textSplitterDialog .splitter-results{box-sizing:border-box;width:100%;min-height:96px;max-height:280px;margin-top:8px;overflow:auto;border:1px solid rgba(94,255,120,.22);border-radius:9px;background:#09130d}
#textSplitterDialog .splitter-result-row{display:grid;grid-template-columns:minmax(0,1fr) auto;align-items:center;gap:12px;padding:8px 10px;border-bottom:1px solid rgba(94,255,120,.12)}
#textSplitterDialog .splitter-result-row:last-child{border-bottom:0}
#textSplitterDialog .splitter-result-text{min-width:0;overflow-wrap:anywhere;white-space:pre-wrap;font-size:14px;line-height:1.45;user-select:text}
#textSplitterDialog .splitter-result-copy{min-width:76px;min-height:36px;padding:6px 10px;white-space:nowrap;flex-shrink:0}
#textSplitterDialog .splitter-result-empty{padding:12px;opacity:.55;font-size:14px}
#textSplitterDialog .splitter-dedup{display:flex;gap:9px;align-items:center;margin-top:14px}
#textSplitterDialog .modal-actions{position:sticky;bottom:-24px;background:#071109;padding:14px 0 2px;z-index:2}
@media(max-width:700px){#textSplitterDialog .splitter-modal{width:94vw;height:92dvh;max-width:94vw;max-height:92dvh;padding:16px;border-radius:14px}#textSplitterDialog .splitter-modes{grid-template-columns:repeat(2,minmax(0,1fr))}#textSplitterDialog textarea{min-height:130px;font-size:14px}#textSplitterDialog .modal-actions{bottom:-16px}}
`;
    document.head.appendChild(style);
    const d=document.createElement("dialog");d.id="textSplitterDialog";
    d.innerHTML=`<div class="modal splitter-modal"><div class="modal-head"><div><div class="eyebrow">LOCAL TOOL</div><h2>Splitter</h2></div><button type="button" class="icon-btn" id="splitterClose">×</button></div><div class="notice">Semua proses dilakukan lokal di browser dan tidak disimpan ke vault, Supabase, atau GitHub. Format: kolom1:kolom2:kolom3.</div><label style="display:block;margin-top:16px">Input<textarea id="splitterInput" rows="8" placeholder="kolom1:kolom2:kolom3&#10;kolom1:kolom2:kolom3" style="width:100%;margin-top:8px"></textarea></label><div style="margin-top:15px;font-weight:700">Format Options</div><div id="splitterModes" class="splitter-modes"><button type="button" class="secondary" data-mode="c1">Kolom 1</button><button type="button" class="secondary" data-mode="c2">Kolom 2</button><button type="button" class="secondary" data-mode="c3">Kolom 3</button><button type="button" class="secondary" data-mode="c1c2">Kolom 1:Kolom 2</button><button type="button" class="secondary" data-mode="c1c3">Kolom 1:Kolom 3</button><button type="button" class="primary" data-mode="mask">Kolom 1:x:Kolom 3</button></div><label class="splitter-dedup"><input id="splitterDedup" type="checkbox" checked> Remove duplicate lines</label><div id="splitterCount" style="margin:11px 0;opacity:.75">0 lines</div><div style="display:block">Result<div id="splitterResults" class="splitter-results" role="list" aria-label="Splitter results" tabindex="0"></div></div><div class="modal-actions" style="display:flex;gap:9px;flex-wrap:wrap"><button type="button" class="secondary" id="splitterClear">Clear</button><span class="spacer"></span><button type="button" class="secondary" id="splitterDownload">Download TXT</button><button type="button" class="primary" id="splitterCopy">Copy Result</button></div></div>`;
    document.body.appendChild(d);
    const input=$("#splitterInput"),results=$("#splitterResults"),dedup=$("#splitterDedup"),count=$("#splitterCount");let mode="mask",out=[];
    async function copyText(value){
      try{if(navigator.clipboard?.writeText){await navigator.clipboard.writeText(value);return true}}catch{}
      const field=document.createElement("textarea");field.value=value;field.readOnly=true;field.style.cssText="position:fixed;top:0;left:0;width:1px;height:1px;opacity:0;pointer-events:none";d.appendChild(field);
      const focused=document.activeElement;
      try{field.focus();field.select();field.setSelectionRange(0,field.value.length);return document.execCommand("copy")}catch{return false}finally{field.remove();if(focused instanceof HTMLElement)focused.focus({preventScroll:true})}
    }
    async function copyWithFeedback(button,value){if(button.disabled)return;const original=button.textContent;button.disabled=true;let ok=false;try{ok=await copyText(value)}catch{}button.textContent=ok?"Copied!":"Try again";setTimeout(()=>{button.textContent=original;button.disabled=false},1100)}
    function renderResults(){
      const fragment=document.createDocumentFragment();
      if(!out.length){const empty=document.createElement("div");empty.className="splitter-result-empty";empty.textContent="No results yet";fragment.appendChild(empty)}
      out.forEach((value,index)=>{const row=document.createElement("div");row.className="splitter-result-row";row.setAttribute("role","listitem");const text=document.createElement("span");text.className="splitter-result-text";text.textContent=value;const button=document.createElement("button");button.type="button";button.className="secondary splitter-result-copy";button.textContent="Copy";button.setAttribute("aria-label","Copy result "+(index+1));button.onclick=()=>copyWithFeedback(button,value);row.append(text,button);fragment.appendChild(row)});
      results.replaceChildren(fragment);results.scrollTop=0;
    }
    function resetResults(){out=[];renderResults();count.textContent="0 lines"}
    const markMode=()=>d.querySelectorAll("[data-mode]").forEach(b=>{const active=b.dataset.mode===mode;b.classList.toggle("primary",active);b.classList.toggle("secondary",!active)});
    const run=()=>{let lines=input.value.replace(/\r/g,"").split("\n").map(s=>s.trim()).filter(Boolean);const sourceCount=lines.length;if(dedup.checked)lines=[...new Set(lines)];out=lines.map(line=>formatLine(line,mode));renderResults();count.textContent=`${sourceCount} lines • ${out.length} result${dedup.checked?` • ${sourceCount-out.length} duplicate removed`:""}`};
    d.querySelectorAll("[data-mode]").forEach(b=>b.onclick=()=>{mode=b.dataset.mode;markMode();run()});input.addEventListener("input",run);dedup.addEventListener("change",run);$("#splitterClose").onclick=()=>d.close();$("#splitterClear").onclick=()=>{input.value="";resetResults();input.focus()};$("#splitterCopy").onclick=()=>{if(out.length)copyWithFeedback($("#splitterCopy"),out.join("\n"))};$("#splitterDownload").onclick=()=>{if(!out.length)return;const url=URL.createObjectURL(new Blob([out.join("\n")],{type:"text/plain"}));const a=document.createElement("a");a.href=url;a.download="splitter-result.txt";a.click();setTimeout(()=>URL.revokeObjectURL(url),1000)};d.addEventListener("close",()=>{input.value="";resetResults();mode="mask";markMode()});markMode();renderResults();
  }
  function installNav(){const nav=$("#sidebar .nav"),settings=$("#navSettings");if(!nav||!settings||$("#navTextSplitter"))return;const b=document.createElement("button");b.id="navTextSplitter";b.className="nav-item";b.innerHTML="<span>✂</span>Splitter";b.onclick=()=>{ensureUI();const d=$("#textSplitterDialog");d.showModal();setTimeout(()=>$("#splitterInput")?.focus(),0)};nav.insertBefore(b,settings)}
  if(document.readyState==="loading")document.addEventListener("DOMContentLoaded",installNav);else installNav();
})();
