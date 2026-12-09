-- =============================================================================
-- ClubHub / Arya Club - Comprehensive Database Schema & Migration
-- =============================================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. PROFILES TABLE
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT NOT NULL,
    full_name TEXT NOT NULL,
    department TEXT NOT NULL DEFAULT 'General',
    graduation_year TEXT NOT NULL DEFAULT '2026',
    role TEXT NOT NULL DEFAULT 'student' CHECK (role IN ('student', 'admin')),
    avatar_url TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- Index on role & email for fast lookups
CREATE INDEX IF NOT EXISTS idx_profiles_role ON public.profiles(role);
CREATE INDEX IF NOT EXISTS idx_profiles_email ON public.profiles(email);

-- 2. CLUBS TABLE
CREATE TABLE IF NOT EXISTS public.clubs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL UNIQUE,
    category TEXT NOT NULL,
    description TEXT NOT NULL,
    president TEXT NOT NULL DEFAULT 'Placeholder President (TBD)',
    activities TEXT DEFAULT '',
    icon_name TEXT,
    member_count INT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- Index on category
CREATE INDEX IF NOT EXISTS idx_clubs_category ON public.clubs(category);

-- 3. CLUB MEMBERSHIPS TABLE
CREATE TABLE IF NOT EXISTS public.club_memberships (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    club_id UUID NOT NULL REFERENCES public.clubs(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('pending', 'approved', 'rejected', 'active')),
    joined_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    CONSTRAINT unique_club_user_membership UNIQUE (club_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_club_memberships_club ON public.club_memberships(club_id);
CREATE INDEX IF NOT EXISTS idx_club_memberships_user ON public.club_memberships(user_id);

-- Backward-compatibility view/alias for club_members
CREATE OR REPLACE VIEW public.club_members AS 
SELECT id, club_id, user_id, status, joined_at as created_at 
FROM public.club_memberships;

-- 4. EVENTS TABLE
CREATE TABLE IF NOT EXISTS public.events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    date_time TIMESTAMPTZ NOT NULL,
    location TEXT NOT NULL,
    club_id UUID REFERENCES public.clubs(id) ON DELETE SET NULL,
    capacity INT DEFAULT 100,
    is_published BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_events_date ON public.events(date_time);
CREATE INDEX IF NOT EXISTS idx_events_club ON public.events(club_id);

-- 5. EVENT REGISTRATIONS TABLE
CREATE TABLE IF NOT EXISTS public.event_registrations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id UUID NOT NULL REFERENCES public.events(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    status TEXT NOT NULL DEFAULT 'confirmed' CHECK (status IN ('registered', 'confirmed', 'attended', 'cancelled')),
    registered_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    CONSTRAINT unique_event_user_registration UNIQUE (event_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_event_reg_event ON public.event_registrations(event_id);
CREATE INDEX IF NOT EXISTS idx_event_reg_user ON public.event_registrations(user_id);

-- 6. ANNOUNCEMENTS TABLE
CREATE TABLE IF NOT EXISTS public.announcements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title TEXT NOT NULL,
    content TEXT NOT NULL,
    author TEXT NOT NULL DEFAULT 'ClubHub Admin',
    category TEXT NOT NULL DEFAULT 'General',
    is_published BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_announcements_created ON public.announcements(created_at DESC);

-- 7. ACTIVITY LOGS TABLE
CREATE TABLE IF NOT EXISTS public.activity_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    action TEXT NOT NULL,
    details TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_activity_logs_created ON public.activity_logs(created_at DESC);

-- =============================================================================
-- HELPER FUNCTIONS & TRIGGERS
-- =============================================================================

-- Increment club member count
CREATE OR REPLACE FUNCTION public.increment_club_member_count(club_id_param UUID)
RETURNS void AS $$
BEGIN
    UPDATE public.clubs
    SET member_count = member_count + 1,
        updated_at = timezone('utc'::text, now())
    WHERE id = club_id_param;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Decrement club member count
CREATE OR REPLACE FUNCTION public.decrement_club_member_count(club_id_param UUID)
RETURNS void AS $$
BEGIN
    UPDATE public.clubs
    SET member_count = GREATEST(0, member_count - 1),
        updated_at = timezone('utc'::text, now())
    WHERE id = club_id_param;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Helper to check if current user is admin
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND role = 'admin'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

-- Trigger to create profile on signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    user_role TEXT := 'student';
    user_full_name TEXT;
    user_department TEXT;
    user_year TEXT;
BEGIN
    -- Check if bootstrap admin email
    IF LOWER(NEW.email) = 'admin@clubhub.com' THEN
        user_role := 'admin';
    END IF;

    user_full_name := COALESCE(NEW.raw_user_meta_data->>'full_name', (CASE WHEN user_role = 'admin' THEN 'System Admin' ELSE 'Student' END));
    user_department := COALESCE(NEW.raw_user_meta_data->>'department', (CASE WHEN user_role = 'admin' THEN 'Administration' ELSE 'General' END));
    user_year := COALESCE(NEW.raw_user_meta_data->>'graduation_year', '2026');

    INSERT INTO public.profiles (id, email, full_name, department, graduation_year, role)
    VALUES (NEW.id, NEW.email, user_full_name, user_department, user_year, user_role)
    ON CONFLICT (id) DO UPDATE
    SET email = EXCLUDED.email,
        full_name = EXCLUDED.full_name;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Recreate trigger on auth.users
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- =============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- =============================================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clubs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.club_memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_registrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.activity_logs ENABLE ROW LEVEL SECURITY;

-- PROFILES POLICIES
DROP POLICY IF EXISTS "Public profiles are viewable by authenticated users" ON public.profiles;
CREATE POLICY "Public profiles are viewable by authenticated users"
ON public.profiles FOR SELECT TO authenticated
USING (true);

DROP POLICY IF EXISTS "Users can insert their own profile" ON public.profiles;
CREATE POLICY "Users can insert their own profile"
ON public.profiles FOR INSERT TO authenticated
WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "Users can update their own profile details" ON public.profiles;
CREATE POLICY "Users can update their own profile details"
ON public.profiles FOR UPDATE TO authenticated
USING (auth.uid() = id)
WITH CHECK (
    auth.uid() = id AND 
    (role = (SELECT role FROM public.profiles WHERE id = auth.uid()) OR public.is_admin())
);

DROP POLICY IF EXISTS "Admins can update any profile" ON public.profiles;
CREATE POLICY "Admins can update any profile"
ON public.profiles FOR ALL TO authenticated
USING (public.is_admin());

-- CLUBS POLICIES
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

-- CLUB MEMBERSHIPS POLICIES
DROP POLICY IF EXISTS "Users can view memberships" ON public.club_memberships;
CREATE POLICY "Users can view memberships"
ON public.club_memberships FOR SELECT TO authenticated
USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Users can join clubs" ON public.club_memberships;
CREATE POLICY "Users can join clubs"
ON public.club_memberships FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can leave clubs or admins manage" ON public.club_memberships;
CREATE POLICY "Users can leave clubs or admins manage"
ON public.club_memberships FOR DELETE TO authenticated
USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Admins can update membership status" ON public.club_memberships;
CREATE POLICY "Admins can update membership status"
ON public.club_memberships FOR UPDATE TO authenticated
USING (public.is_admin());

-- EVENTS POLICIES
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

-- EVENT REGISTRATIONS POLICIES
DROP POLICY IF EXISTS "Users can view their registrations or admins view all" ON public.event_registrations;
CREATE POLICY "Users can view their registrations or admins view all"
ON public.event_registrations FOR SELECT TO authenticated
USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Users can register for events" ON public.event_registrations;
CREATE POLICY "Users can register for events"
ON public.event_registrations FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can cancel registration or admins manage" ON public.event_registrations;
CREATE POLICY "Users can cancel registration or admins manage"
ON public.event_registrations FOR DELETE TO authenticated
USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Admins can update registration status" ON public.event_registrations;
CREATE POLICY "Admins can update registration status"
ON public.event_registrations FOR UPDATE TO authenticated
USING (public.is_admin());

-- ANNOUNCEMENTS POLICIES
DROP POLICY IF EXISTS "Announcements are viewable by all" ON public.announcements;
CREATE POLICY "Announcements are viewable by all"
ON public.announcements FOR SELECT TO authenticated
USING (is_published = true OR public.is_admin());

DROP POLICY IF EXISTS "Admins can manage announcements" ON public.announcements;
CREATE POLICY "Admins can manage announcements"
ON public.announcements FOR ALL TO authenticated
USING (public.is_admin());

-- ACTIVITY LOGS POLICIES
DROP POLICY IF EXISTS "Users can insert activity logs" ON public.activity_logs;
CREATE POLICY "Users can insert activity logs"
ON public.activity_logs FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id OR user_id IS NULL);

DROP POLICY IF EXISTS "Admins can view activity logs" ON public.activity_logs;
CREATE POLICY "Admins can view activity logs"
ON public.activity_logs FOR SELECT TO authenticated
USING (public.is_admin());

-- =============================================================================
-- SEED DATA: 13 OFFICIAL FCRIT CLUBS WITH CLEAR PLACEHOLDER PRESIDENTS
-- =============================================================================

INSERT INTO public.clubs (name, category, description, president, activities, member_count)
VALUES
    (
        'Agnels Robotics Club (ARC)',
        'Technology',
        'Designing autonomous robots, microcontrollers, embedded systems, and competing in national robotics challenges.',
        'Placeholder: Prof. S. Sharma (Faculty Advisor & Acting Lead)',
        'Robo-wars, Autonomous Line Follower, Drone Building, Arduino & ROS Workshops',
        25
    ),
    (
        'Team Kaiser Racing (BAJA FCRIT)',
        'Technology',
        'Designing, fabricating, and racing all-terrain vehicles (ATVs) for national BAJA SAE India competitions.',
        'Placeholder: Lead Design Engineer (TBD)',
        'Chassis Design, Powertrain Fabrication, Suspension Dynamics, Vehicle Testing',
        18
    ),
    (
        'Aero FCRIT',
        'Technology',
        'Design and development of RC aircraft, fixed-wing drones, and aerospace engineering projects.',
        'Placeholder: Flight Operations Lead (TBD)',
        'Aeromodelling, RC Flight Simulators, Payload Delivery Drone Design',
        15
    ),
    (
        'SAE-FCRIT',
        'Technology',
        'Society of Automotive Engineers student chapter focused on mobility engineering and automotive innovation.',
        'Placeholder: Student Chapter Lead (TBD)',
        'Automotive Engineering Workshops, Industrial Plant Visits, Technical Paper Presentations',
        20
    ),
    (
        'Algozenith FCRIT',
        'Technology',
        'Competitive programming, algorithmic problem-solving, data structures, and coding bootcamps.',
        'Placeholder: Competitive Coding Head (TBD)',
        'Weekly LeetCode Sprints, Hackathons, ICPC Prep, Algorithms Bootcamps',
        30
    ),
    (
        'AIDL (AI & Deep Learning)',
        'Technology',
        'Exploring artificial intelligence, machine learning models, neural networks, and computer vision.',
        'Placeholder: AI Research Coordinator (TBD)',
        'PyTorch/TensorFlow Hands-on, Computer Vision Projects, NLP Paper Reading Groups',
        28
    ),
    (
        'Drama Club',
        'Arts & Culture',
        'Theatrical performances, street plays (Nukkad Natak), scriptwriting, stage acting, and cultural competitions.',
        'Placeholder: Drama Secretary (TBD)',
        'Annual Street Plays, One-Act Play Competitions, Scriptwriting Workshops',
        14
    ),
    (
        'Samvaad Debate Club',
        'Arts & Culture',
        'Debating society, elocution, public speaking, model UNs, and inter-collegiate parliamentary debate contests.',
        'Placeholder: Parliamentary Debate Convener (TBD)',
        'Mock Parliament, Elocution Cups, MUN Training, Weekly Open Debates',
        16
    ),
    (
        'E-Cell (Entrepreneurship Cell)',
        'Entrepreneurship',
        'Fostering startup culture, business pitch competitions, ideathons, venture capital talks, and mentorship sessions.',
        'Placeholder: Incubation Coordinator (TBD)',
        'Pitch Days, Shark Tank FCRIT, Startup Networking, Founder AMA Sessions',
        22
    ),
    (
        'CSI Student Chapter',
        'Academic',
        'Computer Society of India student branch organizing tech workshops, software hackathons, and guest lectures.',
        'Placeholder: Chapter President (TBD)',
        'Full Stack Development Bootcamps, Cyber Security Seminars, Tech Talks',
        35
    ),
    (
        'IEI Student Chapter',
        'Academic',
        'Institution of Engineers (India) chapter promoting multi-disciplinary engineering innovation and research seminars.',
        'Placeholder: Academic Liaison (TBD)',
        'Research Symposiums, Multi-Disciplinary Projects, Industry Conclaves',
        20
    ),
    (
        'Student Council',
        'Student Bodies',
        'Official student representative council managing campus activities, student welfare, and flagship festivals.',
        'Placeholder: General Secretary (TBD)',
        'Festival Organizing Committee, Student Welfare, Inter-Department Coordination',
        40
    ),
    (
        'Agnel Gymkhana / Sports Committee',
        'Sports',
        'Organizing inter-college sports tournaments, football, basketball, cricket, badminton, and athletics meets.',
        'Placeholder: Sports Secretary (TBD)',
        'Annual Sports Meet, Football League, Table Tennis Championship, Cricket Cup',
        30
    )
ON CONFLICT (name) DO UPDATE
SET description = EXCLUDED.description,
    president = EXCLUDED.president,
    activities = EXCLUDED.activities;

-- SEED FLAGSHIP EVENTS
INSERT INTO public.events (title, description, date_time, location, capacity, is_published)
VALUES
    (
        'FACES 2026 — Annual Sports & Cultural Festival',
        'The flagship inter-departmental sports and cultural mega-fest featuring dance, music, drama, athletics, and awards night.',
        timezone('utc'::text, now() + interval '5 days'),
        'FCRIT Campus & Sports Complex',
        500,
        true
    ),
    (
        'ETAMAX 2026 — Annual Technical & Innovation Symposium',
        'The grand national-level technical symposium featuring 24-hr hackathon, robo-wars, paper presentations, and tech expo.',
        timezone('utc'::text, now() + interval '14 days'),
        'Main Auditorium & Engineering Block',
        400,
        true
    )
ON CONFLICT DO NOTHING;
