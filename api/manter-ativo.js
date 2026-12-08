// Chamado todo dia pelo Vercel Cron (vercel.json). Faz uma leitura pequena no
// Supabase para o projeto gratuito não ser pausado por inatividade.
// Usa só a chave pública (a mesma do index.html) e lê a regra de comissão,
// que já é pública.
const SUPABASE_URL = 'https://vbnwnuedasehwsirfhgw.supabase.co';
const SUPABASE_ANON_KEY = 'sb_publishable_kQnkQ1nbJwLb-x5UzHvIXw_ZLf1BHwt';

module.exports = async (req, res) => {
  try {
    const r = await fetch(`${SUPABASE_URL}/rest/v1/regras_comissao?select=id&limit=1`, {
      headers: { apikey: SUPABASE_ANON_KEY }
    });
    res.status(r.ok ? 200 : 502).json({ ok: r.ok, status: r.status, quando: new Date().toISOString() });
  } catch (err) {
    res.status(502).json({ ok: false, erro: String(err && err.message || err) });
  }
};
