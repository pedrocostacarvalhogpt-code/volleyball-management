create table public.training_weekly_schedules (
 id uuid primary key default gen_random_uuid(),
 team_id uuid not null references public.teams(id) on delete restrict,
 weekday smallint not null check (weekday between 1 and 7),
 starts_at time not null,
 ends_at time not null,
 location text,
 active boolean not null default true,
 constraint training_weekly_valid_hours check (ends_at > starts_at),
 constraint training_weekly_unique_slot unique (team_id, weekday, starts_at)
);
alter table public.training_weekly_schedules enable row level security;
revoke all on public.training_weekly_schedules from public, anon, authenticated;
grant select, insert, update on public.training_weekly_schedules to authenticated;
create policy weekly_coach_access on public.training_weekly_schedules for all to authenticated
using (exists (select 1 from public.team_memberships m join public.teams t on t.id=m.team_id join public.club_memberships c on c.club_id=t.club_id and c.user_id=m.user_id where m.team_id=training_weekly_schedules.team_id and m.user_id=(select auth.uid()) and m.role='coach'))
with check (exists (select 1 from public.team_memberships m join public.teams t on t.id=m.team_id join public.club_memberships c on c.club_id=t.club_id and c.user_id=m.user_id where m.team_id=training_weekly_schedules.team_id and m.user_id=(select auth.uid()) and m.role='coach'));
