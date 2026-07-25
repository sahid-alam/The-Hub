import { createBrowserClient } from "@supabase/ssr";

// Browser client — carries the logged-in user's session from cookies, so its
// REST reads run as `authenticated` and RLS lets the feed through. The dashboard
// polls with this (see dashboard.tsx for why Realtime isn't used).
export function createClient() {
  return createBrowserClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
  );
}
