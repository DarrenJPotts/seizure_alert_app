/**
 * What the watch is told by wearableStatus. Kept out of index.js so it can be
 * unit tested without initialising Firebase.
 */

/**
 * Whether SOS is on for this user. The phone app writes `sosEnabled: false`
 * on the user's document when they turn "SOS on this phone" off. A missing
 * or malformed field means SOS is on: a watch must never lose SOS because a
 * field was not written.
 */
function sosEnabledFor(user) {
  return user?.sosEnabled !== false;
}

/**
 * @param {{
 *   alertId?: string|null, alert?: object|null,
 *   headsUpId?: string|null, headsUp?: object|null,
 *   user?: object|null,
 * }} input
 */
function wearableStatusBody({ alertId, alert, headsUpId, headsUp, user }) {
  const sos = alert?.type === "sos";
  return {
    // `state` keeps its old values so watches already in use keep working.
    // An open SOS or Heads Up is always reported, even with SOS off, so the
    // watch can still cancel or check in.
    state: sos ? "sos" : headsUp ? "headsUp" : "ready",
    alertId: sos ? alertId ?? null : null,
    headsUpId: headsUp ? headsUpId ?? null : null,
    headsUpExpiresAtMs: headsUp?.expiresAtMs || null,
    sosEnabled: sosEnabledFor(user),
  };
}

module.exports = { sosEnabledFor, wearableStatusBody };
