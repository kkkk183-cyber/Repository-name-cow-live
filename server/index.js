import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import { AccessToken } from 'livekit-server-sdk';
import {
  ControlEvent,
  TikTokLiveConnection,
  WebcastEvent,
} from 'tiktok-live-connector';

const app = express();
app.use(cors());
app.use(express.json({ limit: '32kb' }));

app.get('/health', (_req, res) => {
  res.json({ ok: true, service: 'world-live-server' });
});

// Never put the LiveKit API secret in the Android app. Tokens are minted here.
app.post('/api/token', async (req, res) => {
  try {
    const { roomName, identity, canPublish = false } = req.body ?? {};
    if (!roomName || !identity) {
      return res.status(400).json({ error: 'roomName and identity are required' });
    }
    const apiKey = process.env.LIVEKIT_API_KEY;
    const apiSecret = process.env.LIVEKIT_API_SECRET;
    const livekitUrl = process.env.LIVEKIT_URL;
    if (!apiKey || !apiSecret || !livekitUrl) {
      return res.status(503).json({ error: 'LiveKit server is not configured' });
    }

    const token = new AccessToken(apiKey, apiSecret, { identity, ttl: '1h' });
    token.addGrant({
      roomJoin: true,
      room: roomName,
      canSubscribe: true,
      canPublish: Boolean(canPublish),
      canPublishData: true,
    });
    const participantToken = await token.toJwt();
    return res.json({ server_url: livekitUrl, participant_token: participantToken });
  } catch (error) {
    console.error('LiveKit token error:', error);
    return res.status(500).json({ error: 'Could not create participant token' });
  }
});

// TikTok LIVE listener. This connector is unofficial and reads public LIVE Webcast events.
let tiktokConnection = null;
let tiktokStatus = {
  connected: false,
  username: null,
  roomId: null,
  lastError: null,
};
let nextGiftSequence = 1;
const giftEvents = [];
const MAX_GIFT_EVENTS = 500;

function requireTikTokKey(req, res, next) {
  const expected = process.env.TIKTOK_CONNECT_KEY;
  if (!expected) {
    return res.status(503).json({ error: 'Set TIKTOK_CONNECT_KEY on the server first.' });
  }
  if (req.get('x-connect-key') !== expected) {
    return res.status(401).json({ error: 'The TikTok connection key is incorrect.' });
  }
  return next();
}

function addGiftEvent(event) {
  if (!event?.gift) return;

  // Streak messages are cumulative. React once when the streak finishes.
  if (event.gift.type === 1 && event.repeatEnd !== 1) return;

  const giftName = String(event.gift.name ?? '').trim();
  if (!giftName) return;

  giftEvents.push({
    sequence: nextGiftSequence++,
    giftId: String(event.giftId ?? ''),
    giftName,
    count: Math.max(1, Number(event.repeatCount ?? event.groupCount ?? 1)),
    sender: String(event.user?.displayId ?? event.user?.nickname ?? 'مشاهد'),
    receivedAt: Date.now(),
  });

  if (giftEvents.length > MAX_GIFT_EVENTS) {
    giftEvents.splice(0, giftEvents.length - MAX_GIFT_EVENTS);
  }
}

app.post('/api/tiktok/connect', requireTikTokKey, async (req, res) => {
  const username = String(req.body?.username ?? '').trim().replace(/^@/, '');
  if (!/^[A-Za-z0-9._]{2,24}$/.test(username)) {
    return res.status(400).json({ error: 'Enter a valid TikTok username without spaces.' });
  }

  try {
    if (tiktokConnection) {
      await tiktokConnection.disconnect().catch(() => {});
      tiktokConnection = null;
    }

    tiktokStatus = { connected: false, username, roomId: null, lastError: null };
    const connection = new TikTokLiveConnection(username, {
      enableExtendedGiftInfo: true,
    });

    connection.on(WebcastEvent.GIFT, addGiftEvent);
    connection.on(ControlEvent.ERROR, (error) => {
      const message = error?.exception?.message ?? error?.info ?? error?.message ?? 'TikTok connection error';
      tiktokStatus = { ...tiktokStatus, lastError: String(message) };
      console.error('TikTok LIVE listener:', message);
    });
    connection.on(ControlEvent.DISCONNECTED, () => {
      tiktokStatus = { ...tiktokStatus, connected: false };
    });

    const state = await connection.connect();
    tiktokConnection = connection;
    tiktokStatus = {
      connected: true,
      username,
      roomId: String(state?.roomId ?? ''),
      lastError: null,
    };
    return res.json({ ok: true, ...tiktokStatus });
  } catch (error) {
    const message = error?.message ?? 'Could not connect to this TikTok LIVE.';
    tiktokStatus = { connected: false, username, roomId: null, lastError: String(message) };
    console.error('TikTok connect failed:', message);
    return res.status(502).json({ error: String(message), ...tiktokStatus });
  }
});

app.post('/api/tiktok/disconnect', requireTikTokKey, async (_req, res) => {
  try {
    if (tiktokConnection) await tiktokConnection.disconnect();
  } catch (error) {
    console.error('TikTok disconnect error:', error);
  }
  tiktokConnection = null;
  tiktokStatus = { connected: false, username: null, roomId: null, lastError: null };
  return res.json({ ok: true, ...tiktokStatus });
});

app.get('/api/tiktok/status', (_req, res) => {
  res.json(tiktokStatus);
});

app.get('/api/gifts/events', requireTikTokKey, (req, res) => {
  const after = Math.max(0, Number(req.query.after ?? 0) || 0);
  return res.json({
    events: giftEvents.filter((event) => event.sequence > after),
    latestSequence: nextGiftSequence - 1,
    status: tiktokStatus,
  });
});

const port = Number(process.env.PORT || 3000);
app.listen(port, () => console.log(`World Live server listening on port ${port}`));
