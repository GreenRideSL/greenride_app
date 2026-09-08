# GreenRide proposal review

Source: `GreenRide_Project_Proposal(OUR).docx`, supplied by the project owner.
This document summarizes requirements. Recommendations below are proposals,
not already-approved business rules or implemented features.

## Required scope from the proposal

| Area | Required capabilities |
| --- | --- |
| Accounts | Onboarding, registration, sign-in, profile, role-based access |
| Rider tracking | Start/finish GPS ride; distance, duration, average speed, route; ride purpose |
| Sustainability | Green Points, project-defined Green Index, qualified CO2 estimates |
| Progress | Ride history, statistics, goals, streaks, achievements |
| Maps | Interactive map of completed ride routes |
| Rentals | Provider profiles, bicycles, prices, basic availability, reservation requests |
| Provider | Manage own bicycle listings and accept/reject reservations |
| Administration | Manage users, providers, listings, reservations/platform data and settings |
| Quality | Accessibility, location privacy, reliable storage, failed-request handling |

The use-case diagram confirms rider, provider, and administrator roles. It is a
behavior diagram, not a database schema. The proposal contains an ER Diagram
heading but no visible ER diagram in the supplied document.

Optional: leaderboards/challenges, ratings/reviews, push reminders, AI insights,
and map-based nearby provider discovery. The proposal also mentions nearby
discovery in earlier sections: clarify whether a distance-sorted provider list
satisfies the first release, leaving an interactive provider map optional.

Outside the first release: payments, live availability, advanced route-safety
analysis. QR pickup/return, wearables, heatmaps, and infrastructure reporting
are future enhancements.

## Decisions needed before the relevant features

| Decision | Why it matters / suggested starting point |
| --- | --- |
| Single or multiple roles per user? | A provider may also ride. This changes the role schema and navigation. |
| How are providers approved? | Self-registration must not grant admin privileges; define provider onboarding and approval. |
| Where does administration live? | A Laravel Blade admin panel may fit your existing skills. The proposal requires administration but does not settle its client platform. |
| Locked-screen ride tracking? | Decide whether recording continues when the app is minimized or the phone locks; that changes Android service/permission and recovery work. |
| Ride purpose versus replacement? | A commute can replace a car or not. Suggest a purpose plus a separate replacement flag/vehicle type. Confirm how the proposal's `vehicle replacement` purpose maps to this. |
| Green Index and points formula? | Define weights, range, period, rounding, caps, and minimum valid ride. No formula was supplied. |
| Environmental factor? | Agree on baseline vehicle, units, source, and version. Do not assume every ride avoids motorized travel. |
| Reservation timing? | Define start/end, hourly/daily pricing, cancellation, expiry, rejection, and pickup/completion behavior. |
| Availability meaning? | A listing status is not a live calendar; define which reservations block overlapping requests. |
| Offline behavior? | Suggest storing a ride locally first and retrying upload using a unique client ride ID. Reservation submission needs server acknowledgement. |
| Streak day boundary? | Suggest `Asia/Colombo` for the initial audience; store timestamps in UTC and explicitly define the reporting timezone. |
| Privacy and retention? | Decide who can see precise routes, what admin access is justified, and when route/account data can be deleted. |

## Proposed delivery order

1. Foundation: Android tools, MVC boundaries, theme, API contract.
2. Accounts: working authentication/profile API, then Flutter authentication.
3. Ride lifecycle: local recording/recovery, upload, history, completed-route map.
4. Sustainability: approved calculations, goals, streaks, achievements, statistics.
5. Rentals: provider/listing data, reservation state changes, provider management.
6. Administration, full role testing, accessibility, reliability, release preparation.

Prepare the authorization design during step 2 even if the admin UI is delivered
later. Validate locked-screen GPS on a physical device early if it is required;
an emulator alone will not prove tracking reliability.

## Data ownership

Flutter captures GPS and can display provisional local totals. Laravel validates
submitted data and owns final saved summaries, points, Green Index, authorization,
and reservation transitions. GPS input cannot prove that a motorized journey was
actually replaced. Keep environmental values explicitly labeled as estimates.

No emissions factor, scoring formula, database migration, or feature behavior
has been implemented as part of the foundation setup.
