-- MPH Indica · melhorias da equipe e da gestão (08/12/2026)
-- Rodar inteiro no SQL Editor do Supabase. Só acrescenta; não apaga dados.

begin;

-- anotações do atendimento: tabela só da equipe (o professor lê os próprios
-- leads, então uma coluna em leads ficaria visível para ele)
create table if not exists public.lead_anotacoes (
  lead_id uuid primary key references public.leads(id) on delete cascade,
  texto text not null default '',
  updated_at timestamptz not null default now()
);
alter table public.lead_anotacoes enable row level security;

drop policy if exists "so equipe anotacoes" on public.lead_anotacoes;
create policy "so equipe anotacoes" on public.lead_anotacoes
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- comprovante do Pix de cada comissão paga
alter table public.vendas add column if not exists comprovante_caminho text;

-- material com validade (artes de preço saem do ar sozinhas)
alter table public.materiais add column if not exists valido_ate date;

drop policy if exists "logado le materiais ativos" on public.materiais;
create policy "logado le materiais ativos" on public.materiais
  for select to authenticated
  using (public.is_admin() or (ativo and (valido_ate is null or valido_ate >= (now() at time zone 'America/Sao_Paulo')::date)));

-- comprovantes: pasta PRIVADA. Caminho = <professor_id>/<arquivo>.
-- A equipe envia e vê tudo; o professor só vê os da própria pasta.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('comprovantes', 'comprovantes', false, 5242880, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do nothing;

drop policy if exists "equipe envia comprovantes" on storage.objects;
create policy "equipe envia comprovantes" on storage.objects
  for insert to authenticated with check (bucket_id = 'comprovantes' and public.is_admin());

drop policy if exists "equipe ou dono le comprovantes" on storage.objects;
create policy "equipe ou dono le comprovantes" on storage.objects
  for select to authenticated using (
    bucket_id = 'comprovantes'
    and (public.is_admin() or (storage.foldername(name))[1] = public.meu_professor_id()::text)
  );

drop policy if exists "equipe apaga comprovantes" on storage.objects;
create policy "equipe apaga comprovantes" on storage.objects
  for delete to authenticated using (bucket_id = 'comprovantes' and public.is_admin());

commit;
