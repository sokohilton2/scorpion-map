# Scorpion Map

A community map where people in **15 US states where scorpions live** (Arizona, Nevada, Texas, New Mexico, California, Florida, Utah, Oklahoma, Georgia, Alabama, South Carolina, Arkansas, Colorado, Kansas, Missouri) report whether scorpions get into their homes. Tap your home on the map, pick an answer, and see what your neighbors report.

- **No passwords.** Sign-in is "Continue with Google", handled by [Supabase Auth](https://supabase.com/docs/guides/auth). The site never sees or stores a password.
- **Spam protection.** A Google account is required to post. Each person can map up to 5 homes (where they live now and where they used to live), with one report per ~0.4 mi cell and only one current home. Edits are throttled, and the database only accepts points inside the service area (exact state shapes are checked in the browser).
- **Privacy by design.** Locations are rounded to about 0.4 mi (650 m) **in the database**, and the public map never shows names, emails, or user IDs.
- **Free to run.** Static site on Cloudflare Pages, Supabase free tier, and [OpenFreeMap](https://openfreemap.org) tiles (no API key).

## Stack

| Part | Tool |
| --- | --- |
| Map | [Leaflet](https://leafletjs.com) + [MapLibre GL Leaflet](https://github.com/maplibre/maplibre-gl-leaflet), OpenFreeMap "Liberty" style |
| Database and auth | [Supabase](https://supabase.com) (Postgres with Row Level Security, Google sign-in) |
| Hosting | Cloudflare Pages (any static host works) |

No build step. It's plain HTML, CSS, and JavaScript.

## Files

| File | What it is |
| --- | --- |
| `index.html` | The whole app |
| `config.js` | Public settings (Supabase URL and publishable/anon key) |
| `schema.sql` | Database table, privacy rounding, rate limit, and security rules (new projects) |
| `migrations/` | Upgrades for projects created with an earlier schema |
| `privacy.html` | Privacy page (replace the contact email) |
| `favicon.svg` | Site icon |

## Setup

1. **Supabase:** create a project, open **SQL Editor**, and run `schema.sql`.
2. **Deploy:** connect this repo to Cloudflare Pages (framework preset: *None*, build command: empty). Note your site address, for example `https://scorpion-map.pages.dev`.
3. **Auth URLs:** in Supabase **Authentication → URL Configuration**, set **Site URL** to your site address and add `https://your-site/**` to **Redirect URLs**.
4. **Google sign-in:** in Google Cloud Console, create an OAuth client (type *Web application*) with Supabase's callback URL (`https://<project>.supabase.co/auth/v1/callback`) as an authorized redirect URI. Paste the client ID and secret into Supabase **Authentication → Sign In / Providers → Google**, and publish the app on the Google consent screen.
5. **Keys:** copy the Supabase **Project URL** and **publishable (or legacy anon) key** into `config.js`.
   Never put the `service_role` or secret key in this repo.

While `config.js` is empty, the site runs in **demo mode** with random sample pins and saves nothing.

## How the data is protected

- `reports` allows up to 5 rows per user, one per rounded location (unique `user_id, lat, lng`), and one current home (`lived_until is null`). Past homes store the last year lived there.
- A trigger rounds `lat`/`lng` to 2 decimals, sets `user_id` from the session, and blocks edits made within 30 seconds of the last one.
- A check constraint rejects points outside the AZ + NM bounding box.
- Row Level Security lets people read and change only their own row. The public map reads the `public_reports` view, which exposes only `lat`, `lng`, `status`, and `updated_at`.

## Known limits

- The boundary is a rectangle, so it also covers edges of nearby states and Mexico.
- Supabase free projects pause after a week with no activity.
- Reports are self-reported and not verified.
- Email sign-in links can be added later. They need a custom SMTP provider, because Supabase's built-in sender only delivers to project team members.

## License

MIT. See [LICENSE](LICENSE). Map data © OpenStreetMap contributors, tiles by OpenFreeMap.
