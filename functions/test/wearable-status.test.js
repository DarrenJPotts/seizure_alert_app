const test = require("node:test");
const assert = require("node:assert/strict");

const { sosEnabledFor, wearableStatusBody } = require("../wearable-status");

test("SOS is on unless the user turned it off", () => {
  assert.equal(sosEnabledFor(undefined), true);
  assert.equal(sosEnabledFor(null), true);
  assert.equal(sosEnabledFor({}), true);
  assert.equal(sosEnabledFor({ sosEnabled: true }), true);
  // Anything other than an explicit false keeps SOS on.
  assert.equal(sosEnabledFor({ sosEnabled: "false" }), true);
  assert.equal(sosEnabledFor({ sosEnabled: 0 }), true);
  assert.equal(sosEnabledFor({ sosEnabled: false }), false);
});

test("ready status says whether SOS is on", () => {
  assert.deepEqual(wearableStatusBody({ user: {} }), {
    state: "ready",
    alertId: null,
    headsUpId: null,
    headsUpExpiresAtMs: null,
    sosEnabled: true,
  });
  assert.equal(
    wearableStatusBody({ user: { sosEnabled: false } }).sosEnabled,
    false,
  );
});

test("an open SOS is still reported when SOS is off, so it can be cancelled", () => {
  const body = wearableStatusBody({
    alertId: "a1",
    alert: { type: "sos", status: "sent" },
    user: { sosEnabled: false },
  });
  assert.equal(body.state, "sos");
  assert.equal(body.alertId, "a1");
  assert.equal(body.sosEnabled, false);
});

test("an active Heads Up is reported with its expiry", () => {
  const body = wearableStatusBody({
    headsUpId: "h1",
    headsUp: { status: "active", expiresAtMs: 123 },
    user: null,
  });
  assert.equal(body.state, "headsUp");
  assert.equal(body.headsUpId, "h1");
  assert.equal(body.headsUpExpiresAtMs, 123);
});

test("a non-SOS alert does not put the watch in the SOS state", () => {
  const body = wearableStatusBody({
    alertId: "x",
    alert: { type: "headsUpExpired" },
  });
  assert.equal(body.state, "ready");
  assert.equal(body.alertId, null);
});
