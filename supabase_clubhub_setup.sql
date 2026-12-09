-- =============================================================================
-- ClubHub / Arya Club - Complete Database Setup & Initial FCRIT Clubs Seeding
-- File: supabase_clubhub_setup.sql
-- 
-- Instructions:
-- 1. Open your Supabase Project Dashboard (https://supabase.com/dashboard).
-- 2. Navigate to "SQL Editor" on the left sidebar.
-- 3. Click "New Query", paste this entire script, and click "Run".
-- =============================================================================

-- 1. Ensure required columns exist on public.clubs
DO $$ 
BEGIN 
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' AND table_name = 'clubs' AND column_name = 'president'
    ) THEN 
        ALTER TABLE public.clubs ADD COLUMN president TEXT DEFAULT 'Placeholder: President (TBD)';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' AND table_name = 'clubs' AND column_name = 'activities'
    ) THEN 
        ALTER TABLE public.clubs ADD COLUMN activities TEXT DEFAULT '';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' AND table_name = 'clubs' AND column_name = 'icon'
    ) THEN 
        ALTER TABLE public.clubs ADD COLUMN icon TEXT NOT NULL DEFAULT '✨';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' AND table_name = 'clubs' AND column_name = 'is_active'
    ) THEN 
        ALTER TABLE public.clubs ADD COLUMN is_active BOOLEAN NOT NULL DEFAULT true;
    END IF;
END $$;

-- 2. Ensure required columns exist on public.events
DO $$ 
BEGIN 
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' AND table_name = 'events' AND column_name = 'capacity'
    ) THEN 
        ALTER TABLE public.events ADD COLUMN capacity INT DEFAULT 100;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' AND table_name = 'events' AND column_name = 'is_published'
    ) THEN 
        ALTER TABLE public.events ADD COLUMN is_published BOOLEAN DEFAULT true;
    END IF;
END $$;

-- 3. Ensure public.club_memberships has proper foreign keys and index
DO $$ 
BEGIN 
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

    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'public' 
        AND table_name = 'club_memberships' 
        AND column_name = 'profile_id'
    ) THEN
        CREATE INDEX IF NOT EXISTS idx_club_memberships_profile_id ON public.club_memberships(profile_id);
    END IF;
END $$;

-- 4. Verify helper function is_admin() with case-insensitivity
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND LOWER(TRIM(role)) = 'admin'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

-- 5. RLS Policies for clubs (Admins manage all, Authenticated view active clubs)
ALTER TABLE public.clubs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Clubs are viewable by all authenticated users" ON public.clubs;
DROP POLICY IF EXISTS "Authenticated users can read active clubs" ON public.clubs;
CREATE POLICY "Authenticated users can read active clubs"
ON public.clubs FOR SELECT TO authenticated
USING (is_active = true OR public.is_admin());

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

-- 6. RLS Policies for events (Admins manage, authenticated view published)
ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Events are viewable by all authenticated users" ON public.events;
DROP POLICY IF EXISTS "Authenticated users can read active events" ON public.events;
CREATE POLICY "Authenticated users can read active events"
ON public.events FOR SELECT TO authenticated
USING ((is_published = true AND is_active = true) OR public.is_admin());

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

-- 7. RLS Policies for announcements (Admins manage, authenticated view published)
ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Announcements are viewable by all" ON public.announcements;
DROP POLICY IF EXISTS "Authenticated users can read published announcements" ON public.announcements;
CREATE POLICY "Authenticated users can read published announcements"
ON public.announcements FOR SELECT TO authenticated
USING (is_published = true OR public.is_admin());

DROP POLICY IF EXISTS "Admins can manage announcements" ON public.announcements;
CREATE POLICY "Admins can manage announcements"
ON public.announcements FOR ALL TO authenticated
USING (public.is_admin());

-- 8. RLS Policies for club_memberships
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

-- =============================================================================
-- 9. IDEMPOTENT SEEDING OF ALL 22 INITIAL FCRIT CLUBS
-- =============================================================================

DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN SELECT * FROM (VALUES
        -- --- 13 TECHNICAL CLUBS ---
        ('Agnels Robotics Club (ARC)', 'Tech', 'Autonomous robotics, embedded systems, microcontrollers, and national robotics challenges.', 'Robo-wars, Autonomous Line Follower, Drone Building, Arduino Workshops', 'Placeholder: President (TBD)', 'precision_manufacturing', true),
        ('Team Kaiser Racing (BAJA FCRIT)', 'Tech', 'Designing, fabricating, and racing all-terrain vehicles (ATVs) for national BAJA SAE India.', 'Chassis Design, Powertrain Fabrication, Suspension Dynamics, Vehicle Testing', 'Placeholder: President (TBD)', 'sports_motorsports', true),
        ('Aero FCRIT', 'Tech', 'Aeromodelling, fixed-wing UAVs, multi-rotor drones, and aerospace innovation.', 'Aeromodelling, RC Flight Simulators, Payload Delivery Drone Design', 'Placeholder: President (TBD)', 'flight', false),
        ('SAE-FCRIT', 'Tech', 'Society of Automotive Engineers student chapter focused on mobility engineering and automotive innovation.', 'Automotive Engineering Workshops, Industrial Plant Visits, Technical Paper Presentations', 'Placeholder: President (TBD)', 'directions_car', false),
        ('Algozenith FCRIT', 'Tech', 'Competitive programming, algorithmic problem-solving, data structures, and coding bootcamps.', 'Weekly LeetCode Sprints, Hackathons, ICPC Prep, Algorithms Bootcamps', 'Placeholder: President (TBD)', 'code', true),
        ('AIDL (AI & Deep Learning)', 'Tech', 'Artificial intelligence, machine learning models, neural networks, and computer vision projects.', 'PyTorch/TensorFlow Hands-on, Computer Vision Projects, NLP Paper Reading Groups', 'Placeholder: President (TBD)', 'memory', false),
        ('E-Cell (Entrepreneurship Cell)', 'Tech', 'Fostering tech startup culture, business pitch competitions, ideathons, and founder mentorship.', 'Pitch Days, Shark Tank FCRIT, Startup Networking, Founder AMA Sessions', 'Placeholder: President (TBD)', 'lightbulb', true),
        ('CSI Student Chapter', 'Tech', 'Computer Society of India student branch organizing tech workshops, software hackathons, and guest lectures.', 'Full Stack Development Bootcamps, Cyber Security Seminars, Tech Talks', 'Placeholder: President (TBD)', 'computer', true),
        ('IEI Student Chapter', 'Tech', 'Institution of Engineers (India) chapter promoting multi-disciplinary engineering innovation and research seminars.', 'Research Symposiums, Multi-Disciplinary Projects, Industry Conclaves', 'Placeholder: President (TBD)', 'engineering', false),
        ('Cyber Cell', 'Tech', 'Cybersecurity, ethical hacking, CTF competitions, threat intelligence, and digital forensics.', 'Capture The Flag (CTF) Challenges, Network Security Audits, Bug Bounty Workshops', 'Placeholder: President (TBD)', 'security', false),
        ('AWS Student Builder Group', 'Tech', 'Cloud computing, AWS services, serverless architectures, DevOps, and cloud certifications.', 'AWS Cloud Practitioner Prep, Serverless Hackathons, Cloud Architecture Labs', 'Placeholder: President (TBD)', 'cloud', false),
        ('EESA', 'Tech', 'Electrical Engineering Students Association organizing power systems workshops, circuit labs, and industrial visits.', 'Circuit Design Competitions, PCB Fabrication Workshops, Power Grid Seminars', 'Placeholder: President (TBD)', 'bolt', false),
        ('CVS', 'Tech', 'Computer Vision and Systems society advancing robotics vision, image processing, and AI edge computing.', 'OpenCV Workshops, Autonomous Navigation, Object Detection Sprints', 'Placeholder: President (TBD)', 'visibility', false),

        -- --- 9 NON-TECHNICAL / CULTURAL CLUBS AND COMMITTEES ---
        ('Drama Club', 'Cultural', 'Theatrical performances, street plays (Nukkad Natak), scriptwriting, and stage acting.', 'Annual Street Plays, One-Act Play Competitions, Scriptwriting Workshops', 'Placeholder: President (TBD)', 'theater_comedy', true),
        ('Samvaad Debate Club', 'Cultural', 'Parliamentary debates, elocution, public speaking, model UNs, and creative writing.', 'Mock Parliament, Elocution Cups, MUN Training, Weekly Open Debates', 'Placeholder: President (TBD)', 'record_voice_over', false),
        ('Rhythm Club', 'Cultural', 'Western and Indian music, vocals, acoustic jam sessions, and college band performances.', 'Band Jam Sessions, Battle of the Bands, Vocal Training, Acoustic Nights', 'Placeholder: President (TBD)', 'music_note', true),
        ('Marathi Mandal', 'Cultural', 'Celebrating regional literature, drama, Marathi Bhasha Diwas, and traditional Maharashtrian cultural heritage.', 'Shiv Jayanti Utsav, Traditional Drama, Folk Music, Poetry Recitals', 'Placeholder: President (TBD)', 'menu_book', false),
        ('Nritya Nation', 'Cultural', 'Classical, folk, hip-hop, and western dance crew performing at inter-college fests.', 'Choreography Workshops, Flash Mobs, Mega Fest Dance Face-offs', 'Placeholder: President (TBD)', 'nightlife', true),
        ('College Magazine Manthan', 'Cultural', 'Official editorial committee curating annual college magazine, articles, campus journalism, and creative arts.', 'Annual Magazine Publication, Campus Journalism, Photography Contests', 'Placeholder: President (TBD)', 'auto_stories', false),
        ('Green Club', 'Cultural', 'Environmental sustainability, eco-drives, campus biodiversity, recycling, and solar awareness.', 'Tree Plantation Drives, E-Waste Collection, Clean Campus Campaigns', 'Placeholder: President (TBD)', 'eco', false),
        ('Agnel Gymkhana / Sports Committee', 'Cultural', 'Organizing inter-college sports tournaments, football, basketball, cricket, badminton, and athletics meets.', 'Annual Sports Meet, Football League, Table Tennis Championship, Cricket Cup', 'Placeholder: President (TBD)', 'sports_soccer', true),
        ('Student Council', 'Cultural', 'Apex student representative council managing campus activities, student welfare, and flagship festivals.', 'Festival Organizing Committee, Student Welfare, Inter-Department Coordination', 'Placeholder: President (TBD)', 'diversity_3', true)
    ) AS t(c_name, c_cat, c_desc, c_act, c_pres, c_icon, c_feat)
    LOOP
        -- If club doesn't exist by trimmed lowercase name, insert it
        IF NOT EXISTS (
            SELECT 1 FROM public.clubs 
            WHERE LOWER(TRIM(name)) = LOWER(TRIM(r.c_name))
        ) THEN
            INSERT INTO public.clubs (
                name,
                category,
                description,
                activities,
                president,
                icon,
                featured,
                is_active,
                needs_admin_review
            ) VALUES (
                r.c_name,
                r.c_cat,
                r.c_desc,
                r.c_act,
                r.c_pres,
                r.c_icon,
                r.c_feat,
                true,
                false
            );
        ELSE
            -- Ensure existing matching club is active so students can access it
            UPDATE public.clubs 
            SET is_active = true,
                category = r.c_cat,
                icon = COALESCE(NULLIF(icon, ''), r.c_icon)
            WHERE LOWER(TRIM(name)) = LOWER(TRIM(r.c_name));
        END IF;
    END LOOP;
END $$;

-- 10. Notify PostgREST to reload schema cache
NOTIFY pgrst, 'reload schema';
