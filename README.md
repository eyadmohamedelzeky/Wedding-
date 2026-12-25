# Wedding Hall SaaS

A multi-tenant SaaS platform for wedding hall businesses: one deployment serves many
independent hall owners, each with their own halls, packages, services, offers, prices,
bookings, customers and employees — plus a platform super admin, subscription plans with
feature gating, and a public catalogue where customers book halls from any business with a
single account.

Node 22 · TypeScript · Express · Prisma · SQLite by default (PostgreSQL supported) ·
server-rendered admin/dashboard (EJS) · 38 automated tests.

---

## 1. Run it

```bash
npm install        # 1. install dependencies
npm run setup      # 2. create the SQLite database, push the schema, seed demo data
npm run dev        # 3. start on http://localhost:3000
```

`npm run setup` = `prisma generate` + `prisma db push` + `prisma/seed.ts`. No database server,
no Docker, no build step needed. The seed prints every demo login and the tenant ids it created.

Other commands:

| Command | What it does |
| --- | --- |
| `npm test` | Runs the whole suite (isolation, RBAC, subscriptions) against a throwaway SQLite file |
| `npm run build` && `npm start` | Compile to `dist/` and run the compiled server |
| `npm run db:reset` | Wipe and recreate the schema (keeps nothing) |
| `npm run seed` | Re-seed demo data (deletes existing demo rows first) |
| `npm run typecheck` | `tsc --noEmit` |

Open **http://localhost:3000** for the public catalogue, **/admin** for the super admin,
**/dashboard** for a tenant dashboard, and **/api/docs** for Swagger UI over every API route.

### Demo logins

Password for every demo account: `Password123!`

| Email | Role | Where it lands |
| --- | --- | --- |
| `admin@demo.test` | Platform super admin | `/admin` |
| `owner@nilegrand.test` | `tenant_owner` at Nile Grand Halls (Professional, live) | `/dashboard` |
| `manager@demo.test` | `tenant_manager` at Nile Grand **and** `tenant_staff` at Royal Gardens | `/dashboard` (business picker — same login, different powers per tenant) |
| `staff@demo.test` | `tenant_staff` at Nile Grand Halls | `/dashboard` (read-only) |
| `owner@royalgardens.test` | `tenant_owner` at Royal Gardens Events (Basic, live) | `/dashboard` |
| `owner@deltahouse.test` | `tenant_owner` at Delta Celebration House (Enterprise, live) | `/dashboard` |
| `customer@demo.test` | Customer account (no tenant role) | `/account` — has bookings at two different businesses |

Seeded tenants, deliberately in different states:

| Tenant | Status | Plan | Effect |
| --- | --- | --- | --- |
| Nile Grand Halls | approved | Professional, active | Public, 2 halls, offers, analytics, branding, 3 employees |
| Royal Gardens Events | approved | Basic, active | Public, 1 hall, no offers/analytics/branding, 1 employee |
| Delta Celebration House | approved | Enterprise, annual | Public, 2 halls (one draft) |
| Sunset Venues | **pending** | Free trial | Not public, cannot take bookings until approved |
| Old Palace Weddings | **suspended** | Professional, active | Not public, bookings refused |
| Alexandria Sea Halls | approved | Professional, **expired** | Not public, plan features locked |

The seed also leaves one pending employee invite: `/invite/demo-invite-token-nile-001`.

---

## 2. What you can do in the running app

**As a visitor** — browse published halls from every approved business, filter by city,
minimum capacity, free date and free text, see packages/services/live offers and request a
booking.

**As a customer** — one account, book halls at several different businesses, see all your
bookings across businesses in `/account`.

**As a tenant owner** — `/dashboard`: create halls, publish/unpublish them, see bookings and
move them through `pending → confirmed → completed` (or cancel), keep your own customer list,
invite employees (owner/manager/staff with different powers), edit branding and settings, view
analytics.

**As a tenant manager** — everything above except team management, business profile edits and
hall deletion.

**As tenant staff** — read halls/bookings/customers/packages/services/offers, update bookings,
cannot create, delete, invite or change settings.

**As a new business** — `/onboarding` registers a tenant with a 14-day trial in `pending`
state; it stays invisible until a super admin approves it.

**As the super admin** — `/admin`: platform KPIs (tenants, halls, bookings, GMV, commission,
MRR per plan), approve/reject/suspend/activate tenants, set each tenant's commission rate, move
a tenant onto a plan (or expire it), and drill into any tenant's halls, team, subscription and
bookings. Plus `/admin/halls`, `/admin/bookings`, `/admin/plans`.

---

## 3. Architecture

```
┌───────────────────────────────────────────────────────────────────────────┐
│ HTTP                                                                      │
│  /                server-rendered pages (EJS)   web/routes.ts             │
│  /api/auth        register, login, me, accept-invite      routes/auth.ts  │
│  /api/public      catalogue + customer bookings          routes/public.ts │
│  /api/tenants/:id tenant-scoped management               routes/tenant.ts  │
│  /api/admin       platform super admin                   routes/admin.ts   │
│  /api/docs        Swagger UI (openapi.ts)                                 │
└───────────────┬───────────────────────────────────────────────────────────┘
                │ authenticate (JWT: bearer or httpOnly cookie)
                ▼
┌───────────────────────────────────────────────────────────────────────────┐
│ middleware                                                                │
│  tenant.ts   resolve tenant → membership → role → entitlements → scope    │
│              requirePermission('hall:create')  (declarative RBAC)         │
│  features.ts requireFeature('offers')          (plan gate)                │
│  error.ts    AppError → status/code/json (or HTML error page)             │
└───────────────┬───────────────────────────────────────────────────────────┘
                ▼
┌───────────────────────────────────────────────────────────────────────────┐
│ data access                                                               │
│  db/scope.ts     TenantScope  ← the ONLY path to tenant-owned rows        │
│  db/platform.ts  explicit cross-tenant functions: auth, onboarding,        │
│                  public catalogue, super admin                            │
│  db/client.ts    PrismaClient (not exported to controllers)                │
└───────────────┬───────────────────────────────────────────────────────────┘
                ▼
        SQLite (dev) / PostgreSQL (prod)  ── Prisma schema: prisma/schema.prisma
```

Layers only talk downwards: routes → middleware → services → `db/*`. A route handler never
touches Prisma directly for tenant data; it gets `req.scope`, a `TenantScope` already bound to
the tenant in the URL.

### Why shared schema + `tenant_id` first

* One database, one migration path, cheap onboarding: a new tenant is one row, not a new
  database and connection pool.
* Cross-tenant features are trivial and cheap: the public catalogue, platform analytics and a
  customer's cross-business booking history are plain queries instead of fan-out.
* Tenant data is still isolated by construction (section 6), with `tenant_id` as the leading
  column of every composite index, so every scoped query is index-served.

### Future: database-per-tenant

The design keeps the door open without pretending it is free:

1. Tenant-owned models (`Hall`, `Package`, `Service`, `Offer`, `Customer`, `Booking`,
   `Membership`, `EmployeeInvite`, `Subscription`, `AuditLog`) all carry `tenantId` and are
   only reached through `TenantScope`, which is constructed from a single value.
2. `TenantScope` is the seam: `tenantScope(tenantId)` would resolve a per-tenant Prisma client
   (different `DATABASE_URL`) instead of the shared one. No controller changes.
3. `Plan` and `User` stay in a global "control plane" database (users can be customers of
   several tenants, so identity must not move into a tenant database).
4. The public catalogue and super-admin analytics become cross-database aggregations, so they
   would move behind a small read model or an async indexer.
5. Migration order per tenant: dump rows for one `tenant_id`, import into the new database,
   flip the mapping, keep the old rows read-only for a while.

### ERD

```
Plan 1───n Subscription n───1 Tenant 1───n Membership n───1 User
                                │                            │
                                ├──n Hall ──n Package        ├──n Booking (also a customer of a tenant)
                                │      │                     │
                                │      ├──n Service          └──n Customer (tenant-scoped CRM row)
                                │      ├──n Offer
                                │      └──n Booking ──1 Customer ──1 User?
                                ├──n EmployeeInvite
                                ├──n Customer
                                └──n AuditLog

Global (platform-level):  Plan, User
Tenant-owned (tenant_id): Tenant, Subscription, Hall, Package, Service, Offer,
                          Customer, Booking, Membership, EmployeeInvite, AuditLog
```

Key constraints:

* `Hall @@unique([tenantId, slug])` — two tenants may both have a `grand-ballroom` slug.
* `Customer @@unique([tenantId, email])` — the same human is one row per tenant, by design.
* `Membership @@unique([tenantId, userId])` — one role per user per tenant; roles are not global.
* Composite indexes lead with `tenantId` (`@@index([tenantId, status])`, `[tenantId, eventDate])`,
  `[tenantId, createdAt])`, …). `Hall` additionally has `@@index([status, city, capacity])` for
  the public catalogue.

Money is stored in integer cents (`*Cents` fields). JSON columns (`amenities`, `inclusions`,
`features`, `branding`, `settings`) are strings parsed at the edge, so the schema runs unchanged
on SQLite and PostgreSQL. Status values are strings validated in code, because SQLite has no
native enums.

---

## 4. RBAC matrix

Roles are per tenant (`Membership.role`). Permissions are declared per route
(`requirePermission('hall:create')`) and resolved from `src/rbac.ts`.

| Permission | Owner | Manager | Staff |
| --- | :-: | :-: | :-: |
| `tenant:read` (profile, team list) | ✅ | ✅ | ✅ |
| `tenant:update` (profile, settings) | ✅ | — | — |
| `tenant:manage_members` (invite, change role, remove) | ✅ | — | — |
| `tenant:billing` | ✅ | — | — |
| `hall:read` | ✅ | ✅ | ✅ |
| `hall:create` / `hall:update` | ✅ | ✅ | — |
| `hall:delete` | ✅ | — | — |
| `hall:publish` | ✅ | ✅ | — |
| `package:read` / `service:read` / `offer:read` | ✅ | ✅ | ✅ |
| `package:write` / `service:write` / `offer:write` | ✅ | ✅ | — |
| `booking:read` | ✅ | ✅ | ✅ |
| `booking:create` | ✅ | ✅ | — |
| `booking:update` | ✅ | ✅ | ✅ |
| `booking:cancel` | ✅ | ✅ | — |
| `customer:read` | ✅ | ✅ | ✅ |
| `customer:write` | ✅ | ✅ | — |
| `analytics:read` | ✅ | ✅ | — |

Notes:

* The platform super admin is **not** a tenant role. It is `User.isPlatformAdmin`, checked by
  `requirePlatformAdmin` on `/api/admin/*`. It may read any tenant (support access) but has no
  implicit tenant membership, so it cannot accidentally act "as" a tenant in audit logs.
* The `tenant_owner` role cannot be changed or removed through the API (`OWNER_IMMUTABLE`).
* Permissions are checked **after** the tenant is resolved from the caller's membership, so a
  user with no membership in that tenant gets `403 NOT_A_MEMBER` before any permission check.

---

## 5. Plans and features

Feature keys the API gates on:

| Feature | What it unlocks |
| --- | --- |
| `public_listing` | Halls can be published and appear in the public catalogue |
| `online_booking` | Customers can book online |
| `offers` | Create offers/discounts |
| `analytics` | Tenant analytics endpoint and page |
| `custom_branding` | Edit branding (tagline, colour, logo) |
| `multi_hall` | More than one hall |
| `staff_accounts` | Invite employees |
| `api_access`, `priority_support` | Reserved for Enterprise (documented, not enforced anywhere else) |

| Plan | Monthly | Annual | Halls | Employees | Features |
| --- | --- | --- | --- | --- | --- |
| `free_trial` | 0 | 0 | 1 | 1 | public_listing, online_booking (14-day trial) |
| `basic` | 990.00 | 9,900.00 | 1 | 2 | + staff_accounts |
| `professional` | 2,490.00 | 24,900.00 | 5 | 10 | + offers, analytics, custom_branding, multi_hall |
| `enterprise` | 5,990.00 | 59,900.00 | 50 | 100 | + api_access, priority_support |

Prices are in EGP cents in the seed; edit `prisma/seed.ts` or use `PATCH /api/admin/plans/:id`.

**How gating works.** `src/lib/entitlements.ts` turns (tenant, subscription, plan) into an
`Entitlements` object: `features[]`, `maxHalls`, `maxEmployees`, `isLive`, `isPubliclyLive`.
Expiry is evaluated on every read (`currentPeriodEnd <= now` **or** status `expired`/`canceled`),
so a lapsed subscription loses every feature with no cron job to forget. `requireFeature('offers')`
returns `402 PLAN_LIMIT_REACHED`, limits (halls, seats) return `402` with `details.limit`.
Renewal is a single admin call (`POST /api/admin/tenants/:id/subscription`) or the "Apply"
control on `/admin`.

Subscription lifecycle: `trialing → active → (past_due) → expired | canceled`, with
`period: monthly | annual` and `currentPeriodStart/currentPeriodEnd`. Renewing extends from now.

---

## 6. Security: how isolation and IDOR are prevented

The requirement was "enforce tenant isolation at the backend and database level, not just the
frontend". This is where that lives.

**1. Tenant context comes from the session, never from the request.**
`middleware/tenant.ts` derives the tenant from the URL/`X-Tenant-Id`, then looks up the caller's
`Membership` for that tenant. No body field can choose a tenant. No membership → `403`.

**2. Every tenant-owned query goes through `TenantScope` (`src/db/scope.ts`).**
`tenantScope(tenantId)` throws `MissingTenantContextError` if the id is empty, and every method
force-injects `tenantId` **last**, so a caller cannot widen or override the scope:

```ts
private scoped(where = {}) {
  return { ...where, tenantId: this.tenantId };   // tenantId always wins
}
findMany(args = {}) { return this.delegate.findMany({ ...args, where: this.scoped(args.where) }); }
```

**3. Writes cannot cross tenants.** `update`/`delete` are `updateMany`/`deleteMany` filtered by
`{ id, tenantId }`; zero matched rows → `NotFoundError`. There is no code path that updates a row
by id alone.

**4. Controllers never see a raw Prisma client.** `db/client.ts` exports `prisma` for
`db/scope.ts`, `db/platform.ts` and the seed only; route handlers receive `req.scope`. The
`TenantScope` is the only object that knows how to reach tenant tables.

**5. Cross-tenant reads are explicit and few.** `db/platform.ts` is the single module allowed to
query without tenant context: login/`User` lookups, the membership bootstrap (returns only the
caller's own row), tenant onboarding (the tenant does not exist yet), the public catalogue
(filters `status: 'approved'` and live entitlements) and the super-admin API. Every function
there is named for its purpose; nothing generic is exported.

**6. Foreign ids answer 404, not 403.** A hall that exists in tenant B and a hall that does not
exist produce the same `404 {"code":"NOT_FOUND","message":"Resource not found"}` — no existence
oracle, no partial data.

**7. The database backs it up.** Every tenant-owned table has `tenant_id` plus composite indexes
leading with it, and every tenant-scoped relation is reachable only through a scoped parent.

**8. Plan gates are server-side.** `entitlementsFor()` reads the tenant's subscription on each
request; the client never says which plan it has. An expired subscription yields zero features.

**9. Public traffic is filtered twice.** `searchPublicHalls` / `getPublicHall` require
`Hall.status = 'published'` **and** tenant `approved` **and** live entitlements **and** the
`public_listing` feature. Booking additionally requires `online_booking`, a published hall inside
that tenant, a free date and a party within capacity.

**10. Prices are computed server-side.** `quoteBooking()` takes the package/base price and applies
live offers; a client-supplied total is ignored (`totalCents` is never read from the body).

**11. Auth.** bcrypt password hashes; JWT (12 h) accepted as `Authorization: Bearer` or an
`httpOnly`, `SameSite=Lax` cookie (set `Secure` in production). `JWT_SECRET` must be set when
`NODE_ENV=production` or the server refuses to boot. Every input is parsed with Zod
(`src/http/schemas.ts`) and errors are returned as `422` with field paths.

**12. Audit trail.** Tenant mutations write `AuditLog` rows (`booking.created`,
`booking.status_changed`, `hall.created`, `tenant.approved`, `subscription.updated`, …), scoped
per tenant and readable at `GET /api/tenants/:id/audit`.

The proof is in the tests (section 7): cross-tenant reads, cross-tenant writes, cross-tenant
deletes, role escalation, plan escalation, suspended/pending/expired tenants.

---

## 7. Tests

```bash
npm test
```

3 files, 38 tests, one command, own SQLite database (`prisma/test.db`, recreated per run — the
demo database is never touched).

`tests/isolation.test.ts`
* the public catalogue lists only approved, live tenants with `public_listing`
* tenant A only lists its own halls, bookings, customers, packages, services, offers, members
* tenant A gets **404** for tenant B's hall/booking/package/service/offer/customer ids, on read,
  update, delete and status-change routes
* a cross-tenant write attempt leaves tenant B's row untouched
* settings changes do not leak across tenants
* a non-member gets 403 and no data
* unauthenticated tenant requests get 401
* `tenantScope()` throws without tenant context; a caller-supplied `tenantId` is overridden
* one customer books halls at two tenants; each tenant keeps its own customer row
* double booking of the same hall/date → 409; over-capacity → 422; price with offer → 900000
  (10% off 1,000,000)

`tests/rbac.test.ts`
* owner can create/publish/delete a hall; manager can create but not delete, not invite, not edit
  the business; staff can read but not write anything
* staff may confirm a booking but not cancel it
* owner can invite; the owner role is immutable
* the same user is a manager in tenant A (can create a hall) and staff in tenant B (403)
* `/api/admin/*` rejects tenant users and anonymous callers, allows the platform admin

`tests/subscriptions.test.ts`
* Basic plan: `offers`, `analytics`, `custom_branding` → 402; second hall → 402 (`maxHalls`)
* expired subscription: `isLive=false`, `features=[]`, gated routes 402, hall hidden, booking 404
* renewal restores features and the public listing
* pending tenant: hidden and not bookable; after approval: public and bookable
* suspension hides the tenant and stops bookings; re-activation restores it
* platform analytics and commission configuration

---

## 8. Switching to PostgreSQL

1. `prisma/schema.prisma`: change the datasource provider to `postgresql`.
2. `.env`: `DATABASE_URL="postgresql://user:pass@localhost:5432/wedding_saas?schema=public"`.
3. `npm run db:push && npm run seed` (or `npx prisma migrate dev --name init` for real migrations).

Nothing else changes: the schema uses no SQLite-only feature, and JSON columns are strings
instead of native `jsonb` precisely to keep both working. On PostgreSQL you would switch
`branding`/`settings`/`amenities` to `Json` and statuses to enums; the `TenantScope` API would not
change. For production also add `prisma migrate` history, connection pooling (PgBouncer), and
`row level security` if you want the database itself to enforce the tenant boundary on top of the
data layer.

---

## 9. Project layout

```
prisma/schema.prisma      data model (single source of truth)
prisma/seed.ts            demo data + printed credentials
src/config.ts             env config (port, JWT secret, DB url, currency)
src/app.ts                express wiring (middleware, routers, docs, views)
src/server.ts             http listener + graceful shutdown
src/rbac.ts               roles, permissions, matrix
src/openapi.ts            OpenAPI 3.1 document for every route
src/db/client.ts          PrismaClient (relative SQLite paths resolved against prisma/)
src/db/scope.ts           TenantScope — the only path to tenant-owned data
src/db/platform.ts        explicit cross-tenant functions (auth, public, admin, onboarding)
src/lib/entitlements.ts   plan → features/limits, expiry evaluation
src/lib/{errors,tokens,password,json,money,async}.ts
src/middleware/{auth,tenant,features,error}.ts
src/services/{booking,onboarding,subscription}.ts
src/routes/{auth,public,tenant,admin}.ts
src/web/routes.ts         server-rendered pages
src/http/{schemas,types}.ts
views/                    EJS templates (public, dashboard/, admin/, partials/)
tests/                    isolation, RBAC, subscriptions + fixtures
```

---

## 10. What is stubbed, missing or deliberately simple

Being explicit so nothing here is mistaken for finished work:

* **No payment processing.** Subscriptions are database records moved by the super admin. There
  is no Stripe/Paymob integration, no invoices, no dunning, no webhooks. Plan changes are instant
  and free.
* **No email.** Employee invites are created and the invite link is shown in the dashboard /
  returned by the API; nothing is sent. Same for booking confirmations.
* **No file uploads.** Branding takes a `logoUrl` string; there is no storage backend.
* **Auth is single-token.** No refresh tokens, no token revocation list, no password reset, no
  email verification, no 2FA. Logout clears the cookie; an issued token stays valid until it
  expires (12 h).
* **No rate limiting, no helmet/CSP, no CSRF tokens** on the form posts (they are same-site
  cookie + POST, which is the minimum, not the whole answer).
* **Migrations:** the project uses `prisma db push`. For production, generate real migrations.
* **Analytics are simple aggregates** (counts, GMV, commission, MRR per plan). No time series, no
  charts, no export.
* **Search is `LIKE`-based** (case-insensitive on SQLite for ASCII). No ranking, no availability
  calendar — only a single-date "is it free" filter.
* **The public catalogue has no pagination UI** (the API takes `page`/`pageSize`).
* **Bookings have no deposit/payment state, no contract, no cancellation policy enforcement** —
  the policy is a text field only. Status transitions are `pending→confirmed→completed` and
  `→cancelled`, and a booking holds its date while `pending` or `confirmed`.
* **Audit log has no UI** (API only), and no retention policy.
* **One process, no queue, no websockets.** Fine for a demo; a real deployment wants a worker for
  emails/reminders.
* **UI is English-only and minimal** (no RTL/Arabic copy yet), though tenant `settings.locale`
  exists for it.
* **No Docker/compose file.**

### For the Flutter client (phase 2)

The API is designed to be consumed as-is: JSON in/out, `Authorization: Bearer <token>` from
`POST /api/auth/login`, `GET /api/tenants` to list the businesses a user can manage,
`GET /api/tenants/:id/entitlements` to decide which UI to show, `POST /api/public/bookings` for
customers. Every route is in `/api/openapi.json`, so a client can be generated. Errors are always
`{ "error": { "code", "message", "details" } }` with a stable `code` to branch on
(`PLAN_LIMIT_REACHED`, `PERMISSION_DENIED`, `DATE_UNAVAILABLE`, `NOT_FOUND`, …).
