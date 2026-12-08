# MPH Indica

App de indicações da MPH Trips. Professores de jiu-jitsu indicam alunos, a equipe atende e a comissão é lançada e paga via Pix todo dia 20.

- Publicado em: https://mph-indica.vercel.app
- Código: `app.html` (app de professores e equipe, em mph-bjj.vercel.app) e `aluno.html` (página que o aluno vê, em mphbjj.vercel.app, sem nada do programa). Logo embutida em base64.
- Banco e login: Supabase (`vbnwnuedasehwsirfhgw.supabase.co`), via `@supabase/supabase-js@2` do jsDelivr
- Tabelas usadas: `professores`, `leads`, `vendas`, `admins`, `regras_comissao`

## Telas

- **Landing**: apresenta a MPH Trips e o programa; botões de cadastro e login.
- **Professor**: Leads (indicar e acompanhar), Como funciona, Comissões (extrato e previsão do dia 20), Meu Perfil (dados e chave Pix).
- **Equipe (admin)**: Visão Geral, Leads (iniciar atendimento, fechar, não fechou), Comissões (editar, apagar), Professores (engajamento, WhatsApp, editar, apagar), Pagamentos (lote do dia 20, CSV), Regras (valor por passageiro com data de vigência).

Quem é admin é decidido pela tabela `admins` (linha com o `auth_id` do usuário).

## Situação em 08/12/2026

O projeto do Supabase estava **pausado por inatividade** (plano gratuito) e o login dava "Failed to fetch". Foi reativado em 08/12/2026, com os dados intactos. Pode pausar de novo se o app ficar cerca de uma semana sem uso; nesse caso, reativar em Supabase > projeto MPH Indica > Resume project.

Contas: 2 da equipe (tabela `admins`) e 3 de professores, uma delas de teste.

Segurança do banco (RLS) conferida: sem login não se lê nada além da regra de comissão; professor só vê e edita os próprios dados e leads; só a equipe mexe em vendas, regras e admins. Cadastro não exige confirmação de e-mail.

## Correções feitas neste projeto (ainda não publicadas)

1. **Segurança**: `escapeHtml` não escapava aspas. Um professor podia pôr código no nome, e ele rodava no painel da equipe ao abrir "Editar professor" ou "Marcar como pago". Agora escapa aspas, e o nome no modal de pagamento passou a ser escapado.
2. **Clique duplo**: "Confirmar fechamento" e os botões de confirmação podiam lançar a mesma comissão duas vezes. Agora travam após o primeiro clique.
3. **CSV do lote**: acentos saíam quebrados no Excel e um `;` no nome desalinhava as colunas. Agora tem BOM UTF-8 e campos entre aspas.
4. **Regras**: se só existissem regras com data futura, a aba Regras passava a usar uma delas para calcular comissões. Corrigido.
5. **Endereço por tela**: cada tela e aba tem seu endereço (`#/entrar`, `#/cadastro`, `#/esqueci`, `#/leads`, `#/comissoes`, `#/geral`...). O botão voltar do celular volta para a aba anterior, e um modal aberto fecha ao voltar. Atualizar a página mantém a aba. Quem abre uma aba que não é do seu perfil cai na aba inicial (equipe: `#/geral`; professor: `#/leads`).

## Pendências e pontos a decidir

- **Comissão recorrente nunca acontece.** O app só considera "recorrente" uma segunda venda do mesmo lead, mas um lead fechado some dos botões de fechamento. Para pagar viagens seguintes, a equipe precisaria de um botão "nova venda" no lead fechado (ou o professor indicar de novo, o que vira "1ª viagem").
- **Cadastro**: hoje não exige confirmação de e-mail. Se um dia ligar a confirmação, o perfil do professor deixa de ser salvo no cadastro (não há sessão ainda); aí o perfil precisa ser criado por gatilho no banco ou no primeiro login.
- Fechamento grava a venda e depois muda o status do lead em duas chamadas; se a segunda falhar, fica venda sem lead "fechado".
- Datas do extrato mostram dia e mês sem o ano.

## Teste completo em 08/12/2026 (publicado, com professor de teste depois apagado)

Funciona: cadastro, indicar lead, abas do professor, perfil, atualizar página e voltar; equipe: todas as 6 abas, iniciar atendimento, fechar (clique duplo travado), não fechou, Pagamentos, CSV e modais de edição. Professor só enxerga os próprios dados.

Dados reais que pedem atenção:
- 1 lead está Fechado sem nenhuma comissão lançada (ver aba Leads > Fechados).
- 2 leads em atendimento desde setembro.
- Os dois professores reais sem indicar há mais de 60 dias.

Problemas pequenos ainda não corrigidos:
- "Indicar" do professor aceita clique duplo (cria lead repetido).
- Telefone sem validação (aceitou "abc"); nenhum aviso de lead já indicado.
- Abas cortadas no celular (equipe: "Visão G…", "Comissõ…"; professor: "Como Funcio…").
- "Vigente desde 11 de set.." com ponto duplo.
- Lista de leads da equipe não mostra a data do lead.

## Testar localmente

`python -m http.server 5173` nesta pasta e abrir http://localhost:5173 (abrir o arquivo direto não carrega o Supabase).

## Publicar

Ainda não há ligação entre esta pasta e o projeto da Vercel. Para publicar a versão corrigida, ligar com `npx vercel link` (escolhendo o projeto `mph-indica`) e rodar `npx vercel --prod`, ou conectar a um repositório no GitHub.
