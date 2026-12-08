-- 006: conta quantas vezes cada link de professor foi aberto (por dia).
-- A página do aluno chama registrar_visita ao abrir; só a equipe lê os números.

create table if not exists public.link_visitas (
  codigo  text not null,
  dia     date not null default (now() at time zone 'America/Sao_Paulo')::date,
  visitas integer not null default 0,
  primary key (codigo, dia)
);
alter table public.link_visitas enable row level security;
drop policy if exists "equipe le visitas" on public.link_visitas;
create policy "equipe le visitas" on public.link_visitas for select to authenticated using (public.is_admin());

create or replace function public.registrar_visita(p_codigo text)
returns void language plpgsql security definer set search_path = public as $$
declare v_cod text := lower(btrim(coalesce(p_codigo, '')));
begin
  if not exists (select 1 from professores where codigo_indicacao = v_cod) then return; end if;
  insert into link_visitas (codigo, dia, visitas)
  values (v_cod, (now() at time zone 'America/Sao_Paulo')::date, 1)
  on conflict (codigo, dia) do update set visitas = link_visitas.visitas + 1;
end;
$$;
revoke all on function public.registrar_visita(text) from public;
grant execute on function public.registrar_visita(text) to anon, authenticated;
