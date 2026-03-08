'use strict';

require('dotenv').config();
const express = require('express');
const cors    = require('cors');
const apn     = require('@parse/node-apn');
const fs      = require('fs');
const path    = require('path');

// ─── Validate required env vars ─────────────────────────────────────────────

const requiredEnv = ['APN_KEY_PATH', 'APN_KEY_ID', 'APN_TEAM_ID', 'APN_BUNDLE_ID'];
for (const key of requiredEnv) {
  if (!process.env[key]) {
    console.error(`Missing required env variable: ${key}`);
    process.exit(1);
  }
}

// ─── APNs provider ──────────────────────────────────────────────────────────

const apnProvider = new apn.Provider({
  token: {
    key:    fs.readFileSync(path.resolve(process.env.APN_KEY_PATH)),
    keyId:  process.env.APN_KEY_ID,
    teamId: process.env.APN_TEAM_ID,
  },
  production: process.env.NODE_ENV === 'production',
});

// ─── Express setup ──────────────────────────────────────────────────────────

const app  = express();
const PORT = process.env.PORT ?? 3000;

app.use(cors());
app.use(express.json());

// ─── In-memory device registry ──────────────────────────────────────────────
// For production, replace this with a real database (e.g., PostgreSQL, Redis).

/** @type {Set<string>} */
const registeredTokens = new Set();

// ─── Routes ─────────────────────────────────────────────────────────────────

/**
 * POST /register
 * Body: { "token": "<APNs device token hex string>" }
 * Stores the token so the server knows which devices are active.
 */
app.post('/register', (req, res) => {
  const { token } = req.body;

  if (!token || typeof token !== 'string' || token.length < 32) {
    return res.status(400).json({ error: 'Invalid or missing token.' });
  }

  registeredTokens.add(token.toLowerCase().trim());
  console.log(`[register] token registered: ${shortToken(token)}`);
  res.json({ status: 'registered' });
});

/**
 * POST /vibrate
 * Body: { "targetToken": "<APNs device token hex string>" }
 * Sends a silent push notification to the target device.
 * The iOS app receives it and triggers haptic feedback.
 */
app.post('/vibrate', async (req, res) => {
  const { targetToken } = req.body;

  if (!targetToken || typeof targetToken !== 'string' || targetToken.length < 32) {
    return res.status(400).json({ error: 'Invalid or missing targetToken.' });
  }

  const notification = buildVibrateNotification();

  try {
    const result = await apnProvider.send(notification, targetToken.toLowerCase().trim());

    if (result.failed.length > 0) {
      const reason = result.failed[0]?.response?.reason ?? 'Unknown APNs error';
      console.error(`[vibrate] APNs failed for ${shortToken(targetToken)}: ${reason}`);
      return res.status(502).json({ error: `APNs error: ${reason}` });
    }

    console.log(`[vibrate] sent to ${shortToken(targetToken)}`);
    res.json({ status: 'sent' });
  } catch (err) {
    console.error('[vibrate] unexpected error:', err);
    res.status(500).json({ error: 'Internal server error.' });
  }
});

/**
 * GET /health
 * Simple liveness check.
 */
app.get('/health', (_req, res) => {
  res.json({ status: 'ok', registeredDevices: registeredTokens.size });
});

// ─── Helpers ────────────────────────────────────────────────────────────────

/**
 * Builds the APNs notification payload.
 * content-available: 1  → silent push → wakes the app in background
 * The custom "vibrate": true key signals the iOS app to fire haptics.
 */
function buildVibrateNotification() {
  const note = new apn.Notification();

  // Silent push — no visible alert; just wake the app
  note.contentAvailable = true;
  note.priority         = 5;  // 5 = normal priority for background (10 would drain battery)

  // Custom payload the iOS app reads to trigger haptics
  note.payload = { vibrate: true };

  // Must match the iOS app's bundle ID
  note.topic = process.env.APN_BUNDLE_ID;

  // Expire after 60 seconds if the device is unreachable
  note.expiry = Math.floor(Date.now() / 1000) + 60;

  return note;
}

function shortToken(token) {
  return token.length > 12 ? `${token.slice(0, 6)}…${token.slice(-6)}` : token;
}

// ─── Start ───────────────────────────────────────────────────────────────────

app.listen(PORT, () => {
  console.log(`VibrationWidget relay server running on port ${PORT}`);
  console.log(`  Environment : ${process.env.NODE_ENV ?? 'development'}`);
  console.log(`  Bundle ID   : ${process.env.APN_BUNDLE_ID}`);
});

process.on('SIGTERM', () => {
  apnProvider.shutdown();
  process.exit(0);
});
