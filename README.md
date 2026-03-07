# FieldOps

[![FieldOps](https://img.shields.io/badge/Flutter-FieldOps-02569B?logo=flutter)](https://github.com/ShioriiCodes/FieldOps)

**FieldOps** is a production-oriented Flutter mobile app for field service management. It enables companies to assign jobs to workers in the field, track job progress, upload before-and-after photos, and manage technician workflows through a clean mobile interface backed by [Supabase](https://supabase.com).

- **Repository:** [github.com/ShioriiCodes/FieldOps](https://github.com/ShioriiCodes/FieldOps)
- **App scope:** Workers only (assign jobs, check-in, photos). Admin (create/assign jobs) is handled via the website or Supabase Dashboard.

## Highlights

- Flutter mobile app with feature-based architecture
- Supabase integration for authentication, Postgres, storage, and Row Level Security
- Riverpod state management
- `go_router` navigation
- Material 3 UI with a centralized design system
- Job workflow support for `Pending`, `In Progress`, and `Completed` statuses
- Map preview and location support with `flutter_map`
- Before/after job photo uploads with Supabase Storage

## Core Features

### Authentication

- Email sign up and sign in
- Sign out
- User profile (name, email); app is **workers only** (admin is on the website)

### Dashboard

- Personalized welcome state
- Assigned jobs summary
- In-progress and completed stats
- Quick access to recent assignments

### Jobs

- List **assigned** jobs only (each job’s `assigned_to` must be the worker’s user UUID)
- View job details
- Update job status
- Open map location for a job
- Upload before and after job images

### Profile

- View worker name, email, and role
- Sign out from the account

## Tech Stack

### Frontend

- Flutter
- Dart
- Riverpod
- Material 3

### Backend

- Supabase Auth
- Supabase Postgres
- Supabase Realtime-ready architecture
- Supabase Storage
- Supabase Row Level Security

## Project Structure

```text
lib/
  core/
    constants/
    router/
    services/
    theme/
    utils/
  features/
    auth/
    dashboard/
    jobs/
    profile/
  shared/
    widgets/
  app.dart
  main.dart
```

## Important Files

- `lib/main.dart`: app bootstrap and Supabase initialization
- `lib/app.dart`: root app widget and router wiring
- `lib/core/constants/env.dart`: Supabase URL and publishable key
- `lib/core/theme/app_theme.dart`: centralized Material 3 theme
- `lib/core/constants/app_colors.dart`: global color system
- `lib/core/router/app_router.dart`: app routes and auth redirects
- `supabase/schema.sql`: database schema and RLS policies

## Setup

### 1. Install dependencies

```bash
flutter pub get
```

### 2. Configure Supabase

Update `lib/core/constants/env.dart` with your Supabase project values:

```dart
class Env {
  Env._();

  static const String supabaseUrl = 'https://your-project.supabase.co';
  static const String supabaseAnonKey = 'your-publishable-key';
}
```

Use the Supabase **publishable** key in the Flutter app, not the secret key.

**Email confirmation:** By default Supabase requires users to confirm their email before signing in. For development or internal apps you can turn this off: **Authentication → Providers → Email** → disable **Confirm email**. If you already have users who never confirmed, run in the SQL Editor: `update auth.users set email_confirmed_at = now() where email_confirmed_at is null;`

### 3. Create database tables and policies

Run the SQL from:

```text
supabase/schema.sql
```

This sets up:

- `users`
- `jobs`
- `job_photos`
- auth profile trigger
- RLS policies for worker-safe access

### 4. Configure Storage

Create a bucket named `job_photos` in Supabase Storage and apply the matching access policies described in `supabase/schema.sql`.

### 5. Run the app

```bash
flutter run
```

### 6. Assign jobs so workers see them

**Workers only see jobs where `assigned_to` equals their user ID.** If you add jobs in the database but leave `assigned_to` empty (NULL), they will not appear in the app.

**To assign a job to a worker:**

1. Get the worker’s user UUID from **Supabase → Authentication → Users** (copy the **UID**).
2. In **Table Editor → jobs**, set the job’s **`assigned_to`** column to that UUID.

**Example (SQL Editor):** assign a job to a known user ID:

```sql
UPDATE public.jobs
SET assigned_to = '064eaad9-92a4-4516-808e-c67f020a045f'
WHERE id = 'your-job-id';
```

Or when inserting a new job:

```sql
INSERT INTO public.jobs (title, description, status, assigned_to, created_at)
VALUES (
  'Repair at site A',
  'Fix equipment.',
  'pending',
  '064eaad9-92a4-4516-808e-c67f020a045f',  -- worker's UUID from Auth → Users
  now()
);
```

Until `assigned_to` is set to the worker’s UUID, “My jobs” in the app will stay empty.

## Dependencies

Main packages used in this project:

- `flutter_riverpod`
- `supabase_flutter`
- `go_router`
- `image_picker`
- `flutter_map`
- `latlong2`

## Security Notes

- Workers should only be able to read and update jobs assigned to them
- Photo access is restricted through policies tied to assigned jobs
- Never expose Supabase secret keys in the mobile client

## Current Status

- Backend integration with Supabase (Auth, Postgres, Storage, RLS)
- Feature-based architecture and reusable UI
- Workers: assigned jobs, GPS check-in (100 m), before/after photos, map view
- Session persistence (stay signed in across app restarts)

Extensible for admin web dashboard, offline support, push notifications, and richer realtime updates.

---

**FieldOps** · [ShioriiCodes/FieldOps](https://github.com/ShioriiCodes/FieldOps)
