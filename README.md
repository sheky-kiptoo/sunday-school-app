# Sunday School App

A web app that helps a church Sunday school run its Sundays. Teachers take the register, record the offering and read the week's lesson. Admins plan lessons and follow attendance. Children get a friendly area with a story, songs, games and colouring pages.

Built for [Church name], Kenya, by [your name].

**Live app:** https://sheky-kiptoo.github.io/sunday-school-app/

## Who it is for

| Role | Login | What they do |
|---|---|---|
| Teacher | Yes, accounts are created by an admin | See this Sunday's class and lesson, take the register, enter the offering, submit |
| Admin | Yes | Plan lessons and events, manage teachers, read reports |
| Children | No | Open lessons and activities for their age group |

## Features

**Teachers**
- Home screen with a greeting, this Sunday's class, the approved lesson and upcoming events
- Register with present/absent marks and on-the-spot visitors
- Offering, lesson feedback and a single Submit that also records the teacher's own attendance
- "I can't make it" request, and a substitute mode that shows who is being covered
- In-app reminders, and a "My year" view of Sundays taught
- Past Sundays are locked once they are over

**Admins**
- Overview of any Sunday: attendance, offering and who taught, per class
- Lessons: draft, review and approve, with a copy-and-paste AI prompt helper
- Events and colouring pictures, each approved before anyone sees them
- Teachers: requests and substitutes, the monthly roster, adding people, resetting passwords
- Reports: attendance by Sunday, month and year, offerings, and teacher attendance
- Visitor follow-up, moving children between classes, and adding children in bulk

**Children (no login)**
- Pick an age group: under 6, 6 to 9, or 10 to 13
- The week's story, songs and videos, a memory-verse game, a word search and colouring pictures to print
- Upcoming events meant for everyone

## Lessons

Admins prepare lessons for the month, review and edit them, then approve them. Teachers and children only ever see approved lessons.

## Privacy and safety

- Only a child's first name, one last-name initial, class and attendance are stored. No photos, phone numbers or surnames.
- Children's records are readable only by signed-in teachers and admins. The children's area receives only approved lessons, events and pictures.
- Nobody can register themselves. Admins create every account.
- Access rules are enforced in the database (Supabase Row Level Security), not only in the app.
- The church remains responsible for complying with Kenya's Data Protection Act, 2019.

## Built with

- Flutter (Dart), running as a web app
- Supabase: Postgres database, authentication, file storage and one Edge Function
- GitHub Actions and GitHub Pages for hosting

## Run it on your computer

1. Install Flutter and clone the project:
   ```
   git clone https://github.com/sheky-kiptoo/sunday-school-app.git
   cd sunday-school-app
   flutter pub get
   ```
2. Copy `lib/config.example.dart` to `lib/config.dart` and fill in your Supabase project URL and **publishable** key. This file is ignored by Git.
3. Start it:
   ```
   flutter run -d chrome
   ```

You need your own Supabase project with the tables and rules this app expects. The setup SQL is not in this repository yet (see the roadmap).

## Deploying

Every push to `main` builds the web app on GitHub and publishes it to GitHub Pages. Add two repository secrets under Settings, Secrets and variables, Actions:

- `SUPABASE_URL`
- `SUPABASE_KEY` (the publishable key only)

A second workflow pings the database every few days so a free Supabase project does not pause from inactivity.

## Keeping keys safe

- Never commit `lib/config.dart`.
- Never put a Supabase secret or `service_role` key in the app or the repository.
- The publishable key is designed to be public. The database rules are what protect the data.

## Roadmap

- Offline register for poor internet
- Real push notifications (needs an Android build)
- Suggestion box, crossword and tap-to-fill colouring
- Month calendar view and CSV export for backups
- Database SQL and Edge Function code stored in a `supabase/` folder so the project can be rebuilt from scratch
- Final Sunday lock rules

## Licence

[Choose a licence, or leave this out]