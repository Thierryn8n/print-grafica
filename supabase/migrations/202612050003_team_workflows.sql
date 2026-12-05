alter table invite_codes add column max_uses integer default 1 check(max_uses is null or max_uses>0),
 add column uses integer not null default 0;
create or replace function private.invite_valid(code_input text) returns boolean stable language sql security definer set search_path='' as
$$select exists(select 1 from public.invite_codes where code=upper(trim(code_input)) and is_active and (max_uses is null or uses<max_uses) and (expires_at is null or expires_at>now()))$$;
create or replace function private.claim_invite(p_code text,p_user_id uuid,p_full_name text,p_phone text) returns boolean language plpgsql security definer set search_path='' as $$
declare invitation public.invite_codes;
begin
 if p_user_id is null or (auth.role() is distinct from 'service_role' and auth.uid() is distinct from p_user_id) then raise exception 'Acesso recusado';end if;
 update public.invite_codes set used_at=now(),used_by=p_user_id,uses=uses+1,is_active=(max_uses is null or uses+1<max_uses)
 where code=upper(trim(p_code)) and is_active and (max_uses is null or uses<max_uses) and (expires_at is null or expires_at>now()) and role in ('designer','colaborador')
 returning * into strict invitation;
 update public.profiles set role=invitation.role,status='approved',designer_level=invitation.designer_level,company_id=invitation.company_id,
 full_name=coalesce(p_full_name,full_name),phone=coalesce(p_phone,phone) where id=p_user_id and status='pending';
 if not found then raise exception 'Perfil pendente necessário';end if;
 return true;
end $$;
create function public.redeem_invite_code(p_code text,p_user_id uuid,p_full_name text,p_phone text,p_cpf text)
 returns boolean language plpgsql security invoker set search_path='' as $$
begin
 perform private.claim_invite(p_code,p_user_id,p_full_name,p_phone);
 update public.profiles set cpf=p_cpf where id=p_user_id and role='colaborador';
 if not found then raise exception 'Convite de colaborador necessário'; end if;
 return true;
end $$;
revoke all on function public.redeem_invite_code(text,uuid,text,text,text) from public,anon,authenticated;
grant execute on function public.redeem_invite_code(text,uuid,text,text,text) to service_role;
create policy participant_chat on conversations for select to authenticated using(private.staff_role() is not null and auth.uid()=any(participant_ids));
create policy participant_new_chat on conversations for insert to authenticated with check(private.staff_role() is not null and auth.uid()=any(participant_ids) and (order_id is null or exists(select 1 from orders o where o.id=order_id)));
create policy participant_messages on messages for select to authenticated using(exists(select 1 from conversations c where c.id=conversation_id and auth.uid()=any(c.participant_ids)));
create policy participant_send on messages for insert to authenticated with check(sender_id=auth.uid() and exists(select 1 from conversations c where c.id=conversation_id and auth.uid()=any(c.participant_ids)));
create policy assigned_calendar on calendar_events for select to authenticated using(private.staff_role() is not null and (user_id=auth.uid() or created_by=auth.uid() or exists(select 1 from orders o where o.id=order_id)));
create policy own_reminders on reminders for select to authenticated using(exists(select 1 from calendar_events e where e.id=event_id));
create policy assigned_color_analysis on customer_color_analyses for all to authenticated using(exists(select 1 from orders o where o.id=order_id)) with check(exists(select 1 from orders o where o.id=order_id));
create policy assigned_detected_colors on detected_image_colors for all to authenticated using(exists(select 1 from customer_color_analyses a where a.id=analysis_id)) with check(exists(select 1 from customer_color_analyses a where a.id=analysis_id));
create policy assigned_color_matches on color_recommendations for all to authenticated using(exists(select 1 from customer_color_analyses a where a.id=analysis_id)) with check(exists(select 1 from customer_color_analyses a where a.id=analysis_id));
create policy designer_samples on sublimated_color_samples for select to authenticated using(private.staff_role()='designer');
create function private.touch_update() returns trigger language plpgsql set search_path='' as $$begin new.updated_at=now();return new;end$$;
revoke all on function private.touch_update() from public;
create trigger orders_updated before update on orders for each row execute function private.touch_update();
create trigger tasks_updated before update on order_tasks for each row execute function private.touch_update();
