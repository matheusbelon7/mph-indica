-- MPH Indica · melhorias para o professor indicar mais (08/12/2026)
-- Rodar inteiro no SQL Editor do Supabase. Só acrescenta; não apaga nem altera dados existentes.

begin;

-- ============================================================
-- 1. Link de indicação: código próprio de cada professor
-- ============================================================
alter table public.professores
  add column if not exists codigo_indicacao text;

update public.professores
   set codigo_indicacao = substr(md5(random()::text || id::text), 1, 8)
 where codigo_indicacao is null;

alter table public.professores
  alter column codigo_indicacao set default substr(md5(random()::text || clock_timestamp()::text), 1, 8),
  alter column codigo_indicacao set not null;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'professores_codigo_indicacao_key') then
    alter table public.professores add constraint professores_codigo_indicacao_key unique (codigo_indicacao);
  end if;
end $$;

-- o professor edita o próprio cadastro, mas não troca o próprio código
create or replace function public.trava_codigo_indicacao()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.codigo_indicacao is distinct from old.codigo_indicacao and not public.is_admin() then
    new.codigo_indicacao := old.codigo_indicacao;
  end if;
  return new;
end $$;

revoke all on function public.trava_codigo_indicacao() from public, anon, authenticated;

drop trigger if exists trava_codigo_indicacao on public.professores;
create trigger trava_codigo_indicacao before update on public.professores
  for each row execute function public.trava_codigo_indicacao();

-- de onde veio o lead: 'manual' (professor digitou) ou 'link' (o próprio aluno preencheu)
alter table public.leads
  add column if not exists origem text not null default 'manual';

-- o aluno (sem login) envia o contato pelo link. A função acha o professor pelo
-- código; o aluno nunca lê a tabela de professores nem vê nada sobre comissão.
create or replace function public.lead_por_link(p_codigo text, p_nome text, p_telefone text, p_obs text default null)
returns boolean language plpgsql security definer set search_path = public as $$
declare
  v_prof uuid;
  v_nome text := left(btrim(coalesce(p_nome, '')), 120);
  v_tel  text := regexp_replace(coalesce(p_telefone, ''), '\D', '', 'g');
  v_obs  text := left(nullif(btrim(coalesce(p_obs, '')), ''), 500);
begin
  select id into v_prof from professores where codigo_indicacao = lower(btrim(coalesce(p_codigo, '')));
  if v_prof is null then raise exception 'link_invalido'; end if;
  if length(v_nome) < 2 then raise exception 'nome_invalido'; end if;
  if length(v_tel) < 10 or length(v_tel) > 13 then raise exception 'telefone_invalido'; end if;

  -- o mesmo telefone pelo mesmo link em 24h não duplica
  if exists (select 1 from leads
              where professor_id = v_prof
                and regexp_replace(telefone, '\D', '', 'g') = v_tel
                and created_at > now() - interval '1 day') then
    return true;
  end if;

  -- trava contra abuso: até 30 contatos por link por dia
  if (select count(*) from leads
       where professor_id = v_prof and origem = 'link'
         and created_at > now() - interval '1 day') >= 30 then
    raise exception 'limite_diario';
  end if;

  insert into leads (professor_id, nome, telefone, observacao, origem)
  values (v_prof, v_nome, left(btrim(p_telefone), 30), v_obs, 'link');
  return true;
end $$;

revoke all on function public.lead_por_link(text, text, text, text) from public;
grant execute on function public.lead_por_link(text, text, text, text) to anon, authenticated;

-- ============================================================
-- 2. Configurações (interruptor do ranking)
-- ============================================================
create table if not exists public.configuracoes (
  chave text primary key,
  valor jsonb not null,
  updated_at timestamptz not null default now()
);
alter table public.configuracoes enable row level security;

drop policy if exists "logado le configuracoes" on public.configuracoes;
create policy "logado le configuracoes" on public.configuracoes
  for select to authenticated using (true);

drop policy if exists "admin grava configuracoes" on public.configuracoes;
create policy "admin grava configuracoes" on public.configuracoes
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

insert into public.configuracoes (chave, valor) values ('ranking_visivel', 'false')
on conflict (chave) do nothing;

-- ranking do mês (indicações), só primeiro nome e academia.
-- Professor só recebe linhas com o interruptor ligado; a equipe sempre vê.
create or replace function public.ranking_professores_mes()
returns table (posicao int, nome text, academia text, indicacoes int, sou_eu boolean)
language sql stable security definer set search_path = public as $$
  with permitido as (
    select public.is_admin()
        or coalesce((select valor = 'true'::jsonb from configuracoes where chave = 'ranking_visivel'), false) as ok
  ), contagem as (
    select p.id, split_part(btrim(p.nome), ' ', 1) as nome, p.academia,
           count(l.id)::int as indicacoes, p.auth_id = auth.uid() as sou_eu, min(l.created_at) as primeira
      from professores p
      join leads l on l.professor_id = p.id
     where l.created_at >= (date_trunc('month', now() at time zone 'America/Sao_Paulo') at time zone 'America/Sao_Paulo')
     group by p.id
  )
  select (row_number() over (order by indicacoes desc, primeira))::int, nome, academia, indicacoes, sou_eu
    from contagem, permitido
   where permitido.ok
   order by 1
   limit 10;
$$;

revoke all on function public.ranking_professores_mes() from public;
revoke all on function public.ranking_professores_mes() from anon;  -- o Supabase concede a anon por padrão
grant execute on function public.ranking_professores_mes() to authenticated;

-- ============================================================
-- 3. Materiais para divulgar
-- ============================================================
create table if not exists public.materiais (
  id uuid primary key default gen_random_uuid(),
  titulo text not null,
  texto text not null default '',
  imagem_url text,
  imagem_caminho text,
  ativo boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.materiais enable row level security;

drop policy if exists "logado le materiais ativos" on public.materiais;
create policy "logado le materiais ativos" on public.materiais
  for select to authenticated using (ativo or public.is_admin());

drop policy if exists "admin gerencia materiais" on public.materiais;
create policy "admin gerencia materiais" on public.materiais
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- imagens: pasta pública (qualquer um com o link vê a imagem, como num post);
-- só a equipe envia ou apaga
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('materiais', 'materiais', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

drop policy if exists "equipe envia materiais" on storage.objects;
create policy "equipe envia materiais" on storage.objects
  for insert to authenticated with check (bucket_id = 'materiais' and public.is_admin());

drop policy if exists "equipe lista materiais" on storage.objects;
create policy "equipe lista materiais" on storage.objects
  for select to authenticated using (bucket_id = 'materiais' and public.is_admin());

drop policy if exists "equipe apaga materiais" on storage.objects;
create policy "equipe apaga materiais" on storage.objects
  for delete to authenticated using (bucket_id = 'materiais' and public.is_admin());

commit;
