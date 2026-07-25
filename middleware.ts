import { updateSession } from "@/lib/supabase/middleware";
import { type NextRequest } from "next/server";

export async function middleware(request: NextRequest) {
  return await updateSession(request);
}

export const config = {
  // Everything except static assets and the hook API (which has its own key auth).
  matcher: ["/((?!api/hook|_next/static|_next/image|favicon.ico).*)"],
};
