# Changes

What changed for players, newest first. The section for a version becomes the changelog of
its file on CurseForge (`tools\release.py --upload`, or `--notes` to paste into the site's form).

## 0.15.2

- **Junk rules:** gear is no longer judged before the game has its details. With both gear rules on, an
  old item with a "Use:" effect could count as outgrown junk, and gear you can't use could be missed.
- **Quest item cleaner:** when Questie fails to answer about a quest, the items are only listed "to
  check", never as ones to delete.
- **Buying back:** a protected item that is sold is noticed also when the Buyback tab is full of the
  same thing, and Keepbag says so when your bags are too full to take it back.
- **Junk seller:** quest items, refundable items and equipment sets are checked again before each sale,
  and stacks you moved yourself are no longer counted as sold.
- **Guild bank:** a quick change of tab on a slow server no longer empties the remembered copy of a tab.
- A damaged saved file no longer stops Keepbag: what can't be right is dropped, the rest stays.

## 0.15.1

- New: **link items in chat from a remembered bank**. Away from the bank, Shift + click an item while
  you are typing in chat to link it; Ctrl + click tries it on. Your other characters' banks and the
  remembered guild bank tabs do it too.

## 0.15.0

- New: **a welcome window** the first time you use Keepbag: what it does, the quick commands, and
  where the game's own bag buttons went, with a button that brings them back. If you already
  use Keepbag it doesn't come up by itself; `/kb welcome` shows it any time.

## 0.14.2

- Fixed: the guild bank away from the vault, when your characters have different ranks. After
  a visit by a character whose rank may not view a tab, that tab was greyed and could not be
  clicked on any of your characters, though its contents were still remembered. A tab whose
  contents are remembered can now always be shown, as last seen.

## 0.14.1

- Fixed: an error every second from the gold counter during boss fights and other moments when
  the game hides from addons whether you are AFK. The counter's clock also stood still
  meanwhile, which made gold per hour read too high. It now runs on.

## 0.14.0

- New: **change a guild bank tab's name and icon** from Keepbag's guild bank window. At the
  guild bank, right-click the tab: the game's own icon picker opens beside the window. You
  need a rank that may edit the tabs; the tab's tooltip says so when you can.

## 0.13.3

- **The marks are each character's own too**: protected, junk, greys you keep, and pins in
  guild bank tabs. Protecting or junking an item on one character no longer does so on the
  others.
- Nothing is lost when you update: each of your characters starts with the marks you had. A
  character new to Keepbag starts with none.
- Mind this when you send gear to another character: it is not protected there until you
  protect it there.

## 0.13.2

- **Every setting is now each character's own**: the look and its colours, the sizes, cells
  across and rows, the bag bar and search box, the junk rules, selling junk, where prices
  come from, the minimap button, and whether the gold window shows. What you change on one
  character no longer changes the others.
- Nothing changes when you update: each of your characters starts with the settings you had.
  A character new to Keepbag starts like the character you played last (without the gold
  window).
- The protected and junk marks were still for the whole account in this version (they are
  each character's own from 0.13.3).

## 0.13.1

- Fixed: the gold window came back on a character you had closed it on. Whether it shows was
  one setting for the whole account, so the character you logged off last decided for all of
  them. Each character now keeps this for itself: closed on one stays closed there, open on
  another stays open there. Your characters start with what you had, so the first time you
  may have to close it (or open it) once more; a character new to Keepbag starts without it.

## 0.13.0

- New: Keepbag also loads in the Classic games: Classic Era, The Burning Crusade Classic
  (Anniversary), Wrath of the Lich King (Titan Reforged) and Mists of Pandaria Classic. One
  download for all of them. **It has not been tried in those games yet**: it was written and
  checked against their interface files only. Forever is unchanged.
- In the Classic games the bank is the older one: the bank's own slots and up to six or seven
  bank bag slots. Keepbag's bank window shows it the same way as on Forever, as last seen when
  you are away, and a bank bag slot is bought from the red slot on the bag bar with the game's
  own question.
- The Classic games have no Clean Up of their own, so the clean up button is not shown there.
  Sorting junk by value works everywhere.
- The keyring shows where the game has one (not in Mists of Pandaria Classic), once the
  character holds a key.
- Classic Era has no guild bank, so there is no guild bank window there.

## 0.12.4

- New: **size any window with the mouse.** Hold the right mouse button on a window's own
  background (its title, its edge, the gaps between the cells) and drag: to the right or down
  makes it bigger, to the left or up smaller. The left button still moves it, and a right
  click on an item does what it always did. This works on the bags, the bank, the guild bank,
  the options and the gold window (whole or collapsed). The bags, the banks and the gold
  window use the same size as their slider in Options; the options window has a size of its
  own now. Not in combat.
- Changed: the addon's icon is sharper. It is drawn from a much larger picture and saved with
  smaller copies of itself, the way the game's own icons are, so the minimap button and the
  addon list each get a smooth picture. The pouch fills its tile.

## 0.12.3

- Changed: **buying a guild bank tab** from Keepbag's guild bank window goes through the
  game's own Purchase button too, as buying a bank bag slot does since 0.12.2.

## 0.12.2

- Fixed: **buying a bank bag slot** from Keepbag's bank window. A click on a red slot asked
  the game's question, but Yes did nothing and the game reported an error ("tried to call
  the protected function 'PurchaseBankTab()'"). The click now goes through the game's own
  purchase button, so the slot is bought.

## 0.12.1

- Changed: the gold-per-hour window **opens upward**. Collapsed to its two lines, it keeps
  its bottom edge where it is; the + grows the whole window up from there, and the - folds
  it back down onto the same spot. A place saved by an earlier version is kept on screen.

## 0.12.0

- New: **quests have a line of their own in the gold tracking.** A quest you hand in counts
  its coins and its reward items (at vendor price and at auction price, as loot does) on a
  **Quests** line, beside Loot and Gathering and inside the Total: in the tooltip of the money
  and in the gold-per-hour window. Quest rewards count there whether or not "Count items
  handed to you" is ticked; that option is now only for other things the game hands you.
- Changed: the tooltip's heading reads "Gold this session", and "Coins" includes the coins
  quests paid.

## 0.11.3

- Removed: the old mark pictures (coin, shield, padlock, and the Quest Junk part's
  struck-through exclamation mark). The coloured corners are the marks, on items and on the
  buttons; `/kb marks`, which changed between the two, is gone with them.

## 0.11.2

- Changed: the buttons that put a mark on show that mark. Pin is the blue corner, Protect
  the green one, Junk the orange one; the junk sort's bars carry a small orange corner in
  place of the coin, and the Quest Junk part's button is the yellow quest corner. With
  `/kb marks` on the pictures, the buttons show the padlock, shield and coin as before.

## 0.11.1

- Changed: **the marks on items are new**. In place of the coin, the shield and the padlock,
  an item wears a small coloured corner: an L in a corner of its cell with the angle filled
  in. Orange in the top left is junk, green in the top right is protected, blue in the
  bottom left is pinned, and yellow in the top left is a quest leftover (the Quest Junk
  part; a dotted yellow corner is one to check yourself). A small cut in the fill tells them
  apart as well: none for junk, a chevron for protected, a round hole for pinned, a bar and
  a dot for a quest leftover. `/kb marks` brings the old pictures back, and the corners
  again.

## 0.11.0

- New: **Keepbag: Quest Junk**, a part of Keepbag that is an addon of its own (it comes in
  the same download). It marks the quest items in your bags that no quest of yours wants any
  more: gold for a leftover, grey for one that only looks like it. A button in the bag window
  (an exclamation mark struck through) deletes the leftovers, one stack a click, and says
  which stack is next before you click; a right click lists them in chat. The item's tooltip
  says why it is marked. It needs Questie (its list of quests); without it nothing is ever
  deleted. Never deleted: an item of a quest you are on, have not done, or can do again; an
  item you can use; a rare or better item; an item you protected in Keepbag.
- Changed: **selling junk is a part of its own too, Keepbag: Junk Seller**. It works as
  before and your settings are kept. Both parts are in the game's AddOns list under Keepbag:
  untick one and nothing of it runs. With the Junk Seller off, its two tick boxes leave
  Options > General > Junk and `/kb selljunk` says where it went.

## 0.10.22

- Changed: Keepbag's windows are in the same layer as the game's own bags and windows now.
  Whichever window you clicked last is in front, a Keepbag window or one of the game's.
  Until now the bags, bank and guild bank always covered the game's windows, and the options
  always covered everything.

## 0.10.21

- Fixed: a Keepbag window over another addon's window could be drawn half in front and half
  behind, its slots and buttons over the other window and its background under it. Each
  Keepbag window (bags, bank, guild bank, options, gold per hour) is one piece now: it comes
  to the front whole when you open it or click anywhere in it, as the game's own bags do.

## 0.10.20

- Changed: the guild bank's Deposit and Withdraw arrows are white again (0.10.19 had them
  gold and red). A Withdraw that can take nothing is dimmed.

## 0.10.19

- Changed: the guild bank's Deposit arrow is gold and its Withdraw arrow red. A Withdraw
  that can take nothing is grey and dimmed.

## 0.10.18

- Changed: the guild bank's Deposit and Withdraw are two framed buttons left of the guild's
  money now, each with an arrow whose shaft trails away in thinner lines: up puts money in,
  down takes it out. (0.10.17 had two bare arrows under the money.)

## 0.10.17

- Changed: the guild bank's Deposit and Withdraw buttons are two arrows under the guild's
  money now, where you look for them: up puts money in, down takes it out. Hover over one
  and it says which. (0.10.16 had them as words beside the cog.)

## 0.10.16

- New: the guild bank window has Deposit and Withdraw buttons, top right beside the cog.
  Until now the only way was a click on the money at the bottom (left to deposit, right to
  withdraw), which nothing on screen told you. Those clicks still work. Withdraw is dimmed
  when you can take nothing (your rank, an empty bank, or today's allowance used up) and its
  tooltip says which.

## 0.10.15

- Fixed: after a visit to the guild bank with the bags left open, soulbound items stayed
  dark (the game's shade over what a guild bank won't take). 0.10.7 was meant to clear it and
  did not always. The shade now goes when the game's own guild bank frame has really closed.

## 0.10.14

- New: Options > General > Junk > "Gear I have outgrown is junk" (off until you switch it
  on). Soulbound weapons and armour far below what you wear in the same slot get the junk
  coin: an item level under three quarters of the worn item's. Trinkets, tabards, shirts,
  fishing poles and anything with a Use effect are left alone, and so is gear for a slot you
  wear nothing in. Gear you keep for a purpose can be caught: keep it with the Junk button,
  protect it, or put it in an equipment set (those are never sold).

## 0.10.13

- New: junk selling is more careful. It never sells quest items, items you can still hand
  back to their vendor for what they cost, or items in an equipment set, even with the junk
  coin on them. It sells 12 stacks at a time, as many as the vendor's Buyback tab holds, so
  one sale can always be bought back whole (`/kb selljunk` or the next visit sells the next
  12; Options > General > Junk > "Sell 12 stacks at a time" turns the limit off). The
  cheapest stacks go first. Each slot is looked at again just before it is sold.
- New: Options > General > Junk > "Gear I can't use is junk" (off until you switch it on).
  Soulbound weapons and armour your character can't use get the junk coin: the wrong kind of
  armour, a weapon you have no skill for, or another class's. It follows what the game shows
  in red on the item, so learning the skill takes the coin off again, and gear you are only
  too low in level for is left alone. Keep a piece with the Junk button, or protect it.

## 0.10.12

- New: Keepbag sells your junk. Options > General > Junk > "Sell junk when a vendor opens"
  (off until you switch it on) sells everything with the junk coin as soon as a vendor opens:
  grey items that sell, and what you marked as junk yourself. `/kb selljunk` does it at a
  vendor whenever you like. Protected items and greys you chose to keep are never sold. Chat
  says how many stacks went and for how much. If you use another junk-selling addon, one of
  the two is enough.
- New: your other characters' banks. The list beside the Bank button shows another
  character's bank, as that character last saw it (read-only). A character is on the list
  once it has logged in with this version after a visit to a banker. `/kb forgetbank NAME`
  takes a character you deleted off the list.
- Changed: the bag window's buttons are in two rows: Sort, Sort junk, Pin, Protect and Junk
  on the first, Bank, whose bank and Guild bank on the second.
- Fixed: in the Forever look the line under the money ("Right Click to reset") lay on the
  window's bottom edge. The bottom line sits above it now, in all three windows.

## 0.10.11

- Fixed: the junk sort button looked just like the Junk button (0.10.10 showed the coin
  alone). It shows the sort bars again, now with the junk coin small in the corner.

## 0.10.10

- Changed: the junk sort button now shows the junk coin, the same picture that marks junk in
  your bags. It is the button right of Sort.

## 0.10.9

- New: a second sort button beside Sort (bars with a coin). It sorts only your
  junk, by what a vendor pays for each stack, and moves it only into slots junk already
  holds: everything else stays where it is. The first click puts the cheapest first, the next
  the most valuable first. `/kb sortjunk` does the same. Pinned items and hidden bags are left
  alone.

## 0.10.8

- New: a left click on the money at the bottom of the bag window shows the gold-per-hour
  window, and the next one hides it. A right click still starts a new session.

## 0.10.7

- Fixed: dark slots scattered through the bags after a visit to the guild bank. The game
  shades the items a bank won't take while you are there. Keepbag left that shade on after you
  walked away, and on a slot whose item had since moved, so the bags looked jumbled until you
  closed and opened them.

## 0.10.6

- Fixed: the fix of 0.10.5 for coins out of fished chests and clams only worked some of the
  time. A line about looted coins that comes within a few seconds of a loot window closing now
  always belongs to that loot.

## 0.10.5

- Fixed: coins out of a chest or clam you fished up counted towards gold per hour, although
  fished things are left out. The game sends the line about looted coins a moment after the
  loot window has closed, and Keepbag no longer knew which loot it belonged to. Coins from
  corpses were counted right all along.

## 0.10.4

- Nothing new to see. The loot log Keepbag saves with a character now also notes what the game
  paid for each loot window beside the coins Keepbag read, to find out why some loot windows
  count nothing.

## 0.10.3

Faults found in a review of the whole addon.

- Fixed: an error when the mouse went over the guild bank's money for a character with no
  withdrawal limit (a guild leader).
- Much less work while the bags are closed: a change of the bags is worked off once, a moment
  later, in place of every time the game reports one. Another addon scanning the auction house
  no longer makes Keepbag read the bags over and over.
- Fixed: with item sections on, an item shown in a section could not be picked for pinning.
- Gold per hour: a looted container (a lockbox, a clam) opened with no room in the bags counts
  when it is opened again. A fished one still doesn't.
- Gold per hour: the window's figures are worked out once per loot, not once per loot line.
- The game's own questions (deposit, withdraw, buy a tab) close when you walk away from the
  bank or guild bank.
- The guild bank opens on the first tab you may view, as the game's own does, and no longer
  forgets its copies of the other tabs when the game is slow to send the tab list.
- Alt + right-click (move every stack) no longer takes a slow answer from the server for a
  full bank.
- The key bound to the reagent bag opens Keepbag too.
- The glow on new items goes when the bags close.
- Appearance: Cancel in the colour picker puts back the accent you had. "Later" on the reload
  question is asked once, and the other controls go on working. A drop-down's list closes with
  the options window. A new size leaves a window where it is on screen.
- Forever and Windows 95 looks: the gold window's - button sits under the title bar, and its
  collapsed form has no title bar of its own.

## 0.10.2

The first release on CurseForge.

- All your bags in one window, in bag order, opened by your bag keys, vendors and the mailbox.
- Bank and guild bank windows: live at the banker or vault, as last seen anywhere else (the
  guild bank for every character in the guild).
- Right-click moves an item between the bags and the bank or guild bank; Alt + right-click
  moves every stack of it.
- Search, sort (the game's own), pins, protection from selling, junk marks, sections for item
  types, a bag bar, special bags in their own colours, quality borders.
- Gold per hour from loot, split into loot and gathering, at vendor and auction price.
- Keepnet's looks, sizes for each window, a minimap button.
