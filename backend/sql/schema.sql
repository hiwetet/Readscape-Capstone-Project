CREATE TABLE IF NOT EXISTS readscape_users (
 id BIGSERIAL PRIMARY KEY,
 name TEXT NOT NULL,
 username TEXT NOT NULL,
 email TEXT NOT NULL,
 password_hash TEXT NOT NULL,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS readscape_username_unique ON readscape_users (lower(username));
CREATE UNIQUE INDEX IF NOT EXISTS readscape_email_unique ON readscape_users (lower(email));
CREATE TABLE IF NOT EXISTS readscape_books (
 id TEXT PRIMARY KEY,
 title TEXT NOT NULL,
 authors JSONB NOT NULL DEFAULT '[]',
 description TEXT NOT NULL DEFAULT '',
 categories JSONB NOT NULL DEFAULT '[]',
 pages INTEGER NOT NULL DEFAULT 0 CHECK (pages >= 0),
 cover TEXT NOT NULL DEFAULT ''
);
CREATE TABLE IF NOT EXISTS readscape_user_books (
 user_id BIGINT NOT NULL REFERENCES readscape_users(id) ON DELETE CASCADE,
 book_id TEXT NOT NULL REFERENCES readscape_books(id),
 status TEXT NOT NULL DEFAULT 'want' CHECK (status IN ('want','reading','finished')),
 current_page INTEGER NOT NULL DEFAULT 0 CHECK (current_page >= 0),
 added_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 PRIMARY KEY (user_id, book_id)
);

-- Add fields used by the final implementation without replacing existing data.
ALTER TABLE readscape_users ADD COLUMN IF NOT EXISTS bio TEXT NOT NULL DEFAULT '';
ALTER TABLE readscape_users ADD COLUMN IF NOT EXISTS location TEXT NOT NULL DEFAULT '';
ALTER TABLE readscape_users ADD COLUMN IF NOT EXISTS role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user','moderator','admin'));
ALTER TABLE readscape_users ADD COLUMN IF NOT EXISTS is_suspended BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE readscape_user_books ADD COLUMN IF NOT EXISTS finished_at TIMESTAMPTZ;
ALTER TABLE readscape_user_books ADD COLUMN IF NOT EXISTS custom_title TEXT;
ALTER TABLE readscape_user_books ADD COLUMN IF NOT EXISTS custom_author TEXT;
ALTER TABLE readscape_user_books ADD COLUMN IF NOT EXISTS custom_genre TEXT;
ALTER TABLE readscape_user_books ADD COLUMN IF NOT EXISTS custom_pages INTEGER;
ALTER TABLE readscape_user_books ADD COLUMN IF NOT EXISTS custom_cover TEXT;

CREATE TABLE IF NOT EXISTS readscape_goals (
 user_id BIGINT NOT NULL REFERENCES readscape_users(id) ON DELETE CASCADE,
 id TEXT NOT NULL,
 title TEXT NOT NULL,
 target INTEGER NOT NULL CHECK (target > 0),
 unit TEXT NOT NULL CHECK (unit IN ('books','pages','days','minutes')),
 current_progress INTEGER NOT NULL DEFAULT 0 CHECK (current_progress >= 0),
 is_main BOOLEAN NOT NULL DEFAULT false,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 PRIMARY KEY (user_id,id)
);
CREATE TABLE IF NOT EXISTS readscape_friendships (
 id BIGSERIAL PRIMARY KEY,
 requester_id BIGINT NOT NULL REFERENCES readscape_users(id) ON DELETE CASCADE,
 recipient_id BIGINT NOT NULL REFERENCES readscape_users(id) ON DELETE CASCADE,
 status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','accepted')),
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 accepted_at TIMESTAMPTZ,
 CHECK (requester_id <> recipient_id)
);
CREATE UNIQUE INDEX IF NOT EXISTS readscape_friendship_pair ON readscape_friendships
 (LEAST(requester_id,recipient_id), GREATEST(requester_id,recipient_id));
CREATE TABLE IF NOT EXISTS readscape_clubs (
 id BIGSERIAL PRIMARY KEY,
 name TEXT NOT NULL,
 description TEXT NOT NULL DEFAULT '',
 category TEXT NOT NULL DEFAULT 'General',
 visibility TEXT NOT NULL DEFAULT 'public' CHECK (visibility IN ('public','private')),
 current_book TEXT,
 next_meeting TIMESTAMPTZ,
 created_by BIGINT NOT NULL REFERENCES readscape_users(id) ON DELETE CASCADE,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS readscape_club_members (
 club_id BIGINT NOT NULL REFERENCES readscape_clubs(id) ON DELETE CASCADE,
 user_id BIGINT NOT NULL REFERENCES readscape_users(id) ON DELETE CASCADE,
 role TEXT NOT NULL DEFAULT 'member' CHECK (role IN ('owner','member')),
 joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 PRIMARY KEY (club_id,user_id)
);
CREATE TABLE IF NOT EXISTS readscape_club_join_requests (
 id BIGSERIAL PRIMARY KEY,
 club_id BIGINT NOT NULL REFERENCES readscape_clubs(id) ON DELETE CASCADE,
 user_id BIGINT NOT NULL REFERENCES readscape_users(id) ON DELETE CASCADE,
 status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','declined')),
 requested_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 reviewed_at TIMESTAMPTZ,
 UNIQUE (club_id,user_id)
);
CREATE TABLE IF NOT EXISTS readscape_reports (
 id BIGSERIAL PRIMARY KEY,
 reporter_id BIGINT NOT NULL REFERENCES readscape_users(id) ON DELETE CASCADE,
 reported_user_id BIGINT REFERENCES readscape_users(id) ON DELETE SET NULL,
 club_id BIGINT REFERENCES readscape_clubs(id) ON DELETE SET NULL,
 reason TEXT NOT NULL,
 description TEXT NOT NULL DEFAULT '',
 status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','reviewed','dismissed')),
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 reviewed_by BIGINT REFERENCES readscape_users(id) ON DELETE SET NULL,
 reviewed_at TIMESTAMPTZ
);
CREATE TABLE IF NOT EXISTS readscape_admin_activity (
 id BIGSERIAL PRIMARY KEY,
 actor_id BIGINT REFERENCES readscape_users(id) ON DELETE SET NULL,
 action TEXT NOT NULL,
 target_type TEXT NOT NULL,
 target_id TEXT NOT NULL,
 details JSONB NOT NULL DEFAULT '{}',
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
