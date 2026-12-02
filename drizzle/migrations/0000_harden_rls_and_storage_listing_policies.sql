-- 1. Tighten SELECT policy on public.permissions (remove USING (true))
DROP POLICY IF EXISTS "Authenticated can read permissions catalog" ON public.permissions;
CREATE POLICY "Authorized users can read permissions catalog"
ON public.permissions
FOR SELECT
TO authenticated
USING (
  (SELECT public.has_role((SELECT auth.uid()), 'super_admin'::public.app_role))
  OR (SELECT public.has_permission((SELECT auth.uid()), 'permissions.manage'))
);

-- 2. Tighten SELECT policy on public.role_permissions (remove USING (true))
DROP POLICY IF EXISTS "Authenticated can read role permissions" ON public.role_permissions;
CREATE POLICY "Users can read own role permissions or authorized managers all"
ON public.role_permissions
FOR SELECT
TO authenticated
USING (
  role = (SELECT public.get_user_role((SELECT auth.uid())))
  OR (SELECT public.has_role((SELECT auth.uid()), 'super_admin'::public.app_role))
  OR (SELECT public.has_permission((SELECT auth.uid()), 'permissions.manage'))
);

-- 3. Tighten SELECT policy on public.gamification_levels (remove USING (true))
DROP POLICY IF EXISTS "Anyone can view levels" ON public.gamification_levels;
CREATE POLICY "Active users and admins can view levels"
ON public.gamification_levels
FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = (SELECT auth.uid())
      AND p.status = 'active'::public.app_status
  )
  OR (SELECT public.has_role((SELECT auth.uid()), 'super_admin'::public.app_role))
);

-- 4. Remove public SELECT (listing) policies on storage.objects for public buckets
-- Public buckets still serve files directly via their public URLs without exposing bucket listing.
DROP POLICY IF EXISTS "Trail covers are publicly accessible" ON storage.objects;
DROP POLICY IF EXISTS "Public read access for branding" ON storage.objects;
DROP POLICY IF EXISTS "Public read access" ON storage.objects;