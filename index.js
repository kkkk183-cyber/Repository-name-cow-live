import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import { AccessToken } from 'livekit-server-sdk';

const app = express();
app.use(cors());
app.use(express.json());

app.get('/health', (_req, res) => res.json({ ok: true, service: 'cow-live-server' }));

// Never put the LiveKit API secret in the Android app. Tokens are minted here.
app.post('/api/token', async (req, res) => {
  try {
    const { roomName, identity, canPublish = false } = req.body ?? {};
    if (!roomName || !identity) return res.status(400).json({ error: 'roomName and identity are required' });
    const apiKey = process.env.LIVEKIT_API_KEY;
    const apiSecret = process.env.LIVEKIT_API_SECRET;
    const livekitUrl = process.env.LIVEKIT_URL;
    if (!apiKey || !apiSecret || !livekitUrl) return res.status(503).json({ error: 'LiveKit server is not configured' });

    const token = new AccessToken(apiKey, apiSecret, { identity, ttl: '1h' });
    token.addGrant({ roomJoin: true, room: roomName, canSubscribe: true, canPublish: Boolean(canPublish), canPublishData: true });
    const participantToken = await token.toJwt();
    res.json({ server_url: livekitUrl, participant_token: participantToken });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Could not create participant token' });
  }
});

const port = Number(process.env.PORT || 3000);
app.listen(port, () => console.log(`Cow Live token server listening on ${port}`));
