CREATE TABLE public.profiles (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username text,
  avatar_path text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX profiles_username_unique ON public.profiles (lower(username)) WHERE username IS NOT NULL;

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.profiles TO authenticated;

CREATE POLICY profiles_select_own ON public.profiles FOR SELECT TO authenticated USING (user_id = (select auth.uid()));
CREATE POLICY profiles_insert_own ON public.profiles FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()));
CREATE POLICY profiles_update_own ON public.profiles FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));
CREATE POLICY profiles_delete_own ON public.profiles FOR DELETE TO authenticated USING (user_id = (select auth.uid()));

CREATE OR REPLACE FUNCTION public.handle_new_user_profile()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (user_id) VALUES (NEW.id) ON CONFLICT (user_id) DO NOTHING;
  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.handle_new_user_profile() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER on_auth_user_created_profile
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user_profile();

CREATE TABLE public.projects (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  title text NOT NULL DEFAULT 'Untitled creation',
  tool text NOT NULL DEFAULT 'assistant',
  prompt text NOT NULL DEFAULT '',
  content jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX projects_user_created_idx ON public.projects (user_id, created_at DESC);
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.projects TO authenticated;

CREATE POLICY projects_select_own ON public.projects FOR SELECT TO authenticated USING (user_id = (select auth.uid()));
CREATE POLICY projects_insert_own ON public.projects FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()));
CREATE POLICY projects_update_own ON public.projects FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));
CREATE POLICY projects_delete_own ON public.projects FOR DELETE TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY dreamora_avatars_select_own ON storage.objects FOR SELECT TO authenticated USING (bucket_id = 'dreamora-avatars' AND (storage.foldername(name))[1] = (select auth.uid())::text);
CREATE POLICY dreamora_avatars_insert_own ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id = 'dreamora-avatars' AND (storage.foldername(name))[1] = (select auth.uid())::text);
CREATE POLICY dreamora_avatars_update_own ON storage.objects FOR UPDATE TO authenticated USING (bucket_id = 'dreamora-avatars' AND (storage.foldername(name))[1] = (select auth.uid())::text) WITH CHECK (bucket_id = 'dreamora-avatars' AND (storage.foldername(name))[1] = (select auth.uid())::text);
CREATE POLICY dreamora_avatars_delete_own ON storage.objects FOR DELETE TO authenticated USING (bucket_id = 'dreamora-avatars' AND (storage.foldername(name))[1] = (select auth.uid())::text);