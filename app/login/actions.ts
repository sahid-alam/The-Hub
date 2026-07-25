"use server";

import { createClient } from "@/lib/supabase/server";
import { headers } from "next/headers";
import { redirect } from "next/navigation";

// ponytail: allowlist lives in one env var; two founders, no users table needed.
function isAllowed(email: string) {
  const allowed = (process.env.HUB_ALLOWED_EMAILS ?? "")
    .split(",")
    .map((e) => e.trim().toLowerCase())
    .filter(Boolean);
  return allowed.includes(email.toLowerCase());
}

export async function sendMagicLink(formData: FormData) {
  const email = String(formData.get("email") ?? "").trim();
  if (!isAllowed(email)) redirect("/login?error=1");

  const origin = (await headers()).get("origin") ?? "";
  const supabase = await createClient();
  const { error } = await supabase.auth.signInWithOtp({
    email,
    options: {
      // Only pre-allowed emails reach here, so creating the user on first
      // link is fine and saves manual account setup.
      shouldCreateUser: true,
      emailRedirectTo: `${origin}/auth/confirm`,
    },
  });
  if (error) redirect("/login?error=1");
  redirect("/login?sent=1");
}
