-- Políticas para sincronizar publicações do Olho no Bairro.
-- Permite que qualquer visitante veja o feed e que cada usuário gerencie
-- somente as próprias publicações. Não apaga dados nem recria tabelas.

ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "olho_posts_read_all" ON public.posts;
CREATE POLICY "olho_posts_read_all"
ON public.posts FOR SELECT
TO anon, authenticated
USING (true);

DROP POLICY IF EXISTS "olho_posts_insert_own" ON public.posts;
CREATE POLICY "olho_posts_insert_own"
ON public.posts FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "olho_posts_update_own" ON public.posts;
CREATE POLICY "olho_posts_update_own"
ON public.posts FOR UPDATE
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "olho_posts_delete_own" ON public.posts;
CREATE POLICY "olho_posts_delete_own"
ON public.posts FOR DELETE
TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "olho_profiles_read_all" ON public.profiles;
CREATE POLICY "olho_profiles_read_all"
ON public.profiles FOR SELECT
TO anon, authenticated
USING (true);

DROP POLICY IF EXISTS "olho_profiles_insert_own" ON public.profiles;
CREATE POLICY "olho_profiles_insert_own"
ON public.profiles FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "olho_profiles_update_own" ON public.profiles;
CREATE POLICY "olho_profiles_update_own"
ON public.profiles FOR UPDATE
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Ativa atualizações em tempo real para a tabela posts, se ainda não estiver
-- na publicação realtime. O bloco ignora a inclusão caso já esteja ativa.
DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.posts;
EXCEPTION
  WHEN duplicate_object THEN NULL;
  WHEN undefined_object THEN RAISE NOTICE 'A publicação supabase_realtime não está disponível neste projeto.';
END $$;
