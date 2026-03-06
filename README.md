# FieldOps

FieldOps is a production-oriented Flutter mobile app for field service management. It enables companies to assign jobs to workers in the field, track job progress, upload before-and-after photos, and manage technician workflows through a clean mobile interface backed by Supabase.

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

- Email sign up
- Email sign in
- Sign out
- User profile support for `admin` and `worker` roles

### Dashboard

- Personalized welcome state
- Assigned jobs summary
- In-progress and completed stats
- Quick access to recent assignments

### Jobs

- List assigned jobs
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

This project includes:

- backend integration foundation
- feature-based application structure
- reusable UI system
- production-style mobile layouts for core flows

It is ready to be extended with admin workflows, offline support, notifications, advanced job filters, and richer realtime experiences.
