# LOBBY-NAME-52 — local gamertag

Owner asked for a Call of Duty-style username directly above the operator. Reference: https://www.actugaming.net/test-call-of-duty-modern-warfare-iii-review-599066/ (compact gold local-player tag, white rank, unboxed). Original Vanta typography and colors retained.

- Only PartyPreview and LobbyStage changed. The menu projects the existing operator's stage position into screen space, using the actual local Roblox username and real VFLevel attribute when available. Existing remote party previews unchanged; removed party-only YOU label to avoid duplicate self-name.
- First BillboardGui attempt was not visible in the actual capture and was replaced with a noninteractive projected TextLabel in VF_Menu. It is destroyed with the stage, and only visible on PLAY.
- Selene: 0 errors/warnings/parse errors. Scoped Studio readback: 2/2 same.
- Desktop Studio live test: runtime.json confirms ronin_716, rank 1, one label, transparent background, above head. Actual screenshot lobby-name-final.png verified visually. Compact/physical device and party session not separately tested.
- Both rollback versions retained. No public or private publish; current Studio left in Play for owner's review.
