import { NextResponse } from 'next/server'
import { createClient } from '@/lib/supabase/server'
import { callNvidia } from '@/lib/nvidia'

export async function POST(request: Request) {
  const db = await createClient()
  const { data: { user } } = await db.auth.getUser()
  if (!user) return NextResponse.json({error:'Entre na sua conta.'},{status:401})
  const {data: profile} = await db.from('profiles').select('role,status').eq('id',user.id).single()
  if (profile?.status!=='approved' || !['admin','designer'].includes(profile.role))
    return NextResponse.json({error:'Acesso restrito à equipe aprovada.'},{status:403})
  if (!process.env.NVIDIA_API_KEY) return NextResponse.json({error:'A análise NVIDIA ainda não foi configurada. Você pode selecionar a região na imagem.'},{status:503})
  const body = await request.json().catch(()=>null)
  if(typeof body?.image!=='string' || body.image.length>500000 || !/^data:image\/jpeg;base64,[A-Za-z0-9+/=]+$/.test(body.image))
    return NextResponse.json({error:'Envie uma prévia JPEG menor.'},{status:400})
  try {
    const answer=await callNvidia([{role:'user',content:[
      {type:'text',text:'Locate a flat usable garment print region in this reference. Return only JSON {"box":[left,top,right,bottom]} with coordinates normalized 0 to 1, or {"box":null} when uncertain. Exclude background.'},
      {type:'image_url',image_url:{url:body.image}}
    ]}],180)
    const box=JSON.parse(answer.replace(/^```(?:json)?\s*|\s*```$/g,'')).box
    if(!Array.isArray(box)||box.length!==4||!box.every(n=>Number.isFinite(n)&&n>=0&&n<=1)||box[0]>=box[2]||box[1]>=box[3])
      return NextResponse.json({error:'Seleção inconclusiva. Marque a região manualmente.'},{status:422})
    return NextResponse.json({box})
  }catch{return NextResponse.json({error:'Análise indisponível. A seleção manual continua disponível.'},{status:503})}
}
