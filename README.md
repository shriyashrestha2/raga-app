# RU Raga

An iOS app for running a college dance team: scheduling practices, tracking who's
coming and who showed up, and keeping announcements and team finances in one place.

<p>
  <img src="docs/screenshots/roundup.png" width="200" alt="Roundup: team calendar with color-coded events">
  <img src="docs/screenshots/practice.png" width="200" alt="Practice: upcoming sessions with RSVP counts">
  <img src="docs/screenshots/attendance.png" width="200" alt="Attendance: each member marked present, absent or late">
  <img src="docs/screenshots/finance.png" width="200" alt="Finance: fundraising total and breakdown by source">
</p>

*All names and numbers shown are made up.*

## Features

- **Practices and RSVPs.** Captains schedule, edit and delete sessions. Dancers answer in
  one tap, and declining requires a short reason so captains can plan around it.
- **Attendance.** Mark everyone present, then tap the exceptions to absent or late.
- **Roundup.** A color-coded calendar and feed for practices, events, tasks and announcements.
- **Finance.** Fundraising totals, each dancer's quota progress, and fines.
- **Role-based access.** Seven roles, from captain to newbie, each with its own
  permissions. The API checks them on every restricted action, and the app only shows
  the tools a role can use.

## Built with

| | |
|---|---|
| **iOS app** | Swift, SwiftUI, async/await, iOS 17+, XcodeGen |
| **API** | TypeScript, Node.js, Express 5, Zod |
| **Database** | Prisma with SQLite |
| **UI walkthrough** | XCUITest |

## Try it

You'll need a Mac with Xcode, Node.js, and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

**1. Start the API with demo data**

```sh
cd backend
npm install
npm run demo
```

**2. Open the app**

```sh
cd ios
xcodegen generate
open RagaApp.xcodeproj
```

Choose the **RagaDemo** scheme and an iPhone simulator, then press Run. The app opens
signed in as a made-up captain.

For regular development with your own database, see [`backend/README.md`](backend/README.md)
and use the **RagaApp** scheme.

## Project layout

- `ios/RagaApp/` – the SwiftUI app: `Views`, `ViewModels`, `Models` and `Networking`
- `ios/DemoUITests/` – a UI test that walks through the main features
- `backend/src/` – the API; `permissions.ts` holds the rules for each role
- `backend/prisma/` – database schema, migrations and demo data
- `team-app-prd.md` – the original product requirements

## Status

This is a working prototype that runs locally. Before a real team could use it:

- **Sign-in:** there's no secure login yet. A profile switcher stands in for it, and the
  API trusts the user ID the app sends.
- **Hosting:** the API runs on your own machine.

Chat, a video library, practice planning, props and costumes, and competition tools are
partly built and switched off in `ios/RagaApp/FeatureFlags.swift` while the core features
are finished.
