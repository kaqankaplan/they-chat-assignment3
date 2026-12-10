create table public.messages (
  id bigint generated always as identity primary key,
  text text not null check (char_length(btrim(text)) between 1 and 1000),
  sender_name text not null check (char_length(btrim(sender_name)) between 1 and 30),
  sender_id uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);
alter table public.messages enable row level security;
revoke all on public.messages from anon, authenticated;
grant select on public.messages to authenticated;
grant insert (text, sender_name, sender_id) on public.messages to authenticated;
grant usage on sequence public.messages_id_seq to authenticated;
-- This assignment intentionally has one shared conversation.
create policy "Signed-in users read the shared conversation"
  on public.messages for select to authenticated using (true);
create policy "Users send messages with their own identity"
  on public.messages for insert to authenticated
  with check ((select auth.uid()) = sender_id);
create index messages_sender_id_idx on public.messages (sender_id);
create index messages_created_at_id_idx on public.messages (created_at desc, id desc);
alter publication supabase_realtime add table public.messages;
