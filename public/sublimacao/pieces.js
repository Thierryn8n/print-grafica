import {buildPaint} from './clopro/patterns.js';
export const parts = ['frente','costas','manga-esquerda','manga-direita','gola'];
function mm(value) {
  const match=/^(\d*\.?\d+)\s*(mm|cm)$/.exec(value?.trim() || '');
  return match ? Number(match[1])*(match[2]==='cm'?10:1) : NaN;
}
export async function readTemplate(file) {
  const match=/^([\p{L}\d][\p{L}\d _-]{0,39}?)__(.+)\.svg$/iu.exec(file.name);
  if (!match || !parts.includes(match[2].toLowerCase())) throw Error('Use TAMANHO__peca.svg com um dos cinco nomes indicados.');
  const root=new DOMParser().parseFromString(await file.text(),'image/svg+xml').documentElement;
  const width=mm(root.getAttribute('width')), height=mm(root.getAttribute('height'));
  const box=(root.getAttribute('viewBox') || '').trim().split(/[ ,\s]+/).map(Number);
  if(root.localName!=='svg' || !(width>0 && height>0) || box.length!==4 || !box.every(Number.isFinite) || !(box[2]>0 && box[3]>0)) throw Error('Informe width e height físicos e viewBox válido.');
  if(Math.abs((width/height)/(box[2]/box[3])-1)>.002) throw Error('Proporção do viewBox difere da medida física.');
  const nodes=[...root.querySelectorAll('*')].filter(el=>!el.closest('metadata'));
  const paths=nodes.filter(el=>el.localName==='path');
  if(paths.length!==1 || nodes.some(el=>!['g','path','title','desc'].includes(el.localName) || el.hasAttribute('transform') || el.hasAttribute('clip-path') || el.hasAttribute('mask')) || root.hasAttribute('transform')) throw Error('Exporte um único path fechado, com transformações aplicadas.');
  const d=paths[0].getAttribute('d')?.trim();
  if(!d || !/^[Mm]/.test(d) || !/[zZ]$/.test(d) || /[^MmZzLlHhVvCcSsQqTtAaEe0-9.,+\s-]/.test(d)) throw Error('O contorno deve ser um path fechado.');
  return {size:match[1].trim().toUpperCase(),part:match[2].toLowerCase(),width,height,box,d};
}
export function analyse(canvas) {
  const reduced=document.createElement('canvas');
  const scale=Math.min(1,200/Math.max(canvas.width,canvas.height));
  reduced.width=Math.max(1,Math.round(canvas.width*scale)); reduced.height=Math.max(1,Math.round(canvas.height*scale));
  const ctx=reduced.getContext('2d'); ctx.drawImage(canvas,0,0,reduced.width,reduced.height);
  const data=ctx.getImageData(0,0,reduced.width,reduced.height).data;
  const counts=new Map(), paths=new Map();
  for(let y=0;y<reduced.height;y++){
    let previous=null, start=0;
    for(let x=0;x<=reduced.width;x++){
      const index=4*(y*reduced.width+x);
      let color=null;
      if(x<reduced.width && data[index+3]>=128) {
        color='#'+Array.from(data.subarray(index,index+3),v=>(Math.round(v/51)*51).toString(16).padStart(2,'0')).join('');
        counts.set(color,(counts.get(color)||0)+1);
      }
      if(color!==previous){
        if(previous) paths.get(previous).push('M'+start+' '+y+'h'+(x-start)+'v1H'+start+'z');
        if(color && !paths.has(color)) paths.set(color,[]);
        previous=color; start=x;
      }
    }
  }
  if(!counts.size) throw Error('O recorte está transparente.');
  return {colors:[...counts.keys()].sort((a,b)=>counts.get(b)-counts.get(a)),vector:[...paths].map(([c,runs])=>'<path fill="'+c+'" d="'+runs.join('')+'"/>').join(''),w:reduced.width,h:reduced.height};
}
export function render(piece,art) {
  const [x,y,w,h]=piece.box;
  const rect=' x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'"';
  let graphic,defs='';
  if(art.mode==='photo') graphic='<image'+rect+' preserveAspectRatio="xMidYMid slice" href="'+art.url+'"/>';
  else if(art.mode==='trace') graphic='<svg'+rect+' viewBox="0 0 '+art.w+' '+art.h+'" preserveAspectRatio="xMidYMid slice">'+art.vector+'</svg>';
  else {
    const paint=buildPaint('estampa',{style:art.mode,colors:art.colors});
    defs=paint.defs; graphic='<rect'+rect+' fill="'+paint.fill+'"/>';
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" width="'+piece.width+'mm" height="'+piece.height+'mm" viewBox="'+piece.box.join(' ')+'"><defs>'+defs+'<clipPath id="molde"><path clip-rule="evenodd" d="'+piece.d+'"/></clipPath></defs><g clip-path="url(#molde)">'+graphic+'</g></svg>';
}
