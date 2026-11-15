# Development

## Run locally

```bash
npm install
node server.js                                  # http://localhost:3000, free fallbacks only
ANTHROPIC_API_KEY=sk-ant-... \
ELEVENLABS_API_KEY=sk_... ELEVENLABS_VOICE_ID=... \
node server.js                                  # with real services
```

Screen capture works on `localhost` without HTTPS. Use desktop Chrome for the organiser page.

The free voice service is optional locally:

```bash
cd tts && pip install kokoro-onnx==0.6.1 soundfile==0.14.0 onnxruntime==1.29.0
# download kokoro-v1.0.onnx and voices-v1.0.bin from
# https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0 , then:
KOKORO_MODEL=kokoro-v1.0.onnx KOKORO_VOICES=voices-v1.0.bin PORT=8011 python3 server.py
TTS_URL=http://localhost:8011 node server.js
```

## Code map

| File | What to look at |
|---|---|
| `server.js` | `LIMITS`, rooms + persistence, `claudeTranslate`, voice queue (`addSpeech` / `flushSpeech` / `runTts`), `elevenSpeak`, Scribe relay (`startStt` / `sttAudio`), Cloudflare (`cfLiveInput`), HTTP routes, WebSocket handler, `BUILD` fingerprint |
| `public/js/common.js` | `translateLine`, `Chunker`, `PcmStreamer`, `HindiRecognizer`, `AIPlayer`, `ReadAloud`, `voicePicker` |
| `public/host.html` | Organiser flow: create / share / start; Scribe handling (`onScribe`, carry); video publishing (`startVideo`) |
| `public/room.html` | Listener UI: settings, audio by line id, video (`openVideo`), auto-update (`reloadForUpdate`) |

## Conventions

- **ASCII only in source files.** Write non-ASCII characters as `\uXXXX` in JS and as HTML
  entities in HTML (e.g. `&middot;`, `&#10003;`), so nothing renders as garbled text on any system.
  Check with: `grep -nP '[^\x00-\x7F]' server.js public/*.html public/js/*.js`
- No build step and no front-end framework: plain ES modules served as-is.
- Keep the listener page simple for older users: large targets (48 px+), plain words, one main button.
- API keys stay on the server. Add new providers behind server endpoints, never in the browser.

## Testing without real services

The server can be pointed at fake services, which makes end-to-end tests possible offline:

| Variable | Replaces |
|---|---|
| `ELEVENLABS_BASE=http://localhost:8099` | ElevenLabs text-to-speech |
| `STT_URL=ws://localhost:8097` | ElevenLabs Scribe WebSocket |
| `CF_API_URL=http://localhost:8098` | Cloudflare API |

A fake ElevenLabs in 3 lines (Node):

```js
require('http').createServer((q, r) => { console.log(q.url, q.headers['xi-api-key']);
  r.writeHead(200, { 'Content-Type': 'audio/mpeg' }); r.end(Buffer.from('ID3')); }).listen(8099);
```

Browser tests were done with Playwright + Chrome (`--autoplay-policy=no-user-gesture-required` for
audio), at desktop 1536x864 and phone 390x664 / 375x560 sizes, checking for page errors, layout
positions and the WebSocket messages each page receives.

Quick checks before every push:

```bash
node --check server.js
grep -nP '[^\x00-\x7F]' server.js public/*.html public/js/*.js   # must print nothing
```

## Load test (do this before a large event)

Simulate listeners with WebSocket clients that also download each `audio` URL, step up
(e.g. 300, 1,000, 3,000), and watch `docker stats`, `top` and network on the server while an
organiser sends lines. Use a test room, never a live event. A minimal Python client:

```python
import asyncio, json, aiohttp
async def listener(session, url, room):
    async with session.ws_connect(f"wss://{url}/ws?room={room}") as ws:
        await ws.send_str(json.dumps({"type": "listen", "voice": None}))   # or a voice id
        async for m in ws:
            d = json.loads(m.data)
            if d.get("type") == "audio":
                async with session.get(f"https://{url}{d['url']}") as r: await r.read()
async def main(n, url, room):
    async with aiohttp.ClientSession() as s:
        await asyncio.gather(*[listener(s, url, room) for _ in range(n)])
asyncio.run(main(300, "translate.example.org", "LOADTEST"))
```

## Known limitations and ideas

- Organiser must use desktop Chrome (tab capture). Zoom must be joined in the browser.
- One organiser per event; if their laptop or connection fails, translation stops (keep a second
  laptop with the organiser link ready).
- Transcripts live in memory; a server restart during an event loses the history (links survive).
- A single Node process handles all listeners; for many thousands, see CAPACITY-AND-COSTS.md
  (lower audio bitrate, throttle interim updates, CDN for audio).
- Ideas: YouTube-embed video option (free) for public streams; organiser-side "English arrives too
  late" sync; more languages (the pipeline is language-agnostic apart from prompts and key terms).

---
Live Translate is designed and built by [Satyasai Dhiraj Makam](https://www.linkedin.com/in/dhirajmakam/). MIT License.
