// Maps a hook's bearer key to a person, or null if it matches no one.
// This is Hub's write-path security boundary — kept pure so it's testable.
export function personForKey(
  key: string | undefined,
  env: Record<string, string | undefined> = process.env,
): string | null {
  if (!key) return null;
  const keys: Record<string, string | undefined> = {
    Sahid: env.HUB_HOOK_KEY_SAHID,
    Ansh: env.HUB_HOOK_KEY_ANSH,
  };
  for (const [person, secret] of Object.entries(keys)) {
    if (secret && key === secret) return person;
  }
  return null;
}
