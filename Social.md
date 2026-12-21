# HomeBuster 1.4.0 social lounge

Each Mac starts privately. Choose a name and shirt. Both visitors must enable visibility, allow local network access, and remain nearby. Select a visitor and invite them. The recipient must choose Join within 30 seconds. Names are self-selected and unverified. Only accept people you know. Each person sees their own shelves in the shared floor plan.

Press Return to send a message to connected visitors. Closing the lounge controls leaves the session open. Switch off visibility to leave and disable playback sharing. Names and shirt choices persist locally. Chat remains in the window until the app quits.

When you enable playback sharing, the app sends the title, time and playing state to all connected visitors. A visitor who has playback sharing disabled ignores those messages. Both visitors must enable sharing to follow playback together. Use matching local titles and editions. Position updates run at up to 10 Hz. The app uses encrypted Multipeer Connectivity and sends no local files. No internet rendezvous or continuous playback clock correction is provided.

Run `bash tests/social.sh` for packet encoding checks. A two-Mac acceptance test should cover decline, join, movement, clothing changes, chat, playback with sharing disabled and enabled, and disconnect. Live networking remains unverified.

**Your Media. Your Store. Your World.**

The membership card displays your chosen nickname and a locally generated membership number. This number stays on your Mac and is cosmetic. Nearby discovery uses the homebuster service.

## Fitting room

Open the fitting room from the lounge or upstairs. Use the rotation slider to see both sides of your character. Jacket, color, pants, skin, hair color and style, headwear, glasses and shoes save locally as soon as you change them. The lounge color selector controls the same jacket color. Connected peers receive your appearance choices, floor and pose along with movement. The app never sends a portrait or clothing files.

The social test also checks bounds on style indices, seated and walking transforms, and serialization of wardrobe and floor state. It does not establish live two-device interoperability.
