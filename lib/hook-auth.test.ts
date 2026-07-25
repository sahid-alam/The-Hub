// Run: node lib/hook-auth.test.ts  (Node strips TS types natively on v22.6+)
import assert from "node:assert";
import { personForKey } from "./hook-auth.ts";

const env = { HUB_HOOK_KEY_SAHID: "sahid-secret", HUB_HOOK_KEY_ANSH: "ansh-secret" };

assert.equal(personForKey(undefined, env), null, "missing key rejected");
assert.equal(personForKey("", env), null, "empty key rejected");
assert.equal(personForKey("wrong", env), null, "bad key rejected");
assert.equal(personForKey("sahid-secret", env), "Sahid", "sahid key maps");
assert.equal(personForKey("ansh-secret", env), "Ansh", "ansh key maps");
// An unset key must never match undefined/empty input.
assert.equal(personForKey(undefined, {}), null, "no keys configured, no match");

console.log("hook-auth: all checks passed");
