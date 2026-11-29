create function public.create_training_from_weekly_schedule(p_schedule_id uuid, p_date date, p_title text, p_participants uuid[])
returns uuid language plpgsql security definer set search_path = '' as $$
declare s public.training_weekly_schedules%rowtype; v_start timestamptz; v_end timestamptz;
begin
 select w.* into s from public.training_weekly_schedules w
 join public.teams t on t.id=w.team_id
 where w.id=p_schedule_id and exists (
 select 1 from public.team_memberships m join public.club_memberships c on c.user_id=m.user_id and c.club_id=t.club_id
 where m.team_id=w.team_id and m.user_id=auth.uid() and m.role='coach'
 ) for update of w;
 if not found then raise exception 'Sem autorização' using errcode='42501'; end if;
 if not s.active or p_date is null or extract(isodow from p_date)<>s.weekday then
 raise exception 'Data ou horário inválido' using errcode='22023'; end if;
 v_start := (p_date+s.starts_at) at time zone 'Europe/Lisbon';
 v_end := (p_date+s.ends_at) at time zone 'Europe/Lisbon';
 if exists (select 1 from public.training_sessions x where x.team_id=s.team_id and x.starts_at=v_start) then
 raise exception 'Já existe treino neste horário' using errcode='23505'; end if;
 return public.create_training_session(s.team_id,p_title,v_start,v_end,s.location,p_participants);
end;
$$;
revoke all on function public.create_training_from_weekly_schedule(uuid,date,text,uuid[]) from public, anon;
grant execute on function public.create_training_from_weekly_schedule(uuid,date,text,uuid[]) to authenticated;
