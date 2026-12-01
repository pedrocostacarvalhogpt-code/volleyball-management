create function public.get_weekly_training_participants(p_schedule_id uuid)
returns uuid[]
language plpgsql stable security definer set search_path = ''
as $$
declare v_team uuid;
begin
 select w.team_id into v_team
 from public.training_weekly_schedules w join public.teams t on t.id=w.team_id
 where w.id=p_schedule_id and exists (
 select 1 from public.team_memberships m join public.club_memberships c on c.user_id=m.user_id and c.club_id=t.club_id
 where m.team_id=t.id and m.user_id=auth.uid() and m.role='coach');
 if not found then raise exception 'Sem autorização' using errcode='42501'; end if;
 return array(select p.user_id from public.training_weekly_schedule_participants p
 where p.schedule_id=p_schedule_id and exists (
 select 1 from public.teams t join public.team_memberships m on m.team_id=t.id
 join public.club_memberships c on c.club_id=t.club_id and c.user_id=m.user_id
 where t.id=v_team and m.user_id=p.user_id and m.role='athlete')
 order by p.user_id);
end;
$$;
revoke all on function public.get_weekly_training_participants(uuid) from public, anon;
grant execute on function public.get_weekly_training_participants(uuid) to authenticated;
