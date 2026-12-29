# Keepbag devlog

## RESUME HERE

**0.15.2 (2026-12-30): what fuzzing found. On GitHub and CurseForge the same day (PUBLISHING.md). Dev copy
installed, not yet tried in the game.** `tests\fuzz.py [runs] [steps] [first seed] [spoil]` (60 x 100
in about 15 s; `one SEED STEPS` replays), each find held by `tests\test_fuzz_finds.lua`. The largest change
is `Fits` in Data.lua (the shapes of the saved data; what doesn't fit is dropped at login): tried on copies
of all seven of the owner's real character files with the account's, old code against new: no value differs.
**A new saved key of a known kind needs its shape there, or a wrong value stays; a shape that is too narrow
drops good data.** Known and left: at a vendor that takes nothing, stacks sorted away meanwhile count as
sold (the message only); 12 identical entries in Buyback hide one more of the same.

**0.15.1 (2026-12-27): links from the remembered banks.** The owner: "would it be possible to add the
ability to link items from player bank, which is opened away from the bank, in chat". CopyClick in
Window.lua hands the saved link to HandleModifiedItemClick, as GuildClick does at the vault. The
owner tried it: "works well. update curse and git": on CurseForge the same day (PUBLISHING.md).

**0.15.0 (2026-12-26): the welcome window. Tested offline only (`test_welcome.lua`); dev copy
installed; the owner: "that's good send it": on CurseForge the same day (PUBLISHING.md).** GitHub issue 1
("Disappeared bag icons", answered 2026-12-26, left open): somebody new took the hidden game bag
buttons for a fault. A line in chat was my idea; the owner: "people might not see the chat
message though", then "maybe a welcome window with a quick bullet point thing saying what it does
and the quick commands?".

- `UI\Welcome.lua`: five points, seven commands, and why the game's bag buttons are gone with a
  button that turns `hideGameBagBar` over. The wording is mine.
- By itself only when nothing was saved yet (`KeepbagDB.welcome = "due"`, Data.Load), 4 s after
  login, not in a fight, at each login until closed. Accounts from before never see it by
  itself. `/kb welcome` any time (the owner asked for the command too).
- wowstub: timers due at the same moment now run in the order asked for (table.sort shuffled
  them; one more waiting timer failed two old `/kb hitch test` checks).
- To see in the game: every line fits, the window's height, all looks.

**0.14.2 (2026-12-25): a lower rank's visit no longer shuts a tab's copy. Tested offline only
(`test_guild.lua`); dev copy installed; NOT on CurseForge.** The owner asked whether the
guild bank away from the vault could use the latest copy from any character in the guild. It
does since 0.10.0 (one copy per guild, the account's: `KeepbagDB.guildBanks`), told so; their
saved file showed one copy shared by five characters. The one flaw found while checking, and
the owner: "fix the rank limit".

- **The flaw**: the tab list in the copy is the last visitor's, `viewable` with it. A
  character whose rank may not view a tab wrote `viewable = false`; the tab's items stayed
  (they are only rewritten by a character that can see them), but away `Bags.GuildTabs` gave
  the tab as not viewable, so its button was greyed and its click did nothing, on every
  character.
- **The fix** (`Bags.GuildTabs`, the away branch only): a tab with items kept is viewable,
  whoever saw into it. A tab nobody saw into keeps the last visitor's word.
- **My choices, not the owner's words**: a character whose own rank can't view a tab sees its
  copy away from the vault (it is the account's copy, from their own other character). AT the
  vault nothing changed: such a tab is greyed and "you can't view this tab", as the game has it.
- **Cannot be seen in the owner's game yet**: their guild has one tab. To see it: two tabs, the
  second closed to a lower rank; open it on the higher character, visit the vault on the lower,
  then `/kb guild` anywhere: the second tab is lit and a click shows it.

**0.14.1 (2026-12-23): the gold clock's error when AFK is hidden. ON
CURSEFORGE the same day, after the owner tried it in the game ("the fix seems to work. it worked
as explained").** To try such a thing: any dungeon, raid or PvP match (no fight needed), or
`/run C_CVar.SetCVar("addonChatRestrictionsForced", "1")`, and "0" afterwards. KeepBug
caught it on 22 and 23 December: `Gold.lua:923` and `:938`, "boolean test on a secret boolean
value", every second. `UnitIsAFK` is `SecretInChatMessagingLockdown` (the client's
UnitDocumentation.lua). The clock's tick failed before it moved on, so all but the last minute
of a lockdown was lost from the session's time. All three readers now go through
`Gold.Paused()`; hidden counts as playing.

**0.14.0 (2026-12-23): a guild bank tab's name and icon. ON CURSEFORGE the same day, after the
owner saw it in the game ("works in game, send to curse"). `test_guild.lua`.** The owner:
"add guild bank tab customization please".

- **How**: a right click on a tab of the guild window's bar (`GuildTabClick`) shows that tab and
  opens the game's own picker, `GuildBankPopupFrame`, beside the window (`OpenTabEditor` /
  `CloseTabEditor` in `UI\Window.lua`). Borrowed, not copied: every icon, the filter, the
  name, and its Okay calls `SetGuildBankTabInfo` as the game's code. It is a child of
  `GuildBankFrame` (out of sight), so it goes under UIParent while open and back on closing.
- **Closed when another tab is shown**, or the window closes: its Okay writes to whatever
  `GetCurrentGuildBankTab()` is by then.
- **Who may**: `CanEditGuildBankTabInfo`; the tab's tooltip says "Right-click to change its name
  and icon" only then.
- The Classic clients' picker is an older one, filled by the click and not by its OnShow
  (`popup:Update()`): read in their source, never run.
- **Not said by the owner in so many words** (they said "works in game"): the picker's look and place beside the window, its icon
  type menu in front of it, and the game not blocking the Okay.

**0.13.3 is ON CURSEFORGE since 2026-12-17** (the owner: "push both to curse"; ninth file,
everything from 0.12.2; description and changelog say what the owner asked: current settings
and marks carry over once, every change after stays with the character). PUBLISHING.md "0.13.3"
has it. Next notes `release.py --notes --since 0.13.3`. Still unseen in the game when it went
up: 0.13.3's marks, a bank slot or guild tab bought.

**Skipping the banker's chat: weighed 2026-12-20, LEFT FOR NOW (owner: "if it is going to
break things let's leave it for now").** The ask: a toggle that goes straight to the personal
bank instead of the NPC chat. Not built. Why: on Forever the bank opens INSIDE an addon's
`C_GossipInfo.SelectOptionByIndex`, so the game's BankFrame OnShow runs as addon code and writes
`BankPanel.bankType` tainted; every right click on a bag item reads it (Mainline
`ContainerFrame.lua`: `UseContainerItem(..., BankFrame:GetActiveBankType())`), so hearthstones,
lures and recipes are blocked until a /reload. ForeverForge built this skip and switched it off
for exactly that (its `Core\Automations.lua`, `AU.BANK_SKIP = false`). Untried idea if it ever
comes back: after the visit, with BankFrame hidden, `BankFrame.BankPanel:Hide()` (no script
runs on a hidden frame) so `GetActiveBankType` returns nil without reading the field; other
leftovers (OpenAllBags run as addon code) unknown. Off by default, Shift to see the chat,
banker icon 132050, never the account line. Don't raise it again unprompted.

**Seen in the game, 2026-12-17 (the owner, after the upload): "the bank buys work"** (0.12.2:
a bank bag slot bought through the game's own button). The guild bank tab (0.12.3) is NOT
seen yet: the owner will buy one "in the next day or 2" and takes it to work meanwhile. It is
a different way in (the game's own `GuildBankFrame.BuyInfo.PurchaseButton` moved over the red
tab, no template), so the bank's success does not prove it; if it fails, look there first.

**0.13.3 (2026-12-17): the marks are each character's own too. Tested offline only
(`test_settings_own.lua`); dev copy installed.** The
owner, told that 0.13.2 left the marks with the account: "i want protected et al to be
character specific as well".

- **Where**: `KeepbagDB.marks["Name - Realm"]` = `{ protected, junk, notJunk, guildPins }`,
  and `ns.marks` points at it. Only `Data.lua` read the old tables, so only it changed.
- **"et al"** is my reading: protected, junk, the greys kept (`notJunk`), and the pins in
  guild bank tabs (the one other mark that was the account's; the bags' and the bank's pins
  were the character's already). The owner named only "protected"; if the guild bank pins
  were not meant, `guildPins` goes back into `ns.db` in `Data.Pins`.
- **Taking them over**: `KeepbagDB.protected / junk / notJunk / guildPins` stay as they were
  at the update, NEVER written again; a character that ran Keepbag before starts with a copy
  (so nothing marked is lost, whenever it next logs in). A character new to Keepbag starts
  with no marks (my choice: unlike a look, another character's junk marks could sell
  something this one wants).
- **Still the account's**: `openables` (what the game showed to be openable: a fact, not a
  choice), the banks' copies and the guild bank's copies (their whole point).
- **The cost, told to the owner before they chose**: gear sent to another character is not
  protected there until it is protected there.
- The Quest Junk part's keep list is Keepbag's protected mark, so it is per character too.
- **To see in the game**: /reload; protect an item on one character; on another the same
  item has no green corner. Saved: `KeepbagDB.marks` has a table per character logged in.

**0.13.2 (2026-12-17): every setting is each character's own. Tested offline only
(`test_settings_own.lua`, 36 checks); dev copy installed; not uploaded (CurseForge has
0.12.1).** The owner, minutes after 0.13.1 (below): "each and every setting should be character
specific", then "this should be the case with keepnet as well" (Keepnet has had it since its
1.0.0: checked in its code and its saved file, nothing to change there).

- **Where**: `KeepbagDB.characters["Name - Realm"]` (the key is `Bags.Me()`), and `ns.settings`
  points at it, so no other file changed: everything that read `ns.settings` reads the
  character's. In the ACCOUNT's file on purpose, not `KeepbagCharDB`: one character's settings
  can then be read from another, as the banks' copies are (a "copy the settings of ..." list
  is possible; not built, not asked for).
- **`KeepbagDB.settings`** stays, as what a character without settings of its own starts
  from. `Data.Leave` (on `PLAYER_LOGOUT`, new in `Core.lua`) writes a copy of the leaving
  character's settings there, so a new character looks like the one played last (my choice,
  not asked). A character from before the update that has not logged in yet gets the same, which
  is what the one shared table would have given it.
- **The gold window**: 0.13.1's `KeepbagCharDB.goldWindow` is taken into the character's
  settings and removed; `goldWindow` is back in `DEFAULTS`; a character new to Keepbag starts
  without the window whatever the last one had. 0.13.1's changes to `GoldWindow.lua`,
  `Options.lua` (the `own` argument) and its test file were taken back out.
- **Still the account's, on purpose**: the marks (`protected`, `junk`, `notJunk`: a mark is
  for a kind of item and "holds on every character"), `openables`, the banks' copies, guild
  bank pins. I told the owner so; they have not said the marks should be per character.
- **The parts**: the Junk Seller's settings are Keepbag's (`KeepbagAPI.Setting`), so they are
  per character too: "Sell junk when a vendor opens" must be ticked on each character that
  should sell.
- **The cost, told to the owner**: a look or a size changed on one character has to be
  changed on each of the others by hand.
- **To see in the game**: /reload; close the gold window on one character, log off; play
  another with it open; back on the first: no window. Change the look on one: the other
  keeps its own. Saved: `KeepbagDB.characters` has a table per character logged in since.

**0.13.1 (2026-12-17): whether the gold window shows is each character's own (SUPERSEDED the
same day by 0.13.2 above: every setting is). Tested offline
only (`test_gold_window_own.lua`, 22 checks); dev copy installed; not uploaded (CurseForge has
0.12.1).** The owner, of one character: "the gold tracking window is open
everytime when i log in. even though i close it everytime before logging off".

- **Cause, read from the saved files** (not a save that failed): `goldWindow` was in
  `KeepbagDB.settings`, the account's. The account file's `.bak` (written when that character
  logged off, 2026-12-16 15:38) had `goldWindow = false`; the file itself (another character,
  17:38, who keeps the window open) had `true`. The character logged off last decided for all.
- **Now** `KeepbagCharDB.goldWindow` (`ns.char.goldWindow`), beside the window's place and
  `goldCollapsed`, which were the character's already. Read and written by
  `UI\GoldWindow.lua` (`Close`, `Apply`, `Toggle`) and the tick box in Options (`Check` took
  an eighth argument, `own`: the setting is the character's).
- **Taking it over** (`Data.Load`): a character whose `KeepbagCharDB` was there already starts
  with what the account had, once; a character new to Keepbag starts without the window (my
  choice, not asked: nothing changes for anyone at the update, and "off by default" holds for
  new characters). `goldWindow` left `DEFAULTS`; the old value stays in `KeepbagDB.settings`,
  never written again, so characters not yet logged in can still take it over.
- **So on the owner's account**: every character opens it once more if the last one logged
  off before the update had it open; closing it then holds.
- **To see in the game**: /reload; on the character that should not have it, close it, log
  off; log in on the one that keeps it open, log off; back on the first: no window. In the
  saved files: `["goldWindow"] = false` in that character's `Keepbag.lua`.
- Other settings are still the account's on purpose (looks, sizes, junk rules). Nothing else
  was moved.

**0.13.0 (2026-12-15): Keepbag also loads on the Classic clients. Written against their
interface source and tested offline only; NOT run in any Classic game (none is installed; the
owner: "i will install the clients later"), and not uploaded (CurseForge has 0.12.1).** The
owner: "i want to push the three addons to forever and classic (all variants) soon. so
keepbag, keepnet, keepbug all should be ready for that".

- **The TOCs** (all three folders) name five games: `## Interface: 16001, 11509, 20506, 38002,
  50504` (Forever 1.60.1, Classic Era 1.15.9, The Burning Crusade Classic 2.5.6, Wrath / Titan
  Reforged 3.80.2, Mists of Pandaria Classic 5.5.4). `tools\release.py` reads them all, and an
  upload names only the versions in its `SEEN_IN_GAME` list (1.60.1) unless `--game-versions`
  says otherwise: nobody is offered the file for a game it was never seen in.
- **The bank** is the one thing that had to be written twice. `Bags.OLD_BANK` is true where
  the client has no bank tabs (`Enum.BagIndex.CharacterBankTab_1` missing, `GetNumBankSlots`
  there). Then: `Bags.BANK` is -1 (the bank's own slots); bank bag slot n is container
  `NUM_BAG_SLOTS + n` (as the clients' own `BankFrame.lua` counts, not as their `Enum.BagIndex`
  names them); Keepbag's "tab" 1 is the bank's own slots and tab n + 1 is bag slot n, so the
  rest of the code (`BankTabs`, `BankBought`, `BankTab`, the copies, the bag bar) stays as it
  was. New: `Bags.BankBag(tab)`, `BankBagInventorySlot`, `BankBagPickup`, `BankSlotCost`.
  `BankBagRange` is gone (the containers are no longer one run of numbers).
- **Buying a slot**: these clients' bank frame writes its Purchase button as a template
  (`BankFramePurchaseButton`, `virtual` in all three BankFrame.xml), whose click is the game's
  code and puts `CONFIRM_BUY_BANK_SLOT`. `BuyButton` makes one over the red slot, as it does
  with Forever's template. Should it not be makeable in a client, the click puts the question
  from Keepbag (and sets `BankFrame.nextSlotCost` only if the game's frame left it empty).
  Whether `PurchaseSlot` is protected there is not known to me; the first path does not care.
- **Right click at the bank**: the Classic item button's own click moves the item across
  whatever frame shows, so `Bags.UseAtBank` does nothing there (never twice), and Alt + right
  click (all of it) calls `UseContainerItem(bag, slot)` with no bank named.
- **Item buttons**: the Classic template has no methods (`UpdateCooldown` and the rest are
  functions of the game's own bag frames there). The cooldown is set by `OldCooldown` in
  `UI\Window.lua`; the tooltip of the bank's own slots is read by inventory slot
  (`BankButtonIDToInvSlotID`), as the game's bank does. Not carried over: the game's quest
  "!" on the button (Keepbag's own quest border still shows) and the new-item glow.
- **No clean up** in those clients (`C_Container.SortBags` and `SortBank` are Forever's): the
  button is hidden (`Window.CanSort`). **Keyring**: `HasKey()` where there is no
  `C_ActionBar.ShouldShowKeyring`; Mists has neither. **Events**: `Listen` takes a list of
  events only some clients have and tries them without a word.
- **Guild bank**: TBC, Wrath and Mists have the same functions and the same
  `GuildBankFrame.BuyInfo.PurchaseButton`, so nothing was changed; Classic Era has none of it
  and the window never opens there.
- **Known gaps on the Classic clients**: the gold tracking does not know an item is openable
  (`Gold.Openable` needs `C_TooltipInfo`), so what comes out of an opened box counts as plain
  loot; "hide the game's bag bar" does nothing (no `BagsBar`); the quest part's tooltip line
  is missing on Classic Era (no `TooltipDataProcessor`). The checker cannot see frame methods
  or atlas names, so a look or a picture may still fail there.
- **Tests**: `Stub.classic(kind)` at the foot of `tests\wowstub.lua` turns the stand-in into a
  Classic client (its item button's newer methods are `false`, so calling one is an error);
  `test_classic_bank.lua` (43 checks, Classic Era) and `test_classic_bank_tbc.lua`.
  `tools\check_clients.py`: 38 names differ between clients, each read and found behind a
  check.
- **To see in each Classic client, once installed** (Era first, it differs most): the addon
  loads with no error (KeepBug says so); B opens Keepbag's bags; items show with counts,
  borders and cooldowns; right click uses, sells at a vendor; at a banker Keepbag's bank
  shows the bank's own slots and the bag slots; right click moves an item across once; a bag
  goes into a bank bag slot and out; the red slot buys one (the question shows the price);
  away from the bank it shows as last seen; with a key the keyring shows (not Mists); on TBC
  and later the guild bank opens in Keepbag's window. Then add that game's version to
  `SEEN_IN_GAME`.

**0.12.4 (2026-12-15): every window sized with the right mouse button; the icon at 128 x 128.
Tested offline only, UNSEEN in the game; not uploaded (CurseForge has 0.12.1).** The owner: "i
want every window kn settings, keepbag, keepbag settings, keepbag guild bank. alllllll windows
to be scalable like any other window by just right click dragging the window".

- `W.Scalable(frame, spec)`, `W.ScaleInPlace(frame, size)` at the foot of `UI\Look.lua` (the
  same code in Keepnet's `UI\Widgets.lua` and KeepBug's `Look.lua`).
- **The gesture** (my reading of "scalable like any other window by just right click dragging
  the window", not confirmed by the owner): the RIGHT mouse button held on the window's own
  background and dragged. To the right or down is bigger, to the left or up smaller; 400 of
  travel (in the interface's measure) is one whole size, so a short drag is a fine change. The
  window's top left corner stays where it is. The size is rounded to whole percents. The left
  button still moves the window. Anything inside the window that takes the mouse itself (an
  item, a button, a list, a slider) keeps its own right click, so the places to hold are the
  title, the edges and the bare parts: the same places the window can be moved by.
- **Not in combat**: nothing starts, and a sizing under way ends, when combat begins.
- **If the button is let go somewhere the window never hears of**, the next look at the
  pointer (every frame, by one hidden frame shared by all windows) sees the button is up and
  ends it.
- **Which windows, and where the size is kept:** the bags (`scale`), the bank (`bankScale`),
  the guild bank (`guildScale`) and the gold window, whole or collapsed (`goldScale`), write
  the setting their slider in Options has, in the sliders' limits (0.6 to 1.6), through
  `Window.ApplyScale` and `GoldWindow.Apply` as before; "SETTINGS" is fired once, when the
  button is let go, so an open Options window shows the new figure. The options window has a
  new setting of its own, `optionsScale` (no slider).
- In the bags most of the window is cells, and a right click on a cell uses the item as
  always: the title, the foot, the edges and the gaps between the cells are where to hold.
  If that proves too little room in the game, a modifier (say Alt + right-drag anywhere, cells
  included) is the next step; not built, the owner hasn't asked.
- `tests\test_size_drag.lua` (22 checks).
- **To see in the game:** right-drag the bags by the title: bigger and smaller, corner fixed;
  the same at a banker, at the guild bank, on Options and on the gold window. Then right
  click an item: it is used, not sized. In combat nothing happens.
- **The icon** is drawn at 128 x 128 (was 64 x 64; all three addons' icons were) and the pouch
  fills its tile, with two folds under the band and a light on its shoulder
  (`tools\make_art.py`, `ICON_SIZE`, `ICON_GROW`). The owner, shown it beside the old one:
  "still too chunky can we up it again, try twice more, 4 times more and 6 times more as the
  after". 256, 512 and 768 were drawn and shown at real size with a model of how the game
  draws a picture smaller: they come out more jagged, not smoother (Keepnet's devlog, 1.2.38,
  has the finding). **The owner then picked the page's reference column** ("what was the
  reference set to. that looks the best"): that column was the large drawing averaged down to
  the exact dots of the screen, which no TGA of any size gives in the game. So the icon is now
  `Media\Icon.blp`: the game's own picture format, holding the icon at 128 dots and averaged
  smaller copies down to 1 (`write_blp` in `tools\make_art.py`, all drawn from one 512 dot
  master). The TOC and the minimap button name the picture without an ending, so nothing else
  changed; `Icon.tga` is gone. UNSEEN in the game, and two things are not known to me:**
  (1) that this client reads the file: the layout is copied from pictures of other installed
  addons (Questie's 32 dot marks are this kind) and the file's own bytes were read back and
  looked at, but Pillow cannot open this kind at all, so nothing but the game has opened it;
  a blank or green square in the addon list would mean
  it does not (then `write_tga` / `write_picture` are still in the script); (2) that the game
  draws from the smaller copies without being asked: if the icon is no smoother than before,
  our own minimap button can ask with `SetTexture(path, nil, nil, "TRILINEAR")`, while the
  addon list is the game's own drawing and stays as it is. The
  CurseForge logo (`media\logo.png`) is untouched.
- Also in this commit: `tools\check_clients.py` (the Classic clients check, the same file as
  Keepnet's and KeepBug's). **The Classic port of Keepbag is NOT done**: the TOC still names
  Forever only. What it needs is listed in the memory of that day's findings: the old slot
  bank (container -1 and bank bag slots, `PurchaseSlot`), the key ring, the sort buttons, the
  item buttons' old functions, and no guild bank on Classic Era.

**WHERE WORK STOPPED (2026-12-09, night). The owner: "not happening tonight. mark, document.
et al. will continue tomorrow."** The game holds the dev copy **0.10.15**; CurseForge has
**0.10.10** (uploaded that evening, approval not checked since). Nothing of 0.10.11 to
0.10.15 is uploaded: uploads wait for the owner's word. Everything is committed, tagged and
pushed. The entries below this one give each version's detail.
(2026-12-15: the dev copy is **0.12.3**: buying a bank bag slot fixed (0.12.2) and the guild bank's tab bought the same careful way (0.12.3), entries below; CurseForge has 0.12.1; both purchases are unseen in the game.)
(2026-12-13: the dev copy was **0.12.1**, the gold window opens upward, entry below; on CurseForge too since that day.)
(2026-12-12: the dev copy is **0.12.0**, the Quests line in the gold tracking, entry below; CurseForge has 0.12.0 too.)
(2026-12-11: the dev copy in the game is **0.11.3** now (the corner marks, their buttons, and the old pictures gone, entries below; before it 0.11.0 (Keepbag in three folders: the junk seller and Quest Junk are parts of their own, entry below; before it 0.10.22 (one layer per window, the game's own, below), Deposit and Withdraw buttons in
the guild bank window; its entry below says what to see in the game. CurseForge unchanged.)

Seen in the game by the owner:
- 0.10.11 the junk sort's button (bars with the coin): "that is better".
- 0.10.12 the two rows of buttons: "two rows look good".
- 0.10.12 the Forever look's bottom line: "text clears".

NOT yet seen in the game, in the order worth testing:
1. **Guild bank shade (0.10.15).** Bags open, visit the guild bank, walk away: the dark
   soulbound items should clear within a moment. Then read `lastVisitEnd` in the saved
   variables (KeepbagDB, written at /reload or logout): `hiddenBy` "game" with `seconds`
   says the game was only late; "keepbag" says the game never hid its frame. Write the
   answer here, then take the note out of UI\Takeover.lua (`Settle`).
2. **Junk selling (0.10.12 + 0.10.13).** The owner ticked all three options on 0.10.13 (sell
   when a vendor opens, 12 at a time, gear I can't use) and had not reached a vendor. To
   check: the item they marked as junk by hand sells (the one their old seller left behind);
   chat says what went; more than 12 stacks leaves the rest with a line saying so.
3. **"Gear I can't use is junk" (0.10.13).** The least proven part: it reads red text on the
   tooltip (`C_TooltipInfo.GetBagItem`), unchecked on this client. Right pieces only?
4. **"Gear I have outgrown is junk" (0.10.14).** Unticked. The three quarters and the
   exclusions are my numbers; the owner has not judged them.
5. **Other characters' banks (0.10.12).** Each character has to log in once before the list
   beside the Bank button shows it.
6. (Done 2026-12-12: the Quests line counted coins, a fixed reward and a chosen one in the
   game; the 0.12.0 entry below has the figures.)

Open with the owner:
- (Closed: the owner asked about being on 0.10.14, then: "forget about my calling out
  version numbers. it doesn't matter". The numbering stays as it is.)
- A page for the owner with this list: `D:\Profile\Desktop\Keepbag - tomorrow.html`.
- The owner is removing their old junk-selling addon themselves (addons go through the
  CurseForge app; I never install or remove other people's addons).

**0.12.3 (2026-12-15): the guild bank's tab is bought through the game's own button too. Dev
copy installed (/reload takes it, no new file). NOT on CurseForge (it has 0.12.1); offline
tests only: UNSEEN in the game, and the guild has too little gold to buy a tab yet.** The
owner, after 0.12.2: "do the same fix for guild bank as I assume that would have the same
issue, unless you can test it". It could not be tested (see 0.12.2 below: the signs are that
`BuyGuildBankTab` was never refused, but that is not proof), so it was done.
- The game has no template for addons here. Borrowed instead (UI/Window.lua, `LendGuildBuy` /
  `ReturnGuildBuy`): the game's own `GuildBankFrame.BuyInfo.PurchaseButton`
  (Blizzard_GuildBankUI.xml; its OnClick is the game's inline script, which puts
  CONFIRM_BUY_GUILDBANK_TAB). While the guild window shows the red tab, that button is
  re-parented onto the slot, the slot's size, alpha 0, enabled; hooks on its OnEnter/OnLeave
  hand the mouse to the slot's tooltip. It goes back (parent, points, size, alpha as saved)
  when no tab is for sale, the bag bar is switched off, or the window hides.
- Kept enabled while lent: the game greys it by the guild's money only when its own buying
  page shows (`UpdateTabBuyingInfo`, on `BuyInfo` OnShow), which never happens under the
  takeover. With too little money the question still comes and the game refuses after the Yes,
  as before.
- To see in the game (guild leader, at the vault): the red tab shows its tooltip; a click asks
  the game's question; with enough gold, Yes buys the tab and no error is saved. Then switch
  "take over the guild bank" off in Options > Banks, visit again, choose the game's buying tab:
  its Purchase button is where the game puts it. With too little gold now: click, Yes: the
  game's "not enough" line and no "protected function" error is already a pass.
- If the click does nothing in the game: the borrowed button may not take clicks at alpha 0
  on this client, or is hidden; `/fstack` over the slot shows what lies there.

**0.12.2 (2026-12-15): buying a bank bag slot works through the game's own button. Dev copy
installed (/reload takes it, no new file). NOT on CurseForge (it has 0.12.1); offline tests
only: the purchase itself is UNSEEN in the game.** The owner: "i just tried to buy an extra
bank slot using keepbag. and recieved an error ... we may have the same issue with the guild
bank, but that cannot be tested yet, not enough gold".
- The error (BugGrabber's saved file has the same one from 2026-12-14): `[ADDON_ACTION_FORBIDDEN]
  AddOn 'Keepbag' tried to call the protected function 'PurchaseBankTab()'`, from the Yes of
  the game's CONFIRM_BUY_BANK_TAB (Camelot/BankFrame.lua:14). `C_Bank.PurchaseBankTab` is
  restricted (BankDocumentation.lua: `HasRestrictions`, `AllowedWhenUntainted`), and the popup
  reads `dialog.which` and `dialog.data`, both written by whoever showed it: shown by Keepbag's
  click, the Yes ran as addon code. This is the "left open on purpose" point of 0.10.3.
- The fix (UI/Window.lua, `BuyButton`): the game's template for addons,
  `BankPanelPurchaseButtonScriptTemplate` (Mainline/BankFrameTemplates.xml, loaded on Forever),
  attribute `overrideBankType` = the character's bank. One lies unseen over each red slot
  while the bank is open (hidden when the copy is shown, or another character's bank), takes
  the click, and the game's own code puts the question. It hands the mouse to the slot's own
  tooltip. Keepbag's old click stays underneath for a client without the template.
  Never write to that button's OnClick.
- To see in the game: at the banker, click a red slot, Yes: the slot is bought, no error. If
  it still fails, read the new error first: the likely cause would then be the popup frame
  itself tainted by an earlier addon-put question.
- The guild bank, as far as it can be told without buying: `BuyGuildBankTab` is not in the
  generated documentation at all (no restriction listed), and the first guild tab was bought on
  2026-12-08 with the takeover on (so through Keepbag's red slot, the game's frame being out
  of sight) with no error saved. So it should not have this fault. A free check: as guild
  leader click the red tab and Yes with too little gold: the game's "not enough money" line
  means the call went through; a "protected function" error means it has the same fault. (The
  game has no addon template for that purchase: the way round is its own
  `GuildBankFrame.BuyInfo.PurchaseButton` laid over the slot, done in 0.12.3 above.)
- Tests: the stub has the game's template and refuses a purchase asked by addon code
  (`Stub.popupByGame`); test_bank.lua clicks the game's button, not the slot.

**0.12.1 (2026-12-13): the gold window opens upward. Dev copy installed (/reload takes it);
UPLOADED to CurseForge the same day ("push to curse"; PUBLISHING.md). SEEN WORKING in the game by the owner the same day: "I have tested it in game. it works well".** The owner: "can we change the way
the gold tracking window in keepbag expands and collapses? if possible I would like it to
expand upward, instead of downward as it does now". The whole window and the collapsed one
shared their top left corner (0.8.2), so the + grew it down. Now they share the BOTTOM left
corner (`goldPosition` = `{ "BOTTOMLEFT", "BOTTOMLEFT", left, bottom }`): the + grows it up
from the small one's foot, the - folds it down onto it. A save from before (`TOPLEFT`) is
turned into the foot once, on first placing, by the height of the window being placed, so
nothing jumps. The width still grows to the right. Near the top of the screen the game's
clamp keeps the whole window on screen (it is pushed down then). To see in the game: collapse,
expand, collapse: the bottom edge stays put; the window is where it was after the update.

**0.12.0 (2026-12-12): quests have a line of their own in the gold tracking. In the game as
the dev copy (installed that day; /reload takes it, no new file in the addon). On CurseForge
since that afternoon (the owner: "push to curse and update descriptions and features";
PUBLISHING.md has it). Offline tests (24 files, all pass); in the game the saved quest log
of 13:02 showed two hand-ins with `window` and `asked` true, so the events and the
`GetQuestReward` hook work on this client, but both gave 0 coins and 0 items (quests that
seem to pay experience only), so a counted coin or reward item is still unseen by me.**
**Seen in the game since (saved quest log of 14:50, the owner reloaded for it):** seven
hand-ins, every one with `window` and `asked` true. Four paid coins (1g 1s, 1g 18s 50c, 70s,
1g 1s) and `questMoney` was their sum to the copper; one gave a fixed reward item (`items`
1), one a choice of three (`choices` 3, `items` 1, `lines` 1: the chosen item counted once,
its chat line matched). No fallback was needed. The owner had thought one hand-in's coins
were missing, then: "i must be mistaken, it's ok". Not checked: the coins against what the
reward window showed (the log has only what `QUEST_TURNED_IN` carried).
The owner: "i want to add a separate line for tracking gold in keepbag, tracking quest
rewards gold value as well". My reading, not asked back: a **Quests** line beside Loot and
Gathering, with the coins a quest pays and its reward items at vendor / auction price, and
inside the Total (as Gathering is). If the owner meant it apart from the Total, that is
`out.vendor`/`out.auction` in `Gold.Summary`.
- How (Gold.lua, section "Quests"): the coins from `QUEST_TURNED_IN` (quest, experience,
  copper). The items from the quest window when it shows the rewards (`QUEST_COMPLETE`, again
  on `QUEST_ITEM_UPDATE`): `GetNumQuestRewards`/`GetNumQuestChoices`, `GetQuestItemLink`,
  `GetQuestItemInfo` (sixth value the item ID). The choice from a `hooksecurefunc` on
  `GetQuestReward` (the game's own window calls it, QuestFrame.lua, and so does anything
  that hands in for the player). They count at `QUEST_TURNED_IN`, so a refused hand-in
  counts nothing.
- Their chat lines ("You receive item") count nothing more for 5 s around the hand-in,
  before or after (`QuestLine`). Fallbacks when something wasn't seen: the choice unknown:
  the first choice whose line comes; no window: any line in the 5 s (never at a vendor).
- "Count items handed to you" no longer decides quest rewards: they always count, on the
  Quests line. It still decides other handed items and openings of things not looted.
- A quest paying while a loot window is open: the window's `paid` and what it is "owed"
  (0.10.5) leave the quest's coins out (`w.quest`).
- Saved with the character: `session.questMoney`, `entry.quest` on a session item, and
  **`KeepbagCharDB.questLog`**, the last 20 hand-ins: `{ at, quest, money, items, lines,
  window, asked, choices }`. `window` nil = the reward window was not seen; `asked` nil =
  `GetQuestReward` was not seen; `lines` = chat lines matched.
- The window is 16 px taller for the row (HEIGHT 188); the tooltip's heading is "Gold this
  session"; "Coins" includes quest coins.
- Checked against the Forever branch of the interface source: `QUEST_TURNED_IN`'s payload
  (QuestLogDocumentation.lua), and that Mainline's QuestFrame.lua / QuestInfo.lua (the ones
  this client loads) use the calls above as plain globals. NOT checked: none of the calls
  is in the generated documentation, so their existence on this client rests on the game's
  own window using them; each is guarded and the fallbacks take over if one is missing.
- **To see in the game** (after /reload): hand in a quest that pays coins: the Quests line
  goes up by exactly that. One with a reward to choose: the chosen item's vendor price is
  added once, with "Count items handed to you" off and on. Then read `questLog` in the saved
  variables after a /reload: `window = true` and, for a chosen reward, `asked = true`; if
  either is missing the fallback did the counting and this entry needs a line saying so.

**CurseForge has 0.12.0 since 2026-12-12** (file seven, the description's gold point and a
"New:" point for the quests; next upload: `release.py --notes --since 0.12.0`). Before it:
**0.11.3 since 2026-12-11** (the owner: "push to curse"; PUBLISHING.md has
the whole of it): the file, its changelog, the new description, Questie as an optional
dependency, and the gallery taken again (seven pictures with the corner marks, bank and
guild bank among them; the four old ones deleted). 0.11.3 read "Approved" that evening.
Next upload: `release.py --notes --since 0.11.3`.

**0.11.3 (2026-12-11): the old mark pictures are gone. On CurseForge since that evening;
offline tests only (23 files, all pass).** The owner, with 0.11.2 in the game, asked whether to keep the
pictures as a choice or drop them: "nah remove all old icons. i like it the way it is right
now". So the look of 0.11.2 is settled and nothing of it changed here.
- Gone: the game's coin icon, padlock and shield atlases as marks (0.7.5) and Keepbag's
  drawn stand-ins for them (`Media\Shield.tga`, `Pin.tga`, `Coin.tga`), the Quest Junk
  part's `Media\Leftover.tga` (its folder with it: the part has no pictures of its own),
  the setting `marks` (Migrate drops a saved one), `/kb marks`, `KeepbagAPI.CornerMarks()`,
  `W.CornerMarks()`, `MarkPicture`/`Tint`, the drawing of all four in `tools\make_art.py`,
  and tests\test_mark_fallback.lua (it tested the stand-ins).
- Kept: `KeepbagAPI.AddMark` still takes a picture's path with a place and size, and
  `AddButton` a `texture`, for a part that wants a picture of its own; Quest Junk uses the
  corner names. The addon's icon (the pouch with a shield) is not a mark and stays.
- The words followed: "the junk coin" in the options' tooltips, the Junk Seller's notes and
  the README is "the junk mark" now.
- To see in the game (/reload is enough): nothing should look different from 0.11.2; `/kb
  marks` now prints the help.
- Owed at the next upload, on top of the lists below: the site's description and
  media\curseforge-description.html speak of the coin, the shield and the padlock
  ("Junk gets a coin", "Junk (coin, after the shield)", the captions "pinned items
  (padlock), protected gear (shield)"), and every gallery picture shows the old marks: all
  of them are to be taken again (version numbers blurred).

**0.11.2 (2026-12-11): the buttons show the corner marks. NOT on CurseForge; offline tests
only (24 files, all pass).** The owner, with 0.11.1 in the game: "new marks are pretty
visible, bags open in game. go ahead and make buttons follow if you agree". I agreed: a
button should show the mark it puts on.
- Seen by me in the game (a capture of the game's window alone, deleted after): the corners
  on protected and pinned items, their cuts (chevron, round hole) plain to see on a 4K
  screen; the Quest Junk part's button in the first row; a "Sold 1 junk stack" line from the
  Junk Seller part in chat. So 0.11.0's parts load and the seller sells. Not seen: a junk
  or quest corner on an item, a delete.
- `DressGlyph` (UI\Window.lua): the Pin, Protect and Junk buttons and the junk sort's small
  picture are the corner marks, turned and coloured as on items, at the sizes the pictures
  had (16, and 11 on the junk sort). A part's button may name a mark (`mark = "quest"`);
  Quest Junk's does. All follow `/kb marks` at once and the look's accent (Repaint).
- The owner's earlier choice "the icon we use for junk" inside the junk sort's bars
  (0.10.11) holds: that icon is the orange corner now.
- To see in the game (/reload is enough, no new files): the five buttons; whether the small
  corner on the junk sort's bars reads at 11 pixels.
- (The pictures were dropped altogether in 0.11.3, above.)

**0.11.1 (2026-12-11): the corner marks. NOT on CurseForge; not seen in the game: offline
tests only (24 files, all pass).** The owner chose from four pages of drawings (the whole
path is in "Marks to be redesigned" below): "u3 i think. lets test that ingame".
- The marks on items are an L in a corner of the cell with a wedge in its angle, 16 of the
  cell's 37 across: junk orange top left, protected green top right, pinned in the look's
  accent bottom left, quest leftover yellow top left (dotted L, no wedge: to check). What
  tells them apart besides colour and corner is a cut in the wedge: none, a chevron, a round
  hole, a bar and a dot.
- `W.CORNERS`, `W.DressCorner`, `W.CornerMarks()` in UI\Look.lua; `DressMark` in
  UI\Window.lua dresses a cover's or ghost's mark in either style. Five pictures,
  `Media\Corner*.tga`, drawn for the top left by `tools\make_art.py` (`corner(kind)`) and
  turned over with SetTexCoord for the other corners.
- The setting `marks` ("corners", the default now; "pictures" = the coin, shield and padlock
  the owner picked in 0.7.5). `/kb marks` changes between them on the spot, so the two can
  be compared in the game. No tick box in the options yet: decide after the owner has seen
  them (keep both, or drop the pictures).
- A part's mark may name a corner mark ("quest", "check") in place of a picture's path;
  Quest Junk does while the corners are chosen (`KeepbagAPI.CornerMarks()`).
- Mine, not the owner's: the cuts are a little bigger than on the page (they were two
  pixels at real size there), and the quest mark's dot was moved clear of the wedge's edge.
- (The buttons followed in 0.11.2, above.)
- To see in the game (full restart: new picture files): the corners on junk, a protected
  item, a pinned item; whether the cuts can be told apart at the owner's cell size; the
  green corner beside a green item border; `/kb marks` there and back.

**0.11.0 (2026-12-11): Keepbag has parts. The junk seller moved out into one; Quest Junk is
new. NOT on CurseForge; not seen in the game: offline tests only (23 files, all pass).**
The owner, on the quest-junk feature: "build it as an entire sub section of the bag addon,
separate and below the main keepbag addon. so it can fully be disabled instead of only
relying on the settings", "in the way SilverDragon has the history and map overlays as sub
sections"; then, mid-build: "I want the junk seller to also be a sub".
- The repo holds three addon folders now: `Keepbag`, `Keepbag_JunkSeller`,
  `Keepbag_QuestJunk`. A part's TOC has `## Dependencies: Keepbag`, `## Group: Keepbag`,
  Keepbag's Version and Interface (run_tests.py and release.py refuse otherwise). The three
  lists of parts are in `tests\run_tests.py`, `tools\release.py` and `tools\install.ps1`:
  a new part goes into all three.
- My rule for what becomes a part (the owner has not confirmed it as a rule): what takes
  items out of the bags for good. The junk MARK, the junk rules and the junk sort stay in
  Keepbag; only selling moved. Say so if the owner meant the whole of junk.
- `Keepbag\Plugins.lua`: the one global `KeepbagAPI` the parts build on (its head lists
  every call). Marks, a button in the bag window's first row, a `/kb` command, a tick box
  under Options > General > Junk, and reads. A part's function that fails is said once in
  chat and ignored (`Plugins.Call`). `ns.Fire("PLUGIN")` redraws the windows.
- Junk Seller: `Sell.lua` moved (git mv) and now uses only KeepbagAPI. Its settings
  (`sellJunk`, `sellLimit`) stay in KeepbagDB under their old names, so nobody's choice is
  lost. With the part off: no tick boxes, nothing sells, `/kb selljunk` says which part to
  tick. A folder new to a player's AddOns comes enabled unless they disabled it, so an
  update should keep selling for those who had it on: NOT verified in the game.
- Quest Junk: `Quests.lua` (Questie's data and the quest log), `Judge.lua` (verdicts, the
  bag scan, the delete), `Core.lua` (events, mark, tooltip line, button). From Questbin,
  changed:
  - Questie is read through `GetLibQuestieDB(6, name)`, not the `ItemDB`/`QuestDB` globals.
  - The quests of an item come from a list made of EVERY quest once (objectives' items, the
    item a spell objective is cast with, requiredSourceItems, sourceItemId, startedBy), plus
    Questie's relatedQuests/startQuest. Questbin only had relatedQuests, which few items
    carry, so most items were "no quest data". The list is made 4 s after entering the
    world, 3 ms a frame; until it is ready nothing is a leftover.
  - A quest for another race or class, or shut out by a quest already done (exclusiveTo),
    no longer holds an item back, as long as at least one of its quests is done.
  - "Can be done again": the game's answer OR Questie's flags (specialFlags 1, questFlags
    daily 4096 / weekly 32768).
  - The keep list is Keepbag's shield; no list of its own. Saved: only the delete log
    (`KeepbagQuestJunkDB.log`, 200 entries).
  - No tooltip scan for "Quest Item" (Questbin did one per bag slot): only item class 12 or
    the bag's own quest flag count. Fewer items considered, never more.
  - It reads the bags itself (two calls a slot), half a second after a bag or quest-log
    change, and redraws only when what is marked changed.
  - No key binding and no "delete a grey-marked one by hand" yet: delete those from the
    bags as usual.
- To see in the game (full restart first: two new folders):
  1. AddOns list: "Keepbag: Junk Seller" and "Keepbag: Quest Junk" under Keepbag, ticked.
  2. Options > General > Junk: the two rules, then the seller's two tick boxes, with the
     owner's earlier ticks still on. A vendor still sells the junk.
  3. The struck-through exclamation mark in the bag window's first row. Its tooltip: a
     count, or "Reading Questie's quests" for the first seconds. If it says "Not working",
     write the reason here.
  4. Marks on quest items: are the gold ones really leftovers? Right click the button for
     the list with reasons BEFORE the first left click.
  5. One left click deletes one stack and chat names it. The game may refuse an addon's
     delete from this kind of button: chat says "refused" then, and nothing is lost.
  6. Untick each part, /reload: its button, options and marks are gone.
- Not checked on this client: whether QuestieDB's view has `Quest.GetAllIds` under
  contract 6 (if not, the button says "gave no list of quests"); the cost of the first walk
  through every quest; `TooltipDataProcessor` giving `data.id` for bag items.
- Owed at the next upload, besides the list above: the description needs a "Parts"
  paragraph and the Quest Junk feature; Questie as an optional dependency of the project
  (`OPTIONAL` in release.py holds only auctionator).

**Marks to be redesigned (2026-12-11).** The owner: "we need to rethink and redesign the tags
for pin, protected, junk and now quest items ... a few ideas that are more clean and
succinct". Ideas shown on a page (`D:/Profile/Desktop/Keepbag - mark ideas.html`: A one
family of glyphs, B folded corners, C pips, D treat the item; my pick B with junk greyed as
in D). The owner on that first round: "too cartoony i think" (flat bright shapes, black
outlines, as I read it). The page now holds a second, quiet round on real item pictures: E
hairline corners, F a light in the corner, G fine line signs in one parchment colour, H the
item shows it (junk and leftovers dimmed and greyed, one-pixel lines; my pick). The owner:
"I like the concept of E, but it is not visible enough". So the marks will be an L in a
corner of the cell (protected top right, pinned bottom left, junk or quest top left). The
page now shows E in four stronger forms, full colours, junk orange and leftover yellow: E1
bolder, E2 bolder with a glow behind (my pick), E3 filled corner, E4 long arms. The owner:
"e3 looks good, can we make them more unique?" E3 it is (an L with the angle filled in). I
read "more unique" as "easier to tell one mark from another" and said so; the page now
shows three ways: U1 each its own fill (junk wedge, protected clipped square, pinned
quarter disc, leftover two stripes; my pick), U2 each its own line (double line, studs,
gap and dot), U3 each its own cut-out in one bigger wedge. The owner: "u3 i think. lets
test that ingame". Built as 0.11.1 (above). I had warned that U3's cuts are the faintest of
the three at real size; if they don't read in the game, U1's fills are the fallback. Junk needs a colour of its own there: coin gold and
quest yellow are too close to tell apart. The Quest Junk mark (top
centre, struck-through exclamation mark) is a stand-in until then.

**Upload waits (2026-12-11).** The owner, after 0.10.22: "that's good, let us leave
publishing to curse until a bit later, when more people are on". My reading: the layering
suits them as seen in the game (they did not say which of the checks they ran); nothing goes
to CurseForge until they say so. CurseForge still has 0.10.10; 0.10.11 to 0.10.22 wait.

**0.10.22 (2026-12-11): the windows are in the game's own layer. NOT on CurseForge; not
seen in the game: offline tests only.** The owner, asked whether the bags should stay in
HIGH or move to the game's layer: "I like how the game does it, so which ever window has
'focus' comes to the front".
- `W.WINDOW_STRATA = "MEDIUM"` (UI\Look.lua), used by the bags, bank and guild bank (were
  HIGH), the options (were DIALOG) and the gold windows (were MEDIUM already). With
  0.10.21's toplevel, a click on any of them or on a game window puts that one in front.
  The options going to MEDIUM is my reading of "whichever window": they can now be behind
  the bags after a click on the bags, as a game window would be.
- **What follows from it, told to the owner**: another addon's window in a higher strata
  (the Mastercraft panel is in HIGH, or it could not have mixed with the bags before) is
  now always in front of Keepbag's, whole; no click on the bags brings them over it. That
  is the other addon's choice of layer, not something Keepbag can settle.
- To see in the game: the bags and the game's character or profession window, click each
  in turn, each comes wholly to the front; the same with the bank; the options behind the
  bags after a click on the bags and in front again after a click on them.

**0.10.21 (2026-12-11): every window is one layer. NOT on CurseForge; not seen in the game:
offline tests only.** The owner: "i think the layer the window and slots and buttons are
drawn aren't all the same, it clashes with other windows, can we lay everything on the same
layer when drawn? ... both bags and bank", and pointed at the bags dragged over another
addon's panel (Mastercraft's tailoring guide). A capture of the game window showed it: the
other panel's background and text over Keepbag's background, Keepbag's title, buttons and
slots over the other panel's text.
- *Cause.* Both windows are in strata HIGH. In one strata the game orders frames by frame
  level alone, not window by window: Keepbag's window sat at a low level with its children
  above it (slots at grid + 5, covers + 10, the sizing corner + 20), and the other addon's
  panel had levels in between. Nothing ever lifted Keepbag's window as a whole.
- *How the game's own bags do it.* `ContainerFrameCombinedBags` is `toplevel="true"`
  (Mainline\ContainerFrame.xml, forever branch): a click anywhere in a toplevel frame lifts
  it and all its children above the rest of its strata.
- *0.10.21.* `W.Toplevel(frame)` (SetToplevel) on every window: bags, bank, guild bank
  (Window.lua, Create), options, both gold windows. `W.ToFront(frame)` (Raise) when the
  bags, bank, guild bank or options are shown, so the one opened last is in front, whole.
  Not in combat (the levels of a window holding the game's item buttons are left alone
  then; a click still lifts it, the game's own doing).
- Not changed in this version: the strata (HIGH for the bag, bank and guild windows, so
  always over the game's own panels in MEDIUM). Put to the owner; changed in 0.10.22.
- **To see in the game**: the bags over that other panel are wholly in front after opening
  or a click on them; a click on the other panel puts it wholly in front if that addon made
  it toplevel, and leaves it wholly behind if not; same for the bank. Then in combat: the
  bags still open, no "action blocked" message.
- Tests: test_layers.lua (15); the stub has SetToplevel, IsToplevel, Raise.

**0.10.20 (2026-12-11): the money buttons' arrows are white again. NOT on CurseForge; not
seen in the game: offline tests only.** The owner, shown gold/red, green/red and no colour
side by side on a page: "nah keep the white, it is cleaner". `MONEY_TINT` is gone; a
Withdraw that can take nothing is only dimmed (0.45). **Settled: don't colour them.** The
money buttons as they stand: two framed buttons left of the guild's money, white arrows
(up Deposit, down Withdraw), the shaft trailing away in three thinner lines of one width,
one-word tooltips. Still to see in the game: 0.10.18's list (they clear the grid and the
edge, the status line is not cut short) and money really going in and out.

**0.10.19 (2026-12-11): the money buttons' arrows are coloured. NOT on CurseForge; not seen
in the game: offline tests only.** The owner, shown both arrows on a page: "I like A the
most" (the lines thinner, the same width: settled, the narrower variant is out of
make_art.py), then "maybe we should colour them as well. what do you think of yellow/gold
for in, and maybe um red? for out?"
- `MONEY_TINT` in UI\Window.lua: Deposit the game's gold (1, 0.82, 0), Withdraw a soft red
  (1, 0.38, 0.32), a Withdraw that can take nothing grey (0.6) and dimmed as before. The
  picture is white with a black outline, so the colour is only a tint: no new file.
- What I told the owner: gold for in is right (it is the money's own colour, beside the
  money). Red for out works as "money leaving", with two cautions: in the game full red says
  "you can't", and in this addon red already marks a tab not bought; hence the softer red,
  and grey rather than a dim red when nothing can be taken. Green in / red out and no colour
  were shown beside it on a page; the owner chose no colour (0.10.20).
- Tests: test_guild.lua (89 checks).

**0.10.18 (2026-12-11): the guild bank's Deposit and Withdraw are framed buttons left of
the money, the arrow redrawn. NOT on CurseForge; not seen in the game: offline tests only.**
The owner, on 0.10.17's bare arrows under the money: "i don't think that is a clear enough
indication, also i want the shaft to be a couple of lines spaced, thining. so from the arrow
head a piece of the shaft, then a thin piece, a space and a thinner space, and a space and a
thinner even still line. maybe place them next to the gold (to the left) and make them look
like buttons as well".
- Two `W.Button`s, 24 x 20, left of the guild window's money: Deposit, Withdraw, the money.
  The arrow (16, `MONEY_ARROW`) is `button.glyph`; Withdraw's is turned over. The line in
  the middle (the tab's status) ends at the Deposit button at the vault and at the money
  away from it (`Window.MoneyButtons` anchors it each time). 0.10.17's raise of the guild
  window's bottom line is gone: the line is where the bank's is again.
- `Media\MoneyArrow.tga` redrawn (`money_arrow` in tools\make_art.py): the head with a piece
  of shaft, then three lines with a space before each, 3, 2 and 1.3 squares thick of 32, all
  as wide as the shaft. **My reading of "thinning": thinner, not narrower.** The other
  reading (`money_arrow(taper=True)`, narrower too) was shown to the owner beside it on a
  page; no answer when this was written. The black outline fills the spaces between.
- The file is not new any more, but whether the game shows a changed picture after /reload
  alone is not known: a full restart is the safe way.
- To see in the game: the buttons clear the grid above and the window's edge below in every
  look; the status line is not cut short by them on a narrow guild window.

**0.10.17 (2026-12-11): the guild bank's Deposit and Withdraw are arrows under the money.
NOT on CurseForge; not seen in the game: offline tests only.** The owner, on 0.10.16's word
buttons beside the cog: "place the buttons below the gold counter, make them upward for
deposit, downward for withdraw, hovering tool tip over each says withdraw/deposit", then
"up and down arrows i mean".
- Two `W.IconButton`s under the guild window's money, right ends in line: Deposit (up) left,
  Withdraw (down) right, 14 units (`MONEY_ARROW`). Tooltips are the one word; a dimmed
  Withdraw adds why under it. The word buttons beside the cog are gone.
- `Media\MoneyArrow.tga` (tools\make_art.py, `money_arrow`): an arrow with a shaft, drawn
  pointing up, turned over for Withdraw. Not the fold chevron, which already means "fold"
  (my choice). **A new file: the game sees it only after a full restart, not /reload.**
- Room for them: the guild window's bottom line (free count, status, money) sits 4 units
  higher than the bank's (`GUILD_RAISE`), and the money's own click area ends just under it.
- To see in the game, beside 0.10.16's list: the arrows clear the window's bottom edge and
  the sizing corner in every look (the Forever look lifts the line a further 8).
- Tests: test_guild.lua (85 checks).

**0.10.16 (2026-12-11): Deposit and Withdraw buttons in the guild bank window. NOT on
CurseForge; not seen in the game: offline tests only.** The owner, at the guild bank on
0.10.15: "i do not see the withdraw gold button". A capture of the game window showed why:
there was none. Since 0.10.0 the guild's money was only a line at the bottom right, with a
left click to deposit and a right click to withdraw, told by that line's tooltip alone.
- `Window.depositButton` / `Window.withdrawButton` (UI\Window.lua, guild window only): two
  word buttons left of the cog. `Window.MoneyButtons` (from Footer) shows them at the guild
  bank and hides them on the copy seen elsewhere. `Window.AskGuildMoney` asks the game's own
  question as its two buttons do (the other question goes; a second click takes it away).
- `Window.CanWithdraw` follows the game's Withdraw button (Blizzard_GuildBankUI, Update and
  UpdateWithdrawMoney): the rank allows it, the bank holds money, today's allowance is not
  nothing. If not, the button is dimmed (0.45), does nothing, and its tooltip says which.
  The right click on the money goes by the same rule now (it only asked the rank before).
- The clicks on the money line stay. Words, not pictures, on purpose: my choice, since the
  owner looked for a button and no picture says "withdraw" (the header's other buttons are
  pictures; the owner may want these to match).
- **To see in the game**: both buttons at the vault, the game's own money question from
  each, money really going in and out (never confirmed in the game by either way, the right
  click included), no buttons when the guild bank is opened away from the vault.
- Tests: test_guild.lua, 22 more.

**0.10.15 (2026-12-09): the guild bank's shade on the bags, again. NOT on CurseForge; not
seen in the game: offline tests only.** The owner, on 0.10.14: "just had gbank open,
soulbound was faded out. walked away from bank, left bags open. soulbound is still faded".
So 0.10.7's fix (never confirmed in the game) does not hold.
- *What the game does (Forever branch, read again).* The shade is
  `ItemButtonUtil.GetItemContext()`: GuildBankDepositing for as long as
  `GuildBankFrame:IsShown()`. The game hides that frame itself when the visit ends
  (PLAYER_INTERACTION_MANAGER_FRAME_HIDE -> HideGuildBankFrame -> HideUIPanel), and every
  path through the panel manager does hide it. The buttons ask only when told.
- *What 0.10.7 took for granted.* One redraw of the bags a frame after GUILDBANKFRAME_CLOSED,
  on the belief that the game's frame is hidden by then. If it is hidden later (or not at
  all), that one redraw sees the guild bank as still open and nothing asks again.
  **Which of the two happens in the game is not known**: I could not see it from here.
- *0.10.15.* `Settle` in UI\Takeover.lua watches the game's frame after a guild bank visit
  (every 0.1 s, up to 2 s). When it is hidden, CONTEXT goes out and every bag button shown
  asks the game for its shade again (Window.lua; also sent from the HideUIPanel hook). If
  the game never hides it, Keepbag does (HideUIPanel out of combat, else Hide).
  **`KeepbagDB.lastVisitEnd`** = { frame, hiddenBy = "game" or "keepbag", looks, seconds, at }
  says what happened at the last visit's end: READ IT in the saved variables after the
  owner's next guild bank visit to learn the cause, then take the note out again.
- Tests: test_context_shade.lua, 12 more (the frame hidden late; never hidden; a new visit
  begun meanwhile). The stub has `Stub.guildHideDelay` and `Stub.guildNeverHides`.

**OWED once the owner has seen junk selling work (2026-12-09): the description gets junk
selling, and says clearly to turn off every other junk seller.** The owner: "if this works
as intended, the description should clearly mention, disabling/removing all other junk
selling features/addons". Why it matters, to say in a line: another seller knows nothing of
what Keepbag holds back (kept greys, quest items, refundable items, equipment sets, the 12
at a time), so it would sell them anyway. Wording agreed in draft, for
media\curseforge-description.html and the site:
- in the "New:" list: "**Sells your junk, carefully.** Switch it on in Options > General >
  Junk and everything with the junk coin is sold when you open a vendor: 12 stacks at a
  time, so it all fits on the Buyback tab, cheapest first. Quest items, items you can still
  hand back and items in an equipment set are never sold. Two more switches there give the
  coin to soulbound gear you can't use and to gear you have outgrown."
- in "Good to know", first: "**Use one junk seller.** If you switch Keepbag's junk selling
  on, turn off every other one: junk-selling addons, and the "sell junk" option of any
  other addon. They don't know what Keepbag keeps back, and would sell it anyway."
- also then: the slash list gets /kb selljunk; the 0.10.12 changelog line "one of the two is
  enough" should say the same as above before it goes to the site.

**0.10.14 (2026-12-09): a second junk rule, "Gear I have outgrown is junk". NOT on
CurseForge; not seen in the game: offline tests only.** The owner, with the three options of
0.10.13 ticked and about to test: "the coin icon might be usefull on soulbound gear that is
too low for you as well". My reading: gear far below what the character wears (outgrown),
the survey's fourth rule. Built off by default; the numbers are mine, not the owner's:
- `JunkRules.Outgrown`, setting `junkOutgrown`: soulbound weapon or armour whose item level
  (`C_Item.GetDetailedItemLevelInfo`, else GetItemInfo's) is under `OUTGROWN` = 0.75 of the
  worn item's in the same slot. Two slots (rings, one-hand weapons): the lower of the worn
  two, and both ring slots must be filled. Ranged: the ranged slot, or the main hand on a
  client without one. Never: trinkets, tabards, shirts, fishing poles (the owner fishes),
  items with a "Use:" line, slots with nothing worn. What is worn is read once and again on
  PLAYER_EQUIPMENT_CHANGED.
- **Known weakness, told to the owner**: gear kept for a purpose at a low level (resistance
  pieces, a second role's set bought long ago) is caught. The ways out are the Junk button,
  Protect, or an equipment set (never sold). A slider for the three quarters was left out
  until the owner has seen whether the number suits.
- The options window is 466 tall. Tests: test_junk_rules.lua (65).

**0.10.13 (2026-12-09): the seller's safety nets and the first junk rule. NOT on CurseForge
(the site has 0.10.10); not seen in the game: offline tests only. Junk selling as a whole
(0.10.12 and this) is still unconfirmed in the game.** The owner asked for "research on how
other addons mark all junk"; a survey of 13 addons and the game's own button came back
(rules ranked: priced greys; include/exclude lists; soulbound gear the class can't use;
soulbound gear far under the equipped level; known toys/mounts/recipes; old consumables;
whole quality tiers; under a price; learning from sales, Scrap only). I recommended the
safety nets first, then the "can't use" rule, and no learning; the owner: "those all sound
good. go ahead".
- `Sell.lua`: never sells a quest item, a refundable item
  (`C_Container.GetContainerItemPurchaseInfo`, `refundSeconds`) or one in an equipment set
  (`C_Container.GetContainerItemEquipmentSetInfo`), junk coin or not; chat says how many
  were kept on `/kb selljunk`, nothing on the automatic sale. Setting `sellLimit` (on by
  default): the 12 cheapest stacks a sale, and chat says how many are left. A sale is a list
  of slots fixed at its start; each look checks the slot still holds the same item, as many,
  still junk. Both game calls are guarded: where a client lacks one, that check is skipped.
- `JunkRules.lua`, setting `junkUnusable` (off by default): soulbound weapons and armour
  whose tooltip has the type at the right in red, or a red "Classes:" line
  (`C_TooltipInfo.GetBagItem`; a hidden tooltip of Keepbag's own where the client has no
  tooltip data). A red level line does not count. Read once per item link, read again on
  level up and on skill or spell changes. `Data.IsJunk` and `Data.ToggleJunk` take a fourth
  argument, `auto`, so the Junk button keeps such an item like a grey (`notJunk`).
  **Unproven on the real client**: that this client has `C_TooltipInfo.GetBagItem` with
  `leftColor` / `rightColor` on its lines, and that a weapon skill not yet trained shows red
  the same way. The owner has to look at a character with soulbound gear it can't use.
- Not built (ideas from the survey, for later if asked): gear far under the equipped item
  level, known recipes and toys, a "why is this junk" tooltip line, a sell button in the window.
- The options window is 44 taller (444) for the two new tick boxes under Junk.
- Tests: test_junk_rules.lua (45); the stub has tooltip data, refund and equipment-set info.

**0.10.12 (2026-12-09): junk selling, other characters' banks, two rows of buttons, the
Forever look's bottom line. NOT on CurseForge (the site has 0.10.10); not seen in the game:
offline tests only.** Four asks of the owner in one sitting:
- "I am removing junk seller forever. i want us to incorporate junk selling into the addon":
  `Sell.lua`. Sells what wears Keepbag's junk coin and has a price (Data.IsJunk: greys that
  sell + marked, less kept greys, never protected) with the game's right click at a vendor
  (`C_Container.UseContainerItem`, the call the owner's old seller used on this client).
  Setting `sellJunk` (Options > General > Junk), **off by default** (my choice: an update
  must not start selling for players who never asked; the owner has to tick it once), and
  `/kb selljunk`. It looks again every 0.3 s, sells what is free, and stops when nothing is
  left, the vendor closes, or 8 looks pass with nothing sold. No "sell" button in the window
  yet, and no limit to 12 stacks (the buyback list's length): both are open questions for
  the owner, not decisions.
- "can we add to the bank button the option to view other characters' bank as well?": the
  bank's copy is the account's now, `KeepbagDB.banks["Name - Realm"]` (was
  `KeepbagCharDB.bank`; it moves over when that character logs in: `OwnCopy` in Bags.lua,
  so **each character has to log in once before the others see its bank**). `Bags.ViewBank(key)`
  sets a session-only `viewing`; `Bags.BankCopy()` is the copy shown and `Bags.BankLive()`
  (at a banker and one's own) replaces `AtBank()` wherever the window chose live or copy.
  Another character's bank is read-only, has no pins (`PinScope` -> "none") and can't be
  sorted; a banker opening shows one's own again. `SaveBank` sets `viewing` aside while it
  reads, so looking at another's bank at a banker never spoils one's own copy. The picker is
  a drop-down beside the Bank button (`Window.whoseBank`), not a right-click menu: the look
  has no menu widget, and a list says it exists. `/kb forgetbank NAME` for deleted characters.
- "our button row is too long, maybe we should make it two rows": `TOP` is 26 taller in the
  bags' window (`ROW`), Bank / whose bank / Guild bank start at `-36 - ROW`. The bank's and
  guild bank's windows keep one row.
- "when using the forever theme, the bottom line below the gold line, overlaps the bottom
  edge of the window": `W.ChromeBottom(window)` (8 for the game's window, else 0) lifts the
  footer and the money and is added to the window's height. The 8 was a guess from a
  picture of the other look; the owner looked the same day: "text clears".
- Seen in the game by the owner on 2026-12-09: the two rows ("two rows look good") and the
  Forever bottom line. Not yet: junk selling ("can't test junk yet"), other characters' banks.
- The description file (media\curseforge-description.html) is AHEAD of the site since
  2026-12-09: a "New:" list between the main features and "And the rest" holds the junk sort
  and the other characters' banks (the owner: "the other character bank view should be
  prominent under new features, alongside the sorting of junk"), plus the two rows, "bars
  with the junk coin", the list of whose bank, /kb forgetbank. **Junk selling is NOT in it
  yet** (the owner: "Junk selling we will still check"): add it once they have seen it work.
  OWED at the next upload: put this file on the site; changelog from 0.10.10 on.
- Tests: test_sell.lua (27), test_other_banks.lua (53); test_bank.lua reads the copy through
  `Bags.BankCopy()`; the stub has `UnitName` (`Stub.playerName`).

**0.10.11 (2026-12-09): the junk sort's button is the bars WITH the junk coin. NOT on
CurseForge (the site has 0.10.10, waiting for approval when this was written); not seen in
the game: offline tests only.** The owner, on seeing 0.10.10: "the icon for the sort junk
has completely replaced the sort junk icon. i think the one cannot be scaled. go back to
what it was before. unless you can scale the coin icon that is there now".
- I had read "change the icon on the sort junk button, to the icon we use for junk" as "the
  whole picture becomes the coin". They meant the coin INSIDE the picture: the drawn coin of
  0.10.9 swapped for the game's junk coin. Lesson: an ask about a picture made of parts can
  mean one part; I had even noted that the literal reading made two buttons look alike, which
  was the sign to ask which was meant before uploading.
- A game picture scales to any size: the button now has two textures, the bars
  (Media\SortJunk.tga, drawn again, bars only, the lower two cut short) and over the lower
  right the junk mark's own picture (`MarkPicture(coin, "junk")`) at 11 px, one sublevel
  above. The bars sit 2 px left and 1 px up of centre to make room.
- OWED at the next upload: the site's description and media\curseforge-description.html say
  "Sort junk (coin, right of Sort)" and "Junk (coin, after the shield)", written for 0.10.10;
  for 0.10.11 the first should read "bars with the junk coin". The upload waits for the
  owner's word, after they have looked at the button in the game.
- Tests: test_junk_sort.lua checks the bars, the coin on them, its size, and that the
  picture is not the Junk button's (42 checks).

**0.10.10 (2026-12-09): the junk sort's button shows the junk coin. ON CurseForge since the
same evening (PUBLISHING.md, "0.10.10"), on the owner's "fix, update, write new stuff and
push"; whether they had looked at it in the game first was not said.** The owner: "this is all
now production. i want to change one thing before we add media to curse, change the icon on
the sort junk button, to the icon we use for junk".
- The button's picture is the junk mark's own (`Glyph(junkSort, nil, "junk")`: the game's
  coin item icon, as on junk items and on the Junk button). Media\SortJunk.tga and its
  drawing in tools\make_art.py are gone.
- Said to the owner, their call: the Sort junk button and the Junk button now show the same
  coin, three buttons apart; place and tooltip tell them apart. Offered: small sort bars
  beside the coin.
- The junk sort is a full feature: nothing in the code, the tests or the docs calls it
  anything less any more. (The commit message of v0.10.9 still does: public history, left as
  it is.)
- The site's description and media\curseforge-description.html say "Sort junk (coin, right
  of Sort)" and "Junk (coin, after the shield)" since the upload. The owner wants pictures
  added to the gallery next ("before we add media to curse"): none shows the junk sort yet.
- Tests: test_junk_sort.lua has one more check (the button's picture is the Junk button's).

**0.10.9 (2026-12-09): the junk sort. The owner tried it in the game the same evening ("that
works real well, send to curse") and it is ON CurseForge since then (PUBLISHING.md,
"0.10.9"), in the description as a highlighted point of "And the rest", not a main one, as
asked. What the owner saw was not asked in detail: the two things under "Not known until seen
in the game" below (a part stack against a full one, lag) were not reported either way.**
The owner: "i want a second button for sorting, which sorts only junk by value, click once it
sorts ascending, click again decending".
- *What it does.* A second button right of Sort (bars with a coin until 0.10.10, the junk
  coin since), the bags' window only. Only junk moves, and only into slots junk already
  holds: the junk stacks change places among themselves until, read in bag order, they run
  cheapest first (first click) or most valuable first (next click; it alternates for the
  session, not saved). `/kb sortjunk` is the same click. The tooltip names what this click and
  the next will do.
- *Decisions that were mine, not asked:* "value" = what a vendor pays for the whole stack
  (price of one x count), because the use I guessed is "which junk is worth least to throw
  out"; a price the game doesn't know counts as 0. Junk = Keepbag's own junk (greys that sell,
  plus what the owner marked, less the greys they kept). Left alone: items pinned in the
  bags' window, hidden bags. Junk in a special bag is sorted within that bag only.
- *Why it really moves items.* The window shows bag order since 0.5.0 and a display-only order
  is not to come back, so JunkSort.lua swaps slots with C_Container.PickupContainerItem (once
  on each slot, as a drag by hand; in the Forever API list, not protected). JunkSort.Plan is
  pure logic: sorted order, then selection-style swaps, a stack that already stands where one
  like it (same item, same worth) belongs is not moved. The runner (Step, every 0.1 s) reads
  the bags afresh each pass, waits while any junk is marked as moving, does every swap of the
  plan whose two slots no earlier swap touches, and stops with a line in chat when: the
  player holds something on the cursor (never picks up then), the game doesn't answer (5 s),
  the same swaps are still wanted a second later, or the bags keep changing.
- *Known, on purpose:* the game pours a stack dropped on a part stack of the SAME item into
  it. Two part stacks of one junk item that have to change places become one fuller stack and
  the rest. Nothing is lost and the sort still ends (tested), but stacks can merge.
- *Not known until seen in the game:* that a swap of a part stack with a FULL stack of the
  same item changes their places (the stand-in game says so; if the real one refuses, the
  sort stops after a second with "the game wouldn't move an item"); how it feels with lag;
  whether anything complains in combat or at a vendor (moving bag items by hand works in
  both).
- Tests: new test_junk_sort.lua (38 checks); the stand-in game can now really move items
  (`Stub.realMoves`: pick up, put down, the server's answer a moment later, pouring, refusing).
  To see in the game: /reload, open the bags, click the new button (junk goes cheapest
  first, nothing else moves), click again (most valuable first). Then read the error
  catcher's saved file for anything of Keepbag's.

**0.10.8 (2026-12-09): a left click on the money shows or hides the gold-per-hour window.
ON CurseForge since the same day (PUBLISHING.md, "0.10.8"), after the owner tried it in the
game: "works well, send to curse".** That was said of the click; 0.10.7's shade fix went up
with it and nobody has said it was seen. The owner: "i want the gold tracking window to appear and dissappear when the gold line in the bag
window is clicked".
- UI\Window.lua: the money's hover button (`moneyHover`, which covers the money and its two
  hint lines) now takes left clicks too and calls `GoldWindow.Toggle()`, the same switch as
  `/kb gold` and the tick box in the options (it flips `settings.goldWindow` and fires
  SETTINGS, so the tick box follows). A right click still starts a new session. If the window
  was collapsed, it is the two-line window that comes and goes.
- The two hint lines round the money ("Hover for tracking", "Right Click to reset") are the
  owner's own words and were left as they are; the money's tooltip gained
  "Left-click: show or hide the gold window" above "Right-click: new session"
  (Gold.FillTooltip, not in the gold window's own tooltip). Offered to the owner: a hint line
  that names the click, if they want one.
- Tests: test_gold.lua, 8 more checks (the tooltip line, on, off, collapsed on and off, no
  reset from a left click).

**0.10.7 (2026-12-09): the game's shade over items a bank won't take went stale. Went to
CurseForge inside 0.10.8; NOT seen in the game: offline tests only.** The owner,
in a city's bank vault with the bags open: "the bags are not loading in the correct order";
a little later, "closed and reopened the bags after visiting a vendor and now it seems
correct".
- *What a capture of the game showed (taken between the two messages).* The order was right:
  19 pins in their cells, one of them a ghost (73 cells for 72 slots), the rest in bag order.
  What looked wrong: 16 slots drawn dark, scattered through the grid, 12 of them EMPTY, 4 with
  items (the hearthstone among them). Keepbag's own marks on those cells were at full
  strength, so it was not Keepbag's dimming (that fades the cover too): it was the game's
  ItemContextOverlay, the black shade its item buttons put over what the open bank or guild
  bank won't take.
- *Why it stuck (read in the Forever branch's source).* A button keeps the answer of its last
  check (`itemContextMatchResult`) and checks again only when it is shown (PostOnShow) or
  when ItemContextChanged goes out while it is shown. Two gaps:
  1. The game's own redraw (ContainerFrameMixin:UpdateItems) calls
     `itemButton:UpdateItemContextMatching()` for every slot. Keepbag's ShowItem, written as
     "the same steps", left that one out, so the shade stayed with the SLOT when its item
     moved or left (hence dark empty slots) and was missing where the item went.
  2. At a guild bank the context is `GuildBankFrame:IsShown()`, and the end of it is
     announced by GuildBankFrameMixin:OnHide, which UI\Takeover.lua takes off while Keepbag
     stands in. So after walking away nothing told the buttons, and soulbound items stayed
     dark until the bags were closed and opened. (The character bank has no such gap: its
     context is `BankPanel:IsVisible()`, false under Keepbag's hidden frame, and the panel's
     own OnHide still runs.)
- 0.10.7: ShowItem calls UpdateItemContextMatching where the game does; the bags' window is
  drawn again (Window.Soon) when a bank or guild bank visit ends. The shade itself is kept on
  purpose: it is the game's own "this can't go in here".
- Not known: what the owner did between the vault and the capture that emptied 12 shaded
  slots (a sort, a bank deposit, moving things by hand). Either gap explains the picture; the
  exact order of events was not asked for.
- Lesson: a capture of the game's window (that one process only) settled
  in minutes what the words "wrong order" could not, and brightening the crop showed that the
  dark cells were shaded, not a different bag.
- Tests: new test_context_shade.lua (6 checks). To see in the game: open the bags, visit the
  guild bank (soulbound items go dark, as in the game's own bags), move one of them to another
  slot (the shade goes with it), walk away with the bags still open (every shade goes).
- Also seen: the copy in the game's AddOns folder now comes from the CurseForge app (it has
  the packaged LICENSE.txt, written 2026-12-09 13:49). tools\install.ps1 puts the dev copy
  over it; the app may offer to "update" it back to 0.10.6 until 0.10.7 is uploaded.

**Checks of 0.10.3's list closed on 2026-12-08, evening (0.10.6 in the game):**
- *Bank and taint.* The game's taint log is on and holds one thing, an action of another
  addon blocked in combat; nothing names Keepbag or the bank type. The error catcher the owner
  runs (it records every blocked action, taint log or not) has no blocked action and no error
  of Keepbag's from any of the day's sessions: its newest Keepbag entry is the money overflow
  0.10.3 fixed. So the bank visits and the potion passed.
- *Guild bank with a real tab.* The owner bought the first tab, opened and closed the vault
  and reloaded. The saved copy is right: `count = 1`, one tab with the game's default name and
  icon, viewable, no items, the money as it is now. No error. Not seen yet: a tab with items
  in it, a pin there, Alt + right-click into the vault, a second tab.
- *Later the same evening,* the owner: "nothing pinned in gbank but everything else is done"
  (items put in the tab, Alt + right-click into the vault and back, Alt + right-click at the
  bank). The saved copy holds the tab with 46 filled slots, stacks of up to 20 among them, in
  their real slots; the error catcher's file has nothing new from Keepbag. Not tried: a pin in
  a guild bank tab, a second tab, and a slow connection (which can't be had on demand).

**0.10.6 is ON CurseForge (uploaded 2026-12-08 on the owner's "update curse"; "Uploading" when
last looked).** Wherever a paragraph below says "NOT on CurseForge (the site has 0.10.2)",
that was true when written. The description on the site got a first-person opening and two
plainer points the same evening (PUBLISHING.md, "0.10.6"). Next changelog: `--since 0.10.6`.

**0.10.6 CONFIRMED in the game (2026-12-08, the owner's saved loot log after "a bunch of
bodies, three chests"):** all 14 corpse windows since it loaded have `coins` equal to `paid`
and `late = 1`; the three fished chests are "skip" windows with their coins on them (180, 183,
148: not counted); goldLooseLog is empty; nothing hidden or unread. `wait` is 1.0 or 1.1 s on
every one: the money line comes just as LATE_SECONDS (1 s) runs out, which is why it missed its
window every time and why 0.10.5's rule, set up by a timer of the same length, lost the race.
The coin matter is closed. Still open from 0.10.3's list: Logs\taint.log after the game has
been closed, Alt + right-click at the bank, the guild bank once it has a tab.

**0.10.6 (2026-12-08): 0.10.5's rule was not enough. NOT on CurseForge (the site has 0.10.2).**
The owner ran 0.10.5 (corpses, fishing, one fished chest opened: "gold window did not move")
and reloaded. The saved loot log said otherwise:
- Of 7 windows with coins under 0.10.5 only 2 got their line (`coins` = `paid`, `late = 1`).
  The other five lines, the chest's 116 copper among them, went to goldLoose and counted (the
  owner could not see 1s 16c on the gold window). goldLoose grew by exactly the sum of the
  unmatched `paid`, so the amounts were right: the line came when its window was owed nothing
  yet. When exactly is not known: most likely between the moment Current() gives the window up
  (LATE_SECONDS after it closed) and the moment Settle's timer runs and Owe notes the amount.
- 0.10.6, a second rule that needs no amount: a money line with no window to take it goes to
  the newest window (`lastWindow`, kept after it is settled) if that closed less than
  MONEY_LATE_SECONDS (5) ago, settled or not. Gold.Settled takes that much off what the window
  is owed. The exact-amount rule stays first (it is what finds a line that turns up in the
  next window).
- So that the next log says when lines come: goldLog `wait` (seconds from the window closing
  to its late line) and KeepbagCharDB.goldLooseLog (the last 10 lines counted with no window:
  copper, and `since` the newest window closed).
- A cost, known: a share of someone else's loot ("Your share of the loot is") within 5 s of
  the player's own fishing or fished-chest window is taken as that window's and not counted.
- Tests: test_gold_fixes has 77 checks. To see in the game: after looting and a reload, every
  new goldLog window with `paid` above 0 has `coins` equal to it; `wait` says how late; the
  goldLooseLog stays empty. Then open a fished chest: its window is "skip" with `coins` set.

**0.10.5 (2026-12-08): late money lines go to their own loot window. NOT on CurseForge (the
site has 0.10.2).** The owner looted 19 corpses with 0.10.4 and reloaded; the saved loot log
settled the coin question:
- Every one of the 19 windows had `paid` above 0 and none had its money line in time: 18 lines
  came with no window open (goldLoose = 4867) and one (425) landed in the next corpse's window
  two seconds on. Sum of `paid` = 5292 = 425 + 4867, to the copper. No `hidden`, no `other`,
  nothing unread. So: nothing was ever lost, the game's secret values play no part, and the
  windows with `lines = 0` are simply corpses with coins only. The money line on this client
  comes more than LATE_SECONDS (1 s) after LOOT_CLOSED, while GetMoney has already gone up by
  then. Item lines come in time.
- What that did break: a line with no window counts as "count" whatever it came from, so the
  coins of a fished chest or clam (window kind "skip") and of fishing loot counted; and a
  corpse's line landing in a fishing or "skip" window opened straight after would not have.
- 0.10.5: Gold.Owe(w), called when a window is settled or let go for the next one, notes what
  the game paid beyond the window's own lines (`owed`: the window, the copper, when). OnMoney
  asks Owed(copper) first: a line of exactly an owed amount within OWED_SECONDS (10) is that
  window's line, counted by that window's kind and gathering (held back with the rest if the
  window is still "unsure"), and written on its goldLog entry (`coins`, `late`). Anything else
  goes on as before. Chat stays the source of the count; the money carried only says whose
  line it is. Several corpses looted in one window (one `paid`, several lines) match nothing
  and count as before.
- Not done on purpose: counting coins from the money carried (it also moves for things that
  are not loot), and a longer LATE_SECONDS (the next window is often open by then).
- Keepnet reads no money lines, so it has no such fault.
- Tests: test_gold_fixes has 61 checks (16 new). To see in the game: loot corpses, reload, and
  the new windows in goldLog should have `coins` equal to `paid` and `late = 1`; open a fished
  chest and its coins should not move the gold window.

**0.10.4 (2026-12-08): the loot log says what the game paid. NOT on CurseForge (the site has
0.10.2).** The owner ran 0.10.3 in the game the same day (the bank twice, the guild bank, a
potion, a lot of corpses) and reloaded. Read from the saved data afterwards:
- *Coins.* goldUnread is empty and none of the 40 saved loot windows has `unread`: no money
  line came in a wording Keepbag can't read. That was not the reason, then, and 8 of the 33
  corpse and chest windows still have `lines = 0` (12 of 28 in the log before). The session
  had 3g 32s of coins counted, so money lines are read in general.
- What could still vanish without a trace: OnLoot and OnMoney returned at once for a secret
  value (issecretvalue; this client has it), and OnLoot dropped a line that was in neither the
  "receive loot" nor the "receive item" wording. And `lines = 0` alone doesn't say coins were
  lost: a line coming more than LATE_SECONDS after the window closed is counted with no window.
- 0.10.4 makes the log able to say which. A window notes GetMoney when it opens (`wallet`) and
  again when it is settled, or when the next window takes its place (`walletEnd`). goldLog
  gets `coins` (copper read from its money lines), `paid` (what the money carried went up by),
  `hidden` (secret lines; also added up in KeepbagCharDB.goldHidden) and `other` (loot lines in
  an unknown wording while a window is open; the last 10 word for word in
  KeepbagCharDB.lootUnread). Coins read with no window add up in KeepbagCharDB.goldLoose.
- How to read it after the owner has looted and reloaded: `paid` above `coins` with `hidden`
  set means the game hides the lines (then count coins from the money carried, not from chat);
  `paid` above `coins` with goldLoose making up the difference means late lines and nothing
  lost; `paid` equal to `coins` on the windows with no line means they held nothing Keepbag
  counts, and the matter is closed.
- *Bank.* No Logs\taint.log exists (the game was still running; it may only write the file
  when something is blocked, or on leaving). The owner reported the bank visits and the potion
  done, with no "action blocked". Look for the file once the game has been closed.
- *Guild bank.* Opened without complaint. The saved copy has no tabs (`count = 0`) and money,
  and the owner confirmed it: the guild has no tab bought yet (saving up for one). So Keepbag
  read it right, and "with real tabs" waits until the first tab is bought.
- Seen in the saved data, harmless: GetRealmName gives nothing on this client, so the guild's
  key is "Guild - " with nothing after it (only ever a key); and an empty
  guildPins["guild:none:1"] is left from a pin scope asked for before the guild was known.
- Tests: test_gold_fixes has 45 checks (19 new).

**0.10.3 (2026-12-08): the review's faults fixed. NOT on CurseForge (the site has 0.10.2), and
NOT seen in the game: every line below is proven by the offline tests only.** The owner, after
a review of the whole addon (three readers and the game's saved error log): "go ahead and fix
in the order you deem required".
- *Money text.* The game's error log had "integer overflow attempting to store 1.8e+15" from
  the guild bank money's tooltip: GetGuildBankWithdrawMoney gives about 2^64 for "no limit" (a
  guild leader) and the game's "%d" stops past 2^31. Window.MoneyText writes with "%.0f";
  Window.WithdrawNote caps the amount at Bags.GuildMoney(), as Blizzard_GuildBankUI's
  UpdateWithdrawMoney does, and says nothing for an amount still past 1e15.
- *Bag events.* Measured before: one GET_ITEM_INFO_RECEIVED, BAG_UPDATE_COOLDOWN or
  BAG_UPDATE_DELAYED read 160 slots and laid out the windows in the same frame, for all three
  windows, bags closed or not; 200 item-info events (an auction scan by another addon) = 32,080
  slot reads. Now: Bags.lua sends BAG_UPDATE_COOLDOWN as COOLDOWNS (an open window updates its
  buttons' cooldowns, nothing else) and passes GET_ITEM_INFO_RECEIVED on only for an item
  Keepbag itself read without a name (`awaited`, filled in Item and ItemOfLink). Window.lua's
  BAGS handler no longer calls Prepare at once: Window.Soon is the only place a change is
  worked off (next frame when open, half a second later when closed), and only for the bags'
  window, the bank's at the bank, and any window that is open. After: those 200 events read
  nothing; one BAG_UPDATE_DELAYED with the bags closed reads 160 slots once, half a second
  later.
- *Combat.* Window.Layout and Window.Prepare called in combat set `relayout`; COMBAT_OVER
  runs Prepare (it ran Layout only when a shown window had asked).
- *Pins with sections.* ClickCell refused every cell past the main part; an item of the normal
  bags shown in a section of its type can be picked there now (a pin still only goes to a cell
  of the main part, special bags' items still can't be pinned).
- *Takeover.* BAG_COMMANDS has TOGGLEREAGENTBAG1 (Forever's name, Bindings_Camelot.xml; the old
  list had names no client has). PanelShown does nothing when the game didn't show its frame.
  VisitOver closes the game's questions (StaticPopup_Hide for the bank's and guild bank's, and
  StackSplitFrame at the guild bank): the game's frame does that in its OnHide, which is off
  while Keepbag stands in. HideGameBags runs on SETTINGS too.
- *The game's frame handed back (HandBack).* Left under Keepbag's hidden parent after a visit,
  the next ShowUIPanel only set the flag and Keepbag's own SetParent made the frame visible, so
  the game's OnShow ran as addon code. The reviewer's worry: that writes the bank type every
  bag right click reads (ContainerFrame.lua), which the game may answer with "action blocked"
  on usable items. PanelHidden and, a frame later, VisitOver now put a hidden frame back under
  UIParent. UNPROVEN either way without the game: see "To check in the game".
- *Guild bank.* SaveGuild no longer prunes the copies when the game reports no tabs at all
  (the list can come after the vault opens: GUILDBANK_UPDATE_TABS); ViewableTab moves to the
  first tab the character may view at opening and when the list comes
  (GuildBankFrameMixin:SelectAvailableTab does that only while the game's frame is in sight).
- *Move all.* A stack still whole and unlocked after a step waits up to PATIENCE (1 s) before
  that means "full".
- *New items.* The bags' window calls C_NewItems.RemoveNewItem for its items when it hides
  (ContainerFrame.lua does it in UpdateNewItemList on a bag frame's OnHide).
- *Gold.* Named(w, id) remembers what an opened item's window took (the note, the count in
  the bags, whether it marked one opened); Settle's GiveBack returns all of it when the item is
  still there in the same number (opened with full bags). An unreadable CHAT_MSG_MONEY line is
  kept (KeepbagCharDB.goldUnread, the last 10, and `unread` on its window in goldLog): 12 of 28
  corpse windows in a saved loot log had read no line at all, and this is how to find out why.
  LOOT_OPENED's isFromItem is used, and the word "item" on a later sending is kept. Settle's
  "a looted one left" marks it opened and learns it as openable (when the game said "an item");
  gear and ore are "taken apart" there too. UNIT_SPELLCAST_SUCCEEDED by RegisterUnitEvent.
- *Gold window.* GOLD is worked off once on the next frame; SETTINGS values once; the clock's
  second only refits the window when its text changes length; the - goes under a look's own
  title bar; the collapsed window is a "panel" in the Forever look.
- *Looks and options.* W.ApplyTheme asks to reload once per look chosen (`askedFor`) and goes
  on painting the look on screen; W.PickColor's Cancel says so (fourth argument) and the
  options put back the mode and colour; a drop-down's OnHide closes its list; W.Faint
  remembers its textures and ApplyTheme shades them again; "N more below" takes the accent of
  now. Window.ApplyScale and GoldWindow.Apply keep the top left corner where it is on screen.
  The same faults are in Keepnet's Widgets.lua: fixed there in Keepnet 1.2.35.
- *Help.* /kb lists one hitch line (test, parts, backpack, gamepad still work).
- Stub: StaticPopup_Hide, RegisterUnitEvent (Stub.fire honours the unit), LOOT_OPENED's two
  arguments. Tests: test_review_fixes (44), test_gold_fixes (26), test_look_fixes (39).

**To check in the game (nothing below can be shown offline):**
1. `/console taintLog 1`, visit the bank twice in one session, then use a potion from the bags.
   No "action blocked", and no `bankType` line naming Keepbag in Logs\taint.log.
2. The guild bank with real tabs: never yet run in the game. Money tooltip as a guild leader.
3. Loot a few corpses with coins, then look at KeepbagCharDB.goldUnread and the `lines` /
   `unread` of goldLog: empty and non-zero is the good answer.
4. Alt + right-click a few stacks into the bank on a slow connection.

**Left open on purpose:**
- Buying a bank tab from Keepbag's bag bar: C_Bank.PurchaseBankTab is probably restricted to
  the game's own button (BankPanelPurchaseButtonScriptTemplate, attribute overrideBankType).
  Needs the game to see what the popup does today.
- The money kept in the bank can't be put in or taken out under the takeover (the game's
  BANK_MONEY_DEPOSIT / BANK_MONEY_WITHDRAW questions with { bankType }); a warband bank, if
  Forever has one, isn't reachable.
- Gold: the looted / fished notes are only capped when one is opened, never cleared (clearing
  at login would lose the notes of containers kept in the bank: GetItemCount leaves the bank
  out). An unknown container, once learned as openable, stops counting at its own price (by
  design since 0.6.1). The auction total can be below the vendor total (the owner's call, the
  same in Keepnet).
- The bank's and guild bank's windows are still built at login (883 frames in all); building
  them at first opening would save most of that.
- A use for player-marked junk (sell at a vendor); the slider calls onChange for a value it
  snapped to and already had.

**On CurseForge (2026-12-07), waiting for moderation.** The owner: "ok I think it is ready to
put up on curseforge". Project 1857635 (slug keepbag), first file "Keepbag 0.10.2", five
featured pictures, comments off, issues and source pointing at the now PUBLIC GitHub repo
(fresh history; the old one is the private farthing/Keepbag-private-history). Keepnet's page
links here and this one links Keepnet ("cross mention the two addons"). The TOC gained
`## X-Curse-Project-ID: 1857635` after the zip was built: the next release carries it.
PUBLISHING.md "Where it stands" has every detail and how the site took the uploads. Owed: bank
and guild bank pictures ("bank can be done later").

**0.10.1 (2026-12-07): Alt + right-click moves every stack.** The owner: "add the ability to
move everything of a specific item even if it is multiple stacks, with some sort of modifier
key". Looked first (CREDITS): Move 'em All uses Shift + right-click, RinseOBags Alt + right.
Alt chosen: in Forever's ModifiedClick defaults Shift + right on an item is EXPANDITEM (socket),
Ctrl is DRESSUP, Alt (SELFCAST, SHOWITEMFLYOUT) means nothing on a bag item, and the game's
OnClick with any modifier goes to OnModifiedClick, which then does nothing: no double move.
- Bags.MoveAll(bag, slot): at the bank bags <-> bank (UseContainerItem with the bank type the
  game's frame shows, else the character's; works with the takeover off too); at the guild bank
  bags -> the tab shown (plain UseContainerItem, as the game's right click). Bags.MoveAllGuild
  (tab, slot): the tab's stacks -> bags (AutoStoreGuildBankItem). Same item = same item id;
  the clicked stack goes first. Keyring never.
- One stack at a time (0.1 s bank, 0.5 s guild): the next waits while the last one's slot is
  locked (40 waits = give up). A move that leaves the stack with the same count = no room or no
  withdrawals left: stops and prints "<reason>: N stacks left where they were". Leaving the
  bank or combat stops it. A new Alt-click replaces a move under way.
- Window.lua: MoveAllClick() (Alt, not Shift or Ctrl) checked first in the bag buttons'
  PreClick (BankRightClick) and in GuildClick.
- Stub: the guild bank's moves are real now (AutoStore into bags, a bag item's use at the guild
  bank into the tab shown); IsControlKeyDown. Tests: test_bank (both ways, a full bank stops
  with the message, nothing away from a bank), test_guild (both ways, one at a time).
- The first 0.10.1 commit went out without these docs and the version (a heredoc ate a
  backslash in the docs script); so they went out as 0.10.2 (tags are never moved).
Not seen in the game: how fast the real server lets the moves go (the 0.1 s / 0.5 s steps and
the lock wait are guesses from how the game locks a moving item).

**0.10.0 (2026-12-07): the guild bank.** The owner (bank sizes done): "once that is in,
duplicate for guild bank all these features". A third window from Make(spec): ns.GuildWindow
(KeepbagGuildWindow, "Guild Bank", guildPosition, guildColumns 14 x guildRows 7 = a tab,
guildBagBar = its tab bar, guildScale / guildIconSize / guildIconPadding, takeover switch
guildTakeOver; Options > Banks right column; `/kb guild`; a Guild bank button after the Bank
button in the bags' header, the game's Achievement_GuildPerk_MobileBanking picture).
- Forever's guild bank is Blizzard_GuildBankUI\Mainline (load on demand). Not containers: tabs
  1..GetNumGuildBankTabs (8 most) of 98 slots, GetGuildBankItemInfo(tab, slot) -> texture,
  count, locked, filtered, quality; GetGuildBankItemLink; the server sends a tab only when asked
  (QueryGuildBankTab; GUILDBANKBAGSLOTS_CHANGED when it comes). So one tab at a time, as the
  game and Bagnon (BagBrother frames\guild, CREDITS). None of the global guild bank functions
  are in Blizzard_APIDocumentationGenerated (only C_ namespaces are); they are from the
  Mainline UI code that calls them. The events are all in the list.
- Bags.lua: Bags.GUILD ("guild"), AtGuild, GuildKey ("Guild - Realm", kept in
  KeepbagCharDB.guildKey for before the game knows it), GuildCopy, GuildTab / SetGuildTab
  (SetCurrentGuildBankTab + QueryGuildBankTab at the vault; KeepbagCharDB.guildTab away),
  GuildTabs, GuildMoney, SaveGuild(withItems), GuildOpened; Read("guild") = the tab shown,
  slots keyed "guild:slot" (tab in slot.tab) or "copy:guild:slot" away. The copy is the
  ACCOUNT's: KeepbagDB.guildBanks[guild] = { seen, money, count, tabs = { [tab] = { name, icon,
  viewable, seen, items } } }; a tab's items only copied on GUILDBANKBAGSLOTS_CHANGED (on opening
  they aren't there yet: copying then would wipe the tab).
- Window.lua: guild slots are plain buttons (GuildButton = CopyButton + clicks as the game's
  GuildBankItemButtonMixin: HandleModifiedItemClick, split via StackSplitFrame + SplitStack ->
  SplitGuildBankItem, cursor money -> DepositGuildBankMoney / DropCursorMoney, right click ->
  AutoStoreGuildBankItem, left -> PickupGuildBankItem, drag too); button.plain routes drawing to
  ShowCopy (locked = greyed). Pins per guild and tab: PinScope() "guild:<guild>:<tab>", kept in
  KeepbagDB.guildPins (Data.Pins). No sort button (the game has no guild bank clean up). Tab
  bar (RefreshTabBar): the tab shown underlined, tabs this character can't view greyed and
  unclickable, the guild leader gets a red "buy" slot (CONFIRM_BUY_GUILDBANK_TAB); tooltip:
  name, access (deposit/withdraw/only/view), withdrawals left today, or "not seen yet" away.
  Footer: "<tab>: at the guild bank" / "<tab>: as last seen <when>" / "Not in a guild" /
  "Visit your guild bank to see it here"; the guild's money, clickable at the vault (left
  GUILDBANK_DEPOSIT, right GUILDBANK_WITHDRAW, the game's questions, tooltip with today's
  withdraw allowance).
- Takeover.lua: PANELS table (BankFrame, GuildBankFrame); the guild bank opens the bags itself
  (Open(GuildBankFrame): the game's guild frame doesn't), closed again when the visit ends.
- Bug caught by the test: `local a, b = f and f()` keeps one value (GetCursorInfo's amount).
- Stub: a guild bank (Stub.guildTabs, sendGuildTab, openGuild/closeGuild, GuildBankFrame).
  tests/test_guild.lua 58 checks.
Not seen in the game: whether the game's GuildBankFrame, put out of sight, still lets right
click deposit from the bags (the game's own click does it); the tab icons; buying a tab.

**0.9.4 (2026-12-07): bags stay open when the bank opens.** The owner: "if i open the bank while
having bags open, the bags window gets closed". The game's OpenAllBags(BankFrame) calls
OpenBackpack, which calls ToggleBackpack when the game's own backpack frame isn't open (under
Keepbag never); hooksecurefunc runs after each function returns, so Takeover heard the inner
toggle first, and 0.1.0's rule "a toggle outweighs the opens and closes it made" kept it: the
open bags were toggled shut. Now the last thing asked in a moment wins (the outermost call:
a key's ToggleAllBags is still last, a frame's OpenAllBags too), and a frame that opens closed
bags is remembered as their opener whatever came before it. The stub's OpenAllBags /
OpenBackpack / ToggleAllBags now nest as the game's do (test_window's "one toggle" check now
uses that); test_bank checks bags kept open through a visit. Takeover's bank code is now one
table of panels (BankFrame, and GuildBankFrame, inert until the guild bank window exists).

**0.9.3 (2026-12-07): the bank's own size.** The owner (bank "seems to work"): "scale, icon size
and padding needs to be separate for bank". Window specs name their settings (scale, iconSize,
iconPadding; the bank's bankScale, bankIconSize, bankIconPadding). Options has a third tab,
Banks: the bank's takeover switch (moved from General, which is back to 400 tall), cells
across, rows, bag bar, scale, icon size, padding, a reset; the guild bank goes in its right
column. test_cell_size checks the two windows apart.

**0.9.2 (2026-12-07): the bank remade for Forever's real bank; bags follow moves again.**
First visit in the game (0.9.0): "i can't right click move from bags to bank"; errors in chat
"CreateFrame(): Couldn't find inherited node 'BankItemButtonGenericTemplate'"; then "moving
items in the bag window doesn't update the icon until i close and re-open it"; and the bank
window "is missing the money display (... just how much has been deposited)".
- Cause of the stale bags: 0.9.0 registered PLAYERBANKBAGSLOTS_CHANGED, which Forever doesn't
  have; RegisterEvent threw inside INIT, before BAG_UPDATE_DELAYED and the other bag events were
  registered, so BAGS never went out. Events are now registered one by one (Bags.lua Listen,
  an unknown one is said and skipped). The stub now refuses any event not in the client's list:
  tests/data/forever_events.lua (every LiteralName in Blizzard_APIDocumentationGenerated of the
  forever branch, 1816 events). Lesson: check API names against the forever branch's
  Blizzard_APIDocumentationGenerated, not against one flavour's UI files.
- 0.9.0 was built on the wrong bank: Forever's TOC loads Camelot\BankFrame.lua (game type
  camelot, Mainline family: the BankPanel with bank tabs), not Vanilla\BankFrame.lua. Real model:
  bank tabs are containers Enum.BagIndex.CharacterBankTab_1 (6) on; tab 1 is the bank's own
  slots, each further tab a bank bag slot (C_Bank.ShouldUsePlayerBagsInBank) whose bag item
  sits in container Characterbanktab (-2) slot n; C_Bank.FetchMaxNumBankTabs /
  FetchNumPurchasedBankTabs (Character = 0); buying is StaticPopup "CONFIRM_BUY_BANK_TAB" with
  data { bankType }; sorting C_Container.SortBank(bankType); money C_Bank.FetchDepositedMoney
  where DoesBankTypeSupportMoneyTransfer (else the warband bank's). Container -1 is the KEYRING
  here (0.9.0's "bank's own slots" were the keyring). The stub's Enum now has Forever's numbers.
- Items in the bank are ContainerFrameItemButtonTemplate like the bags. Right click at the bank
  (takeover on, out of combat, no split/link/dress-up modifier): Bags.UseAtBank =
  C_Container.UseContainerItem(bag, slot, nil, Character), as Bagnon's Item:PreClick (CREDITS),
  hooked on PreClick; skipped when BankFrame:GetActiveBankType() names a bank (then the game's
  own OnClick moves it, never twice). Works both ways (bags -> bank, bank -> bags).
- Bank bag bar: tab 1 the bank picture; bought tabs show the bag in -2 (Bags.BankBagItem:
  GetContainerItemInfo(-2, n), else C_Item.GetItemIcon of that ItemLocation), drop/drag a bag
  there = C_Container.PickupContainerItem(-2, n) as the game's BankItemButtonBagMixin; tabs
  beyond the bought ones red, click = the game's question, tooltip cost from
  FetchNextPurchasableBankTabData.
- Bank footer: free count | "At the bank" / "As last seen: <when>" in the middle (mode hints
  take that spot while a mode is on) | the money kept in the bank (copied too). Refreshes on
  PLAYER_MONEY / ACCOUNT_MONEY at the bank. Window.FooterTexts() returns label, money, middle.
- test_bank (56 checks) rewritten for the tab bank, with a bag-move check that fails on 0.9.1.
Not seen in the game yet: whether the game's own right click reaches the hidden bank (the
guard decides at click time either way), tab 1 always bought, the bank bag pictures from -2,
whether Forever's character bank takes money (if not, the warband bank's is shown, or nothing).
Next: the guild bank (the owner asked for it).

**0.9.1 (2026-12-07): the gold window's version at its foot.** The owner: "move the version
number to the bottom of the gold tracker window, next to the new session button". W.TitleBar
takes noVersion (title alone, in every look); GoldWindow puts "v0.9.1" right of New Session.
The other windows keep theirs by the title. test_gold checks both.

**0.9.0 (2026-12-07): the bank.** The owner: "ok keepbag looks good, i want to extend it to the
bank window as well"; chose (asked): a bank window of its own beside the bags, and the bank
viewable anywhere as last seen.
- Forever's bank is the Classic one (Interface\AddOns\Blizzard_UIPanels_Game\Vanilla\BankFrame.lua,
  Gethe/wow-ui-source branch forever): the bank's own slots are container -1 (BANK_CONTAINER,
  buttons BankItemButtonGenericTemplate), the bank bags follow the bags worn
  (ITEM_INVENTORY_BANK_BAG_OFFSET + 1 on, NUM_BANKBAGSLOTS 6), GetNumBankSlots says how many
  are bought, StaticPopup "CONFIRM_BUY_BANK_SLOT" buys the next, C_Container.SortBankBags sorts.
- Window.lua is now `Make(spec)`, called twice: ns.Window (bags, as before) and ns.BankWindow
  (spec: where "bank", KeepbagBankWindow, title "Bank", its own position `bankPosition`,
  `bankColumns`/`bankRows` 14 x 8, its bag bar setting `bankBagBar`, pins scope "bank"
  (`ns.char.bankPins`; Data.Pins/PinAt/Pin/Unpin take a scope), no money/gold footer: it says
  "At the bank" or "As last seen: <when>"). The bags' header has a Bank button (the game's
  banker tracking picture) that toggles the bank window. `/kb bank` too.
- Bags.lua: `Bags.List(where)`, `Bags.Read(where)`; `Bags.AtBank()` (BANKFRAME_OPENED /
  _CLOSED, and `Bags.BankOpened()` from the takeover, since the game's frame may hear the event
  first); `Bags.SaveBank()` copies every visit to `KeepbagCharDB.bank` = { seen, bought,
  bags = { [bag] = { size, kind, icon, name } }, items = { ["bag:slot"] = { link, id, count,
  quest } } } (on opening, closing, PLAYERBANKSLOTS_CHANGED, PLAYERBANKBAGSLOTS_CHANGED and
  every BAGS while there). Away, Read("bank") gives the copy: slots marked `copy`, keyed
  "copy:bag:slot" so they never take a live button; drawn by plain frames (CopyButton: icon,
  count, tooltip by link; can be made in combat). BANK message ("opened" / "closed" / nil).
- Takeover.lua, as Bagnon (CREDITS): hooksecurefunc ShowUIPanel(BankFrame): its OnHide (which
  would CloseBankFrame) taken off, the frame under a 0.001-scale frame, next frame the hidden
  one; Keepbag's bank shows. HideUIPanel(BankFrame) hides it. The bank window's close (x,
  Escape) ends the visit (C_Bank.CloseBankFrame or CloseBankFrame); the visit ending closes
  the bags the bank opened (OpenAllBags(BankFrame) still runs from its OnShow; its OnHide's
  CloseAllBags doesn't, so Keepbag calls its Close(BankFrame)). Setting `bankTakeOver` (on):
  Options > General, "Open Keepbag's bank at a banker" (the right column moved down 22,
  options window 422 tall); off, the game's frame gets its OnHide and parent back at the next
  visit. "Take every pin off" clears the bank's pins too.
- Stub: a banker (BankFrame, ShowUIPanel/HideUIPanel, GetNumBankSlots, CloseBankFrame,
  SortBankBags, Stub.openBank/closeBank). tests/test_bank.lua (38 checks): the visit, the
  order, buttons, free count, bag bar and buying, sort, bank pins, closing, the copy, the
  setting off.
Not seen in the game. To check there: the game's bank frame really stays out of sight (and
the visit open); BankItemButtonGenericTemplate clicks and tooltips; bank bag numbers (5-10
assumed: NUM_REAGENTBAG_SLOTS would move them); buying a slot; the copy's tooltips.

**0.8.2 (2026-12-07): the gold window's own size, and collapsed to two lines.** The owner:
"seperate slider for the gold tracking window, allow the tracking window to be collapse to two
lines that only shows the timer and the total".
- `goldScale` (1, 0.6-1.6): Options > Appearance > Size > "Gold window", under "Window scale"
  (the sliders below moved down 24; the appearance reset puts it back).
- GoldWindow.lua: a "-" button left of the x (anchored to TitleBar's spot) calls
  `GoldWindow.SetCollapsed(true)`: the small window (`mini`, its own W.Panel, made once) shows in
  the whole one's place (both keep `ns.char.goldPosition`, the top left corner, saved from the
  one shown before swapping); its first line the time with a "+" (back), its second "Total"
  and the total per hour "vendor / auction". `ns.char.goldCollapsed` keeps it per character.
  The clock ticks in whichever is shown; Update fills only that one. Hover: the whole tracking.
- Tests in test_gold (collapse, same place, the clock, expand, both scales).
Not seen in the game.

**0.8.1 (2026-12-07): icon size and padding.** The owner: "we need a ui scale slider for the
size of the window. a setting for icon padding, icon size". The window scale already existed
(Options > Appearance > Size, "Bag window", setting `scale`): renamed "Window scale", and the
two new sliders put under it: "Icon size" (`iconSize`, 24-56, default 37) and "Icon padding"
(`iconPadding`, 0-12, default 4); the appearance reset puts them back too.
- Window.lua: SIZE / GAP / STEP are read by `CellMetrics()` (start of Size and of the corner
  drag; never in combat). Every cell frame (the game's item button, back, cover, ghost) is made
  BASE (37) wide and `SetScale(SIZE / 37)` in Place, its offsets divided by the scale (a scaled
  frame's points are in its own units). Scaling, not resizing, because the game's item button
  art (its slot border, count, cooldown) is drawn for 37.
- Test: tests/test_cell_size.lua (defaults, scale and step at 30/2, the window narrower, the
  limits).
Not seen in the game. At small sizes the stack count shrinks with the icon.

**0.8.0 (2026-12-07): sections for item types.** The owner: "i want to add the option to
create sub sections in the bag window that shows Quest Items, Gear, Food and Drink,
Professions", "off by default". Setting `sections` (false): Options > General > Window >
"Sections for item types" (the Item borders block moved down 22).
- `Layout.Category(item)`: quest (item.quest, or class 12), gear (class 2, 4), food (class 0
  subclass 5), profession (class 3, 5, 7, 9, 19); anything else nil (stays in the main part).
- `Layout.Arrange(slots, pins, keep)`: a slot not taken by a pin flows in only if keep(slot);
  the rest are returned (third value). `Layout.Sections(slots, pins, columns, grouped)` with
  grouped: the main part (other items, empty slots, pins) first, then each category on a new
  row in CATEGORIES order, then the special bags as before; returns heads { [row] = name } for
  every section's first row (special bags headed too, only when grouped). Main part first on
  purpose: pins are cell numbers from the top left, so they don't move when sections come and
  go; pins only in the main part, as before (mainTotal).
- Window: `RowY(row)` = row x STEP + HEAD (16) for each heading on or above the row; CellPoint
  uses it; headings are GameFontNormalSmall texts on the grid (PlaceHeads, in Place, so with
  the cells, out of combat). Size: grid height RowY(needed) - GAP, view height
  min(rows shown x STEP - GAP, grid height); ShowScroll works in pixels: still a row per step,
  a row with a heading scrolls to show its heading, the last step stops at the bottom.
  `Window.Heads`, `Window.Grid` for tests (Window.View already existed).
- Tests: test_layout (categories, the grouped order with a pin, headings), new
  test_sections.lua (headings, rows pushed down, window taller, scrolling, off again).
Not seen in the game. Possible next: per-section switches, or the sections' order.

**0.7.7 (2026-12-07): a line under the bag window's title.** The owner: "add a line below the
label of Keepbag and version under it, 75% of window again". As the gold window's: 1 px,
`W.Faint(.., 0.3)`, centred on the header at -31 (between the title and the buttons), width
round(window width x 0.75), set with the window's size. Hidden in the Forever and Windows 95
looks, whose title sits in their own title bar. Not seen in the game.

**0.7.6 (2026-12-07): the money says what it does.** The owner: "add small text in the bag
window, above the gold value saying Hover for tracking and below saying Right Click to reset".
Two GameFontDisableSmall lines right-aligned with the money (`moneyAbove`, `moneyBelow`); the
footer grew from 28 to 40 px (BOTTOM): reset hint at the bottom, money at 15, the hover hint
above it; the free count (footer, now at 13) and the mode hint stay level with the money. The
money's hover button now covers all three lines, as wide as the widest (`MoneyHoverWidth`, again
whenever the money changes). Not seen in the game.

**0.7.5 (2026-12-07): the marks are the game's own pictures.** The owner: "i want better pin
and protect icons, is there an ingame icon for a padlock maybe for pin, and a better ingame
shield icon for protect", then "also show me other options for the junk icon". Candidates were
taken from this client's interface source (Gethe/wow-ui-source, branch forever: the atlas names
its own XML/Lua use) and shown in the game by a temporary `/kb icons` picker (each on an item at
the mark's real size and corner, and large; a missing atlas said so), then removed. Chosen:
- pinned: atlas `Legionfall_Padlock` (P6); protected: atlas `ui-achievement-shield-1` (S4);
  junk: the item icon `Interface\Icons\inv_misc_coin_01` (J10), 8% cropped off each edge
  (its own icon border). Was: the drawn Media Pin and Shield tinted with W.MARKS, and the
  bags' junk coin atlas `bags-junkcoin`.
- `MarkPicture(texture, mark)` / `Tint(texture, mark)` in Window.lua do every mark (covers,
  ghost pins, the Pin/Protect/Junk header buttons). The game's pictures keep their own colours
  (W.MARKS and Appearance no longer tint them); a client without the atlases gets the drawn
  pin and shield, tinted as before (tests/test_mark_fallback.lua).
Rejected candidates, for a later change of mind: padlocks QuestSharing-Padlock,
bankslot-icon-lock, Bags-padlock-authenticator, groupfinder-icon-lock, activities-icon-lock,
LFG-lock, charactercreate-customize-dropdown-icon-lock, AdventureMapIcon-Lock; shields
ui-castingbar-shield, nameplates-InterruptShield, UI-Achievement-Shield-NoPoints,
ui-achievement-shield-2, INV_Shield_06; coins coin-gold/silver/copper,
lootroll-toast-icon-greed-up, SpellIcon-256x256-SellJunk, activities-coindecal,
evergreen-weeklyrewards-reward-coin, islands-queue-prop-coins, inv_misc_coin_02,
INV_Misc_Coin_17, INV_Misc_Coin_19, UI_PlunderCoins.

**0.7.4 (2026-12-07): the window's clock ticks every second.** The owner: "make the clock
only tick every second" (after asking whether a full one-second refresh costs much: it would,
a little, since `Gold.Summary` values every item through GetItemInfo and the auction addon).
The window's ticker is now 1 s and sets only the time line (`Gold.Seconds`: the active seconds
plus the time since the tracker's own clock last ticked, so the two 1 s timers' order never
makes it skip or repeat a second) and re-fits the width; a whole `Update` runs every 5th tick
and on every GOLD (each loot), and restarts the count. Test: the clock moves after 1 s, nothing
is valued for 4 s, the figures at 5 s.

**0.7.3 (2026-12-07): the session time as a growing clock.** The owner: "adjust the timer to
show hh:mm:ss don't use 0s for values not there yet, just expand as seconds become minutes and
minutes become hours". `Gold.Duration`: "45", "3:07", "1:05:09" (was "40 s" / "12 min" /
"1 h 05 min"); only the fields after the first are padded. Tooltip and window both use it.

**0.7.2 (2026-12-07): the gold window fits what it shows.** The owner: "window is going a
little too wide, the space between the side label and the values is a little too big". 0.7.0's
window was a fixed 280 px with the vendor column 92 px left of the auction column. Now `Fit` (on
every update) measures the widest label, the widest vendor and auction values (headings
included) and sizes the window to 10 + label + 14 + vendor + 14 + auction + 10, at least what
Time and Coins need, never under 190 (title and x); the vendor column sits 14 px left of the
widest auction value; the title line stays 3/4 of the width. Not seen in the game.

**0.7.1 (2026-12-07): only from loot, and a switch for items handed over.** The owner, on
"opening something bought or mailed counts": "i want it only from loot i think", then "maybe add
a switch to settings, to allow items handed to you on/off".
- `KeepbagCharDB.looted`: every counted item noted by ID (as `fished`, capped at the bags by
  `Held`). An opening counts if the opened item is noted as looted (the note goes down), never
  if fished, never if taken apart; anything else (bought, mailed, looted before 0.7.1) only with
  the switch. A window whose source the game won't give: if a noted looted item left the bags,
  count; a fished one, skip; none and the game said "item", the switch decides; never said, it
  was a corpse or chest: count (an opening always uses an item up).
- Setting `handedItems` (off): Options > General > Gold per hour > "Count items handed to you"
  (options window 400 tall). On: "You receive item" lines (LOOT_ITEM_PUSHED_SELF, with or without
  a count: quest rewards and the like) count as Loot, except while a vendor is open (purchases
  write the same line); openings of things not looted count. The tooltip says which way it is.
- Tests: a bought clam's pearl skipped, then counted with the switch; a quest reward counted only
  with the switch and never at a vendor; the unnamed-lockbox case now loots the lockbox first.
Note for the owner: clams already in the bags from before 0.7.1 aren't noted as looted, so
opening those counts nothing unless the switch is on. Not seen in the game.

**0.7.0 (2026-12-07): gathering on a line of its own.** The owner: "add a seperate line for
things that came from herbing, skinning or mining. only the active act of mining a vein and its
loot, collecting herbs from plants, skinning from a dead animal ... X gives me this loot, my
profession gives me this, and it all totals into this".
- Told by the cast, not the loot window (skinning loots the same corpse GUID; a vein is a
  GameObject like a chest): UNIT_SPELLCAST_SUCCEEDED for "player" with Mining / Herb Gathering /
  Skinning (IDs of every classic and TBC rank, and any spell with the name the game gives those
  IDs: `Gold.GatherKind`), then a loot window within 3 s, makes that window `gather` (kind).
  Its items add to `entry.gathered`, its coins to `session.gatherMoney`.
- `Gold.Summary` splits into `loot` and `gather` ({ vendor, auction, per hour }); the totals stay
  `vendor`/`auction`. Tooltip: Coins, then Loot (coins included) / Gathering / Total as
  "vendor / auction", the same per hour (Total in gold). Small window: 280 px wide (was 200),
  Time and Coins, then a "Per hour | Vendor | Auction" heading and Loot / Gathering / Total rows
  (172 px tall); the title line stays at 3/4 (210 px).
- The loot log now keeps each window's `gather` and the player's last spell (`spell`,
  `spellName`): if gathering is ever missed, the log says which spell the game cast.
Not seen in the game. Unverified: that Forever's gathering casts use these spell IDs or names
(the log will show). The owner asked meanwhile whether trade skills or other players' loot lines
in a city count: they don't (own "You receive loot" lines only; "You create" is not read).
Open: opening something bought or mailed (a clam from the auction house) counts its contents;
the owner's rule was "anything opened that was looted"; offered to close it by noting looted
openables as fished ones are noted.

**0.6.5 (2026-12-07): clam loot counts (found with the loot log).** The owner: "clam loot is
still not counting". After a /reload, `KeepbagCharDB.goldLog` had the opening: source "item",
item 7973 (Big-mouth Clam), 2 lines seen, kind "skip", `fished` empty. So the source was read
right and the lines arrived; the decision was wrong: 0.6.3's `Gold.TakenApart` took every trade
good (class 7) as prospecting/milling, and on this client a Big-mouth Clam is a trade good. Now
only trade goods of subclass 7 (metal and stone) and 9 (herb) are taken apart, besides weapons,
armour and anything with a gear slot; and an item known to be opened (`Gold.ToOpen`: a clam ID,
opened before, or the tooltip line) is never taken apart. Test: the clam as class 7 subclass 8,
mithril ore (7/7) still skipped; the old code fails it the way the game did. **0.6.3's "the
tooltip check failed" was never confirmed either**: the log shows the class rule as what
skipped it in 0.6.4; whether the tooltip line exists for clams is still unknown (no longer
matters). Lesson: read the log first.

**0.6.4 (2026-12-07):** the owner: "change label of the new session button as well to New
Session", "and centre it in the window". The gold window's "Start again" is now "New Session"
(96 px), centred at the bottom. The tooltip's hint says "Right-click: new session", and only on
the money's tooltip (`FillTooltip(tip, noReset)`): right-clicking the small window never did
anything. Not seen in the game yet.

**0.6.3 (2026-12-07): looted clams' contents count; the window opened in combat shows its
slots.** The owner: "seems like nothing from a looted clam being opened is being added", and
"when I open the bag window during combat, the outer frame loads but no slots or items".
- Clams: an opening only counted when the opened item's tooltip had the game's "<Right Click to
  Open>" (`Gold.Openable`); on this client clams didn't pass that (unconfirmed why: the line
  missing, or worded differently), so every clam opening was taken as "taken apart" and dropped.
  **This, not the clam's price, was also behind 0.6.1's report**: the saved session had the
  clams with `opened = 0` (Opened was never called), and the rate fell only because time passed.
  0.6.1's rule (things to open count nothing themselves) stays; it was not the cause. Now: loot
  from an item counts unless that item was fished (noted), or is gear / weapon or armour class /
  a trade good (`Gold.TakenApart`: disenchanting, prospecting, milling). Things to open
  (`Gold.ToOpen`): the tooltip line, or opened before (`KeepbagDB.openables`, learned at each
  counted opening), or a known clam ID (5523, 5524, 7973, 15874, 24476). Fishing now notes every
  item it brings (`KeepbagCharDB.fished`), not only tooltip-openable ones, so a fished clam is
  still left out.
- `KeepbagCharDB.goldLog`: the last 40 loot windows (time, source kind and item, fishing, the
  decision, lines seen), to read after a /reload when a count looks wrong. Read this before
  guessing next time.
- Combat: the buttons are only placed out of combat (`Place`), and were first placed on the first
  opening out of combat, so a session's first opening in combat showed no slots until combat
  ended. Now `Window.Layout()` places everything with the window closed: at login (Prepare), and
  0.5 s after any change while closed (`Window.Soon`), and after combat. Only a change to the bags
  during that same combat still waits. `test_combat_open.lua` (fails without the fix).
Not seen in the game yet.

**0.6.2 (2026-12-07):** the owner: "in the gold tracking window add a line seperator between the
title and version and the tracking values. not the full width of the window say 75% width". A
1 px line (`W.Faint`, 0.3: the look's own faint shade, dark in Windows 95), 150 of the window's
200 px, centred, 7 px above the first value; the values moved down 8 px, the window 8 px taller.
Not seen in the game yet.

**0.6.1 (2026-12-07): things to open count nothing themselves.** The owner: "i opened a clam
and received two pearl and it seemed the per hour income dropped by around 1g"; the clams were
looted, not fished. 0.6.0 counted a looted clam at its own (auction) price and, once opened,
swapped that for its contents (Keepnet's rule for opened catches): a clam priced above its pearls
lowered the figure. Now an openable item (`Gold.Openable`) counts nothing, opened or not; only
what comes out counts, so opening only ever adds. The tooltip says "N still to open". The price:
an unopened lockbox that gets sold never counts. (My first guess, fishing loot counted by mistake,
was wrong: Raw Spotted Yellowtail and Fish Oil in that session came from mobs; fishing detection
was not changed.) Test: a clam the auction prices at 2g, with a 25s pearl. Seen in the game: not yet.

**0.6.0 (2026-12-07): gold per hour from loot.** The owner: "track gold income per hour.
everything looted, based on actual vendor value, auctioneer value, anything opened that was
looted and was not fished up". Chosen by the owner when asked: a session from login that
survives /reload, clock paused while AFK, reset by hand; vendor and auction values side by
side; shown in a tooltip. Then: "if you hover over the amount of money in the bags, the
tracking is displayed. add an option to toggle a small window"; "in settings add the option to
select whichever auction addon the person is using".
- `Prices.lua`: Keepnet's, copied and trimmed (no session rows), caller "Keepbag". Settings under
  Keepnet's names: `priceSource` ("auto" default), `auctionCut` (off, no switch in the options).
- `Gold.lua`: reads the game's loot lines (`CHAT_MSG_LOOT` "You receive loot", with or without
  a count; `CHAT_MSG_MONEY` "You loot" / "Your share of the loot"), so fast loot, rolls and
  master loot count, quest rewards ("You receive item") don't. Each line goes to the loot window
  open (or closed less than 1 s ago): fishing (`IsFishingLoot`) never counts, openable items it
  brings are noted in `KeepbagCharDB.fished` by item ID (kept across sessions, capped at what is
  in the bags); a window from an item ("Item-" GUID) counts only if the game calls the item
  openable (its tooltip's "<Right Click to Open>") and it is not a noted fished one; a window
  whose source isn't known yet holds its lines until the game says (a later sending) or, 2 s
  after closing, the bags say (a noted fished item left: skip). Opening an item looted this
  session takes it out of the values (its contents count instead). Session in
  `KeepbagCharDB.gold` = { started, active seconds, money, items[itemKey] = { id, link, count,
  opened } }; values worked out when shown (prices move; items not yet cached get a price later).
  New session on PLAYER_ENTERING_WORLD with isInitialLogin; clock = 1 s ticker, skipped while
  `UnitIsAFK`, a gap counted up to 60 s.
- Shown: the money on the bag window's bottom line has a hover (tooltip: time, coins, both
  totals, both rates, top 5 items, unpriced count, price source; right-click starts again);
  `UI\GoldWindow.lua` (setting `goldWindow`, off by default; Options > General > Gold per hour,
  or `/kb gold`; movable, place in `KeepbagCharDB.goldPosition`, updates on loot and every 5 s,
  hover = the same tooltip, "Start again" button). Options: "Prices from" drop-down
  (`Prices.Choices`) and an "In use: ..." line (orange when the chosen addon isn't loaded).
  Options window 50 px taller (380).
- Tests: `test_gold.lua` (47 checks); the stand-in game got loot windows (`Stub.loot`), loot and
  money lines, item counts, sell price and bind type from GetItemInfo, openable tooltips, AFK.
Not seen in the game. To check: that Forever sends CHAT_MSG_LOOT / CHAT_MSG_MONEY in the
English wording (the patterns come from the game's own LOOT_ITEM_SELF etc., so other languages
should work too); a clam fished then opened; a lockbox from a mob opened; disenchanting not
counted; the small window in each look (title bar fits?); the tooltip's coin pictures.

**0.5.0 (2026-12-07): bag order, the game's Clean Up, kind outlines.** The owner: "the order of
bag slots is pretty chaotic. i think each bag should be loaded and displayed in sequence. pretty
much how the normal game does. just allowing the pinning of items." Then: "also, add back the
outline around the slots for each bag type."
- The window shows bag order: the backpack's slots, then bag 1's, and so on, each slot where it
  really is (`Layout.Arrange(slots, pins)`). Pins stay as they were: one stack of the item in
  its cell, the other slots flowing round the pins in bag order; kept (ghost) cells unchanged.
  Special-kind rows unchanged, bag order within each.
- The saved display order is gone (`KeepbagCharDB.order` dropped on load, `Data.Order/SetOrder`
  removed), with `Layout.Sort`/`Layout.Before` and the "Sort on every change" option
  (`autoSort` dropped on load). This replaces the 0.1.0 "display-only order" design below.
- The Sort button (and `/kb sort`) calls the game's own Clean Up Bags, `C_Container.SortBags`
  (in Forever's interface source: the documentation and the bag menu's "Clean Up Bags" entry
  in Mainline `ContainerFrame.lua`). It really moves the items, so the window, in bag order,
  still matches the bags. If the client lacks it, chat says so. My choice: a display-only sort
  would have brought back the same mismatch with the real bags. Pinned items are not moved by
  the game's sort, but Keepbag still shows them in their cells.
- The outline: before 0.2.2 a special bag's cell had its border in the kind's colour; it went
  with the tints. Now each special slot's cover has `kindEdge`, a 1 px line in `W.KINDS` just
  outside the cell (in the 4 px gap between cells), so it shows round full slots too and never
  meets the quality border inside the cell's edge. Faded bag icons stay.
Tests updated: `test_layout.lua` rewritten for bag order, the window tests check bag order,
Sort -> SortBags, and the outlines. Seen in the game: the owner, "that works well thanks"
(2026-12-07). Not singled out: Sort in combat, the outline on every look.

**0.4.2 (2026-12-06): the money on the bottom line.** The owner asked for "a line at the
bottom, same height as the slot count, showing how much money a character has". The window
already had one (right end of the footer) but a capture of the game showed nothing there:
it was `GetCoinTextureString(GetMoney())` behind an `if GetCoinTextureString`, so most likely
that function is missing on Forever (unconfirmed; the stand-in had it, so tests never saw
it). Now `Window.MoneyText(copper)` builds "12[g] 34[s] 56[c]" with
`Interface\MoneyFrame\UI-Gold/Silver/CopperIcon` (coins at 0 left out, 0 copper when broke),
and PLAYER_MONEY refreshes the footer while the window is open (before, only bag changes
did). The stand-in no longer has GetCoinTextureString. `test_money.lua`. Seen in the game:
the owner, "yep works" (2026-12-06).

**0.4.1 (2026-12-06):** BugSack: "[ADDON_ACTION_BLOCKED] AddOn 'Keepbag' tried to call the
protected function" from `ShowCover` -> `pcall(cover.SetPassThroughButtons, cover)` when B
opened Keepbag in combat (0.4.0's key button runs Window.Toggle at once; pcall does not
silence a blocked action). Now SetPassThroughButtons is only called when the cover's choice
changes, and never in combat (COMBAT_OVER's refresh applies it). The stand-in now refuses it
in combat; tests cover B in combat and the vendor guard's pass-through.

**0.4.0 (2026-12-06): Keepbag takes the bag keys.** The owner chose this fix for the
QuestJunkSweeper stall (below) over turning off its bag marks or only reporting it. Every key
bound to OPENALLBAGS, TOGGLEBACKPACK, TOGGLEBAG1-5, TOGGLEREAGENTBAG, TOGGLEKEYRING gets an
override binding to `CLICK KeepbagToggleButton:LeftButton` (UI\Takeover.lua), so a key press
runs none of the game's bag functions or anyone's hooks on them. Re-applied on UPDATE_BINDINGS
(only when the keys really changed: overrides fire that event too), on SETTINGS (off = keys
given back), after combat (never set in combat). The key button toggles once per press
whether the binding clicks on key down, up or both. Vendors/mailbox still call OpenAllBags,
so QuestJunkSweeper still walks then. Its green checks on Keepbag's buttons need one walk per
session (Keepbag's buttons are permanent): unverified whether they still show. An issue draft
for its authors was written (kept outside this repo since 2026-12-07; the owner posts it). Seen in the game: the
owner, "b opens instantly" (2026-12-06). Still unchecked: vendor/mailbox openings (expected to
stall while QuestJunkSweeper walks), its green checks on Keepbag's buttons.

**0.3.5 (2026-12-06):** the owner: "the game hitches when bags are opened (it is not just
ours), can you see if you can figure out what is causing that?" Static look first: of the
installed addons, ForeverForge (repins the game's bag frames on `UpdateContainerFrameAnchors`),
RXPGuides 4.11.42 (`InventoryManager`: hooks ToggleAllBags/ToggleBag -> `InitializeBags`, which
only schedules work until its junk icons exist), QuestJunkSweeper, Mastercraft, MoveAny,
ForeverMail, Postbox and Auctionator touch the bags; nothing conclusive from reading. So
`/kb hitch` (Core.lua): a minute of every frame's time; per opening/closing (the game's bag
functions, whoever calls them) the slowest frame in the next second, with `C_AddOnProfiler`'s
LastTime for all addons, the whole game tick, and the top addons (that frame and the next).
Chat summary + `KeepbagDB.hitch` (read from the account's SavedVariables\Keepbag.lua after a
/reload). Waiting for the owner's run.

**0.3.6 (2026-12-06), the owner's first run** ("every close and open hitches it"; Glass look,
Keepbag taking over): 8 toggles, each one's slowest frame 730-830 ms (normal frame 13 ms),
with all addons' Lua in that frame only 0.1-0.2 ms; most toggles had a second 740-840 ms frame
about 1.0-1.1 s later, also with ~0 addon time. The frame after an opening showed Keepbag's
own Lua at 15-30 ms (its refresh: worth trimming later, but not the stall). So the stall is
not addon Lua. Ruled out by reading: Mastercraft's `collectgarbage("collect")` (only after an
AH scan); memory-count calls in Altoholic/DataStore options (only when their pages open).
Next: `/kb hitch test` toggles the bags itself 6 times, timing ToggleAllBags through
`C_AddOnProfiler.MeasureCall` (all Lua of an opening, the game's included) and listing the
>= 100 ms frames in the next 1.5 s with their offset and Lua memory (`KeepbagDB.hitchTest`).
Slow call = Lua (game bag code or a hook); quick call + slow frame = outside Lua.

**0.3.7, the owner's `/kb hitch test`:** the ToggleAllBags call itself took 747-827 ms every
time (open and close alike), making 3.7-6.0 MB of Lua garbage per call; Lua memory 578 ->
616 MB over the run (rising, no collection). The slow frame came 11-45 ms after the call (the
call's own frame), and a second 732-872 ms frame 992-1057 ms after, with no call of ours then.
So it is Lua inside the call, and (from the first run) not addon Lua by the profiler: the
game's own bag code, or something it calls. `/kb hitch parts` (0.3.7) times the pieces on
their own: Keepbag's window, backpack, each bag, the EventRegistry "ContainerFrame.OpenAllBags
/ CloseAllBags" messages, UpdateContainerFrameAnchors, OpenAllBags/CloseAllBags.

**0.3.8, the owner's `/kb hitch parts`:** OpenBackpack 828 ms (4.1 MB made; slow frames +38 ms
and +1047 ms), OpenAllBags 773 ms (it includes the backpack); every other bag 1.6-5.3 ms to
open (keyring shows as bag -1 on this client), every close 0-0.2 ms; the EventRegistry
messages and UpdateContainerFrameAnchors 0-0.1 ms; Keepbag's window 32 ms to show (2.8 MB:
trim later), 0.9 ms to hide. So: only the backpack's opening. Backpack-only code in Forever's
ContainerFrame.lua: `IsAccountSecured()` in its size, the currency tracker
(BackpackTokenFrame, Camelot Blizzard_TokenUI), the search box, money frame, portrait.
`/kb hitch backpack` (0.3.8) opens it and times each ContainerFrame_GenerateFrame step on the
backpack's frame plus those, twice each (`KeepbagDB.hitchBackpack`).

**0.3.9, the owner's `/kb hitch backpack`:** OpenBackpack 732 ms (4.1 MB), but every step of
ContainerFrame_GenerateFrame on the backpack's frame 0-3.2 ms (Update 3 ms, UpdateItems 2.5),
IsAccountSecured 0, currency tracker 0.1, search box 0, UpdateContainerFrameAnchors 0.1. So
the time is in the route: OpenBackpack -> ToggleBackpack -> ToggleBag(0) ->
ToggleBag_Individual, which alone asks `CanAutoSetGamePadCursorControl(true)` (and may call
`SetGamePadCursorControl(true)`); the other bags open through OpenBag_Individual, which
doesn't. No GamePad CVars in Config.wtf (defaults). `/kb hitch gamepad` (0.3.9) times that
question alone and the backpack opened by OpenBag(0) vs ToggleBag(0), and saves the gamepad
CVars (`KeepbagDB.hitchGamepad`).

**FOUND (0.3.9 run):** CanAutoSetGamePadCursorControl 0 ms; OpenBag(0) 4-8 ms, ToggleBag(0)
728-744 ms. Same game code, so the cost is a hook: **QuestJunkSweeper 0.5.2** (CurseForge
1799338, GPL-3.0, forgejo.speakspeak.net/helmet/wow-QuestJunkSweeper) hooks OpenAllBags,
OpenBackpack, ToggleAllBags, ToggleBackpack, ToggleBag (not OpenBag) -> `Q.OpenBagDiscovery`
-> `Discover` (Bags.lua ~1084): walks EVERY frame with EnumerateFrames (up to 50000, a `seen`
table = the 3.7-4 MB), and with budget 2 again after `DiscoveryAfter(1)` = the second freeze
~1 s later. It walks when `GenericNeeded()` (Bags.lua ~1361) is true: a catalogued bag addon is
loaded, or a discovered candidate button has no reader/native container (Keepbag's buttons,
once found), or no native bag frame is visible (Keepbag hides them). It has reader
integrations only for BetterBags, AdiBags, Baganator, EllesmereUIBags; no public API for
others. Its `Q.options.mark = false` (bag marks off) skips the walk. My earlier "not addon
code" (from the profiler's per-tick LastTime) was wrong: that reading missed the hook's time;
MeasureCall around the whole call is what caught it.

**0.3.3 (2026-12-06):** the owner: "the coin icon is too basic", "see if you can find an
ingame icon for it". The junk mark and the Junk button now use the game's own junk coin, atlas
`bags-junkcoin` (the template's `JunkIcon`, Forever's Mainline `ContainerFrame.xml`), 15 px in
the cell's top left where the game puts it. `Media\Coin.tga` only stands in when
`C_Texture.GetAtlasInfo` doesn't know the atlas. Seen in the game after a /reload: the owner,
"looks good" (2026-12-06, the first time Keepbag ran in the game; WoW had not been restarted
before). The rest of the in-game checklists below are still unconfirmed one by one.

**0.3.2 (2026-12-06):** the owner: "the addon should automatically detect default junk items
and mark them accordingly". It already did (every grey since 0.1.0; the owner had not seen it:
the game had not been restarted since Keepbag was first installed). Now the rule is exactly
the game's (`Data.GameJunk`: quality Poor and not `hasNoValue`, from
`ContainerFrameItemButtonMixin:UpdateJunkItem`, which is also what "Sell junk" sells): a grey
that can't be sold is no longer junk unless marked by hand. Hand marks still win either way.

**0.3.1 (2026-12-06):** the owner: "remove the ellesmere look". `UI\Adopt.lua` deleted, the
look and every `ns.Adopt` call gone from Look/Native/Options, its CREDITS row removed. A saved
`theme = "ellesmereui"` becomes "forever" (what it was built on) in `Migrate`, as Keepnet did
for its old ElvUI look. Don't bring it back unasked.

**0.3.0 also has (asked while the looks were being ported):** "make the bag bar also hidable in
the window. use a downward facing arrow to collapse it, with an upward one to pop it back up";
"the buttons in the bar, sort, pin, protect, junk, we need icons for them instead of just words.
the options button should be a cog". The arrow (`Media\Arrow.tga`, flipped by tex coords for
up) sits left of the search box and flips `settings.bagBar`, the same setting as the Options
check. Header buttons are 30x22 with a 16 px picture: `Media\Sort.tga` (new, bars), and the
marks each mode sets (pin and shield in their mark colours, repainted on THEME; coin in its
gold); Options is the game's `Interface\Buttons\UI-OptionsButton` cog, as Keepnet's live panel
uses. Names are in the tooltips. Unseen in the game: how the pictures sit on Forever's and
Windows 95's buttons.

**0.3.0 (2026-12-06): Keepnet's looks.** The owner's ask from 0.2.0: "theming options, the same
as keepnet". Keepnet's whole look engine is in: `UI\Look.lua` (was the slim copy; now
Keepnet's `Widgets.lua`, still `ns.Look`), `UI\Round.lua`, `UI\Retro.lua`, `UI\Native.lua`,
`UI\Adopt.lua`, and `Media\RoundFill4/8`, `RoundRing4/8`, `GlassShadow8.tga` copied unchanged.
Same look keys, schemes, names, defaults and behaviour as Keepnet (look "keepnet", scheme
"keepnet", Overpass; colours change at once, another way of drawing asks for a /reload through
`KEEPBAG_RELOAD_FOR_THEME`). The options window now has two tabs: General (as before, less
Size) and Appearance (Keepnet's tab less the live-panel parts: look, colours, accent + swatch,
"Windows" opacity / Glass tint, Size of the bag window, thin borders, font, reset).
Decisions:
- Settings under Keepnet's names (`theme`, `schemes`, `accentMode`, `accentColor`,
  `windowOpacity`, `glassWindow`, `borders`, `font`). Keepbag's item border style moved from
  `borders` to `itemBorders`; `Data.Load` moves an old word value across (tested).
- Both Keepbag windows are group "window": one opacity setting for both (Keepnet's second,
  the live panel's, has no use here). Size stays Keepbag's own `scale` (bag window only),
  shown on the Appearance page as Keepnet shows its size there.
- Cells, ghosts' cells and the bag bar are skinned as item slots (`kind = "slot"`), the
  windows as "window". Cell colours now come from the look (PaintBack only draws the bag
  icon); `Window.Repaint` on "THEME" repaints the pin marks, the picked item's edge, the hint
  and the bag bar's kind edges.
- Forever and Windows 95 bring their own title bar: `W.TitleBar(window, title, onClose,
  holder)` puts the title there, and `W.ChromeTop(window)` (22) moves the bag bar and header
  down. In Windows 95 a mode button stays pressed in (Keepnet's `Retro.Latch`) instead of the
  accent line.
- Keepbag's own pieces kept on top of Keepnet's: `W.Toggle`, `W.Grip` (dots via `W.Faint`),
  `W.TitleBar`, `W.Movable`, `W.EditBox(parent, width, placeholder, onChange)` (built on
  Keepnet's text box, now `W.TextBox`, so it is the game's own in Forever), `W.MARKS`,
  `W.KINDS`. Left out as unused: Keepnet's table, column heading, item button, menu, bar
  filling. `W.IconButton` kept (for the header's coming icon buttons).
- Retro tries `Media\W95FA.otf` as Keepnet does; neither addon bundles it (falls back to the
  game's Arial Narrow).
Not seen in the game (offline tests only, `test_looks.lua`): everything above. Worth a look:
the Forever window's title bar height against the 22 px offset; the native close button;
the native tabs hanging under the options window; Glass cells (9 % white patches) over a bright
scene; Windows 95 cells (sunken) with the game's item buttons on top; EllesmereUI untested
without the suite.

**0.2.2 (2026-12-06):** the owner: "instead of tinting the slots by the colour for reagent/ammo
etc etc. there are icons ingame i think which can be used". Forever's own combined bag
(Camelot `ContainerFrame.lua`: `ShouldUseBagIconForEmptySlot` = `IsCombined()`) shows the bag's
own icon, desaturated and dimmed, in its empty slots; Keepbag now does the same for special
bags only (normal bags stay plain, else every cell would carry a backpack). Tints removed from
cells; W.KINDS still colours the bag-bar borders. Also "search should be names only": it
already was (decision confirmed, no change).

**0.2.1 (2026-12-06):** the owner: "the reagent and quiver bag slots, should always be the last
rows regardless of the layout selected". `Layout.Sections`: normal bags fill the window (pins
and sort as before); then each special kind (Bags.KINDS order: reagent, profession, soul,
quiver, ammo, keyring) gets its own rows, each starting a new row, slots in the window's order
within it. Applied to every special kind, not only reagent and quiver (my reading: same reason
for all of them). Pins can't go into, or come from, those rows (chat says why). Offline tests
pass; not seen in the game.

**0.2.0 (2026-12-06): built on the owner's asks the same day, after "ok that looks good" for
0.1.0 (only its screenshots/description seen, not the game). Offline tests pass (109 checks);
NOT seen in the game.** Asks, in order: "a proper options window, not the dropdown. a minimap
icon, a listing under options > addons which opens the settings window"; "a search ... text bar
at the top right ... dims every icon except what matches ... live and not wait for complete
words"; "scalable with a drag pin, which also adjusts columns and rows on the fly"; "the option
to make the item colours more visible ... glow/thickness increase"; "above the name ... a
version of the bag bar in our own colours (with a setting toggle it on and off) ... click a
specific bag it gets removed as visible or added as visible"; "the slot icons should have a
differentiation for what is normal bags and what are reagent bags, quivers and keyrings";
"theming options, the same as keepnet" (NOT done yet: next); "the blizzard bag bar should be
hidden as well".

What 0.2.0 has (details in the code's comments):
- `UI\Options.lua`: the options window (Window: cells across, rows shown, size, search box,
  bag bar; Item borders: Game's / Thick / Glow + thickness; Behaviour: bag key, sort on every
  change, buy back, hide the game's bag bar, minimap button; Pins: take every pin off). A page
  under Options > AddOns (Settings.RegisterCanvasLayoutCategory, present on this client) with
  a button that closes the game's settings and opens Keepbag's.
- `Minimap.lua`: Keepnet's minimap button, adapted (left: bags, right: options; LibDBIcon when
  someone else loaded it). Addon-menu entry in the TOC. Icon: `Media\Icon.tga` (a pouch with a
  gold shield, Keepnet's icon colours; `tools\make_art.py`).
- Search: substring of the item name, case-insensitive, every keystroke; non-matches (and
  empty slots) at 22% alpha; cleared when the window closes. Name only (not type): typing
  "cloth" would otherwise light every cloth armour too; easy to add if wanted.
- Sizing corner: width -> columns (6-24), height -> rows shown (2-40), live; the window is then
  held by its top left. More rows than shown: the grid is in a ScrollFrame, the wheel scrolls
  by a row, a thin accent bar shows where.
- Bag bar: `Bags.List()` incl. the keyring (when `C_ActionBar.ShouldShowKeyring()`); click
  hides/shows a bag (`KeepbagCharDB.hiddenBags`); hover dims other bags; dropping a bag/item
  calls `PutItemInBag(invSlot)` / `PutItemInBackpack()`, dragging calls `PickupBagFromSlot`
  (unproven on this client).
- Kinds: `Bags.Kind` from `GetContainerNumFreeSlots`' family flags (1 quiver, 2 ammo, 4 soul,
  256 keys, other = profession) + reagent bag + keyring. Empty cells tinted, sort groups the
  empties by kind (normal first). Free count = normal bags; tooltip lists each kind.
- Item borders: four strips on the cover in the quality colour (uncommon and up) or quest gold;
  "glow" adds `Media\Glow.tga` (additive). Default stays "game".
- The game's bag bar (`BagsBar`) under the hidden frame while "Hide the game's bag bar" is on
  (default); back at once when turned off; only out of combat.

To see in the game, on top of 0.1.0's list: the minimap button and its two clicks; Options >
AddOns > Keepbag; the options window's sliders and boxes; search while typing; dragging the
corner; the wheel; the bag bar (icons right? keyring icon?); putting a bag on through it; that
the game's bag bar is gone and Edit Mode doesn't complain; thick/glow borders.

**0.1.0 (2026-12-06): the first build. Bags only. Passes the offline tests; NOT yet seen in the
game.** The owner: "create a new addon for wow call it keepbag for now. combine all bags, into a
single window. start with the look that is the default keepnet look. I want a sort function,
the option to lock items into a specific spot in the window. mark gear as protected/unprotected,
to prevent it from selling by mistake. markers for what is junk items." Then: "we will first make
the bags work, then we will expand to bank and guild bank".

To see in the game (first run):
- The bag key and the bag buttons open Keepbag, not the game's bags; a vendor opens it and
  closes it again; bags opened by hand stay open after the vendor.
- Items show with their icons, counts, quality borders, cooldowns, quest marks, new-item glow;
  right-click uses, at a vendor sells; drag and drop, split stacks (Shift-click) work; using a
  potion from it in combat works (no "action blocked").
- The game's own bags never show (also after a full-screen window such as the world map).
- Sort, Pin, Protect, Junk as described in README.
- At a vendor: right-click on a protected item says it is protected and doesn't sell; the left
  click still picks it up. A protected item sold some other way should be bought straight
  back: easiest test is to protect a grey item and press the vendor's own "Sell junk" button.
- The empty-slot look: Keepbag hides the game's slot frame (NormalTexture) and draws its own
  cells; whether the game's empty-slot picture still shows is unknown.

Open questions:
- Does `BuybackItem` work from an event without a click on this client? The wiki lists no
  restriction and BagItemLock says it does this; unproven here. If it is blocked, chat says
  the item is on the Buyback tab.
- `SetPassThroughButtons` (left clicks pass the vendor guard): if this client refuses it, the
  guard takes left clicks too (the protected item can't be picked up at a vendor). Harmless.

## Design (0.1.0)

**One window, display-only order** (replaced in 0.5.0 by bag order and the game's Clean Up
Bags; kept here for the history). Every bag slot has a cell; `Layout.lua` decides which. The
real items never move: sorting is a new order of slot names (`KeepbagCharDB.order`), so it is
instant, works in combat and has none of the item-by-item shuffling of a real sort (which also
fights the server and other addons). The cost: the game's bags and other bag addons still see
the real order. Between sorts the order is kept, so the window behaves like a bag (a sale
leaves a gap where the item was, loot lands in an empty cell). "Sort on every change" is an
option (off by default: items jumping while you loot is the usual complaint about always-sorted
bags).

**Pins** ("lock items into a specific spot"): item key -> cell, per character. One stack of the
item is always shown in its cell; sorting flows round it. With none in the bags, the cell is
kept and shows the item faded ("ghost"), so the spot stays reserved. Other stacks of a pinned
item flow like any item (my choice; simplest to explain). A pin past the end of the grid makes
the grid longer, with blank gaps. One pin per cell.

**Marks are by kind of item** (`Util.ItemKey`): item ID, plus the random-suffix number (the
link's 7th field) when there is one, so "of the Bear" and "of the Eagle" are told apart. Enchant,
gems and level-at-drop are left out so enchanting or levelling doesn't lose a mark. So
protecting one copy protects every copy. Marks (protected, junk) are account-wide in
`KeepbagDB`; pins and order per character in `KeepbagCharDB`. Junk = grey, plus marked, minus
kept greys, minus protected.

**Marking by modes, not modifier clicks.** Pin / Protect / Junk are toggle buttons. While one is
on, Keepbag's own cover over every button takes the clicks, so nothing can be used or sold by a
marking click, and Keepbag never has to touch the game button's click code (which would taint
item use in combat).

**Protection, two guards** (`Protect.lua`): (1) at a vendor the cover over a protected item takes
the clicks (left clicks passed through where the client allows) and says why; (2) any protected
item that appears on the buyback list during this visit is bought back at once
(`BuybackItem`), whatever sold it. Items already on the list when the vendor opened, or
protected after being sold, are left alone. Needs enough money (it is the price it sold for).
The game's "Sell junk" button (`C_MerchantFrame.SellAllJunkItems`) can't be stopped by any addon;
guard 2 covers it.

**Buttons** (research 2026-12-06, see CREDITS): the game's own `ContainerFrameItemButtonTemplate`
(an `ItemButton`), parented to a plain frame per bag whose ID is the bag (the template's
`GetBagID` reads `self.bagID or self:GetParent():GetID()`); `SetID(slot)`. Never set `.bagID` or
override a method: the client's own comment says bagID set from addon code taints item use.
Every button is made at login and stays its slot's for good (Bagnon's fix for "action blocked"
on Forever). Drawn with the same calls in the same order as the game's own bags
(`ContainerFrameMixin:UpdateItems`), minus the game's junk coin.

**Take-over** (`UI\Takeover.lua`): the bag functions are followed with `hooksecurefunc`, never
replaced; the game's bag frames go under a hidden frame, and again after
`ContainerFrame_SetFullScreenFrame`/`_Clear` (the client reparents them there). A toggle
outweighs the opens/closes it makes on the way; `CloseAllBags(frame)` only closes what that
frame opened (as the game does).

**Look**: Keepnet's default look only (flat, scheme "Keepnet", Overpass), in `UI\Look.lua`, a
slim copy of Keepnet's `Widgets.lua`. Since 0.3.0 all of Keepnet's looks (see RESUME HERE);
a change to Keepnet's look engine can be carried over file by file (names: `ns.Widgets` ->
`ns.Look`, `keepnet...` frame fields -> `keepbag...`, Keepnet's `W.EditBox` -> `W.TextBox`).

**Not in 0.1.0**: bank, guild bank (next, after the bags work), keyring (Forever has one:
`C_ActionBar.ShouldShowKeyring()`, bag -2), search, a sell-junk button (the owner uses
JunkSellerForever), new-item highlight beyond the game's glow, equipment-set protection.

**The owner's other bag addons**: LazyBags (combined bag + "drag-to-protect socket" + auto-sell,
All Rights Reserved) was in the AddOns folder at the start of this session and gone minutes
later; the owner pointed at it for its protection feature. JunkSellerForever (sells greys,
Alt-click keep/force) is installed: it sells greys, so a grey the owner protects would be sold
by it and bought back by Keepbag; better to also keep such an item in JunkSellerForever.

## Log

- 2026-12-09: 0.10.15: the guild bank's shade on the bags is cleared when the game's frame is really hidden (0.10.7's single redraw did not hold in the game).
- 2026-12-09: 0.10.14: optional rule "gear I have outgrown is junk" (soulbound, under 3/4 of the worn item's level).
- 2026-12-09: 0.10.13: the seller never sells quest, refundable or equipment-set items, 12 stacks a sale, cheapest first; optional rule "gear I can't use is junk".
- 2026-12-09: 0.10.12: sells junk (option + /kb selljunk), other characters' banks (account-wide copies, list beside Bank), two button rows, Forever bottom line lifted.
- 2026-12-08: 0.10.6: a money line within 5 s of the newest loot window closing belongs to it (0.10.5's amount rule caught 2 of 7 in the game); `wait` and goldLooseLog say when lines come.
- 2026-12-08: 0.10.5: a money line that comes after its loot window closed (every one does on this client) counts by that window's kind; found with 0.10.4's `paid`.
- 2026-12-08: 0.10.4: the loot log notes what the game paid beside the coins read (0.10.3 seen in the game: no unreadable money line, 8 of 33 windows still read nothing).
- 2026-12-08: 0.10.3: the faults of the whole-addon review fixed (money text, bag events, pins with sections, gold notes, looks); offline tests only.
- 2026-12-07: 0.10.1 + 0.10.2: Alt + right-click moves every stack of an item (bank, guild bank).
- 2026-12-07: 0.10.0: the guild bank window (one tab at a time, copies per guild, Options > Banks).
- 2026-12-07: 0.9.4: bags opened before the bank stay open.
- 2026-12-07: 0.9.3: the bank's own scale, icon size and padding (Options > Banks).
- 2026-12-07: 0.9.2: the bank remade for Forever's tab bank (right click in and out, money); bags follow moves again.
- 2026-12-07: 0.9.1: the gold window shows its version at the foot, beside New Session.
- 2026-12-07: 0.9.0: the bank: its own window at a banker, and anywhere as last seen.
- 2026-12-07: 0.8.2: gold window: own size slider, collapses to two lines.
- 2026-12-07: 0.8.1: icon size and padding sliders beside the window scale.
- 2026-12-07: 0.8.0: sections for item types (Quest Items, Gear, Food and Drink, Professions), off by default.
- 2026-12-07: 0.7.7: a line under the bag window title (3/4 wide).
- 2026-12-07: 0.7.6: "Hover for tracking" / "Right Click to reset" round the money.
- 2026-12-07: 0.7.5: pin, protect and junk marks are the game's own padlock, shield and coins.
- 2026-12-07: 0.7.4: the gold window clock ticks every second (figures still every 5 s).
- 2026-12-07: 0.7.3: session time as a growing h:mm:ss clock.
- 2026-12-07: 0.7.2: the gold window sizes itself to its figures.
- 2026-12-07: 0.7.1: openings count only of looted items; switch for items handed over.
- 2026-12-07: 0.7.0: gathering (mining, herbalism, skinning) on a line of its own.
- 2026-12-07: 0.6.5: clams are trade goods here; only ore and herbs count as taken apart.
- 2026-12-07: 0.6.4: New Session button, centred.
- 2026-12-07: 0.6.3: looted clams count; slots laid out before an opening in combat; loot log.
- 2026-12-07: 0.6.2: a line under the gold window's title.
- 2026-12-07: 0.6.1: things to open count nothing themselves, only their contents.
- 2026-12-07: 0.6.0: gold per hour from loot (see RESUME HERE). New test `test_gold.lua`.
- 2026-12-07: 0.5.0: bag order, Sort = the game's Clean Up Bags, kind outlines (see RESUME HERE).
- 2026-12-06: 0.3.0: Keepnet's looks (ported by a background agent, reviewed), header pictures,
  bag-bar fold arrow. New test `test_looks.lua`.
- 2026-12-06: 0.3.0 (see RESUME HERE). New test `test_looks.lua` (each look built after a
  reload, scheme changes recolouring the bag window, the reload question, the Appearance page);
  the stand-in game got colours, the game's templates, the colour picker, the reload popup and
  `Stub.reload()`. `test_window_v2.lua` uses `itemBorders`.
- 2026-12-06: 0.2.0 (see RESUME HERE). New test `test_window_v2.lua`.
- 2026-12-06: 0.1.0 built. Tests: `test_layout.lua` (sorting, pins, ghosts, bags changing),
  `test_window.lua` (the whole addon in the stand-in: modes, marks, vendor guards, buyback,
  take-over, combat, columns).
