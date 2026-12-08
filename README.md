# MPH Indica

App de indicações da MPH Trips. Professores de jiu-jitsu indicam alunos, a equipe atende e a comissão é lançada e paga via Pix todo dia 20.

- Publicado em: https://mph-indica.vercel.app
- Código: um arquivo só, `index.html` (HTML + CSS + JS, logo embutida em base64)
- Banco e login: Supabase (`vbnwnuedasehwsirfhgw.supabase.co`), via `@supabase/supabase-js@2` do jsDelivr
- Tabelas usadas: `professores`, `leads`, `vendas`, `admins`, `regras_comissao`

## Telas

- **Landing**: apresenta a MPH Trips e o programa; botões de cadastro e login.
- **Professor**: Leads (indicar e acompanhar), Como funciona, Comissões (extrato e previsão do dia 20), Meu Perfil (dados e chave Pix).
- **Equipe (admin)**: Visão Geral, Leads (iniciar atendimento, fechar, não fechou), Comissões (editar, apagar), Professores (engajamento, WhatsApp, editar, apagar), Pagamentos (lote do dia 20, CSV), Regras (valor por passageiro com data de vigência).

Quem é admin é decidido pela tabela `admins` (linha com o `auth_id` do usuário).

## Situação em 08/12/2026

**O app está fora do ar para login.** O endereço do Supabase não existe mais no DNS (testado no DNS local e no 8.8.8.8). Ninguém consegue entrar nem se cadastrar: o login mostra "Não consegui entrar: Failed to fetch". A landing abre, e o "R$100" que aparece é o valor padrão do código, não o do banco.

Causa provável: o projeto do Supabase foi pausado por inatividade (plano gratuito) ou apagado. Ver em https://supabase.com/dashboard. Se estiver pausado, "Restore project" volta com os dados. Se foi apagado, é preciso criar outro projeto, recriar as tabelas e trocar `SUPABASE_URL` e `SUPABASE_ANON_KEY` no topo do script.

## Correções feitas neste projeto (ainda não publicadas)

1. **Segurança**: `escapeHtml` não escapava aspas. Um professor podia pôr código no nome, e ele rodava no painel da equipe ao abrir "Editar professor" ou "Marcar como pago". Agora escapa aspas, e o nome no modal de pagamento passou a ser escapado.
2. **Clique duplo**: "Confirmar fechamento" e os botões de confirmação podiam lançar a mesma comissão duas vezes. Agora travam após o primeiro clique.
3. **CSV do lote**: acentos saíam quebrados no Excel e um `;` no nome desalinhava as colunas. Agora tem BOM UTF-8 e campos entre aspas.
4. **Regras**: se só existissem regras com data futura, a aba Regras passava a usar uma delas para calcular comissões. Corrigido.

## Pendências e pontos a decidir

- **Comissão recorrente nunca acontece.** O app só considera "recorrente" uma segunda venda do mesmo lead, mas um lead fechado some dos botões de fechamento. Para pagar viagens seguintes, a equipe precisaria de um botão "nova venda" no lead fechado (ou o professor indicar de novo, o que vira "1ª viagem").
- **Cadastro com confirmação de e-mail**: se o Supabase exigir confirmação, o perfil do professor não é salvo no cadastro (não há sessão ainda), e no login aparece "sem cadastro vinculado". Conferir em Authentication > Providers > Email. Se a confirmação estiver ligada, o perfil deve ser criado por gatilho no banco ou no primeiro login.
- **Segurança no banco (RLS)**: não deu para conferir porque o Supabase está fora. Com o projeto de volta, confirmar que um professor só lê e altera os próprios dados e não consegue mexer em `vendas` (`pago`, `valor_comissao`), `admins` nem `regras_comissao`.
- Fechamento grava a venda e depois muda o status do lead em duas chamadas; se a segunda falhar, fica venda sem lead "fechado".
- Datas do extrato mostram dia e mês sem o ano.

## Publicar

Ainda não há ligação entre esta pasta e o projeto da Vercel. Para publicar a versão corrigida, ligar com `npx vercel link` (escolhendo o projeto `mph-indica`) e rodar `npx vercel --prod`, ou conectar a um repositório no GitHub.
