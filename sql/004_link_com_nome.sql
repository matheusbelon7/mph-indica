-- MPH Indica · link de indicação com o nome do professor (08/12/2026)
-- Troca o código aleatório (ex.: 38b844eb) por um apelido legível (ex.: joao, joao2).
-- Nenhum link aleatório tinha sido divulgado ainda.

begin;

create extension if not exists unaccent with schema extensions;

create or replace function public.gerar_codigo_indicacao(p_nome text, p_ignorar uuid default null)
returns text language plpgsql volatile security definer set search_path = public, extensions as $$
declare
  base text;
  cand text;
  i int := 1;
  reservados text[] := array['api','admin','entrar','cadastro','esqueci','index','readme','mph','mphtrips','indica','teste'];
begin
  base := lower(regexp_replace(extensions.unaccent(split_part(btrim(coalesce(p_nome, '')), ' ', 1)), '[^a-zA-Z0-9]', '', 'g'));
  base := left(base, 20);
  if length(base) < 3 or base = any(reservados) then base := 'prof' || base; end if;
  cand := base;
  while exists (select 1 from professores where codigo_indicacao = cand and id is distinct from p_ignorar) loop
    i := i + 1;
    cand := base || i;
  end loop;
  return cand;
end $$;

revoke all on function public.gerar_codigo_indicacao(text, uuid) from public, anon, authenticated;

-- professor novo: o código sai do primeiro nome
alter table public.professores alter column codigo_indicacao drop default;

create or replace function public.codigo_indicacao_novo()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.codigo_indicacao is null or btrim(new.codigo_indicacao) = '' then
    new.codigo_indicacao := public.gerar_codigo_indicacao(new.nome, new.id);
  else
    new.codigo_indicacao := lower(btrim(new.codigo_indicacao));
  end if;
  return new;
end $$;
revoke all on function public.codigo_indicacao_novo() from public, anon, authenticated;

drop trigger if exists codigo_indicacao_novo on public.professores;
create trigger codigo_indicacao_novo before insert on public.professores
  for each row execute function public.codigo_indicacao_novo();

-- a equipe pode trocar o apelido; o formato é sempre minúsculo, letras e números
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'professores_codigo_indicacao_formato') then
    alter table public.professores add constraint professores_codigo_indicacao_formato
      check (codigo_indicacao ~ '^[a-z0-9]{3,30}$') not valid;
  end if;
end $$;

-- a trava do 002 passa a valer só para quem está logado no app sem ser da equipe
-- (o SQL Editor e as rotinas do banco rodam sem usuário e podem ajustar)
create or replace function public.trava_codigo_indicacao()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.codigo_indicacao is distinct from old.codigo_indicacao
     and auth.uid() is not null and not public.is_admin() then
    new.codigo_indicacao := old.codigo_indicacao;
  end if;
  new.codigo_indicacao := lower(btrim(new.codigo_indicacao));
  return new;
end $$;

-- professores já cadastrados: um por vez, do mais antigo ao mais novo
do $$
declare r record;
begin
  for r in select id, nome from professores order by created_at loop
    update professores set codigo_indicacao = gerar_codigo_indicacao(r.nome, r.id) where id = r.id;
  end loop;
end $$;

alter table public.professores validate constraint professores_codigo_indicacao_formato;

commit;
