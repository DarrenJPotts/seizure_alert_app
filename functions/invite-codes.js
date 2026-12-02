const crypto = require("node:crypto");

function generateInviteCode() {
  return String(crypto.randomInt(0, 1000000)).padStart(6, "0");
}

function normalizeInviteCode(value) {
  if (typeof value !== "string") return null;
  const code = value.replace(/[\s-]/g, "");
  return /^[0-9]{6}$/.test(code) ? code : null;
}

module.exports = { generateInviteCode, normalizeInviteCode };
