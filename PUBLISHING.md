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
  **Changed 2027-01-03:** comments are on; bugs still go to GitHub (see "Comments switched on").
- **The name:** a web search found no "Keepbag" on CurseForge (2026-12-07); the site blocks
  scripted page checks, so confirm it on the author site when creating the project.
- **Licence:** MIT (`LICENSE`, `## X-License: MIT`). Nothing bundled that isn't ours but the
  Overpass font, under the SIL OFL with its licence file beside it.

## Ready

- **Logo:** `media\logo.png`, 400x400, the addon's own icon drawing (`tools\make_art.py
  --logo`; about 35 s). No game art.
- **Zip:** `.venv\Scripts\python tools\release.py` builds `dist\Keepbag-<version>.zip` (the
  `Keepbag` folder and, since 0.11.0, its parts' folders `Keepbag_JunkSeller` and
  `Keepbag_QuestJunk` side by side, each with `LICENSE.txt`, nothing else). Copied from Keepnet's script.
- **Changelog:** `CHANGELOG.md`, a section per version uploaded; `release.py --notes`
  prints it for the site's form.
- **Description:** `media\curseforge-description.html`, a feature list first.
- **Summary (one sentence, not from the description):** "All your bags in one window, plus
  bank and guild bank windows you can look into anywhere, with pins, sell protection, junk
  marks and gold per hour."
- **Categories:** Bags & Inventory as the main one (others to decide on the form).
- **Optional dependency:** Auctionator (Keepbag reads its prices), as Keepnet.
- **Game version:** WoW Forever 1.60.1. Since 0.13.0 the TOC also names the Classic clients
  (`## Interface: 16001, 11509, 20506, 38002, 50504`), where Keepbag was never run: an upload
  names only the versions in `SEEN_IN_GAME` of `tools/release.py` (Forever) until each client
  has been looked at; `--game-versions` overrides for one run, on the owner's word.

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
- 2026-12-07, second: `05-search` from `media\raw\search_0.png` ("search done on main
  window"): bags box 2836,684,3584,1760, version blur 2992,708,3086,746.
- The owner: "bank can be done later for now, i don't care about images for each look, just
  list them". So no picture per look; the description lists the looks.

## Where it stands (2026-12-07)

- **GitHub:** https://github.com/farthing/Keepbag is PUBLIC, with fresh history (one commit
  "Keepbag 0.10.2", tag v0.10.2, no-reply identity). The old private history lives on as the
  private repo farthing/Keepbag-private-history (local remote `history`) and the bundle
  `Keepbag-private-history-2026-12-07.bundle` beside this folder (58 commits, all tags).
- **CurseForge project 1857635**, slug `keepbag`
  (https://www.curseforge.com/wow/addons/keepbag, a 404 until a moderator approves it):
  logo, the summary above, Bags & Inventory plus Auction & Economy, comments OFF,
  MIT, description from `media\curseforge-description.html`.
- **First file "Keepbag 0.10.2"** (`dist\Keepbag-0.10.2.zip`): Release, WoW Forever 1.60.1,
  published automatically once approved, changelog from CHANGELOG.md, Auctionator (plusmouse,
  id 6124) as an optional dependency. "File uploaded successfully", one copy in the list.
- **Source tab:** GitHub, `farthing/Keepbag`.
- **Issues:** external, https://github.com/farthing/Keepbag/issues. Set on the LEGACY site
  (`legacy.curseforge.com/wow/addons/keepbag/settings/issues`; the new site's Issues tab is
  disabled for an unapproved project). Still set after a reload.
- **Gallery:** 01 to 05 uploaded together, all featured, with these titles: "Keepbag in the
  game: the bags, Options and gold per hour", "The bag window: pinned items (padlock),
  protected gear (shield), quest items", "Search: type part of a name and everything else
  dims", "Options", "Gold per hour: loot and gathering, at vendor and auction price".
- **Keepnet's page** now links here in an "Also by me" section (Keepnet's PUBLISHING.md,
  "Keepbag mention"); this description links Keepnet twice.
- `## X-Curse-Project-ID: 1857635` added to the TOC after 0.10.2 was built, so the first zip
  lacks it; the next release carries it.

### How the site took it (the bits that differ from Keepnet's notes)

- File and pictures: the "Choose File" and "Upload or Drag Image" buttons make a detached
  `<input type=file>` and click it. Patch `HTMLInputElement.prototype.click` to keep that
  input, put the files in a temporary input of our own with the file_upload tool, copy them
  across with a DataTransfer, send `input` and `change`. Five pictures in one go worked.
- "Add media" opens a small dialog first (image or YouTube); the input hides behind the
  image tile.
- Picture edits: the dialog holds one picture at a time (arrows step through them, and
  leaving one with unsaved edits asks first). A real click on Apply did nothing; a script
  `.click()` on the button saved it ("Edit successful").

## 0.10.6 (2026-12-08)

The owner, after the coin fixes were confirmed in the game: "update curse, check the
descriptions make sure it is humanized".

- **Keepbag 0.10.6 uploaded** as the second file (`dist\Keepbag-0.10.6.zip`, 34 files,
  339 KB): release, 1.60.1, Auctionator optional (values copied from 0.10.2), published
  automatically once approved, display name "Keepbag 0.10.6". "Uploading, just now", one copy
  in the list; 0.10.2 read "Approved" (6 downloads), so the project passed moderation.
  **Next: `release.py --notes --since 0.10.6`.**
- Its changelog is written for the site (`dist\changelog-0.10.6-site.html`, not tracked): one
  section, "A round of fixes", covering 0.10.3 to 0.10.6 in the first person.
- **Description checked against the site first:** the site's text was the file's, letter for
  letter (compared without spaces and tags). Then three changes so it reads less like a
  feature sheet, my wording in the owner's voice, NOT read by the owner before it went up: the
  opening is in the first person ("Keepbag is the bag addon I made after Keepnet ..."), "Junk
  at a glance" became "Junk gets a coin", and the gold point says what is fished up is left
  out. `media\curseforge-description.html` has the same text.
- The form as in Keepnet's notes ("1.2.31"): the file field kept by replacing
  `HTMLInputElement.prototype.click`, a real click on "Choose File", the zip to the hidden
  file-input, the name through the value setter, the changelog through the visible Tiptap
  editor's `setContent(html, true)`. New: a script result holding the description's HTML came
  back "[BLOCKED: Cookie/query string data]" until its `=` signs were replaced, and long
  results are cut at about 1000 characters: compare by a checksum worked out on both sides.
  A file input left on the page from Keepnet's upload was removed before this one.

## 0.10.8 (2026-12-09)

The owner, after trying the development copy ("works well"): "send to curse".

- **Keepbag 0.10.8 uploaded** as the third file (`dist/Keepbag-0.10.8.zip`, 34 files, 339 KB):
  release, 1.60.1, Auctionator optional (values copied from 0.10.6), published automatically
  once approved, display name "Keepbag 0.10.8". "File uploaded successfully"; "Uploading, just
  now", one copy in the list; 0.10.6 read "Approved". **Next: `release.py --notes --since
  0.10.8`.**
- Its changelog is written for the site (`dist/changelog-0.10.8-site.html`, not tracked): one
  section, "Click the money for the gold window", two points: the click (0.10.8) and the dark
  slots after a guild bank visit (0.10.7, which never went up by itself).
- The form as for 0.10.6, nothing new: `HTMLInputElement.prototype.click` replaced, a real
  click on "Choose File", the zip to the kept file-input, the name through the value setter,
  the changelog through the visible Tiptap editor's `setContent(html, true)`.
- Description and gallery not touched. The description does not mention the click.

## 0.10.9 (2026-12-09)

The owner, after trying the junk sort in the development copy: "that works real well, send to
curse, make the addition of junk sorting not main but highlight it in description."

- **Keepbag 0.10.9 uploaded** as the fourth file (`dist/Keepbag-0.10.9.zip`, 36 files, 344 KB,
  the files of tag v0.10.9): release, 1.60.1, Auctionator optional (values copied from
  0.10.8), published automatically once approved, display name "Keepbag 0.10.9". "File
  uploaded successfully"; "Uploading, just now", one copy in the list; 0.10.8 read "Approved".
  **Next: `release.py --notes --since 0.10.9`.**
- Its changelog is written for the site (`dist/changelog-0.10.9-site.html`, not tracked): one
  section, "Sort only the junk", one point.
- **Description changed** (`media/curseforge-description.html` is what is on the site). How
  "not main but highlight" was read, my reading: the junk sort is NOT one of the points under
  "What it does"; it is the first point of "And the rest", the only one there with a bold
  lead ("Sort only the junk, by value."). Also a line for the button under "How to use it"
  and `/kb sortjunk` among the slash commands. The wording is mine, not read by the owner
  before it went up.
- Before the change the site's text was compared with the file as it was (without tags and
  spaces): the same, 3884 characters. After Save and a reload of the page the editor held the
  new text (4238 characters, the three additions found).
- The forms: the file as for 0.10.8. The description editor is Tiptap too (not TinyMCE as on
  Keepnet's page in its notes): the HTML file was read into the page through a temporary file
  field (`File.text()`), given with `editor.commands.setContent(html, true)`; the tab then
  shows "Description*" and Save is enabled a moment later (it still read disabled in the
  same script call), and an ordinary click on Save saved it. No toast was read; the reload is
  the proof.
- Gallery not touched: no picture shows the new button.

## 0.10.10 (2026-12-09)

The owner, after 0.10.10 was in the development copy: "fix, update, write new stuff and push".
Read as: put 0.10.10 on CurseForge, put the description right, write its changelog, push.

- **Keepbag 0.10.10 uploaded** as the fifth file (`dist/Keepbag-0.10.10.zip`, 35 files, 343
  KB, the files of tag v0.10.10): release, 1.60.1, Auctionator optional (values copied from
  0.10.9), published automatically once approved, display name "Keepbag 0.10.10". "File
  uploaded successfully"; "Uploading, just now", one copy in the list; 0.10.9 read "Approved".
  **Next: `release.py --notes --since 0.10.10`.**
- Its changelog is written for the site (`dist/changelog-0.10.10-site.html`, not tracked):
  "The junk coin on the junk sort button", one point.
- **Description changed** (`media/curseforge-description.html` is what is on the site), under
  "How to use it": "Sort junk (coin, right of Sort)" in place of "(bars with a coin)", and
  the Junk button's line now reads "Junk (coin, after the shield)", because both buttons show
  the same coin. Site compared with the file as it was first (the same, 4238 characters);
  after Save and a reload the editor held the new text (4256).
- The forms as for 0.10.9, nothing new.
- Gallery not touched. The owner wants pictures added next; none shows the junk sort yet.

## 0.11.3 (2026-12-11)

The owner, with the corner marks settled in the game ("i like it the way it is right now"):
"push to curse". Everything from 0.10.11 to 0.11.3 went up as one file.

- **Keepbag 0.11.3 uploaded** as the sixth file (`dist/Keepbag-0.11.3.zip`, 49 files, 375
  KB, the files of tag v0.11.3; the first zip with three folders: `Keepbag`,
  `Keepbag_JunkSeller`, `Keepbag_QuestJunk`): release, 1.60.1, published automatically once
  approved, display name "Keepbag 0.11.3". "File uploaded successfully"; "Uploading, just
  now", one copy in the list; 0.10.10 read "Approved" (11 downloads). **Next: `release.py
  --notes --since 0.11.3`.**
- **Questie added as an optional dependency** of this file, beside Auctionator (copied from
  0.10.10). The dialog's search by name lists ten projects in alphabetical order and never
  reached "Questie" itself; the project number (334372) in the same box found it at once.
  `tools/release.py`'s OPTIONAL has it too now.
- Its changelog is written for the site (`dist/changelog-0.11.3-site.html`, not tracked):
  one section, "New marks, a junk seller and quest leftovers", eleven points covering
  0.10.11 to 0.11.3. The wording is mine, not read by the owner before it went up.
- **Description changed** (`media/curseforge-description.html` is what is on the site).
  Before: the site held the text of 0.10.10 (4256 characters without tags and spaces).
  After Save and a reload the editor held the new text (6719). What changed: "Junk gets a
  coin" is "Junk is marked"; the "New:" list is the corner marks, junk selling (the wording
  agreed on 2026-12-09), quest leftovers (with "brand new: tell me if it marks something it
  shouldn't") and the other characters' banks; the junk sort moved to the top of "And the
  rest", with the guild bank's Deposit and Withdraw and the window layering; the buttons
  under "How to use it" are named by their corners, with a line for Quest leftovers and one
  saying which corner is which mark; a new section "Parts you can switch off"; `/kb
  selljunk`; "Use one junk seller" first under "Good to know" (the owner asked for it on
  2026-12-09) and a line that quest leftovers need Questie, with a link. The wording is
  mine, not read by the owner before it went up.
- What had NOT been seen working in the game when this went up, said to the owner: a quest
  leftover marked or deleted, the two gear rules, the other characters' banks, the guild
  bank's buttons taking money.
- The forms as for 0.10.10: the description through a temporary file field and
  `editor.commands.setContent(html, true)`, then an ordinary click on Save; the file with
  `HTMLInputElement.prototype.click` replaced, a real click on "Choose File", the zip and
  the changelog to a temporary file-input, the zip across with a DataTransfer.
- **Gallery taken again the same evening** (the owner set each scene: "three windows open",
  "search open", "banks open, mouse away from everything"; and "remove old media"). Seven
  pictures now, all featured, in this order, with these titles (the description field
  holds the same words):
  1. `01-three-windows`: "Keepbag in the game: the bags, Options and gold per hour"
  2. `02-bags`: "The bag window: pinned items (blue corner), protected gear (green corner),
     quest items"
  3. `05-search`: "Search: type part of a name and everything else dims"
  4. `06-bank` (new): "Your bank, anywhere: the Bank window as you last saw it"
  5. `07-guild-bank` (new): "The guild bank, with the same tools, also from anywhere"
  6. `03-options`: "Options"
  7. `04-gold-window`: the picture of 2026-12-07, kept (it shows no marks; the new session
     read all zeros).
  The four old pictures with the coin, shield and padlock were deleted from the site.
- The captures and boxes (all 3840x2160, in `media/raw`, git-ignored):
  `three2_0.png`: blur 1708,526,1792,566 and 2798,510,2882,552 and 2540,1716,2622,1754;
  cuts 01-three-windows=1416,482,3396,1786, 02-bags=2634,486,3390,1540,
  03-options=1420,502,2620,1434. `search2_0.png`: blur 2798,510,2882,552; cut
  05-search=2634,486,3390,1540. `banks_0.png`: blur 1476,296,1558,334 and
  1560,1094,1642,1133; cuts 06-bank=1371,211,2535,966, 07-guild-bank=1371,1011,2535,1846
  (the bank's right edge cut close: a unit frame of the game shows just beyond it).
- A first capture of the banks was thrown away unused: the mouse was on an item and another
  addon's tooltip lay over both windows, with a character's and a guild's name in it. The
  mouse has to be on empty ground. The guild bank window itself shows nothing of the guild
  ("Tab 1", the money).
- How the site took it, new this time: the picture editor's Apply by a script `.click()` as
  before (titles through the value setters, the star by a real click). Deleting: tick the
  pictures (the tick box shows on hover), "Delete (4)", confirm. The site answered "There
  was an error when deleting the image" and had deleted all four: reload before believing
  it. "Reorder gallery" is drag and drop by the handle, then Done; real drags worked.
- 0.11.3 read "Approved" within the hour.
- Not in any picture yet: a junk mark and a quest leftover on an item (none in the bags that
  evening), the junk sort before and after, the game's AddOns list with the two parts.

## 0.12.0 (2026-12-12)

The owner, an hour and a half after 0.12.0 went into the development copy: "push to curse
and update descriptions and features".

- **Keepbag 0.12.0 uploaded** as the seventh file (`dist/Keepbag-0.12.0.zip`, 49 files, 378
  KB, the files of tag v0.12.0): release, 1.60.1, Auctionator and Questie optional (copied
  from 0.11.3), published automatically once approved, display name "Keepbag 0.12.0". "File
  uploaded successfully"; "Uploading, just now", one copy in the list; 0.11.3 read
  "Approved" (8 downloads). **Next: `release.py --notes --since 0.12.0`.**
- Its changelog is written for the site (`dist/changelog-0.12.0-site.html`, not tracked):
  one section, "Quests in your gold per hour", four points, the last one "This is brand
  new ... please tell me on GitHub". The wording is mine, not read by the owner before it
  went up.
- **Description changed** (`media/curseforge-description.html` is what is on the site).
  Before: the site held the text of 0.11.3 (6719 characters without tags and spaces). After
  Save ("Changes saved successfully") and a reload the editor held the new text (6946). What
  changed: the gold point under "What it does" is "Gold per hour from loot and quests",
  split into "loot, gathering and quests"; and a first point in the "New:" list, "Quests
  count in your gold per hour", ending "This one is brand new: if a quest counts wrong,
  please tell me." The wording is mine, not read by the owner before it went up.
- What had been seen of it in the game when this went up, said to the owner: the saved
  quest log (written 13:02) held two hand-ins, both with the reward window and the choice
  seen (`window`, `asked`), both with 0 coins and 0 items. Both quests look like ones that
  pay experience only below the level cap, so that agrees, but it also means **a quest's
  coins or a reward item counted in the game had not been seen by me**. The owner did not
  say what they had tried.
- The forms as for 0.11.3, nothing new. Chrome was not running; the extension connected
  about a minute after it was started.
- Gallery not touched. `04-gold-window` is still the picture of 2026-12-07 and shows no
  Quests row; its title ("... loot and gathering ...") was left to match the picture.

## 0.12.1 (2026-12-13)

The owner, right after 0.12.1 (the gold window opens upward) went into the development copy:
"push to curse". Not seen in the game by the owner before it went up; offline tests only.

- **Keepbag 0.12.1 uploaded** as the eighth file (`dist/Keepbag-0.12.1.zip`, 49 files, 378
  KB, the files of tag v0.12.1): release, 1.60.1, Auctionator and Questie optional (copied
  from 0.12.0), published automatically once approved, display name "Keepbag 0.12.1".
  "Under Review, just now", one copy in the list; 0.12.0 read "Approved".
  **Next: `release.py --notes --since 0.12.1`.**
- Its changelog is written for the site (`dist/changelog-0.12.1-site.html`, not tracked):
  one section, "The gold window opens upward", two points. The wording is mine, not read by
  the owner before it went up.
- Description and gallery not touched: the description only says the gold window exists
  ("There is a small window of its own too"), nothing about which way it opens.
- The form as for 0.12.0, nothing new. No API token is kept for `release.py --upload`
  (no `keys` folder), so the site's form it is.

## 0.13.3 (2026-12-17)

The owner, minutes after 0.13.3 went into the development copy: "push both to curse" (the
other was Keepnet, which had nothing newer than what the site has), then "mention for keepbag
that current settings stay once, each change per character will stay after". Everything from
0.12.2 to 0.13.3 went up as one file.

- **Keepbag 0.13.3 uploaded** as the ninth file (`dist/Keepbag-0.13.3.zip`, 49 files, 395
  KB, the files of tag v0.13.3): release, 1.60.1 only (the TOC names the Classic games too;
  `release.py` and the form leave them out until one was tried), Auctionator and Questie
  optional (copied from 0.12.1), published automatically once approved, display name
  "Keepbag 0.13.3". "Uploading, just now", then "Under Review", one copy in the list; 0.12.1
  read "Approved" (11 downloads). **Next: `release.py --notes --since 0.13.3`.**
- Its changelog is written for the site (`dist/changelog-0.13.3-site.html`, not tracked):
  one section, "Every character keeps its own settings and marks", eight points: the
  owner's sentence (current settings and marks carry over once, every change after stays
  with the character), new characters, gear sent to another character, the gold window
  fault, sizing with the right button, buying a bank slot / guild tab (said plainly: not
  bought by me since the change), the icon, and that the download stays marked for Forever.
  The wording is mine, not read by the owner before it went up.
- **Description changed** (`media/curseforge-description.html` is what is on the site).
  Before: the site held the text of 0.12.0 (6946 characters without tags and spaces). After
  Save and a reload the editor held the new text (7432). What changed: a first point in the
  "New:" list, "Every character keeps its own settings and marks" (the owner's sentence);
  the line under "How to use it" says marks, pins and every setting are each character's
  own, and that gear sent to another character is not protected there; "Size the windows by
  their corner" gained the right-button drag. The wording is mine, not read by the owner
  before it went up.
- What had been seen in the game when this went up, said to the owner: 0.13.2 ran (the
  saved file of 15:01 held `characters` with a table per character logged in, the gold window
  closed on the character it was closed on). 0.13.3's marks had NOT run yet (no `marks` in
  the saved file), and the error catcher was switched off that day, so "no error" is not
  proven. Never seen: a bank bag slot or a guild bank tab bought (0.12.2, 0.12.3).
- The forms as for 0.12.1, nothing new: `HTMLInputElement.prototype.click` replaced, a real
  click on "Choose File", the zip, the changelog and the description to one temporary
  file-input, the zip across with a DataTransfer, the two texts kept in page variables (they
  live through the move from Files to Description, which is no reload). Chrome was not
  running; the extension connected about a minute after it was started.
- Gallery not touched.

## 0.14.0 (2026-12-23)

The owner, after trying the development copy: "works in game, send to curse".

- **Keepbag 0.14.0 uploaded** as the tenth file (`dist/Keepbag-0.14.0.zip`, 49 files, 397 KB,
  the files of tag v0.14.0): release, 1.60.1 only, Auctionator and Questie optional (copied
  from 0.13.3), published automatically once approved, display name "Keepbag 0.14.0". "File
  uploaded successfully", one copy in the list; 0.13.3 read "Approved".
  **Next: `release.py --notes --since 0.14.0`.**
- Its changelog is written for the site (`dist/changelog-0.14.0-site.html`, not tracked): one
  section, "Change a guild bank tab's name and icon". My wording, not read by the owner before
  it went up.
- **Description**: the site held the file's text letter for letter (7432 characters without
  spaces); one point added at the top of the "New:" list (7616 after).
  Save stayed disabled until the editor was clicked and a space typed and removed.
- Gallery not touched.

## 0.14.1 (2026-12-23)

The owner, after trying it in the game: "push to git and curse".

- **Keepbag 0.14.1 uploaded** as the eleventh file (`dist/Keepbag-0.14.1.zip`, 49 files, 397 KB,
  the files of tag v0.14.1): release, 1.60.1 only, Auctionator and Questie optional (copied from
  0.14.0), published automatically once approved. One copy in the list, "Processing"; 0.14.0
  read "Approved". **Next: `release.py --notes --since 0.14.1`.**
- Its changelog is `dist/changelog-0.14.1-site.html` (not tracked); my wording.
- Description and gallery not touched (a fix only).

## 0.15.0 (2026-12-26)

The owner, after the welcome window was installed for them: "that's good send it".

- **Keepbag 0.15.0 uploaded** as the twelfth file (`dist/Keepbag-0.15.0.zip`, 50 files, 400 KB,
  the files of tag v0.15.0): release, 1.60.1 only, Auctionator and Questie optional (copied from
  0.14.1), published automatically once approved. One copy in the list; 0.14.1 read "Approved".
  **Next: `release.py --notes --since 0.15.0`.**
- Its changelog is `dist/changelog-0.15.0-site.html` (not tracked): the welcome window, and the
  guild bank fix of 0.14.2, which was never uploaded by itself. My wording.
- Description and gallery not touched.
- Approved the same day (the owner saw it).
- GitHub issue 1 stays open: the reporter also wrote "Tested without addons on an alt also, same
  thing". If Keepbag was off too, it is not the cause. Asked them 2026-12-26; waiting for the answer.

## 0.15.1 (2026-12-27)

The owner, after trying the chat links from the remembered bank: "works well. update curse and git".

- **Keepbag 0.15.1 uploaded** as the thirteenth file (`dist/Keepbag-0.15.1.zip`, 50 files, 400 KB,
  the files of tag v0.15.1): release, 1.60.1 only, Auctionator and Questie optional (copied from
  0.15.0), published automatically once approved. One copy in the list.
  **Next: `release.py --notes --since 0.15.1`.**
- Description and gallery not touched.
- **2026-12-27: "Also by me"** on the CurseForge page and in the README now names all the other addons (Keepglow and KeepBug
  wait for a moderator, so their CurseForge links open only once approved). Saved, and read back after a reload.

## 0.15.2 (2026-12-30)

The owner: "push it all up please". GitHub (main, tag v0.15.2) and **Keepbag 0.15.2 uploaded** as the fourteenth file
(`dist/Keepbag-0.15.2.zip`, 50 files): release, 1.60.1 only, Auctionator and Questie optional (copied from 0.15.1),
published automatically once approved. One copy in the list. The changelog goes in as a `paste` event with
`text/html` on the visible editor. **Next: `release.py --notes --since 0.15.2`.**

## Comments switched on (2027-01-03)

The owner, after a comment of their own on another addon's page got that addon's fault found: "maybe turn on comments in
curseforge for all addons", and "go ahead please" once told that it reverses the GitHub-only rule.

- **"Allow Comments" is ticked** (General tab) on all four projects: Keepnet, Keepbag, KeepBug and Keepglow. Read back
  after a reload; "Unlisted project" is unticked on each.
- **Description:** one paragraph added under "Found a problem? Got an idea?": "Comments are open on this page as well, for questions and feedback. Bugs are better as a GitHub issue, so they don't get lost." Typed into the editor
  by hand (a click at the end of the paragraph, End, Enter, then the text): Save was enabled at once, "Changes saved
  successfully", read back after a reload. `media/curseforge-description.html` has the same line.
- Bugs still go to GitHub issues. A new comment shows under the bell in the authors console. The public pages stood behind
  Cloudflare's "verify you are human" check that day, which the automated browser can't pass: the owner does that.
- **Learned about the site:** the browser window changed size between two rounds of clicks, and clicks by position then
  landed on "Unlisted project" instead of "Allow Comments". Nothing was saved (the Save click missed as well). Click a
  tick box from a fresh picture or by its ref, and look at the form before Save.

## Still to do

1. Wait for moderation; then check the public page, the gallery order and the issues link.
2. (Done 2026-12-11: the bank and the guild bank are in the gallery.) Pictures that could
   still be added: a junk mark and a quest leftover on an item, the junk sort before and
   after.
