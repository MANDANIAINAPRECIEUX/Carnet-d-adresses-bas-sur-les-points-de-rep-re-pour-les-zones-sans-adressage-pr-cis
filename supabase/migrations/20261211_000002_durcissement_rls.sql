-- Migration : durcissement des politiques de lecture (RLS).
--
-- 1) addresses, landmarks, route_steps : la lecture était ouverte au rôle
--    « public » (qui inclut « anon ») : une adresse PUBLIC, ses repères et ses
--    étapes étaient lisibles par l'API sans connexion. Les politiques sont
--    recréées à l'identique, mais pour le seul rôle « authenticated ».
-- 2) profiles : la lecture était ouverte à tout utilisateur connecté, qui
--    pouvait lire le nom et l'e-mail de tous les comptes. Désormais, un
--    utilisateur lit son propre profil, et le profil des personnes qui ont
--    ouvert l'un de ses liens de partage (historique des liens et
--    notification au propriétaire).
--
-- Les fonctions SECURITY DEFINER (get_my_shared_addresses, redeem_share_link)
-- s'exécutent avec les droits de leur propriétaire : elles ne sont pas
-- concernées par ces politiques.

BEGIN;

-- 1) Lecture des adresses, repères et étapes : utilisateurs connectés seulement
DROP POLICY IF EXISTS addresses_select ON public.addresses;
CREATE POLICY addresses_select
  ON public.addresses
  FOR SELECT
  TO authenticated
  USING ((owner_id = auth.uid()) OR public.has_address_access(id));

DROP POLICY IF EXISTS landmarks_select ON public.landmarks;
CREATE POLICY landmarks_select
  ON public.landmarks
  FOR SELECT
  TO authenticated
  USING (public.has_address_access(address_id));

DROP POLICY IF EXISTS steps_select ON public.route_steps;
CREATE POLICY steps_select
  ON public.route_steps
  FOR SELECT
  TO authenticated
  USING (public.has_address_access(address_id));

-- 2) Lecture des profils : son propre profil et celui des personnes qui ont
--    ouvert ses liens
DROP POLICY IF EXISTS profiles_select_authenticated ON public.profiles;
DROP POLICY IF EXISTS profiles_select_own_or_link_openers ON public.profiles;
CREATE POLICY profiles_select_own_or_link_openers
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (
    id = auth.uid()
    OR EXISTS (
      SELECT 1
      FROM public.share_link_uses u
      JOIN public.share_links sl ON sl.id = u.share_link_id
      WHERE u.used_by = profiles.id
        AND sl.created_by = auth.uid()
    )
  );

COMMIT;
