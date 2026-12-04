// Scorpion Map settings. Fill these in after setting up Supabase and Cloudflare Turnstile.
// All values here are PUBLIC by design and safe to commit:
// the anon key is protected by Row Level Security rules in schema.sql.
// NEVER put the Supabase service_role / secret key here.
window.SCORPION_CONFIG = {
  SUPABASE_URL: "",        // e.g. "https://abcdefghijklmno.supabase.co"
  SUPABASE_ANON_KEY: "",   // Project Settings → API Keys → anon / publishable key
  TURNSTILE_SITE_KEY: "",  // Cloudflare → Turnstile → your widget → Site Key
  ENABLE_GOOGLE: false,    // set to true after enabling Google sign-in in Supabase
  SOURCE_URL: ""           // optional link to the GitHub repo, shown in the info panel
};
