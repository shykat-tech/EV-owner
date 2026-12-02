# Next: an admin-controlled app (pitch version)

Status: **planned, not started** (2 Dec 2026). Decisions below still open.

Context: the app and the admin panel are for a **client pitch**, not for release.
Build the fastest believable demo; production work only if the pitch is won.

## The demo moment
1. Admin panel: open **BYD** → add a customer (name, +880 number, model, colour).
2. Phone: sign in with that number (fake OTP).
3. App opens with the **BYD logo**, "Good evening, <name>", **the car in its
   colour**, the app **in the car's colour**, and a sheet: "EV Club is now in your
   car's colour. Keep it, or choose another?" (Keep / Choose → Appearance).

## Data (Supabase)
| Table | Fields |
|---|---|
| brands | name, logo (uploaded), enabled |
| car_models | brand, name (Seal, Seal 5, Sealion 6 AWD…), body type, range km, battery kWh, max DC kW, side-view image |
| model_colours | model, name, swatch hex, optional photo in that colour |
| members | brand, name, phone (E.164, unique), member number (auto), model, colour, delivered at, odometer km + date, plate (owner sets) |

Seed with today's fake data (`CarCatalog`, `MemberAccounts`, demo trips/streaks).

## Admin panel (Next.js, `admin/` folder in this repo unless decided otherwise)
- One shared demo login.
- Brands list → brand: logo upload, enabled toggle; tabs **Models** (specs, side image,
  colours with colour picker + optional photo) and **Customers** (name, number,
  model dropdown = that brand's models, colour dropdown = that model's colours,
  delivery date, odometer; member number generated).
- Optional "viewing as: BYD" switch to *show* brand-scoped access (not enforced).

## App changes
- `AccountRepository` (fake = `MemberAccounts`, real = Supabase) behind a provider;
  sign-in looks up the phone on the server.
- Catalogue (brands/models/colours) from Supabase, cached; `CarCatalog` becomes the fallback.
- Brand logo on splash + Home (cached for offline splash).
- Car image: per-colour photo if uploaded, else tint the side image (`CarImage` already does).
- New accent choice **"Car colour"** (`AccentChoice`), auto-brightened for dark/grey cars;
  post-login sheet "Keep / Choose".
- **Safety net:** no internet during the pitch → fall back to the built-in demo accounts.

## Order (each step demoable)
1. Supabase tables + storage + seed (one SQL script Shykat pastes into the SQL editor).
2. App reads from Supabase (+ offline fallback).
3. Admin panel MVP.
4. Car-colour theming + after-login sheet.
5. Rehearsal: full flow end to end + "reset demo data" button.

## Open decisions (ask Shykat)
1. Supabase (recommended) or no backend (both sides fake; loses the live "add → sign in" moment).
2. Admin panel in `admin/` here (recommended) or a separate repo.
3. Packages: `supabase_flutter`, `cached_network_image` (Shykat runs `flutter pub add`).
4. Shykat creates the Supabase project and shares the URL + anon key (kept in config, not git).

## After a win (not for the pitch)
Real SMS OTP, push notifications, brand-staff logins with enforced access,
offline sync, events/badges/rewards managed from the panel, light mode, release build.
