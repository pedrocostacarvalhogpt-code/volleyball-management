create table public.training_weekly_schedule_participants (
 schedule_id uuid not null references public.training_weekly_schedules(id) on delete cascade,
 user_id uuid not null,
 primary key(schedule_id,user_id)
);
alter table public.training_weekly_schedule_participants enable row level security;
revoke all on public.training_weekly_schedule_participants from public, anon, authenticated;
create function public.set_weekly_training_participants(p_schedule_id uuid,p_participants uuid[]) returns void
language plpgsql security definer set search_path='' as $$
declare v_team uuid;
begin
 select w.team_id into v_team from public.training_weekly_schedules w join public.teams t on t.id=w.team_id
 where w.id=p_schedule_id and exists(select 1 from public.team_memberships m join public.club_memberships c on c.user_id=m.user_id and c.club_id=t.club_id where m.team_id=t.id and m.user_id=auth.uid() and m.role='coach') for update of w;
 if not found then raise exception 'Sem autorização' using errcode='42501'; end if;
 if p_participants is null or exists(select 1 from unnest(p_participants) u(id) where not exists(select 1 from public.teams t join public.team_memberships m on m.team_id=t.id join public.club_memberships c on c.club_id=t.club_id and c.user_id=m.user_id where t.id=v_team and m.user_id=u.id and m.role='athlete')) then
 raise exception 'Participante inválido' using errcode='22023'; end if;
 delete from public.training_weekly_schedule_participants where schedule_id=p_schedule_id;
 insert into public.training_weekly_schedule_participants(schedule_id,user_id) select distinct p_schedule_id,u.id from unnest(p_participants) u(id);
end; $$;
revoke all on function public.set_weekly_training_participants(uuid,uuid[]) from public,anon;
grant execute on function public.set_weekly_training_participants(uuid,uuid[]) to authenticated;
