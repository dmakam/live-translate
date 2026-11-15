# Running an event (organiser guide)

## What you need

- A laptop or desktop with **Google Chrome** (desktop). Phones and tablets cannot be the organiser.
- A wired or strong Wi-Fi connection. With video on, the laptop uploads about 1.5 Mbit/s.
- The event playing in a **Chrome tab**: YouTube, a members-only stream you are logged in to, or
  Zoom joined with "Join from your browser".

## Days before: create the link

1. Open `https://<your-domain>/host`.
2. Fill in the **title**, an optional **custom link name** (e.g. `SATSANG` gives `/r/SATSANG`), the
   **start time** and the **voice**. Press **Create**.
3. **Save the organiser link** (`/host?room=...&key=...`). It reopens the event on any computer.
   Anyone with it can run the event, so do not share it.
4. **Share the listener link**: "Copy invitation message" (WhatsApp/email), or show the QR code.

Listeners who open the link early see a "starts soon" countdown, and the English appears by itself
when you start.

## On the day

1. Open the event in a Chrome tab and make sure it plays with sound.
2. Open the organiser link in **another tab of the same Chrome window**.
3. Optional ticks under step 3:
   - **Mute the Hindi on this computer**: you stop hearing the Hindi; listeners are not affected.
   - **Show this tab's video to listeners**: needs Cloudflare (on by default when set up).
   - **Save a recording of the Hindi audio**: for checking quality afterwards.
4. Press **Start**, choose the **event tab**, switch on **"Also share tab audio"**, press **Share**.
5. Check:
   - the **sound level** bar moves when the speaker talks,
   - "Speech recognition: ElevenLabs Scribe (high accuracy)" is shown,
   - "Listeners can see the video" (if video is on),
   - the **People following** count goes up as people join.
6. Open the listener link on your own phone to see what listeners see.

**Pause** stops sending (listeners see "paused"). **Start** again resumes. Keep the event tab
open and playing; if you close it, translation stops.

## After the event

- **Download the transcript** (Hindi + English with times) from the organiser page.
- The link closes on its own a few hours after the start time (`ROOM_HOURS`).

## What to tell listeners

> Open the link on your phone or computer. Tap the big **Tap to hear English** button once.
> Use **Settings** (top right on phones) for bigger text, a slower voice, another voice,
> or a bigger video. Watching the event on YouTube at the same time? Turn **its** sound off.

## Checklist for big events

- [ ] Test the full set-up the day before with a recorded talk.
- [ ] API credit: ElevenLabs characters + Scribe minutes, Anthropic credit, Cloudflare Stream.
- [ ] Server big enough for the audience (CAPACITY-AND-COSTS.md).
- [ ] No deploys on the day.
- [ ] A second laptop with the organiser link open, in case the first one fails.

---
Live Translate is designed and built by [Satyasai Dhiraj Makam](https://www.linkedin.com/in/dhirajmakam/). MIT License.
