# Configuration

All settings live in `.env` next to `docker-compose*.yml`. `.env.example` lists every one with
comments. Keys stay on the server; none is ever sent to a browser. After changing `.env`, restart
the app (`docker compose up -d --force-recreate live-translate`, or the standalone equivalent).

`curl -s https://<your-domain>/api/config` shows which features are switched on.

## Services and keys

| Feature | Service | Settings | Without it |
|---|---|---|---|
| Hindi -> English | Anthropic Claude | `ANTHROPIC_API_KEY`, `CLAUDE_MODEL` | Chrome's on-device translator on the organiser laptop (weaker, Chrome only) |
| Hindi speech -> text | ElevenLabs Scribe v2 Realtime | `ELEVENLABS_API_KEY` (needs Speech to Text permission) | Chrome's free speech recognition (less accurate) |
| English voice | ElevenLabs text to speech | `ELEVENLABS_API_KEY`, `ELEVENLABS_VOICE_ID`, `ELEVENLABS_VOICE_NAME`, `ELEVENLABS_MODEL` | Free Kokoro voice (`tts/` service), then the device's own voices |
| Extra voices listeners can pick | ElevenLabs (same or other accounts) | `ELEVENLABS_API_KEY_2/_3`, `ELEVENLABS_VOICE_ID_2/_3`, `ELEVENLABS_VOICE_NAME_2/_3` | One voice only |
| Event video for listeners | Cloudflare Stream (WebRTC) | `CF_ACCOUNT_ID`, `CF_STREAM_TOKEN` | No video option |
| Alternative engine (test): speech straight to speech | OpenAI `gpt-realtime-translate` | `OPENAI_API_KEY` | Only the standard engine is offered |

### Anthropic (translation)

1. https://console.anthropic.com -> **API Keys** -> **Create Key**.
2. `ANTHROPIC_API_KEY=sk-ant-...`
3. `CLAUDE_MODEL=claude-haiku-5-5` (fast and cheap; the app does not send `temperature`, which this
   model no longer accepts).

### ElevenLabs (speech recognition and voice)

1. https://elevenlabs.io -> **Developers** -> **API keys** -> **Create API key**.
2. Give it **Text to Speech** and **Speech to Text** permission (the first key does both jobs).
3. Copy the **key itself**, which starts with `sk_`. It is shown only once. The *key ID* shown in
   the keys list is not the key; using it gives `invalid_api_key: API key ID used as API key`.
4. Voice ID: **Voices** -> pick a voice -> copy its ID. A professional voice clone only works with
   the key of the account that owns it.

```
ELEVENLABS_API_KEY=sk_...
ELEVENLABS_VOICE_ID=...
ELEVENLABS_VOICE_NAME=Rohan            # the name listeners see
ELEVENLABS_MODEL=eleven_flash_v2_5     # lowest delay; keep it
# optional second voice, may be a different account
ELEVENLABS_API_KEY_2=sk_...
ELEVENLABS_VOICE_ID_2=...
ELEVENLABS_VOICE_NAME_2=Meera
```

Speech recognition settings:

- `STT=` empty uses Scribe when a key exists; `STT=chrome` forces Chrome's recognition.
- `STT_KEYTERMS=` comma-separated words Scribe should recognise reliably (names, Sanskrit terms).

Quick test of a key + voice from the server (prints `HTTP 200` when good):

```bash
curl -s -o /tmp/t.mp3 -w "HTTP %{http_code}\n" -X POST "https://api.elevenlabs.io/v1/text-to-speech/$VOICE_ID" \
  -H "xi-api-key: $KEY" -H "Content-Type: application/json" \
  -d '{"text":"Hello, this is a test.","model_id":"eleven_flash_v2_5"}'
```

### OpenAI Realtime Translate (optional engine)

1. https://platform.openai.com -> **Settings -> Billing**: add a payment method, buy credit, set a monthly limit.
2. **API keys** -> **Create new secret key**; it starts with `sk-` and is shown once.
3. `OPENAI_API_KEY=sk-...`

The organiser page then shows **Translation engine**: *Standard* (Scribe + Claude + ElevenLabs voice)
or *OpenAI Realtime Translate*, which hears Hindi and speaks English in one model. It has one fixed
voice (listener voice choice does not apply), costs about $2 per hour of audio, and falls back to the
standard engine if it fails. The server needs `ffmpeg` (included in the Docker image) to turn its
audio into MP3 clips.

### Cloudflare Stream (video)

1. Create a Cloudflare account (no website or domain needed) and subscribe to **Stream**.
2. **Account ID**: shown on the Stream page or the account home.
3. **Token**: My Profile -> **API Tokens** -> **Create Token** -> **Custom token** -> permission
   **Account / Stream / Edit**.

```
CF_ACCOUNT_ID=...
CF_STREAM_TOKEN=...
```

The server creates one live input per event the first time video is switched on, and deletes it
when the event link expires.

## Limits and guardrails

| Setting | Default | Meaning |
|---|---|---|
| `ADMIN_KEY` | (none) | Organiser passcode. When set, creating an event link needs it, so strangers cannot start speech recognition, voices or video on your keys. 10 wrong tries per IP locks that IP out for 15 minutes |
| `PORTAL_ORIGINS` | (none) | Comma-separated https sites (e.g. `https://my-classic.heartfulness.org`) allowed to embed the listener page of a "portal only" event. Opened directly or embedded elsewhere, such an event shows "Please open this through the portal" |
| `MAX_ROOMS` | 100 | Most event links that can exist at once |
| `ROOM_HOURS` | 4 | A link closes this long after its start time or last activity |
| `ADVANCE_DAYS` | 14 | How far ahead a link can be created |
| `TRANSLATE_PER_MIN` | 40 | Claude translations per IP per minute (protects the key) |
| `DAILY_TRANSLATIONS` | 5000 | Claude calls per day across the site; after that Chrome's translator is used |
| `APP_MEM_LIMIT` | 400m | Memory cap of the app container; raise for big events |
| `DOMAIN` | (none) | Only for `docker-compose.standalone.yml` |
| `PORT` | 3000 | Port inside the container; normally leave it |

## Settings only for testing

`STT_URL`, `ELEVENLABS_BASE`, `CF_API_URL` point the server at fake services in tests
(see DEVELOPMENT.md). Never set them in production.

## Rotating keys

Create the new key, put it in `.env`, restart the app, check with the tests above, then delete the
old key at the provider.

---
Live Translate is designed and built by [Satyasai Dhiraj Makam](https://www.linkedin.com/in/dhirajmakam/). MIT License.
