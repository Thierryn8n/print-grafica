alter table profiles add column cpf text unique, add column work_schedule_id uuid references work_schedules;
alter table order_links add column expires_at timestamptz;
alter table time_adjustments add column reviewed_by uuid references profiles, add column reviewed_at timestamptz;
alter table system_settings alter column key drop not null, add column company_id uuid unique references companies,
 add column agent_enabled boolean default false, add column agent_instructions text, add column agent_name text, add column agent_tone text;
create index orders_designer_id_idx on orders(designer_id);
create index order_tasks_order_id_idx on order_tasks(order_id);
create policy staff_punch_read on time_entries for select to authenticated using(profile_id=auth.uid() and private.staff_role() is not null);
create policy staff_punch_insert on time_entries for insert to authenticated with check(profile_id=auth.uid() and private.staff_role() is not null);
create policy staff_adjust_read on time_adjustments for select to authenticated using(profile_id=auth.uid() and private.staff_role() is not null);
create policy staff_adjust_insert on time_adjustments for insert to authenticated with check(profile_id=auth.uid() and private.staff_role() is not null and status='pendente' and reviewed_by is null);
create policy studio_orphan_cleanup on storage.objects for delete to authenticated using(bucket_id='studio-projects' and owner_id=auth.uid()::text and not exists(select 1 from studio_revisions r where r.object_path=name));
create function private.invite_valid(code_input text) returns boolean stable language sql security definer set search_path='' as
$$select exists(select 1 from public.invite_codes where code=upper(trim(code_input)) and is_active and used_at is null and (expires_at is null or expires_at>now()))$$;
create function public.validate_invite_code(p_code text) returns boolean language sql security invoker set search_path='' as $$select private.invite_valid(p_code)$$;
create function private.claim_invite(p_code text,p_user_id uuid,p_full_name text,p_phone text) returns boolean language plpgsql security definer set search_path='' as $$
declare invitation public.invite_codes;
begin
 if p_user_id is null or (auth.role() is distinct from 'service_role' and auth.uid() is distinct from p_user_id) then raise exception 'Acesso recusado';end if;
 update public.invite_codes set used_at=now(),used_by=p_user_id,is_active=false where code=upper(trim(p_code)) and used_at is null and is_active and (expires_at is null or expires_at>now()) and role in ('designer','colaborador') returning * into strict invitation;
 update public.profiles set role=invitation.role,status='approved',designer_level=invitation.designer_level,company_id=invitation.company_id,
 full_name=coalesce(p_full_name,full_name),phone=coalesce(p_phone,phone) where id=p_user_id and status='pending';
 if not found then raise exception 'Perfil pendente necessário';end if;
 return true;
end $$;
create function public.redeem_invite_code(p_code text,p_user_id uuid,p_full_name text default null,p_phone text default null) returns boolean language sql set search_path='' as $$select private.claim_invite(p_code,p_user_id,p_full_name,p_phone)$$;
create function private.tracking(p_token text) returns jsonb stable language sql security invoker set search_path='' as $$
 select to_jsonb(v) from (select o.order_number,o.status,o.client_name,coalesce(o.title,o.team_name) title,o.quantity,o.priority,o.product_type,o.total_value,o.down_payment_percent,o.paid_value,o.payment_status,o.deadline due_date,o.created_at,o.updated_at,c.name company_name,c.logo_url company_logo_url,c.phone company_phone from public.orders o left join public.companies c on c.id=o.company_id where o.tracking_token=p_token) v $$;
create function public.get_order_tracking(p_token text) returns jsonb language sql stable set search_path='' as $$select private.tracking(p_token)$$;
create function private.link_info(p_token text) returns jsonb stable language sql security invoker set search_path='' as $$
 select to_jsonb(v) from (select l.token,l.status,l.company_id,c.name company_name,l.client_name,l.client_phone,l.note,l.expires_at,o.tracking_token order_tracking_token from public.order_links l left join public.companies c on c.id=l.company_id left join public.orders o on o.id=l.order_id where l.token=p_token and (l.expires_at is null or l.expires_at>now())) v $$;
create function public.get_order_link(p_token text) returns jsonb language sql stable set search_path='' as $$select private.link_info(p_token)$$;
create function private.catalog(p_company_id uuid) returns jsonb stable language sql security invoker set search_path='' as $$
 select jsonb_build_object('fabrics',coalesce((select jsonb_agg(to_jsonb(r)) from (select id,name,description,image_url,base_price_complete,base_price_shirt_only from public.fabrics where is_active order by sort_order)r),'[]'::jsonb),
 'shirt_types',coalesce((select jsonb_agg(to_jsonb(r)) from (select id,name,description,image_url,additional_price from public.shirt_types where is_active order by sort_order)r),'[]'::jsonb),
 'short_types',coalesce((select jsonb_agg(to_jsonb(r)) from (select id,name,description,image_url,additional_price from public.short_types where is_active order by sort_order)r),'[]'::jsonb),
 'logo_offer',jsonb_build_object('enabled',logo_offer_enabled,'discount',logo_offer_discount,'min_pieces',logo_offer_min_pieces,'title',logo_offer_title,'description',logo_offer_description)) from public.company_settings where company_id=p_company_id $$;
create function public.get_public_catalog(p_company_id uuid) returns jsonb language sql stable set search_path='' as $$select private.catalog(p_company_id)$$;
create function public.get_agent_catalog(p_company_id uuid) returns jsonb language sql stable set search_path='' as $$select private.catalog(p_company_id)$$;
create function public.get_costura_queue() returns setof public.orders language sql stable security invoker set search_path='' as $$select * from public.orders where sent_to_costura_at is not null and status not in ('entregue','finalizado') order by sent_to_costura_at$$;
create function public.get_daily_worked_hours(p_profile_id uuid,p_start date,p_end date) returns table(dia date,primeiro_ponto timestamptz,ultimo_ponto timestamptz,total_batidas bigint,segundos_trabalhados numeric) language sql stable security invoker set search_path='' as $$
 with punches as (select punched_at,punch_type,(punched_at at time zone 'America/Fortaleza')::date work_date,
 lead(punched_at) over w next_at,lead(punch_type) over w next_type from public.time_entries where profile_id=p_profile_id window w as (partition by (punched_at at time zone 'America/Fortaleza')::date order by punched_at,id))
 select work_date,min(punched_at),max(punched_at),count(*),sum(case when punch_type in ('entrada','volta_almoco','pausa_fim') and next_type in ('saida','saida_almoco','pausa_inicio') then extract(epoch from next_at-punched_at) else 0 end)
 from punches where work_date between p_start and p_end group by work_date order by work_date $$;
grant usage on schema private to service_role;
revoke execute on all functions in schema private from public;
grant execute on function private.invite_valid(text),private.claim_invite(text,uuid,text,text),private.tracking(text),private.link_info(text),private.catalog(uuid) to authenticated,service_role;
revoke execute on function public.validate_invite_code(text),public.redeem_invite_code(text,uuid,text,text),public.get_order_tracking(text),public.get_order_link(text),public.get_public_catalog(uuid),public.get_agent_catalog(uuid),public.get_costura_queue(),public.get_daily_worked_hours(uuid,date,date) from public,anon;
grant execute on function public.validate_invite_code(text),public.redeem_invite_code(text,uuid,text,text),public.get_order_tracking(text),public.get_order_link(text),public.get_public_catalog(uuid),public.get_costura_queue(),public.get_daily_worked_hours(uuid,date,date) to authenticated,service_role;
grant execute on function public.get_agent_catalog(uuid) to service_role;
