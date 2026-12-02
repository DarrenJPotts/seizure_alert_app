const test = require("node:test");
const assert = require("node:assert/strict");
const { generateInviteCode, normalizeInviteCode } = require("../invite-codes");

test("generated invites are six numeric characters", () => {
  for (let i = 0; i < 1000; i++) assert.match(generateInviteCode(), /^[0-9]{6}$/);
});
test("leading zeros and pasted separators survive normalization", () => {
  assert.equal(normalizeInviteCode(" 001-234 "), "001234");
  assert.equal(normalizeInviteCode("000000"), "000000");
});
test("rejects legacy codes, malformed values and wrong lengths", () => {
  for (const code of [null, 123456, "", "12345", "1234567", "12345678", "ABCDEF", "A".repeat(32)]) {
    assert.equal(normalizeInviteCode(code), null);
  }
});
