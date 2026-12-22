# Architecture

## Components

| Part | Technology | Runs where |
|---|---|---|
| Back end | `server.js`, Node 22, `ws` package only, no framework, no database | Docker container `live-translate` |
| Free voice | `tts/server.py`, Python + open-source Kokoro ONNX model | Docker container `live-translate-tts` |
| Organiser page | `public/host.html` + `public/js/common.js` | Organiser's desktop Chrome |
| Listener page | `public/room.html` + `public/js/common.js` | Any modern browser |
| HTTPS / proxy | Caddy | Shared container (original VPS) or bundled (standalone) |
| External services | Anthropic Claude, ElevenLabs (Scribe + TTS), Cloudflare Stream | Cloud |

The server keeps everything in memory, except event links, which are saved to `data/rooms.json`
(Docker volume `live-translate-data`) so they survive restarts.

## The path of one sentence

1. **Capture.** On `/host` the organiser shares the event tab with Chrome's `getDisplayMedia`
   ("Also share tab audio"). The tab's audio track feeds everything below. The video track feeds
   step 8.
2. **Speech to text.** The page converts audio to 16 kHz 16-bit PCM in an AudioWorklet
   (`PcmStreamer`) and sends 100 ms binary frames over the organiser's WebSocket. The server relays
   them to **ElevenLabs Scribe v2 Realtime** (`language_code=hi`, VAD commits after 0.8 s silence,
   key terms from `STT_KEYTERMS`) and returns partial and final Hindi text to the page. If Scribe
   fails, the page switches to Chrome's Web Speech API (`hi-IN`) automatically.
3. **Chunking** (`Chunker` in `common.js`). Hindi puts the verb last, so a line is only cut at a
   natural break: a full stop (`।`), connective words, or a hard limit (12 words / 5 s). The last 2
   words are never sent early because recognition may still change them. Scribe segments that do not
   end a sentence are joined to the next one (released after 2.5 s).
4. **Translation.** The organiser page calls `POST /api/translate` with the Hindi line and the
   previous 3 Hindi/English lines as context. The server asks **Claude** (`claude-haiku-5-5`) for
   `<en>...</en>` only, retries, then tries a plain prompt. If Claude is unavailable, the page uses
   Chrome's on-device translator. Lines are queued so they always appear in spoken order.
5. **Broadcast.** The organiser page sends `{type:'final', hi, en}` on its WebSocket. The server
   stores it in the room history (last 300 lines) and sends it to every listener.
6. **Voice.** The server groups lines into whole sentences (flushes at a full stop, at a comma once
   8+ words, over 200 characters, after 7 s, or after 1.2 s of quiet) so speech never stops
   mid-sentence. For each voice that at least one listener has chosen, it makes one MP3 with
   **ElevenLabs** (`eleven_flash_v2_5`, with the previous sentence as context), or with Kokoro if
   ElevenLabs fails. Clips are kept in memory (last 400) at `/audio/<id>.mp3`, and listeners of that
   voice get `{type:'audio', id, url}`.
7. **Listening.** The listener page shows the line and plays clips through one unlocked `<audio>`
   element (`AIPlayer`). It downloads the next clip while the current one plays. When it falls
   behind it speeds up the *next* sentence a little (8% / 20%), never the one playing. Only if more
   than 3 clips are waiting is the oldest skipped. A delay setting holds the English back for people
   watching a stream that runs behind.
8. **Video** (optional). The organiser page sends the tab's picture (max 720p, 24 fps, 1.2 Mbit/s,
   low priority, plus the tab audio at 32 kbit/s) by **WebRTC/WHIP straight to Cloudflare
   Stream**. Listeners play it with **WHEP from Cloudflare**, muted, with a 2.5 s jitter buffer so
   the picture lines up with the English. The server only creates the Cloudflare live input and
   hands out the two URLs; no video passes through it.

## Alternative engine: OpenAI Realtime Translate

When the organiser picks it, steps 2-6 are replaced by one model. The organiser page still streams
16 kHz PCM; the server upsamples it to 24 kHz and sends it to `gpt-realtime-translate`
(`wss://api.openai.com/v1/realtime/translations`, target language `en`). The model streams back
the Hindi it heard, the English text and English audio (24 kHz PCM). The server cuts the English
text into lines at sentence ends (or 18 words, or after 1.5 s of quiet); the audio received with a
line is encoded to a 64 kbit/s MP3 with `ffmpeg` and sent as that line's clip to every listener with
sound on. Listener pages need no changes. If the session fails, the organiser page switches to the
standard engine.

## Vimeo source and portal-only events

- **Vimeo source.** The organiser can paste a Vimeo embed code or link when creating the event (or
  later, in step 3). The server keeps only the Vimeo event or video ID, never the pasted HTML.
  `/watch?room=CODE&key=HOSTTOKEN` plays it full-screen in a tab of this site (the site must be on the
  Vimeo video's allowed domains); the organiser shares that tab as usual, so the portal login is not
  needed on the organiser's computer. The page needs the organiser key because the stream is private.
- **Portal-only events** (`PORTAL_ORIGINS` set and the box ticked). The organiser gets an `<iframe>`
  embed code instead of a public link. `/r/CODE` is served only when the browser loads it inside a
  frame on a portal site (`Sec-Fetch-Dest: iframe` and a portal `Referer`), with
  `Content-Security-Policy: frame-ancestors 'self' <portal>`; listener WebSockets must come from this
  site's own pages. The organiser can preview with `?key=HOSTTOKEN`. This is the same level of
  protection as Vimeo's domain restriction: it stops casual sharing and other sites, not a determined
  person copying requests by hand. A signed per-attendee token from the portal would be the next step.

## Rooms (event links)

`POST /api/rooms` creates a room: code (random or custom `A-Z0-9-`, 3-24 chars), secret
`hostToken`, title, start time, default voice, expiry (`start + ROOM_HOURS`, or 2 days if no
start). The organiser link carries `hostToken` as `key`. The sweeper deletes expired rooms (and
their Cloudflare inputs). Limits: `MAX_ROOMS`, `ADVANCE_DAYS`.

## HTTP API

| Method + path | Purpose |
|---|---|
| `GET /api/config` | Feature flags: `claude`, `tts`, `voices`, `stt`, `video`, limits |
| `POST /api/rooms` | Create an event `{title, slug?, startsAt?, voice?}` -> room + `hostToken` |
| `GET /api/rooms/CODE[?key=]` | Public room info; `isHost` when the key matches |
| `POST /api/translate` | `{hi, context[], contextEn[]}` -> `{en}` (rate limited per IP and per day) |
| `GET /api/tts?text=&voice=` | One-off voice clip (Test buttons, solo mode); rate limited |
| `GET /audio/ID.mp3` | Voice clip of a room line |
| `GET /ws?room=CODE[&host=TOKEN]` | WebSocket (below) |

## WebSocket messages

Server -> page:

| type | Meaning |
|---|---|
| `hello` | On connect: room info, `history`, `interim`, `voices`, `video` URL, `build` |
| `status` | `{live}` organiser started/paused |
| `interim` | Hindi being heard right now |
| `final` | A finished line `{line: {id, hi, en, t}}` |
| `audio` | Voice clip ready for a line, for this listener's voice |
| `video` | Video URL for listeners, or `null` when it stops |
| `stats` | (organiser) number of listeners |
| `stt`, `stt-ready`, `stt-error` | (organiser) Scribe results and state |
| `video-publish`, `video-error` | (organiser) Cloudflare publish URL or error |
| `clear`, `closed`, `error` | Transcript cleared / event ended / bad room |

Page -> server: listeners send `listen {voice|null}` (which voice to make audio for; `null` =
sound off). The organiser sends `status`, `interim`, `final`, `voice`, `clear`, `end`,
`stt-start`, `stt-stop`, `video-start`, `video-live`, and binary PCM audio frames.

## Automatic update

At start-up the server fingerprints every file in `public/` (`Web build ...` in the log) and sends
it in `hello`. A listener page remembers the first value. After a deploy the WebSocket reconnects;
if the value changed, the page reloads after a random 0.5-6.5 s (to spread the load), and turns the
English sound back on. If the browser requires a tap for sound, the big button pulses and asks for
one. Server-only changes do not reload pages. The organiser page never reloads itself.

## Security notes

- API keys exist only in `.env` on the server. The browser never sees them.
- With `ADMIN_KEY` set, creating an event link needs the organiser passcode; without it, anyone
  can create one. After that, `hostToken` is the organiser credential: anyone with the organiser
  link can run that event.
- The Cloudflare *publish* URL goes only to the organiser page; listeners get the *play* URL.
- Per-IP and daily limits protect the Claude/voice keys from abuse of the public endpoints.
- No user accounts or personal data are stored. Transcripts exist in memory only during the event.

---
Live Translate is designed and built by [Satyasai Dhiraj Makam](https://www.linkedin.com/in/dhirajmakam/). MIT License.
