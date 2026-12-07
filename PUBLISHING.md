# Publishing on CurseForge

Started 2026-12-07, when the owner said "ok I think it is ready to put up on curseforge".
Keepnet went the same way first: its `PUBLISHING.md` (https://github.com/farthing/Keepnet) has the rules, the
site's quirks and how its pictures were taken, with sources. Only what is Keepbag's own is
written here.

## Checked before anything went up (2026-12-07)

- **Personal details.** The owner: "check code and docs for stripping out personal info".
  Searched every tracked file, all commits (51 then) and their messages, and the built zip,
  for the character, realm, account and guild names in the game's WTF folder (the names
  themselves are not written here), the email, the Windows user and paths, home network
  addresses and the other projects' names. Nothing found. Kept on purpose: the author name
  "farthing" (the public handle, as on Keepnet) and the game folder in `tools\install.ps1`
  (not shipped; Keepnet's public repo has the same line). The addon saves the guild's name
  only in the player's own SavedVariables (the guild bank copy).
- **QuestJunkSweeper:** the owner: "we're not doing the questjunksweeper. just keepbags".
  The note about it moved out of this repo.
- **Contact:** the owner: "make repo public, we want one way only for contact. using git."
  GitHub issues only (forms in `.github/ISSUE_TEMPLATE`), comments off on CurseForge.
- **The name:** a web search found no "Keepbag" on CurseForge (2026-12-07); the site blocks
  scripted page checks, so confirm it on the author site when creating the project.
- **Licence:** MIT (`LICENSE`, `## X-License: MIT`). Nothing bundled that isn't ours but the
  Overpass font, under the SIL OFL with its licence file beside it.

## Ready

- **Logo:** `media\logo.png`, 400x400, the addon's own icon drawing (`tools\make_art.py
  --logo`; about 35 s). No game art.
- **Zip:** `.venv\Scripts\python tools\release.py` builds `dist\Keepbag-<version>.zip` (the
  `Keepbag` folder and `LICENSE.txt`, nothing else). Copied from Keepnet's script.
- **Changelog:** `CHANGELOG.md`, a section per version uploaded; `release.py --notes`
  prints it for the site's form.
- **Description:** `media\curseforge-description.html`, a feature list first.
- **Summary (one sentence, not from the description):** "All your bags in one window, plus
  bank and guild bank windows you can look into anywhere, with pins, sell protection, junk
  marks and gold per hour."
- **Categories:** Bags & Inventory as the main one (others to decide on the form).
- **Optional dependency:** Auctionator (Keepbag reads its prices), as Keepnet.
- **Game version:** WoW Forever 1.60.1 (`## Interface: 16001`).

## Pictures

The owner: "blur out version numbers, so we won't need to retake every image when the version
changes". `tools\cut_shots.py` (Pillow, in the .venv) blurs given boxes of a capture, then
cuts given boxes out into `media\screens`. Captures go to `media\raw` (git-ignored: they show
the character's unit frame and chat). Every version label is blurred: the windows' titles and
the gold window's foot.

- 2026-12-07, first round (the bags, Options on General, the gold window, side by side in
  Theramore; the owner set them up): `01-three-windows` (all three, a little of the game
  between them), `02-bags`, `03-options`, `04-gold-window`. Capture `media\raw\three_0.png`;
  the command is in cut_shots.py's docstring with this capture's boxes.

## Still to do

1. Pictures: the owner sets the screens up in the game; captured from the game's own window
   only (never the desktop), each Keepbag window cut out so no chat, unit frames or
   nameplates show. Wanted: the bags, a search, pins and marks, the bank, the guild bank (its
   tab names are the guild's: the owner decides), the gold window, Options.
2. Create the project on authors.curseforge.com (the owner logged in, in Chrome), upload the
   first file, wait for moderation.
