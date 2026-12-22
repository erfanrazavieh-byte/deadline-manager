-- Initial PostgreSQL schema for the planned Iran-hosted Deadline Manager.
-- Keep UUIDs from the Supabase export so task ownership and shared-board links remain stable.
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL UNIQUE,
  password_hash text,
  email_verified_at timestamptz,
  password_reset_token_hash text,
  password_reset_expires_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  disabled boolean NOT NULL DEFAULT false
);

CREATE TABLE IF NOT EXISTS tasks (
  id text PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text NOT NULL DEFAULT '',
  due text NOT NULL,
  category text DEFAULT 'شخصی',
  priority text DEFAULT 'medium',
  status text DEFAULT 'todo',
  reminders jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  source_guest_task_id text,
  CONSTRAINT tasks_priority_check CHECK (priority IN ('low','medium','high')),
  CONSTRAINT tasks_status_check CHECK (status IN ('todo','doing','done'))
);
CREATE INDEX IF NOT EXISTS tasks_user_due_idx ON tasks(user_id,due);
CREATE UNIQUE INDEX IF NOT EXISTS tasks_shared_source_idx
  ON tasks(user_id,source_guest_task_id) WHERE source_guest_task_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS push_subscriptions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  guest_for_user_id uuid REFERENCES users(id) ON DELETE CASCADE,
  endpoint text NOT NULL UNIQUE,
  p256dh text NOT NULL,
  auth text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS push_delivery_log (
  task_id text NOT NULL,
  reminder_id text NOT NULL,
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  scheduled_at timestamptz NOT NULL,
  status text NOT NULL DEFAULT 'processing' CHECK (status IN ('processing','sent','failed')),
  attempts integer NOT NULL DEFAULT 1,
  locked_at timestamptz NOT NULL DEFAULT now(),
  sent_at timestamptz,
  last_error text,
  PRIMARY KEY(task_id,reminder_id)
);

CREATE TABLE IF NOT EXISTS sent_push_reminders (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  marker text NOT NULL UNIQUE,
  task_id text NOT NULL,
  reminder_id text NOT NULL,
  sent_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS periodic_reminders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title text NOT NULL CHECK (length(trim(title)) > 0),
  message text NOT NULL CHECK (length(trim(message)) > 0),
  schedule_type text NOT NULL CHECK (schedule_type IN ('interval','daily')),
  interval_minutes integer,
  daily_time time,
  timezone text NOT NULL DEFAULT 'Asia/Tehran',
  next_run_at timestamptz NOT NULL,
  enabled boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT periodic_schedule_check CHECK (
    (schedule_type='interval' AND interval_minutes BETWEEN 1 AND 525600 AND daily_time IS NULL)
    OR (schedule_type='daily' AND interval_minutes IS NULL AND daily_time IS NOT NULL)
  )
);
CREATE INDEX IF NOT EXISTS periodic_reminders_due_idx ON periodic_reminders(enabled,next_run_at);
CREATE INDEX IF NOT EXISTS periodic_reminders_user_idx ON periodic_reminders(user_id,created_at DESC);
