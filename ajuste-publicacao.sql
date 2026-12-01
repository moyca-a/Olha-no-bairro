-- Ajuste seguro do limite de texto das publicações do Olho no Bairro.
-- Execute uma única vez no SQL Editor do Supabase. Não apaga publicações.
DO $$
DECLARE c record;
BEGIN
  FOR c IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.posts'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) ILIKE '%content%'
  LOOP
    EXECUTE format('ALTER TABLE public.posts DROP CONSTRAINT %I', c.conname);
  END LOOP;
END $$;
ALTER TABLE public.posts
  ADD CONSTRAINT posts_content_length_check
  CHECK (char_length(trim(content)) BETWEEN 1 AND 1200);
