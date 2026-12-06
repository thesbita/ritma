-- RITMA — esquema do banco (Supabase / Postgres)
-- Rode no SQL Editor do seu projeto. Antes, troque SEU-PROJETO e SUA_CHAVE_ANON_PUBLICA no agendamento do final.

-- RITMA: tabela de registros, um usuário só acessa os próprios dados
create table if not exists public.entries (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id text not null,
  type text not null default '',
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);
alter table public.entries enable row level security;
grant select, insert, update, delete on public.entries to authenticated;
revoke all on public.entries from anon;
drop policy if exists "entries_select_own" on public.entries;
drop policy if exists "entries_insert_own" on public.entries;
drop policy if exists "entries_update_own" on public.entries;
drop policy if exists "entries_delete_own" on public.entries;
create policy "entries_select_own" on public.entries for select to authenticated using (auth.uid() = user_id);
create policy "entries_insert_own" on public.entries for insert to authenticated with check (auth.uid() = user_id);
create policy "entries_update_own" on public.entries for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "entries_delete_own" on public.entries for delete to authenticated using (auth.uid() = user_id);
alter table public.entries replica identity full;
do $$ begin
  alter publication supabase_realtime add table public.entries;
exception when duplicate_object then null; end $$;

-- RITMA: notificações push
create table if not exists public.push_subs (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  endpoint text not null,
  sub jsonb not null,
  device text default '',
  created_at timestamptz not null default now(),
  primary key (user_id, endpoint)
);
create table if not exists public.push_queue (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id text not null,
  at timestamptz not null,
  body text not null,
  kind text default '',
  sent boolean not null default false,
  primary key (user_id, id)
);
create index if not exists push_queue_due on public.push_queue (sent, at);
alter table public.push_subs enable row level security;
alter table public.push_queue enable row level security;
grant select, insert, update, delete on public.push_subs, public.push_queue to authenticated;
revoke all on public.push_subs, public.push_queue from anon;
drop policy if exists "push_subs_own" on public.push_subs;
drop policy if exists "push_queue_own" on public.push_queue;
create policy "push_subs_own" on public.push_subs for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "push_queue_own" on public.push_queue for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create extension if not exists pg_cron;
create extension if not exists pg_net;
do $$ begin perform cron.unschedule('ritma-push'); exception when others then null; end $$;
select cron.schedule('ritma-push', '* * * * *', $cron$
  select net.http_post(
    url := 'https://SEU-PROJETO.supabase.co/functions/v1/ritma-push',
    headers := jsonb_build_object('Content-Type','application/json','Authorization','Bearer SUA_CHAVE_ANON_PUBLICA'),
    body := '{}'::jsonb
  );
$cron$);

-- chaves das notificações (geradas pela própria função ritma-push; só o service_role acessa)
create table if not exists public.push_config (k text primary key, v text not null);
alter table public.push_config enable row level security;
revoke all on public.push_config from anon, authenticated;
grant select, insert, update, delete on public.push_queue, public.push_subs, public.push_config to service_role;
