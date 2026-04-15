-- EXTENSIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ENUM TYPES
CREATE TYPE user_status  AS ENUM ('pending','approved','suspended','rejected');
CREATE TYPE role_type    AS ENUM ('super_admin','community_admin','group_admin','member');
CREATE TYPE pay_category AS ENUM ('dues','levy','fine','donation');
CREATE TYPE pay_status   AS ENUM ('pending','success','failed');

-- USERS
CREATE TABLE public.users (
  id                    UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name             TEXT NOT NULL,
  phone                 TEXT,
  email                 TEXT UNIQUE NOT NULL,
  date_of_birth         DATE,
  sex                   TEXT CHECK (sex IN ('Male','Female')),
  village               TEXT,
  avatar_url            TEXT,
  status                user_status DEFAULT 'pending',
  comment_enabled       BOOLEAN DEFAULT TRUE,
  force_password_change BOOLEAN DEFAULT FALSE,
  deleted_at            TIMESTAMPTZ,
  created_at            TIMESTAMPTZ DEFAULT NOW(),
  updated_at            TIMESTAMPTZ DEFAULT NOW()
);

-- ROLES
CREATE TABLE public.user_roles (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id    UUID REFERENCES public.users(id) ON DELETE CASCADE,
  role       role_type NOT NULL,
  scope_id   UUID,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, role, scope_id)
);

-- GROUPS / UMUNNA / AGE GRADES
CREATE TABLE public.groups (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name        TEXT NOT NULL,
  type        TEXT CHECK (type IN ('community','umunna','age_grade','group')),
  description TEXT,
  created_by  UUID REFERENCES public.users(id),
  deleted_at  TIMESTAMPTZ,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE public.group_members (
  id        UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  group_id  UUID REFERENCES public.groups(id) ON DELETE CASCADE,
  user_id   UUID REFERENCES public.users(id) ON DELETE CASCADE,
  status    TEXT CHECK (status IN ('pending','approved','denied','suspended')),
  joined_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(group_id, user_id)
);

-- POSTS
CREATE TABLE public.posts (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  author_id  UUID REFERENCES public.users(id) ON DELETE CASCADE,
  group_id   UUID REFERENCES public.groups(id),
  content    TEXT,
  image_url  TEXT,
  scope      TEXT DEFAULT 'community',
  deleted_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- COMMENTS
CREATE TABLE public.comments (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  post_id    UUID REFERENCES public.posts(id) ON DELETE CASCADE,
  author_id  UUID REFERENCES public.users(id) ON DELETE CASCADE,
  content    TEXT NOT NULL,
  deleted_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- LIKES
CREATE TABLE public.likes (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  post_id    UUID REFERENCES public.posts(id) ON DELETE CASCADE,
  user_id    UUID REFERENCES public.users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(post_id, user_id)
);

-- MESSAGES
CREATE TABLE public.messages (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  sender_id   UUID REFERENCES public.users(id),
  receiver_id UUID REFERENCES public.users(id),
  group_id    UUID REFERENCES public.groups(id),
  content     TEXT,
  read        BOOLEAN DEFAULT FALSE,
  deleted_at  TIMESTAMPTZ,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- POLLS
CREATE TABLE public.polls (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  group_id    UUID REFERENCES public.groups(id),
  created_by  UUID REFERENCES public.users(id),
  question    TEXT NOT NULL,
  description TEXT,
  options     JSONB NOT NULL,
  ends_at     TIMESTAMPTZ,
  deleted_at  TIMESTAMPTZ,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- VOTES
CREATE TABLE public.votes (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  poll_id    UUID REFERENCES public.polls(id) ON DELETE CASCADE,
  user_id    UUID REFERENCES public.users(id) ON DELETE CASCADE,
  option_id  TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(poll_id, user_id)
);

-- PAYMENTS
CREATE TABLE public.payments (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id    UUID REFERENCES public.users(id),
  group_id   UUID REFERENCES public.groups(id),
  category   pay_category,
  amount     NUMERIC(12,2),
  currency   TEXT DEFAULT 'NGN',
  reference  TEXT UNIQUE NOT NULL,
  status     pay_status DEFAULT 'pending',
  metadata   JSONB,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- FILES
CREATE TABLE public.files (
  id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  group_id      UUID REFERENCES public.groups(id),
  uploaded_by   UUID REFERENCES public.users(id),
  name          TEXT NOT NULL,
  storage_path  TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  deleted_at    TIMESTAMPTZ,
  created_at    TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE public.file_access_logs (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  file_id     UUID REFERENCES public.files(id),
  user_id     UUID REFERENCES public.users(id),
  accessed_at TIMESTAMPTZ DEFAULT NOW()
);

-- LEADERS
CREATE TABLE public.leaders (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name        TEXT NOT NULL,
  title       TEXT,
  bio         TEXT,
  photo_url   TEXT,
  leader_type TEXT CHECK (leader_type IN ('community','political','hall_of_fame','past_pg')),
  sort_order  INT DEFAULT 0,
  deleted_at  TIMESTAMPTZ,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- CONTACT MESSAGES
CREATE TABLE public.contact_messages (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name       TEXT NOT NULL,
  phone      TEXT,
  email      TEXT NOT NULL,
  subject    TEXT,
  recipient  TEXT,
  body       TEXT,
  read       BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ANNOUNCEMENTS
CREATE TABLE public.announcements (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  text       TEXT NOT NULL,
  active     BOOLEAN DEFAULT TRUE,
  created_by UUID REFERENCES public.users(id),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- NEWS
CREATE TABLE public.news (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title      TEXT NOT NULL,
  body       TEXT,
  image_url  TEXT,
  created_by UUID REFERENCES public.users(id),
  deleted_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- GALLERY
CREATE TABLE public.gallery (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  type       TEXT CHECK (type IN ('image','video')),
  url        TEXT NOT NULL,
  caption    TEXT,
  sort_order INT DEFAULT 0,
  deleted_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- SITE SETTINGS
CREATE TABLE public.site_settings (
  key   TEXT PRIMARY KEY,
  value TEXT DEFAULT ''
);

INSERT INTO public.site_settings (key) VALUES
  ('landing_video_url'),
  ('map_embed_url'),
  ('tiktok_url'),
  ('facebook_url'),
  ('instagram_url'),
  ('youtube_url'),
  ('about_text'),
  ('landing_wallpaper'),
  ('login_wallpaper'),
  ('kyc_wallpaper');

UPDATE public.site_settings
SET value = 'Akpu is known as the Land of the Ancients...'
WHERE key = 'about_text';

-- ACTIVITY LOGS
CREATE TABLE public.activity_logs (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  actor_id    UUID REFERENCES public.users(id),
  action      TEXT NOT NULL,
  target_id   UUID,
  target_type TEXT,
  metadata    JSONB,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);