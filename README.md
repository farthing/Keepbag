# Keepbag

All your bags in one window, for World of Warcraft: Forever. In the looks of
[Keepnet](https://github.com/farthing/Keepnet), the same author's fishing addon
([on CurseForge](https://www.curseforge.com/wow/addons/keepnet)).

- **One window** for the backpack and every bag you wear. The bag keys open it directly
  (whatever keys you have bound to the bags: Keepbag takes them over, so the game's own bag
  code and other addons' hooks on it don't run on a key press); a vendor or the mailbox open
  it in place of the game's bags.
- **Bag order**, as the game shows its bags: the backpack's slots, then bag 1's, bag 2's and
  so on, each item where it really is.
- **Sections for item types** (Options > General > Window, off by default): Quest Items, Gear,
  Food and Drink and Professions each get rows of their own under the rest of your bags, with a
  heading, in bag order. Pinned items stay in their cells and empty slots stay at the top.
- **Bank** (0.9.0): at a banker Keepbag's bank window opens in place of the game's, with the
  same look and tools (search, sort with the game's Clean Up Bank, pins of its own, marks,
  sections, a bag bar where bank bag slots not bought yet show red and can be bought, the
  money kept in the bank). Right-click moves an item into the bank or back out;
  **Alt + right-click moves every stack of that item** at once. Every
  visit is remembered: the Bank button in the bag window (or `/kb bank`) shows your bank
  anywhere, as you last saw it (read-only; **Shift + click links an item in chat**, Ctrl + click tries it on). **Your other characters' banks** are in the list
  beside the Bank button, each as that character last saw it (a character is listed once it
  has logged in with Keepbag after a visit to a banker). Options > Banks has its own size,
  icon size and padding, and "Open Keepbag's bank at a banker" to turn it off.
- **Guild bank** (0.10.0): at the guild vault Keepbag's guild bank window opens in place of
  the game's, one tab at a time as the game shows it, with the tabs as its bar (the guild
  leader can buy the next). Search, pins (per tab), marks and sections as in the bags; right
  click takes an item out, the guild's money is shown, with two buttons left of it: arrow
  up to deposit, arrow down to withdraw (a click on the money deposits too, a right-click
  withdraws). Every tab you open is remembered for every character in the guild: the Guild
  bank button in the bag window (or `/kb guild`) shows it anywhere, as last seen. Options >
  Banks has its size settings and the switch. Alt + right-click moves every stack of an item
  in the tab shown to your bags, or from your bags into the tab (a stack every half second:
  the guild bank refuses faster moves).
- **Sort** with one click: the game's own Clean Up Bags, which really moves the items.
- **Sort only the junk** by value: the junk changes places among the slots it
  already holds, cheapest stack first; click again for the most valuable first.
- **Pin** an item to its own cell. It is always shown there, wherever it really is, and the
  other slots flow round it in bag order. While you have none of it, the cell stays free and
  shows the item faded, so the spot is kept for it.
- **Protect** gear (or anything) from being sold. At a vendor a right click on a protected
  item does nothing but say it is protected. If it gets sold another way (the game's own bags,
  another addon's junk selling), Keepbag buys it straight back and tells you.
- **Junk** is marked by itself (an orange corner): every grey item that sells (the game's own idea
  of junk, what its "Sell junk" sells), plus anything you mark yourself. You can
  also keep a grey item off the junk list. A protected item is never junk.
- **Sell junk** (the part "Keepbag: Junk Seller", see Parts below): Options > General > Junk >
  "Sell junk when a vendor opens" sells everything
  with the junk mark when you open a vendor, and `/kb selljunk` does it at a vendor whenever
  you like. It is off until you switch it on. Protected items and greys you keep stay, and
  so do quest items, items you can still hand back to their vendor and items in an equipment
  set. It sells 12 stacks at a time (what the Buyback tab holds; "Sell 12 stacks at a time"
  turns that off), cheapest first.
- **Quest leftovers** (the part "Keepbag: Quest Junk", see Parts below; needs Questie): quest
  items that no quest of yours wants any more get a mark, a yellow corner for a leftover and
  a dotted one for one to check yourself, and the tooltip says why. The button with the
  yellow corner in the bag window deletes the leftovers, one stack a click (the game
  allows no more), naming the next stack before you click. A right click lists them in chat.
  Kept, always: an item of a quest you are on, have not done or can do again, an item with a
  use, a rare or better item, and anything you protected.
- **Gear I can't use is junk** (Options > General > Junk, off until you switch it on):
  soulbound weapons and armour your character can't use (the wrong kind of armour, a weapon
  you have no skill for, another class's) get the junk mark. Keep one with the Junk button.
- **Gear I have outgrown is junk** (same place, off until you switch it on): soulbound
  weapons and armour with an item level under three quarters of what you wear in the same
  slot. Trinkets, tabards, shirts, fishing poles and items with a Use effect are left alone.
- **Search** box at the top right: type part of an item's name (names only) and everything
  else dims, letter by letter.
- **Sizes** (Options > Appearance > Size): the window's scale, the icon size (24 to 56 px; the
  game's own is 37) and the padding between icons (0 to 12 px).
- **Size a window with the mouse**: hold the right mouse button on any Keepbag window's own
  background (title, edge, the gaps between cells) and drag; right or down is bigger, left or
  up smaller. The bags, the bank, the guild bank, the options and the gold window all do this.
- **Size it by the corner**: drag the bottom right corner sideways for more or fewer cells
  across, up and down for more or fewer rows; with more rows than shown, the mouse wheel
  scrolls.
- **Bag bar** above the title, in Keepbag's colours: click a bag to hide its slots from the
  window or show them again; with the mouse on a bag, every other bag's slots dim. Drop a bag on
  it to put it on, drag one off to take it out. The game's own bag bar is hidden.
- **Kinds of bag**: empty cells of special bags (reagent bag, profession bag, soul bag,
  quiver, ammo pouch, keyring) show that bag's own icon, faded, as the game's combined bag
  does, and every slot of a special bag, full or empty, is outlined in its kind's colour (the
  same colour as its bag on the bag bar); normal bags' cells stay plain. Each kind has rows
  of its own at the bottom of the window: arrows stay in the quiver's rows,
  reagents in the reagent bag's. The keyring is in the window too. The free count is for normal
  bags; its tooltip has the others.
- **Item borders** you can see: thick borders in the quality colour (green, blue, purple,
  orange; quest items gold), with a glow if you like.
- **Looks**: the same choices as Keepnet's Appearance tab, on the options' Appearance page:
  the look (Keepnet, Keepnet rounded, Glass, Windows 95, Forever = the game's own windows),
  its colours (Keepnet's seven including Matrix, Glass's six, Windows 95's
  nineteen), the accent (the colours' own, your class colour, or your own), how solid the
  windows are (or how dense the Glass tint), thin borders, and the font (Overpass, the game's,
  or any font another addon shares). Colours change at once; another look reloads the
  interface (it asks first).
- **Gold per hour from loot and quests**: hover over the money at the bottom of the window. Coins and
  items looted this session, the items at vendor price and at auction price side by side, each
  per hour, split into **Loot** (kills, chests, things opened, coins), **Gathering** (veins you
  mine, herbs you pick, corpses you skin: told by your own cast just before the loot),
  **Quests** (the coins and the reward items of quests you hand in) and the
  **Total**, and the items worth the most. Counts corpses, herbs and ore, chests, rolls won, and
  whatever comes out of things you looted and open (clams, lockboxes; the things themselves
  count nothing, so opening one only ever adds). Other items handed to you, and
  what comes out of things you bought or were sent, count only with Options > "Count items
  handed to you" (off by default; purchases at a vendor never count). Leaves out fishing, anything that
  comes out of something you fished up, and things you take apart (disenchanting and the
  like). Purchases and mail aren't loot. The session starts at login, carries
  on through /reload, and its clock stops while you are AFK; right-click the money for a new
  session. The same in a small window of its own: left-click the money, Options > "Show the
  gold-per-hour window", or `/kb gold`; its - button collapses it to two lines (the time and the total per hour), + opens
  it again, and Options > Appearance > Size > "Gold window" sets its size. Each character keeps for itself whether the
  window shows, and where, as it does every setting. Auction prices come from the addon chosen under "Prices from" (Automatic: the
  first installed of Auctionator, TradeSkillMaster, Auctioneer, aux, RECrystallize, Oribos
  Exchange); grey and soulbound items, and items it has no price for, at vendor price.
- **Options window** (Options button, `/kb options`, right click on the minimap button, or the
  game's Options > AddOns > Keepbag) with General, Appearance and Banks pages, and a **minimap
  button**.

## Which games

Forever, and the Classic games: Classic Era, The Burning Crusade Classic (Anniversary), Wrath
of the Lich King (Titan Reforged) and Mists of Pandaria Classic, from one download. So far it
has only been run on Forever; on the Classic games it was written and checked against the
game's own interface files (`tools\check_clients.py`), and waits for its first run there.
What differs on the Classic games: the bank is the older one (its own slots and bank bag
slots; no money in the bank), the game has no Clean Up (no button for it), the keyring shows
where the game has one, and Classic Era has no guild bank.

## Parts

Keepbag comes as three folders. `Keepbag` is the bag addon. The other two are parts of it
that take items out of your bags for good, each an addon of its own that needs Keepbag:

| Part | What it does |
|---|---|
| Keepbag: Junk Seller (`Keepbag_JunkSeller`) | Sells the junk at a vendor. |
| Keepbag: Quest Junk (`Keepbag_QuestJunk`) | Marks and deletes leftover quest items. Needs Questie. |

Both are listed under Keepbag in the game's AddOns list (the button on the character
screen, or the game menu). Untick one and nothing of it runs: no button, no option, no
selling or deleting.

## Problems and ideas

Open an issue at https://github.com/farthing/Keepbag/issues ("Report a problem" or "Suggest a
feature"). That is the one place for them.

## How to use

| Button | What it does |
|---|---|
| Sort (bars) | Cleans up the bags (the game's own sort). |
| Sort junk (bars with the junk mark) | Sorts only the junk, by what a vendor pays for each stack, within the slots junk already holds. First click: cheapest first. Next click: most valuable first. |
| Pin (the blue corner) | While on: click an item, then the cell to pin it to. Click a pinned item twice to unpin it; right-click a pinned cell to unpin it. |
| Protect (the green corner) | While on: click items to protect them or take the protection off. |
| Junk (the orange corner) | While on: click items to mark them as junk or take the mark off. |
| Quest leftovers (the yellow corner; only with the Quest Junk part) | Deletes one stack of leftover quest items per click. Its tooltip names the stack first. Right click: lists them in chat. Dim when there are none. |
| Bank (second row) | Shows or hides your bank: the bank itself at a banker, as last seen anywhere else. |
| Whose bank (the list beside it) | Shows another of your characters' banks, as that character last saw it. |
| Guild bank | Shows or hides your guild bank. |
| Options (cog) | Opens the options window. |
| Arrow, left of the search box | Down: folds the bag bar away. Up: brings it back. |

The buttons are pictures; each names itself when the mouse is on it. A button that puts a
mark on shows that mark.

While Pin, Protect or Junk is on, clicks in the window only mark: nothing is used or sold.
Click the button again to go back to normal.

Marks: a small coloured corner on the item's cell. Orange, top left = junk. Green, top
right = protected. Blue, bottom left = pinned. Yellow, top left = a quest leftover (with the
Quest Junk part; dotted = check it yourself).

Slash commands: `/kb` (or `/keepbag`) opens and closes the window, `/kb sort`, `/kb sortjunk`, `/kb selljunk` (at a vendor), `/kb options`, `/kb welcome` (what Keepbag does, and its commands),
`/kb gold` (the gold-per-hour window; `/kb gold reset` starts the session again), `/kb bank` (your
bank, anywhere: as last seen away from a banker), `/kb forgetbank NAME` (takes a deleted character's bank off the list), `/kb guild` (your guild bank, likewise), `/kb minimap`,
`/kb columns N`. For tracking down stalls when bags open: `/kb hitch` (records
a minute of openings), `/kb hitch test`, `/kb hitch parts`, `/kb hitch backpack`,
`/kb hitch gamepad`; results go to chat and to the saved file.

Marks (protected, junk) are each character's own and go by kind of item: every copy of it
that character holds carries the mark. A character new to Keepbag starts with none. Random "of the ..." items are told apart by their ending. Pins and hidden
bags are each character's own, and so is every setting in the options: a character new to
Keepbag starts like the one you played last.

## Also by me

- [Keepnet](https://github.com/farthing/Keepnet): fishing with one key, a live panel and a history of every session.
- [Keepglow](https://github.com/farthing/Keepglow): Bartender4 buttons that light up when they are worth pressing.
- [KeepBug](https://github.com/farthing/KeepBug): catches the errors of your addons and lists them, ready to copy for a report.

## Development

- `Keepbag\` is the addon; `Keepbag_JunkSeller\` and `Keepbag_QuestJunk\` are its parts,
  addons of their own that reach it only through `KeepbagAPI` (`Keepbag\Plugins.lua`).
  `tools\install.ps1` copies all three into the game.
- Tests: `.venv\Scripts\python tests\run_tests.py` (Lua 5.1 through `lupa`; `tests\wowstub.lua`
  stands in for the game). They prove Keepbag's own logic, not the real client.
- `tools\make_art.py` draws the marks in `Keepbag\Media`.
- `DEVLOG.md` has the state of the work and the decisions.

MIT licence. Credits in `CREDITS.md`.
