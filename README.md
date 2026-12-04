# Scorpion Map

A community map where people in **Arizona and New Mexico** report whether scorpions get into their homes. Tap your home on the map, pick an answer, and see what your neighbors report.

- **No passwords.** Sign-in uses a one-time email link (and optionally Google), handled by [Supabase Auth](https://supabase.com/docs/guides/auth).
- **Spam protection.** [Cloudflare Turnstile](https://www.cloudflare.com/products/turnstile/) on sign-in, one report per account, edit throttling, and a database check that only accepts points inside AZ/NM.
- **Privacy by design.** Locations are rounded to ~1 km (0.6 mi) **in the database**, and the public map never shows emails or user IDs.
- **Free to run.** Static site on Cloudflare Pages, Supabase free tier, and [OpenFreeMap](https://openfreemap.org) tiles (no API key).

## Stack

| Part | Tool |
| --- | --- |
| Map | [Leaflet](https://leafletjs.com) + [MapLibre GL Leaflet](https://github.com/maplibre/maplibre-gl-leaflet), OpenFreeMap "Liberty" style |
| Database and auth | [Supabase](https://supabase.com) (Postgres with Row Level Security) |
| Bot protection | Cloudflare Turnstile, verified by Supabase Auth |
| Hosting | Cloudflare Pages (any static host works) |

No build step. It's plain HTML, CSS, and JavaScript.

## Files

| File | What it is |
| --- | --- |
| `index.html` | The whole app |
| `config.js` | Your public keys (Supabase URL, anon key, Turnstile site key) |
| `schema.sql` | Database table, privacy rounding, rate limit, and security rules |
| `privacy.html` | Privacy page (replace the contact email) |
| `favicon.svg` | Site icon |

## Setup

1. **Supabase:** create a project, open **SQL Editor**, and run `schema.sql`.
2. **Auth URLs:** in **Authentication → URL Configuration**, set **Site URL** to your site's address and add it to **Redirect URLs**.
3. **Turnstile:** in Cloudflare, create a Turnstile widget for your domain. Paste the **Secret key** into Supabase (**Authentication → Attack Protection → CAPTCHA**, provider: Turnstile) and the **Site key** into `config.js`.
4. **Keys:** copy the Supabase **Project URL** and **anon/publishable key** into `config.js`.
   Never put the `service_role` or secret key in this repo.
5. **Email:** before launch, connect a custom SMTP provider (for example, Resend) under **Authentication → Emails → SMTP Settings**. The built-in sender is limited to a few emails per hour.
6. **Deploy:** connect this repo to Cloudflare Pages (framework preset: *None*, build command: empty, output directory: `/`).

While `config.js` is empty, the site runs in **demo mode** with random sample pins and saves nothing.

## How the data is protected

- `reports` has one row per user (`user_id` is the primary key). Re-submitting replaces your previous answer.
- A trigger rounds `lat`/`lng` to 2 decimals, sets `user_id` from the session, and blocks edits made within 30 seconds of the last one.
- A check constraint rejects points outside the AZ + NM bounding box.
- Row Level Security lets people read and change only their own row. The public map reads the `public_reports` view, which exposes only `lat`, `lng`, `status`, and `updated_at`.

## Known limits

- The boundary is a rectangle, so it also covers edges of nearby states and Mexico.
- Supabase free projects pause after a week with no activity.
- Reports are self-reported and not verified.

## License

MIT. See [LICENSE](LICENSE). Map data © OpenStreetMap contributors, tiles by OpenFreeMap.
