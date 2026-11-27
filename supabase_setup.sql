-- Ouvidoria CAVC · Lumiar — rode inteiro no Supabase (SQL Editor > New query)

create sequence if not exists ticket_seq start 105;

create table public.tickets (
  id            uuid primary key default gen_random_uuid(),
  protocol      text unique not null,
  created_at    timestamptz not null default now(),
  anonymous     boolean not null,
  sender_name   text,
  sender_course text,
  sender_contact text,
  category      text not null check (category in ('Sugestão','Crítica','Elogio','Acadêmico FEA','Infraestrutura','Eventos CAVC')),
  subject       text not null check (char_length(subject) between 1 and 150),
  body          text not null check (char_length(body) between 1 and 1500),
  status        text not null default 'Nova' check (status in ('Nova','Em Análise','Resolvida')),
  internal_note text not null default ''
);

-- Ninguém lê a tabela sem login: só a diretoria autenticada.
alter table public.tickets enable row level security;
create policy "gestao le"       on public.tickets for select to authenticated using (true);
create policy "gestao atualiza" on public.tickets for update to authenticated using (true) with check (true);
create policy "gestao exclui"   on public.tickets for delete to authenticated using (true);

-- Estudantes só enviam por esta função (não têm acesso direto à tabela).
-- No modo anônimo, nome/curso/contato são descartados aqui no servidor.
create or replace function public.submit_ticket(
  p_anonymous boolean, p_name text, p_course text, p_contact text,
  p_category text, p_subject text, p_body text
) returns text
language plpgsql security definer set search_path = public as $$
declare v_protocol text;
begin
  v_protocol := 'LUM-2027-' || nextval('ticket_seq');
  insert into public.tickets (protocol, anonymous, sender_name, sender_course, sender_contact, category, subject, body)
  values (
    v_protocol, p_anonymous,
    case when p_anonymous then null else left(trim(p_name), 120) end,
    case when p_anonymous then null else left(trim(p_course), 60) end,
    case when p_anonymous then null else left(trim(p_contact), 120) end,
    p_category, trim(p_subject), trim(p_body)
  );
  return v_protocol;
end $$;

revoke all on function public.submit_ticket(boolean,text,text,text,text,text,text) from public;
grant execute on function public.submit_ticket(boolean,text,text,text,text,text,text) to anon, authenticated;
