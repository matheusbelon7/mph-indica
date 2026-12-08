-- 005: a página do aluno mostra de quem é o benefício ("Benefício para alunos do professor X").
-- Devolve só o primeiro nome e a academia do dono do link; nada de telefone, e-mail ou comissão.

create or replace function public.professor_do_link(p_codigo text)
returns table(nome text, academia text)
language sql stable security definer set search_path = public as $$
  -- tira "Prof.", "Professor(a)", "Mestre", "Sensei" do começo do nome
  select initcap(split_part(regexp_replace(btrim(p.nome), '^(prof(essor|essora|a)?\.?|mestre|sensei)\s+', '', 'i'), ' ', 1)) as nome,
         nullif(btrim(coalesce(p.academia, '')), '') as academia
    from professores p
   where p.codigo_indicacao = lower(btrim(coalesce(p_codigo, '')))
   limit 1;
$$;

revoke all on function public.professor_do_link(text) from public;
grant execute on function public.professor_do_link(text) to anon, authenticated;
