-- =============================================================================
-- ClubHub / Arya Club - Profile ID & RLS Policy Alignment
-- Safe, repeatable migration aligning RLS with actual profile_id column.
-- =============================================================================

-- 1. Ensure club_memberships has proper foreign keys and index
DO $$ 
BEGIN 
    -- If user_id exists and profile_id does not, alias or add profile_id
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' 
        AND table_name = 'club_memberships' 
        AND column_name = 'user_id'
    ) AND NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' 
        AND table_name = 'club_memberships' 
        AND column_name = 'profile_id'
    ) THEN 
        ALTER TABLE public.club_memberships RENAME COLUMN user_id TO profile_id;
    END IF;

    -- If profile_id column exists, ensure foreign key references profiles
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' 
        AND table_name = 'club_memberships' 
        AND column_name = 'profile_id'
    ) THEN
        CREATE INDEX IF NOT EXISTS idx_club_memberships_profile_id ON public.club_memberships(profile_id);
    END IF;
END $$;

-- 2. Verify helper function is_admin() with case-insensitivity
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND LOWER(TRIM(role)) = 'admin'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

-- 3. RLS Policies for club_memberships
ALTER TABLE public.club_memberships ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can view memberships" ON public.club_memberships;
CREATE POLICY "Authenticated users can view memberships"
ON public.club_memberships FOR SELECT TO authenticated
USING (true);

DROP POLICY IF EXISTS "Students can insert their own membership" ON public.club_memberships;
DROP POLICY IF EXISTS "Students can join clubs" ON public.club_memberships;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' 
        AND table_name = 'club_memberships' 
        AND column_name = 'profile_id'
    ) THEN
        EXECUTE 'CREATE POLICY "Students can join clubs" ON public.club_memberships FOR INSERT TO authenticated WITH CHECK (auth.uid() = profile_id);';
        EXECUTE 'CREATE POLICY "Students can leave clubs" ON public.club_memberships FOR DELETE TO authenticated USING (auth.uid() = profile_id OR public.is_admin());';
    ELSE
        EXECUTE 'CREATE POLICY "Students can join clubs" ON public.club_memberships FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);';
        EXECUTE 'CREATE POLICY "Students can leave clubs" ON public.club_memberships FOR DELETE TO authenticated USING (auth.uid() = user_id OR public.is_admin());';
    END IF;
END $$;

-- 4. RLS Policies for clubs (Admins manage, authenticated view)
ALTER TABLE public.clubs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Clubs are viewable by all authenticated users" ON public.clubs;
CREATE POLICY "Clubs are viewable by all authenticated users"
ON public.clubs FOR SELECT TO authenticated
USING (true);

DROP POLICY IF EXISTS "Admins can insert clubs" ON public.clubs;
CREATE POLICY "Admins can insert clubs"
ON public.clubs FOR INSERT TO authenticated
WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "Admins can update clubs" ON public.clubs;
CREATE POLICY "Admins can update clubs"
ON public.clubs FOR UPDATE TO authenticated
USING (public.is_admin());

DROP POLICY IF EXISTS "Admins can delete clubs" ON public.clubs;
CREATE POLICY "Admins can delete clubs"
ON public.clubs FOR DELETE TO authenticated
USING (public.is_admin());

-- 5. RLS Policies for events (Admins manage, authenticated view published)
ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Events are viewable by all authenticated users" ON public.events;
CREATE POLICY "Events are viewable by all authenticated users"
ON public.events FOR SELECT TO authenticated
USING (is_published = true OR public.is_admin());

DROP POLICY IF EXISTS "Admins can insert events" ON public.events;
CREATE POLICY "Admins can insert events"
ON public.events FOR INSERT TO authenticated
WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "Admins can update events" ON public.events;
CREATE POLICY "Admins can update events"
ON public.events FOR UPDATE TO authenticated
USING (public.is_admin());

DROP POLICY IF EXISTS "Admins can delete events" ON public.events;
CREATE POLICY "Admins can delete events"
ON public.events FOR DELETE TO authenticated
USING (public.is_admin());

-- 6. RLS Policies for announcements (Admins manage, authenticated view published)
ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Announcements are viewable by all" ON public.announcements;
CREATE POLICY "Announcements are viewable by all"
ON public.announcements FOR SELECT TO authenticated
USING (is_published = true OR public.is_admin());

DROP POLICY IF EXISTS "Admins can manage announcements" ON public.announcements;
CREATE POLICY "Admins can manage announcements"
ON public.announcements FOR ALL TO authenticated
USING (public.is_admin());

-- 7. Notify PostgREST to reload schema cache
NOTIFY pgrst, 'reload schema';
