/* Configuração pública do Supabase para o Olho no Bairro.
   Use somente a chave publishable no navegador. Nunca use service_role/secret key. */
(() => {
  const SUPABASE_URL = "https://cpimbyalewjvlfkklfdn.supabase.co";
  const SUPABASE_PUBLISHABLE_KEY = "sb_publishable_566XpERsXViUkEmuIlMCbw_8wkwFajL";
  if (!window.supabase?.createClient) {
    console.error("Biblioteca do Supabase não carregada.");
    return;
  }
  window.olhoSupabase = window.supabase.createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, {
    auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true }
  });
})();
