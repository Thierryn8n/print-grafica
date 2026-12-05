import {parts, readTemplate, analyse, render} from './pieces.js';
import {withDensity, zip} from './archive.js';
import {createVTracer} from './vtracer/index.js';
const $=id=>document.getElementById(id);
const canvas=$('source'), ctx=canvas.getContext('2d'), templates=new Map(), designs=new Map();
const order=new URLSearchParams(location.hash.slice(1)).get('pedido');
$('order').textContent=order?'Pedido '+order:'';
for(const part of parts) $('part').add(new Option(part.replaceAll('-',' '),part));
$('names').textContent='Peças por tamanho: '+parts.join(', ')+'.';
let reference, selection, anchor, previewUrls=[], loadVersion=0;
function report(message){ $('msg').textContent=message; }
function draw(){
  if(!reference) return;
  ctx.drawImage(reference,0,0,canvas.width,canvas.height);
  if(selection){ctx.strokeStyle='#19ffae';ctx.lineWidth=2;ctx.strokeRect(...selection);}
}
function point(e){
  const r=canvas.getBoundingClientRect();
  return [Math.max(0,Math.min(canvas.width,(e.clientX-r.left)*canvas.width/r.width)),Math.max(0,Math.min(canvas.height,(e.clientY-r.top)*canvas.height/r.height))];
}
canvas.onpointerdown=e=>{if(reference){anchor=point(e);canvas.setPointerCapture(e.pointerId);}};
canvas.onpointermove=e=>{
  if(!anchor)return;
  const [x,y]=point(e);selection=[Math.min(anchor[0],x),Math.min(anchor[1],y),Math.abs(anchor[0]-x),Math.abs(anchor[1]-y)];draw();
};
canvas.onpointerup=canvas.onpointercancel=()=>{anchor=null;};
$('ref').onchange=async e=>{
  const file=e.target.files[0];if(!file)return;
  const version=++loadVersion;
  try {
    const bitmap=await createImageBitmap(file);
    if(version!==loadVersion){bitmap.close();return;}
    reference?.close(); reference=bitmap;
    const scale=Math.min(1,720/reference.width,520/reference.height);
    canvas.width=Math.max(1,Math.round(reference.width*scale));canvas.height=Math.max(1,Math.round(reference.height*scale));
    selection=[0,0,canvas.width,canvas.height];draw();report('Selecione a região que deverá preencher a peça.');
  }catch{report('Não foi possível abrir a imagem.');}
};
$('apply').onclick=async ()=>{
  const part=$('part').value;
  $('apply').disabled=true;
  try{
    if(!reference || !selection || selection[2]<1 || selection[3]<1)throw Error('Selecione uma região da imagem.');
    const [x,y,w,h]=selection, sx=reference.width/canvas.width, sy=reference.height/canvas.height;
    const crop=document.createElement('canvas');crop.width=Math.max(1,Math.round(w*sx));crop.height=Math.max(1,Math.round(h*sy));
    crop.getContext('2d').drawImage(reference,x*sx,y*sy,w*sx,h*sy,0,0,crop.width,crop.height);
    const art=analyse(crop);art.mode=$('mode').value;
    if(art.mode==='photo'){art.url=crop.toDataURL();if(!art.url.startsWith('data:image/png'))throw Error('Recorte excede a capacidade do navegador.');}
    if(art.mode==='trace'){
      const tracer=createVTracer();
      try {
        const svg=await tracer.convert(crop,{preset:'poster'});
        const root=new DOMParser().parseFromString(svg,'image/svg+xml').documentElement;
        if(root.localName!=='svg' || !root.querySelector('path')) throw Error('Nenhuma curva encontrada no recorte.');
        art.w=Number(root.getAttribute('width')) || crop.width;
        art.h=Number(root.getAttribute('height')) || crop.height;
        art.vector=root.innerHTML;
      } finally {tracer.terminate();}
    }
    designs.set(part,art); refresh();report('Prévia atualizada.');
  }catch(err){report(err.message);}finally{$('apply').disabled=false;}
};
function svgBlob(piece, player){
  let svg=render(piece,designs.get(piece.part));
  if(player && piece.part==='costas'){
    const doc=new DOMParser().parseFromString(svg,'image/svg+xml');
    const group=doc.querySelector('g[clip-path]');
    const [x,y,w,h]=piece.box;
    for(const [value,offset,size] of [[player.name,.23,.065],[player.number,.51,.21]]){
      if(!value)continue;
      const label=doc.createElementNS('http://www.w3.org/2000/svg','text');
      for(const [k,v] of Object.entries({x:x+w/2,y:y+h*offset,'font-size':Math.min(w*size,w*1.25/value.length),'text-anchor':'middle','font-family':'sans-serif','font-weight':'bold',fill:'white',stroke:'black','stroke-width':w*.002,'paint-order':'stroke'}))label.setAttribute(k,String(v));
      label.textContent=value;group.append(label);
    }
    svg=new XMLSerializer().serializeToString(doc);
  }
  return new Blob([svg],{type:'image/svg+xml'});
}
$('suggest').onclick=async()=>{
  if(!reference)return report('Carregue a imagem do cliente.');
  const current=loadVersion,preview=document.createElement('canvas');
  preview.width=canvas.width;preview.height=canvas.height;preview.getContext('2d').drawImage(reference,0,0,preview.width,preview.height);
  $('suggest').disabled=true;
  try{
    const res=await fetch('/api/estudio/analisar',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({image:preview.toDataURL('image/jpeg',.75)})});
    const data=await res.json();if(!res.ok)throw Error(data.error);
    if(loadVersion===current){const [l,t,r,b]=data.box;selection=[l*canvas.width,t*canvas.height,(r-l)*canvas.width,(b-t)*canvas.height];draw();report('Confira o recorte sugerido antes de aplicar.');}
  }catch(err){report(err.message);}finally{$('suggest').disabled=false;}
};
function refresh(){
  for(const url of previewUrls)URL.revokeObjectURL(url);
  previewUrls=[];$('list').replaceChildren();$('assigned').textContent='Arte aplicada: '+([...designs.keys()].join(', ')||'nenhuma');
  for(const [key,piece] of templates){
    const li=document.createElement('li');
    if(designs.has(piece.part)){
      const img=document.createElement('img');img.alt='Prévia '+key;
      img.src=URL.createObjectURL(svgBlob(piece));previewUrls.push(img.src);li.append(img);
    }
    li.append(document.createTextNode(key+' · '+piece.width+' × '+piece.height+' mm '));
    const remove=document.createElement('button');remove.textContent='Remover';remove.onclick=()=>{templates.delete(key);refresh();};li.append(remove);$('list').append(li);
  }
}
$('files').onchange=async e=>{
  const errors=[];
  for(const file of Array.from(e.target.files)){
    try{const piece=await readTemplate(file);templates.set(piece.size+'/'+piece.part,piece);}
    catch(err){errors.push(file.name+' — '+err.message);}
  }
  e.target.value='';refresh();report(errors.join(' ')||'Moldes carregados.');
};
async function png(svg,w,h,dpi){
  const url=URL.createObjectURL(svg), image=new Image(), surface=document.createElement('canvas');
  try{
    image.src=url;await image.decode();
    surface.width=w;surface.height=h;
    surface.getContext('2d').drawImage(image,0,0,w,h);
    const blob=await new Promise(resolve=>surface.toBlob(resolve,'image/png'));
    if(!blob)throw Error('O navegador não conseguiu gerar este PNG. Reduza o DPI.');
    return withDensity(new Uint8Array(await blob.arrayBuffer()),dpi);
  }finally{URL.revokeObjectURL(url);surface.width=surface.height=1;}
}
$('download').onclick=async ()=>{
  const fields=[...document.querySelectorAll('fieldset')];fields.forEach(f=>f.disabled=true);
  try{
    const sizes=new Set([...templates.values()].map(p=>p.size));
    if(!sizes.size)throw Error('Carregue os moldes da confecção.');
    for(const size of sizes)for(const part of parts){
      if(!templates.has(size+'/'+part))throw Error('Falta o molde '+size+'/'+part+'.');
      if(!designs.has(part))throw Error('Aplique uma arte para '+part+'.');
    }
    const players=$('players').value.split(/\r?\n/).filter(row=>row.trim()).map((row,index)=>{
      const fields=row.split(';').map(value=>value.trim());
      const [size,name,number='']=fields;
      if(fields.length>3 || !sizes.has(size?.toUpperCase()) || !(name||number))throw Error('Confira o tamanho e o nome ou número na linha '+(index+1)+'.');
      return {size:size.toUpperCase(),name,number,index:index+1};
    });
    const entries=[], manifest=[], dpi=Number($('dpi').value);
    for(const [key,piece] of templates){
      report('Gerando '+key+'…');
      const w=Math.max(1,Math.round(piece.width*dpi/25.4)),h=Math.max(1,Math.round(piece.height*dpi/25.4));
      if(w*h>90000000 || Math.max(w,h)>32767)throw Error('Peça muito grande para este navegador. Reduza a resolução.');
      const personalized=piece.part==='costas'?players.filter(p=>p.size===piece.size):[];
      for(const player of personalized.length?personalized:[null]){
      const fileKey=player?key+'-'+player.index+'-'+(player.name||player.number).replace(/[^\p{L}\p{N}_-]/gu,'_'):key;
      const svg=svgBlob(piece,player);entries.push([fileKey+'.svg',svg],[fileKey+'.png',await png(svg,w,h,dpi)]);
      manifest.push({arquivo:fileKey+'.png',largura_mm:piece.width,altura_mm:piece.height,largura_px:w,altura_px:h,dpi});
      }
    }
    entries.push(['medidas.json',new Blob([JSON.stringify({pedido:order,pecas:manifest},null,2)])]);
    const url=URL.createObjectURL(await zip(entries)), a=document.createElement('a');
    a.href=url;a.download='sublimacao'+(order?'-'+order.replace(/[^a-z0-9_-]/gi,'_'):'')+'.zip';a.click();
    setTimeout(()=>URL.revokeObjectURL(url),60000);report('ZIP gerado com '+manifest.length+' peças.');
  }catch(err){report(err.message);}finally{fields.forEach(f=>f.disabled=false);}
};

if(order){
  const endpoint='/api/estudio/'+encodeURIComponent(order);
  const fields=[...document.querySelectorAll('fieldset')];
  fields.forEach(f=>f.disabled=true);
  try{
    const response=await fetch(endpoint);
    const saved=await response.json();
    if(!response.ok)throw Error(saved.error);
    $('players').value=(saved.players||[]).map(p=>[p.size||'',p.name||'',p.number||''].join(';')).join('\n');
    if(saved.project){
      if(saved.project.reference?.startsWith('data:image/png;base64,')){
        const image=new Image();image.src=saved.project.reference;await image.decode();reference=await createImageBitmap(image);
        const scale=Math.min(1,720/reference.width,520/reference.height);canvas.width=Math.max(1,Math.round(reference.width*scale));canvas.height=Math.max(1,Math.round(reference.height*scale));
        selection=saved.project.selection||[0,0,canvas.width,canvas.height];draw();
      }
      $('players').value=saved.project.players??$('players').value;
      for(const [key,value] of saved.project.templates)templates.set(key,value);
      for(const [key,value] of saved.project.designs)designs.set(key,value);
      $('dpi').value=saved.project.dpi||'300';refresh();
      report('Última versão do pedido carregada.');
    }
    $('save').hidden=false;
  }catch(err){report(err.message || 'Não foi possível carregar a versão.');}
  finally{fields.forEach(f=>f.disabled=false);}
  $('save').onclick=async()=>{
    $('save').disabled=true;
    try{
      let source=null;
      if(reference){const original=document.createElement('canvas');original.width=reference.width;original.height=reference.height;original.getContext('2d').drawImage(reference,0,0);source=original.toDataURL('image/png');}
      const body=JSON.stringify({version:1,reference:source,selection,players:$('players').value,templates:[...templates],designs:[...designs],dpi:$('dpi').value});
      const response=await fetch(endpoint,{method:'POST',headers:{'Content-Type':'application/json'},body});
      if(!response.ok)throw Error((await response.json()).error);
      report('Versão salva no pedido.');
    }catch(err){report(err.message);}finally{$('save').disabled=false;}
  };
}
