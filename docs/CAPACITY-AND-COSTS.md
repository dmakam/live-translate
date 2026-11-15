# Capacity and costs

These are estimates from how the system works, plus measurements on the original 1-core VPS.
**Run a load test before any large event** (see DEVELOPMENT.md).

## What grows with the audience, and what does not

| Item | Grows with listeners? | Why |
|---|---|---|
| Claude translation | No | Each line is translated once, by the organiser page |
| ElevenLabs speech recognition | No | One audio stream per event |
| ElevenLabs voice | Only with the number of *voices chosen* | Each line is voiced once per voice in use |
| Server CPU / bandwidth | **Yes** | Each listener gets subtitles and downloads the voice clips |
| Cloudflare Stream video | **Yes** | Billed per viewer-minute |

## Server sizing

Measured on the original server (1 vCPU, 2 GB): speaker-to-subtitle about 2 s; Claude about
1.3-1.7 s per line; ElevenLabs voice about 0.2-0.7 s; app memory about 50 MB idle.

| Server | Listeners with English audio (estimate) | Subtitles only |
|---|---|---|
| 1 core / 2 GB | about 200 (400 is risky) | about 1,000 |
| 2 cores / 4 GB | about 500 | about 2,000 |
| 4 cores / 8 GB | about 1,500 | 4,000+ |
| 8 cores / 16 GB | about 3,000; **6,000 with the changes below** | 6,000+ |

The limits are: CPU for HTTPS encryption (Caddy) and WebSocket messages, and upload bandwidth.
Voice clips are 128 kbit/s MP3, so each listener with sound on needs up to about 128 kbit/s while
the voice speaks: 1,000 listeners is about 130 Mbit/s at peak, and roughly 40-55 MB per listener
per hour.

### Changes recommended above about 1,000 listeners

1. Ask ElevenLabs for 48 kbit/s MP3 (`output_format=mp3_22050_32` or `mp3_44100_64`) instead of
   128: about 60% less bandwidth, no audible difference for speech.
2. Send the live Hindi `interim` updates to listeners at most twice a second.
3. Raise `APP_MEM_LIMIT` (e.g. `1500m`).
4. Optionally put a CDN (e.g. Cloudflare free plan) in front of the domain so `/audio/*.mp3` clips are
   served from the CDN cache, not the server.

## Costs (check current prices with each provider)

| Service | Unit | Rough cost for a 90-minute event |
|---|---|---|
| Anthropic Claude Haiku | per token | well under $1 |
| ElevenLabs Scribe | per audio minute | 90 minutes of audio |
| ElevenLabs voice (Flash) | per character | about 10-15k characters per voice |
| Cloudflare Stream | about $1 per 1,000 viewer-minutes + plan minimum (about $5/month) | 100 viewers about $9; 6,000 viewers about $540 |
| VPS | monthly | depends on size |

Listeners who set **Video: Off** do not download or cost anything for video. The voice is only
made for voices someone has selected with sound on.

---
Live Translate is designed and built by [Satyasai Dhiraj Makam](https://www.linkedin.com/in/dhirajmakam/). MIT License.
