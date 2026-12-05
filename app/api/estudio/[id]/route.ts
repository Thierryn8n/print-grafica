import { createClient } from '@/lib/supabase/server'
import { NextResponse } from 'next/server'

type Context = { params: Promise<{ id: string }> }
async function access(context: Context) {
  const { id } = await context.params
  const db = await createClient()
  const { data: { user } } = await db.auth.getUser()
  if (!user) return { denied: NextResponse.json({ error: 'Entre na sua conta.' }, { status: 401 }) }
  const { data: order } = await db.from('orders').select('id, metadata').eq('id', id).maybeSingle()
  if (!order) return { denied: NextResponse.json({ error: 'Pedido indisponível.' }, { status: 404 }) }
  return { db, order }
}
export async function GET(_: Request, context: Context) {
  const accessResult = await access(context)
  if (accessResult.denied) return accessResult.denied
  const { db, order } = accessResult
  const { data, error } = await db.from('studio_revisions').select('object_path')
    .eq('order_id', order.id).order('created_at', {ascending:false}).limit(1).maybeSingle()
  if (error) return NextResponse.json({error:'Falha ao ler versões.'},{status:500})
  const headers = {'Cache-Control':'private, no-store'}
  if (!data) return NextResponse.json({project:null, players:order.metadata?.players || []},{headers})
  const file = await db.storage.from('studio-projects').download(data.object_path)
  if (!file.data) return NextResponse.json({error:'Arquivo da versão indisponível.'},{status:503})
  return NextResponse.json({project:await file.data.json(),players:order.metadata?.players || []},{headers})
}
export async function POST(request: Request, context: Context) {
  const result = await access(context)
  if (result.denied) return result.denied
  const { db, order } = result
  const bytes = await request.blob()
  if (bytes.size>24*1024*1024) return NextResponse.json({error:'Projeto excede 24 MB.'},{status:413})
  let project
  try { project=JSON.parse(await bytes.text()) } catch { return NextResponse.json({error:'JSON inválido.'},{status:400}) }
  if (project?.version!==1 || !Array.isArray(project.templates) || !Array.isArray(project.designs))
    return NextResponse.json({error:'Projeto inválido.'},{status:400})
  const path = order.id+'/'+crypto.randomUUID()+'.json'
  const file = await db.storage.from('studio-projects').upload(path,bytes,{contentType:'application/json'})
  if(file.error) return NextResponse.json({error:'Falha ao gravar o arquivo.'},{status:503})
  const revision = await db.from('studio_revisions').insert({order_id:order.id,object_path:path})
  if(revision.error) {
    await db.storage.from('studio-projects').remove([path])
    return NextResponse.json({error:'Falha ao registrar a versão.'},{status:503})
  }
  return NextResponse.json({saved:true},{status:201})
}
