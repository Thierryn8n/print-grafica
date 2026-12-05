// Stored ZIP entries: PNG is already compressed. Also used to stamp PNG pHYs.
const table = Uint32Array.from({length:256}, (_, i) => {
  for (let bit=0; bit<8; bit++) i = i & 1 ? (i >>> 1) ^ 0xedb88320 : i >>> 1;
  return i >>> 0;
});
function crc(bytes) {
  let value = 0xffffffff;
  for (const byte of bytes) value = table[(value ^ byte) & 255] ^ (value >>> 8);
  return (value ^ 0xffffffff) >>> 0;
}
export function withDensity(bytes, dpi) {
  const chunk = new Uint8Array(21), view = new DataView(chunk.buffer);
  view.setUint32(0,9); chunk.set([112,72,89,115],4);
  const ppm = Math.round(dpi/0.0254);
  view.setUint32(8,ppm); view.setUint32(12,ppm); chunk[16]=1;
  view.setUint32(17,crc(chunk.subarray(4,17)));
  const parts = [bytes.slice(0,33),chunk];
  const src = new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength);
  for (let pos=33; pos<bytes.length;) {
    const end = pos+12+src.getUint32(pos);
    if (src.getUint32(pos+4)!==0x70485973) parts.push(bytes.subarray(pos,end));
    pos=end;
  }
  return new Blob(parts,{type:'image/png'});
}
export async function zip(entries) {
  const local=[], directory=[];
  let offset=0, directorySize=0;
  if (entries.length>=65535) throw Error('Divida a grade em lotes menores.');
  for (const [name,blob] of entries) {
    const filename=new TextEncoder().encode(name);
    const checksum=crc(new Uint8Array(await blob.arrayBuffer()));
    const header=new Uint8Array(30+filename.length), h=new DataView(header.buffer);
    h.setUint32(0,0x04034b50,true); h.setUint16(4,20,true); h.setUint16(6,0x800,true);
    h.setUint32(14,checksum,true); h.setUint32(18,blob.size,true); h.setUint32(22,blob.size,true);
    h.setUint16(26,filename.length,true); header.set(filename,30);
    const central=new Uint8Array(46+filename.length), c=new DataView(central.buffer);
    c.setUint32(0,0x02014b50,true); c.setUint16(4,20,true); central.set(header.subarray(4,28),6);
    c.setUint32(42,offset,true); central.set(filename,46);
    directory.push(central); directorySize+=central.length;
    local.push(header,blob); offset+=header.length+blob.size;
    if (offset+directorySize+22>=0xffffffff) throw Error('ZIP excede 4 GB. Divida a grade.');
  }
  const end=new Uint8Array(22), e=new DataView(end.buffer);
  e.setUint32(0,0x06054b50,true); e.setUint16(8,entries.length,true); e.setUint16(10,entries.length,true);
  e.setUint32(12,directorySize,true); e.setUint32(16,offset,true);
  return new Blob([...local,...directory,end],{type:'application/zip'});
}
