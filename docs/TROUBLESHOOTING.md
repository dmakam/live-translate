# Troubleshooting

Start with the logs: `docker logs live-translate --since 30m`, and
`curl -s https://<domain>/api/config` to see which features are on.

## Organiser page

| Symptom | Cause and fix |
|---|---|
| "Only Chrome" message / Start does nothing | Use desktop Google Chrome. Phones cannot capture a tab. |
| Sound level bar does not move | "Also share tab audio" was not switched on, or the wrong tab was shared. Pause, Start again, pick the event tab, switch on tab audio. |
| "Speech recognition: Chrome" instead of ElevenLabs | No/invalid ElevenLabs key or no Speech to Text permission. Check the log for `Scribe`. |
| Subtitles but English is poor / odd | Claude not configured or failing: log shows `Claude translation failed`. Check `ANTHROPIC_API_KEY` and credit. |
| "Video for listeners could not start: Cloudflare refused..." | Check `CF_ACCOUNT_ID`, the token permission (Account / Stream / Edit) and the Stream subscription. The translation keeps working. |
| Video message "connection dropped" | Network on the organiser side. Pause and Start again to retry. |

## Listener page

| Symptom | Cause and fix |
|---|---|
| No sound | Tap **Tap to hear English** once (browsers need a tap). Check the phone is not on silent (iPhone side switch) and volume is up. |
| Wrong or "random" voice | ElevenLabs failed and the free voice was used. Log: `ElevenLabs failed, using the free voice`. Common reasons: key ID used instead of the `sk_` key; voice belongs to another account; key lacks Text to Speech permission. |
| Voice far behind the speaker | Check **Settings -> English arrives too early?** is not set to a large delay (a badge "N s delay" shows on the page). |
| Video says "Waiting for the video..." | The organiser has not started video, or it dropped. It reconnects by itself every few seconds. |
| Settings not visible on a phone | Tap **Settings** at the top right; it opens full screen with **Done** at the top and bottom. |
| Old version after a deploy | Pages reload by themselves within seconds after a deploy that changed the web files. Pages opened before the auto-update feature existed need one manual reload (Safari: Cmd+Option+R; Chrome: Cmd/Ctrl+Shift+R). |

## Server

| Symptom | Cause and fix |
|---|---|
| Changed `.env` but nothing changed | The container must be recreated: `docker compose up -d --force-recreate live-translate` (or run the deploy). |
| `deploy.sh` stops: Caddy not running | Original VPS only: the shared Caddy container is down; start it first. |
| Site not reachable after deploy | `docker ps` (container up?), `docker logs live-translate`, then Caddy: `docker logs <caddy-container>`. Check DNS points to the server. |
| Free voice never ready | `docker logs live-translate-tts \| grep Self-test`. It needs about 630 MB of memory. If the CPU is too slow it disables itself; ElevenLabs still works. |
| Everything slow during a big event | Server too small; see CAPACITY-AND-COSTS.md. Check `docker stats` and `nproc`. |

## Lessons learned (history)

- `claude-haiku-5-5` rejects the `temperature` parameter; sending it made every call fail silently.
- Chrome's `speechSynthesis.cancel()` right before `speak()` wedges the engine; the code never does that.
- Changing `playbackRate` while a clip plays sounds like a jerk; speed changes only between sentences.
- Scribe can split a sentence and leave the verb (e.g. `हैं।`) as its own segment; segments without a
  full stop are joined to the next.
- iPhone Safari counts the area under its toolbars in `100vh`; the listener page uses `100dvh`.

---
Live Translate is designed and built by [Satyasai Dhiraj Makam](https://www.linkedin.com/in/dhirajmakam/). MIT License.
