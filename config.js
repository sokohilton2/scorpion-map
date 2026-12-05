// Scorpion Map settings. Fill these in after setting up Supabase (see README).
// Both values are PUBLIC by design and safe to commit:
// the anon/publishable key is protected by Row Level Security rules in schema.sql.
// NEVER put the Supabase service_role / secret key here.
window.SCORPION_CONFIG = {
  SUPABASE_URL: "https://uvyltgdzltddideocowl.supabase.co",        // e.g. "https://abcdefghijklmno.supabase.co"
  SUPABASE_ANON_KEY: "sb_publishable_UL5m_cE9Z9aKapvxHQqxzQ_t945sv0q",   // Project Settings → API Keys → publishable (or legacy anon) key
  GOOGLE_CLIENT_ID: "432889699073-fj84rlh7hs703dn0t3v05uhuopeag2l7.apps.googleusercontent.com", // public Web client ID from Google Cloud
  SOURCE_URL: "https://github.com/sokohilton2/scorpion-map" // link shown in the info panel
};
