# Live Translate: Hindi to English, live

**Designed and built by [Satyasai Dhiraj Makam](https://www.linkedin.com/in/dhirajmakam/).**

Live Translate turns a Hindi talk into English for people anywhere, as it happens.
One organiser plays the event (YouTube, a members-only stream, Zoom in the browser) in desktop
Chrome. Everyone else opens a link on any phone or computer and gets:

- **English subtitles**, large and easy to read
- **English speech** in a natural voice (listeners can choose between voices)
- **The event video**, with its own sound off, so people watch, read and hear in English

It was built for a non-profit's Hindi events and is designed for older, non-technical listeners:
one big button, large text, and nothing to install.

Live site of the original deployment: https://translate.dhirajmakam.com

## Quick links

| I want to... | Read |
|---|---|
| Run an event as the organiser | [docs/RUNNING-AN-EVENT.md](docs/RUNNING-AN-EVENT.md) |
| Put it on a server | [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) |
| Get and set the API keys | [docs/CONFIGURATION.md](docs/CONFIGURATION.md) |
| Understand how it works | [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) |
| Know how many people it holds and what it costs | [docs/CAPACITY-AND-COSTS.md](docs/CAPACITY-AND-COSTS.md) |
| Fix a problem | [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) |
| Change the code | [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) |

## How it works in one picture

```
 Organiser's laptop (desktop Chrome)                     Cloud services
 +-------------------------------+
 | Event tab (YouTube / members  |
 | stream / Zoom web)            |
 |   shared with "tab audio" ----+--audio--> this server --> ElevenLabs Scribe (Hindi speech -> text)
 |                               |                      <-- Hindi text
 | Organiser page /host          |---Hindi--> this server --> Claude (Hindi -> English)
 |   chunks + translates         |<--English--
 |   sends lines to the room ----+--------> this server --> ElevenLabs TTS (English voice, once per line)
 |   tab picture ----------------+--video--> Cloudflare Stream
 +-------------------------------+
                                                 |                       |
                     subtitles + voice clips     v                       v video (muted)
                                       Listener page /r/CODE  (any phone or computer)
```

Each line is translated once and voiced once, then sent to every listener, so API costs do not grow
with the audience. The video never passes through the server.

## The pages

| Page | Who | What |
|---|---|---|
| `/host` | Organiser | Create an event link (custom name, start time, voice), share it, start translating |
| `/r/CODE` | Listeners | Subtitles, English voice, video, settings |
| `/solo` | One person | Translate a tab on your own screen with floating captions |
| `/test` | Anyone | Step-by-step test guide |
| `/` | Anyone | Join a link or start organising |

## Minimum to run it

- A Linux server with Docker (1 core is enough for about 200 listeners with audio)
- A domain name pointing at it (HTTPS is required for screen capture)
- An Anthropic API key (translation)
- An ElevenLabs API key (speech recognition and voice). Optional but strongly recommended; without
  it the app falls back to Chrome's free recognition and a free voice.
- A Cloudflare account with Stream (only if you want the video for listeners)

Start with [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md).

## Repository layout

```
server.js                  The whole back end (Node 22, no framework): rooms, API, WebSocket,
                           translation proxy, voice queue, speech-recognition relay, video set-up
public/host.html           Organiser page
public/room.html           Listener page
public/solo.html           Single-user page
public/index.html          Home page
public/test.html           Test guide
public/js/common.js        Shared browser code: capture, recognition, chunking, translation,
                           audio player, voices
public/css/app.css         Shared styles
tts/                       Free backup voice service (Python, open-source Kokoro model)
docker-compose.yml         For a server that already runs a shared Caddy proxy (original setup)
docker-compose.standalone.yml  For a server of its own (brings its own Caddy + HTTPS)
caddy/                     Caddy site files for both setups
deploy.sh                  One-command deploy for the original server
.env.example               Every setting, with comments
docs/                      Everything else
```

## Status

Working and tested with live events (Hindi talks, YouTube and members-only streams). See
[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md#known-limitations-and-ideas) for limits and next steps.

## Author and licence

Live Translate was conceived, designed and built by **[Satyasai Dhiraj Makam](https://www.linkedin.com/in/dhirajmakam/)**.

Released under the [MIT License](LICENSE): you may use, change and share it, provided the copyright
notice naming Satyasai Dhiraj Makam is kept in all copies and substantial portions, as the licence requires.
