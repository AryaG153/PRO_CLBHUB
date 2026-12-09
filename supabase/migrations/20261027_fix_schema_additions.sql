-- =============================================================================
-- ClubHub / Arya Club - Schema Fixes & PostgREST Cache Reload
-- Apply this script in your Supabase SQL Editor to resolve all schema mismatches.
-- =============================================================================

-- 1. Ensure public.club_memberships table exists with proper structure
CREATE TABLE IF NOT EXISTS public.club_memberships (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    club_id UUID NOT NULL,
    user_id UUID NOT NULL,
    status TEXT NOT NULL DEFAULT 'active',
    joined_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    CONSTRAINT unique_club_user_membership UNIQUE (club_id, user_id)
);

-- Add status column if table existed without it
DO $$ 
BEGIN 
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' 
        AND table_name = 'club_memberships' 
        AND column_name = 'status'
    ) THEN 
        ALTER TABLE public.club_memberships ADD COLUMN status TEXT NOT NULL DEFAULT 'active';
    END IF;
END $$;

-- 2. Add missing columns to public.clubs table
DO $$ 
BEGIN 
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' 
        AND table_name = 'clubs' 
        AND column_name = 'activities'
    ) THEN 
        ALTER TABLE public.clubs ADD COLUMN activities TEXT DEFAULT '';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' 
        AND table_name = 'clubs' 
        AND column_name = 'president'
    ) THEN 
        ALTER TABLE public.clubs ADD COLUMN president TEXT DEFAULT 'Placeholder: President TBD';
    END IF;
END $$;

-- 3. Add missing columns to public.events table
DO $$ 
BEGIN 
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' 
        AND table_name = 'events' 
        AND column_name = 'capacity'
    ) THEN 
        ALTER TABLE public.events ADD COLUMN capacity INT DEFAULT 100;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' 
        AND table_name = 'events' 
        AND column_name = 'is_published'
    ) THEN 
        ALTER TABLE public.events ADD COLUMN is_published BOOLEAN DEFAULT true;
    END IF;
END $$;

-- 4. Enable RLS and verify policies on club_memberships
ALTER TABLE public.club_memberships ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read memberships" ON public.club_memberships;
CREATE POLICY "Authenticated users can read memberships" 
ON public.club_memberships FOR SELECT TO authenticated 
USING (true);

DROP POLICY IF EXISTS "Students can insert their own membership" ON public.club_memberships;
CREATE POLICY "Students can insert their own membership" 
ON public.club_memberships FOR INSERT TO authenticated 
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Students or admins can delete membership" ON public.club_memberships;
CREATE POLICY "Students or admins can delete membership" 
ON public.club_memberships FOR DELETE TO authenticated 
USING (auth.uid() = user_id OR (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'admin');

DROP POLICY IF EXISTS "Admins can update membership" ON public.club_memberships;
CREATE POLICY "Admins can update membership" 
ON public.club_memberships FOR UPDATE TO authenticated 
USING ((SELECT role FROM public.profiles WHERE id = auth.uid()) = 'admin');

-- 5. Backward compatibility: Create view club_members pointing to club_memberships
CREATE OR REPLACE VIEW public.club_members AS 
SELECT id, club_id, user_id, status, joined_at as created_at 
FROM public.club_memberships;

-- 6. Signal PostgREST to reload its schema cache immediately
NOTIFY pgrst, 'reload schema';
