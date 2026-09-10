# Prepare the Laravel 13 API before screens

**Update:** Authentication now uses the supplied deployed API contract. See
[authentication.md](authentication.md) for the implemented routes and behavior.
The preparation notes below predate that contract and are historical guidance,
not the source of truth for current authentication fields or endpoints.

This is a preparation guide and **draft contract**, not a report of implemented
backend features. Your Laravel folder was not supplied, so no backend code,
database, or credentials were inspected or changed. Check the existing project
before running installation commands or creating duplicate tables/routes.

## 1. Audit the backend you already have

Run these in the Laravel project folder, not in `greenride_app`:

```powershell
php artisan --version
php artisan about
php artisan route:list --path=api
php artisan migrate:status
composer show laravel/sanctum
```

Record the framework version, database connection status, existing migrations,
API routes, and authentication approach. If dependencies have not been installed,
run `composer install` using that project's lockfile first. Keep the backend in
its own folder/repository; Flutter does not need a copy of its PHP source.

Verify the Laravel `.env` points to the intended **development** database. Create
an application key only if this is a new unconfigured project; do not regenerate
an existing `APP_KEY`. Review pending migrations before applying them. Create
sample accounts and listings using factories/seeders in the development database.

## 2. Separate authentication from authorization

Authentication asks, "Who is this user?" Authorization asks, "May this user
change this bicycle or view this ride?" A successful login does not grant access
to every record.

For a straightforward mobile login, use Laravel Sanctum bearer tokens. If API
support is absent, Laravel 13 provides `php artisan install:api`; review its
generated changes and migrations. It does not implement GreenRide's registration
and login endpoints for you. Follow the
[Sanctum mobile authentication documentation](https://laravel.com/docs/13.x/sanctum#mobile-application-authentication).

The planned mobile flow is: validate credentials, issue a device token, store it
securely on the phone, attach it to protected requests, and revoke the current
device token on logout. Use `auth:sanctum` on protected routes. Decide token
expiration and reauthentication behavior; do not assume a refresh-token endpoint
exists. Rate-limit authentication attempts and hash passwords on the server.

Use [Laravel policies](https://laravel.com/docs/13.x/authorization) to enforce
record ownership and role permissions. Riders must not read another rider's
private GPS routes. Providers must manage only their own bicycles/reservations.
Never trust a posted `user_id`, price total, points total, or role without server
validation. Public registration must not permit arbitrary admin role assignment.

Mobile bearer authentication does not require the browser SPA CSRF-cookie login
flow. A later Blade admin panel can use Laravel's separate session/CSRF flow.

## 3. Agree on a small API contract

An API contract is the agreement between PHP and Dart: URL, method, required
fields, response fields/types, and errors. For example, if PHP returns `full_name`
while Dart expects `name`, both programs can run while integration still fails.

Proposed prefix: `/api/v1`. Use `snake_case` JSON keys to fit Laravel conventions.
Document the agreed contract in OpenAPI or a shared request collection with
sample responses. Start with these operations:

| Method and path | Access | Proposed behavior |
| --- | --- | --- |
| `GET /health` | Public | Minimal API readiness response, no environment secrets |
| `POST /auth/register` | Public, throttled | Create a rider from validated fields |
| `POST /auth/login` | Public, throttled | Return user plus device bearer token |
| `GET /me` | Authenticated | Return the current user's profile and allowed roles |
| `PATCH /me` | Authenticated | Update permitted profile fields |
| `POST /auth/logout` | Authenticated | Revoke the current device token; return 204 |

Every path in these tables is relative to `/api/v1`. They are proposed names;
adapt them to the existing backend before Flutter integrations are written.
Decide whether registration also logs the user in, whether email verification
is required, and what password recovery behavior the prototype includes.

Example login body:

```json
{
  "email": "rider@example.com",
  "password": "USER_ENTERED_PASSWORD",
  "device_name": "GreenRide Android"
}
```

Example successful login response (proposed multiple-role representation):

```json
{
  "data": {
    "user": {
      "id": 1,
      "name": "Demo Rider",
      "email": "rider@example.com",
      "roles": ["rider"]
    },
    "token": "ISSUED_AT_RUNTIME",
    "token_type": "Bearer"
  }
}
```

The `roles` array is a suggestion pending the role decision, not an existing
field. Keep password hashes and internal credentials out of all responses. The
token shown is a placeholder, not a usable token.

For JSON requests send `Accept: application/json` and
`Content-Type: application/json`. Protected calls also send
`Authorization: Bearer <runtime-token>`. File uploads will need multipart bodies
when implemented. Use [API Resources](https://laravel.com/docs/13.x/eloquent-resources)
to control returned fields; agree on a `data` envelope, with `links` and `meta`
for paginated collections.

Example validation failure:

```json
{
  "message": "The email field is required.",
  "errors": {
    "email": ["The email field is required."]
  }
}
```

Laravel returns JSON validation errors with HTTP 422 when the request expects
JSON. See [validation response format](https://laravel.com/docs/13.x/validation#validation-error-response-format).
Flutter will use `errors` for field feedback and `message` for general feedback.

Agree on these outcomes too: 200 success, 201 creation, 204 success with no body,
401 unauthenticated, 403 forbidden, 404 unavailable record, 409 business conflict,
422 invalid input, 429 throttled, and 5xx server failure. Avoid returning a 200
status for failed operations. The future client must handle empty 204 bodies,
timeouts, offline conditions, malformed/non-JSON responses, and expired sessions.

## 4. Design database relationships before domain models

The following is a proposed starting point; reconcile it with existing migrations
and the decisions in [scope.md](scope.md):

| Entity/table | Relationship and useful fields |
| --- | --- |
| `users` | Identity and profile; explicit single-role or multiple-role design |
| `provider_profiles` | Belongs to user; business details, coordinates, approval status |
| `bicycles` | Belongs to provider; type, description, listing status, pricing unit/currency |
| `reservations` | Belongs to rider and bicycle; time interval, agreed price snapshot, status |
| `rides` | Belongs to rider; unique client ride ID, timestamps, purpose, replacement context, validated totals |
| `ride_points` or route storage | Belongs to ride; ordered coordinates, timestamp, accuracy; settle representation and payload limits |
| `goals` | Belongs to user; goal type/target, reporting period, status |
| `achievements` and user awards | Definition and awarded timestamp; prevent duplicate awards |
| Points ledger / impact records | Link awards to rides/events and calculation version; prevent duplicate credit |
| Scoring and emissions configuration | Versioned method, factor, units, source, effective period |

Use foreign keys, ownership indexes, and uniqueness constraints. Store times in
UTC with an explicit reporting timezone. Propose meters for distance, seconds
for duration, and kilograms for estimated CO2. Agree whether average speed uses
moving time or elapsed time. Send money as integer minor units plus currency
such as `LKR`, or as documented decimal strings; choose one representation.

Do not assume that `ride purpose = commute` proves vehicle replacement. Keep
replacement context explicit. Do not invent a CO2 factor or Green Index formula
from the proposal. Store the calculation version with computed results so later
formula changes can be explained. Laravel should own final calculations; a
Flutter display while offline can be marked provisional.

## 5. Specify ride recording and synchronization

Before GPS implementation, decide foreground-only versus locked-screen recording.
Request permissions when recording is needed, handle denied/approximate location,
and stop collection when the ride ends. Locked-screen recording may need a
location foreground service and visible notification; background location is a
separate permission decision. Follow the current
[Android location permission guidance](https://developer.android.com/develop/sensors-and-location/location/permissions)
when choosing the implementation. No location permissions are enabled yet.

Plan local durable storage so an interrupted upload does not erase a ride. Give
each ride a unique client-generated ID before recording. Enforce uniqueness per
user on the server and make retrying the same upload return the saved ride
without awarding points twice. Define what happens if the same ID arrives with
different data. Validate coordinates, ordering, sample count, and timing; specify
GPS-gap behavior and maximum payload size. Do not retry all POST requests blindly.

Proposed later ride operations:

| Method and path | Purpose |
| --- | --- |
| `POST /rides` | Upload a completed ride with its client ID and agreed route format |
| `GET /rides` | Paginated current-user history |
| `GET /rides/{id}` | Current-user ride details and completed route |
| `GET /me/statistics` | Aggregated ride and sustainability progress |
| `GET /me/green-index` | Score, breakdown, period, calculation version |
| `GET /goals`, `POST /goals`, `PATCH /goals/{id}` | Current-user goal management |
| `GET /me/achievements` | Earned achievements |

These operations do not require uploading every GPS point in real time. Agree
on offline recovery and synchronization before implementing mobile persistence.

## 6. Specify reservation rules before rental screens

A proposed lifecycle is `pending -> confirmed/rejected/cancelled`, followed by
`confirmed -> completed/cancelled`. Set who can perform each transition. Decide
whether pending requests expire, whether they hold a bicycle, and when cancellation
stops being allowed. Do not add pickup/return states without agreeing on the workflow.

Use server transactions and locking/constraints to prevent two confirmations for
overlapping intervals on the same bicycle. A basic availability flag alone cannot
prevent double booking. Capture the accepted price on the reservation, so editing
a bicycle's price later does not silently change previous agreements. Handle a
retry after a lost response without creating duplicate reservation requests.

Proposed rental operations:

| Method and path | Access / purpose |
| --- | --- |
| `GET /providers`, `GET /providers/{id}` | Discover approved providers |
| `GET /bicycles`, `GET /bicycles/{id}` | Browse visible listings, with agreed filters |
| `GET /reservations`, `POST /reservations` | Rider's requests and request creation |
| `POST /reservations/{id}/cancel` | Owner, subject to state/timing rules |
| `GET /provider/bicycles`, `POST /provider/bicycles`, `PATCH /provider/bicycles/{id}` | Provider-owned listings |
| `GET /provider/reservations` | Requests belonging to the provider's bicycles |
| `POST /provider/reservations/{id}/confirm` | Provider confirmation with overlap check |
| `POST /provider/reservations/{id}/reject` | Provider rejection |
| `POST /provider/reservations/{id}/complete` | Completion, if agreed workflow permits it |

Decide who may browse without login and how listing removal works. Admin endpoints
or Blade routes will follow the chosen admin platform. The backend must enforce
the same policies regardless of which client initiates an action. No payments or
live inventory integration is part of the first-release proposal.

## 7. Verify the first slice before connecting Flutter

First demonstrate health, register, login, `/me`, and logout in an API client
such as Postman. Then preserve behavior with Laravel feature tests:

- Valid registration/login and safe returned fields.
- Invalid input gives 422; unauthenticated calls give 401.
- Revoked tokens cannot access `/me`; logout revokes the intended device token.
- Registration cannot grant admin permissions; disallowed roles get rejected.
- Users cannot read or mutate another owner's private records.

As domain endpoints are added, test duplicate ride uploads, duplicate awards,
conflicting reservation confirmations, and valid/invalid state transitions.
The entire backend does not need to be finished before a UI is started.

For the first Flutter connection, add one HTTP library, a typed user model, a
service that maps the agreed JSON/errors, and a controller with loading/error
state. Add secure token storage when implementing login. Verify connectivity
from the Android emulator/device; browser success alone does not prove the
Android address and network policy work. See the root README for local addresses.
