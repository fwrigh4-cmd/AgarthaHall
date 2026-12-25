AGARTHA HALL 0.5.5
Endgame headquarters for Agartha Forever
=========================================

INSTALL
1. Close WoW or return to character selection. Extract the AgarthaHall
   folder into World of Warcraft\_forever_\Interface\AddOns\.
2. Verify AddOns\AgarthaHall\AgarthaHall.toc exists and the Media folder
   is present. Do not nest inside a second AgarthaHall folder.
3. Enable Agartha Hall in the character-select AddOns menu and log in.
4. As a level 60 guild member or the guild master, type /ah.

This version uses a different message prefix and structured request format
from 0.1. Everyone should use 0.3.0 for character progression sync. Existing 0.2 objectives remain
wire-compatible; older clients cannot recognize the new outdoor route ID. Previous recipe/profile
caches remain; old unstructured requests are retained separately and not
published to the new board. No need to delete SavedVariables.

COMMANDS
/ah           Open/close headquarters.
/ah recipes   Profession directory.
/ah import    Import learned recipes from the currently open profession.
/ah lfg       Recent guild endgame LFG listings.
/ah sync      Request guild synchronization.
/ah demo      Display a preview LFG alert (no real listing/network send).
/ah demo order  Preview a crafting notification and sound (no guild order).
/ah order reset  Restore the work order alert to its upper-left default.
/ah order top left / bottom right  Select a position preset.
/ah minimap   Toggle the circular crest minimap launcher.
/ah minimap reset  Restore its default position and show it.
/ah status    Client and sync diagnostics.
/ah help      Commands.

LEVEL 60 / GUILD MASTER EARLY ACCESS (0.5.5)
The hall unlocks at level 60 for regular members. The current guild master
(game-reported rank index 0) has full early access to the hall, including
recruitment, roster, progression, contracts, crafting and guild sync.
Other officers and members must still reach level 60. The exception follows
the rank, not a character name; it ends on demotion or leaving the guild.
Endgame LFG listings and personal LFG alerts remain level-60 only; a lower-
level guild master can view listings without being alerted as a helper.
Both sides need 0.5.5 or later to sync the lower-level guild master's data.

MINIMAP CREST (0.3.2)
A gold-rimmed circular launcher with a centered silver cross on burgundy
(no shield outline) appears for eligible members on the lower-left rim of the minimap.
Left-click to open/close the hall; left-drag around the map edge to
reposition. The angle and visibility are saved in SavedVariables on
normal logout. Toggle in Settings > Minimap crest or /ah minimap.
Use /ah minimap reset to restore the default angle and show the button.
The default round minimap and simple square minimap shapes are
supported. Custom minimap skins may require repositioning.

HEADQUARTERS
The forest-green headquarters uses soft cards, muted gold, original
line-art navigation icons and a recent contract board. Attunement and
tier 0.5 requests appear ahead of other categories. Home navigation:
Contracts, Attunements, Tier 0.5, Professions, Guild LFG, Roster.
Settings is in the header. The full-color burgundy and silver guild
crest with its gold rim now sits beside the guild title, matching the
minimap launcher without adding visual noise behind the request cards.
Friz Quadrata is used for display headings and card titles; smaller text
retains Arial Narrow for legibility.

POST A REQUEST
1. Open the hall and click New request or choose Attunements / Tier 0.5.
2. Pick the request category.
3. Attunement: select the chain and exact quest objective.
   Onyxia defaults to the Horde chain if faction is unavailable; when
   faction is readable, the correct chain is selected. Dungeon-access
   options: Seal of Ascension, Shadowforge Key, Crescent Key.
4. Tier 0.5: pick the upgrade stage (bracers, belt/gloves, boots/legs/
   shoulders, helm/chest), then the specific quest objective. The final
   stage uses the character's class to choose the relevant relics and
   summoned bosses. These are curated request objectives, not automatic
   quest tracking. The user selects their current quest.
5. Dungeon: choose an endgame dungeon / wing. Add optional notes for
   specific bosses, gear, or time. Other requests use a free-text title.
6. Choose needed role; add optional availability or details; Post request.
   Request senders and helpers are level 60, except the guild master.
7. Other members click Offer help to prepare a whisper. The author
   can Close the request. Open duplicate objectives are prevented.
   Requests expire after 14 days.

Use the dungeon filter in Contracts, Attunements or Tier 0.5 to find
compatible runs across different quest objectives. A generic Stratholme
or Dire Maul filter includes its specific wings. Group Finder listings
show the count of open matching dungeon requests; matching indicates a
shared destination, not identical quests or an automatic group invite.

GROUPED CONTRACTS (0.3.4)
The Home contract board, Contracts, Attunements and Tier 0.5 each show
one card for a shared, curated quest objective. The summary includes
the guildmates requesting it, locations and aggregate needed roles.
Requests (N) opens the individual requests with requester, selected
route, notes, role, age and status. Offer help whispers the chosen
requester; Close only closes your own request. Single requests keep
their original direct action. No requests are deleted or rewritten.
Show closed includes closed history, grouped with its original objective.
A search or dungeon filter finds the group if any member matches and
shows all members' matching objective requests, including other routes.

For Falrin's Vendetta, the Dire Maul North, LBRS and outdoor Dire Maul
routes share one objective identity. Jeering Spectre's Essence is a
different quest objective and remains a separate contract. Generic
dungeon and free-text requests remain individual since a destination
or title alone does not prove an identical goal.
The request form still counts other guildmates' matching open requests.
Contract counts reflect posted requests, not verified active quest
status. Use Roster to search active quest-log data instead. Grouping
is display-only and compatible with the existing guild message format.

CHARACTER PROFILES (0.3.0)
Open Roster and click a member's Profile. Each character has a separate
snapshot: spec and talent-tree point split, equipped average item level,
reported GearScore, Onyxia status, tier 0.5 stage/quest/objective counts,
preferred role, availability, and imported profession books. Search the
roster by name, class, spec, quest or objective text. The dropdown filters
for completed chains (including reported completion), active recognized
quest-log entries, or members without a synced profile.

On login, guild sync, quest-log changes, equipment changes and talent
changes, the addon reads available player data. Updates are debounced;
identical snapshots are not rebroadcast automatically. It detects
recognized English active quests and their objective counts, e.g. 12/25
Ogre Warbeads. Horde final turn-in flags: 6602 (Onyxia), 9007-9014
(class-specific tier 0.5 final quests). Multiple simultaneous quests
show the furthest recognized active step per chain. Between quests a
known last checkpoint is retained and labeled Last seen / Last turn-in;
an absent quest is never treated as proof of completion or not started.
If your quest is not recognized, use My profile > Edit profile and select
your current quest/stage from the dropdowns. Game-readable active quests
and final completion flags take priority over manually reported statuses.

Spec reads the Forever trait-group names and actual spent points
when available. The largest point allocation names the main tree;
equal highest allocations are Hybrid. Manual spec override is optional.
Equipped item level comes from GetAverageItemLevel when available.
GearScore is not the same as item level. Enter your own GearScore from
your preferred installed scoring addon and choose its source; it syncs
with a reported label and timestamp. Different providers may use
different formulas. A gear change clears the reported score so it does
not misrepresent newly equipped gear. No undocumented third-party
GearScore API is assumed. No addon dependency is required.

Profiles are cached; online guild members running 0.3.0 exchange updates.
Offline snapshots show age. Sharing occurs only over the guild addon
channel and includes only the two supported progression chains, not unrelated
quests, inventory links, or account-wide data. Existing recipe sync remains.

PROFESSION DIRECTORY (0.3.3)
The directory now shows each unique recipe spell ID once, with its profession,
shared crafter count, number online, and a short learner preview. Click
Crafters (N) to view each learner's profession skill, online status and last
import time; Ask crafter prepares a whisper, while your own character is
marked (you). Search works across recipe, profession and guildmate names.
A search that matches one crafter still shows all known crafters for the
matched recipe. A repeated import or overlapping profession book does not
create another crafter entry for that same character. Distinct spells remain
distinct even if they share display names. Existing recipe caches and the
guild message format are unchanged; no re-import is required.

Open your own crafting profession and wait for its recipes to load;
type /ah import or click Import recipes. Only learned recipes are shared.
Search by names, profession or guildmate. Ask crafter prepares a whisper.
Repeat the import after learning recipes. Old books are retained until
a future release adds a remove/forget workflow.

GUILD-FIRST LFG
Recognizes English LFG/LFM chat messages from level 60 guild members in
LookingForGroup/LFG/WorldLFG and optionally guild chat. A recognized
poster running this addon also relays the listing over the hidden GUILD
addon channel. A poster's non-private single supported Group Finder
listing may be shared using the modern client event/API. The addon does
not scan other people's listings. Selling/boosting, ambiguous or
multiple-dungeon messages, lower-level members and low-level dungeons
are ignored. Alerts default to off in combat, groups or instances;
listings stay visible for 15 minutes.

FOREVER CHARACTER IDENTITY (0.3.5)
Forever uses first name plus surname rather than character plus realm.
The addon now normalizes player API names, guild roster names and addon
messages to the same complete name, including the surname. This prevents
one character's own guild sync echo from becoming a second guildmate.
On login, existing cached aliases are merged: request records with the
same owner and request ID are collapsed (closed status wins), the freshest
recipe book per profession and progression/profile snapshots are retained,
and manually set profile fields are carried over. Legitimate distinct
characters and separately posted request IDs remain independent. This runs
inside the addon when the guild loads; there is no need to re-import or
manually modify SavedVariables. Guild wire format is unchanged.

SYNC / PRIVACY
Only addon messages over GUILD; nothing automatically whispers, invites,
or joins a group. Data is cached in SavedVariables. New users sync with
online addon users; offline authors' previously received data remains
available, but the addon is not a central guild server.
Communication is rate-limited with retry/backoff. Large recipe imports
can take a minute or longer. Use sync after login or if data is stale.

TEST WITH A GUILDMATE (both level 60 and on 0.3.6)
- /ah status and /ah demo.
- Click the minimap crest to open/close; move it and verify its position
  after logout/reload. Toggle the setting and reset the position.
- In Roster > My profile, confirm exact talent split, equipped iLvl and
  active recognized quest. Enter a reported GearScore, save, then confirm
  the other client sees it and its source. Change equipped gear and
  confirm the old score clears. Check automatic quest objective counts,
  stage progression, manual fallback, completion and roster filters.
- Post an Attunement > Onyxia > Warlord's Command request; confirm the
  other member sees it under Attunements and can find it under LBRS.
- Post Tier 0.5 > boots/legs/shoulders > Dead Man's Plea; verify the
  Stratholme (Undead) filter; have a guildmate post the same quest and verify\n  one card opens Requests (2). Close only your own request.
- Post Falrin's Vendetta in Dire Maul North; have a guildmate post the
  LBRS route. Confirm one card opens Requests (2) with both routes and
  that a spectre essence request is not counted. Close one and confirm
  the count updates. Check the form hint before submitting a match.
- Check helm/chest options on a Rogue versus Priest (different relics).
- Import a crafting profession; verify the directory on the other client.
- Advertise a real endgame run in LFG; confirm one notification on
  repetition and no notification if busy or availability is disabled.
- Log out normally, log in, and verify cached data persists.

CATALOG SOURCES / LIMITATIONS
Falrin objectives and outdoor route: Warcraft Tavern Forever guide,
https://www.warcrafttavern.com/forever/guides/dungeon-set-2-quests
ForeverCampfire quest entry,
https://forevercampfire.com/quest/8949-falrin-s-vendetta
Onyxia: Icy Veins Forever attunement guide, updated Nov 30 2026,
https://www.icy-veins.com/wow-forever/onyxia-attunement
Also Zockify Forever guide, updated Dec 9 2026,
https://www.zockify.com/forever/raids/onyxia-attunement/
Tier 0.5: Wowhead Forever guide, updated Nov 26 2026,
https://www.wowhead.com/forever/guide/tier-05-dungeon-set-2-quest-locations-rewards
Mobalytics Forever guide, updated Dec 9 2026,
https://mobalytics.gg/wow-forever/guides/tier-0-5-quest-chain-all-classes
Dungeon key availability: Hardcore Helper,
https://www.hardcorehelper.com/forever/guides/wow-forever-attunements
Profile data APIs: Warcraft Wiki, GetAverageItemLevel,
C_Traits.GetGroupDisplayInfoByTreeID, C_Traits.GetGroupCurrencyInfo,
C_QuestLog.GetQuestObjectives and C_QuestLog.IsQuestFlaggedCompleted.
Horde Onyxia final quest: https://forevercampfire.com/quest/6602-blood-of-the-black-dragon-champion
Tier 0.5 final hand-ins: ForeverCampfire IDs 9008-9012; Wowhead Forever
9007 and Forever PTR 9013-9014. Manual fallback covers client differences.
The older Silithus summit/summon detour is intentionally not listed
as a tier 0.5 prerequisite; the Horde bracer sample objective in
Silithus still remains. Future raid attunements are not assumed live.

Interface 16001 targets the documented Forever modern API. The live
patch may use a later interface; inspect /ah status if marked outdated.
Lua syntax and mocked multi-client tests passed, including class/faction
objective selection, strict level-60 gating, sync, filters, native UI
construction and LFG suppression. In-game rendering, actual UI font
and texture behavior, and live two-player synchronization still require
testing in Forever. Report any issue with /ah status and the exact action.


WORK ORDERS (0.4.0)
Search Professions for a recipe, click Work order, optionally select a
specific eligible guild crafter, choose materials, quantity, optional total
gold offer, and notes. The order appears on Home and Work orders.
An eligible crafter can open a prefilled whisper. The requester can mark
complete after trade or cancel. No automated trade, escrow, or payment.
Orders sync among updated guild clients and expire after 14 days.
/ah orders opens the work-order board.

0.4.1: Compact clickable work-order cards; separate price and status;
Fira Sans typography for work-order cards (SIL OFL, see Media/FiraSans-OFL.txt).

0.4.2: Unified typography throughout the guild hall; same bold titles
and regular supporting text on every card. Original fantasy wordmark retained.

0.5.0 RECRUITMENT
Guild master and invite-authorized officers (top officer rank or officer-note/promote permissions) see Recruit. Use a preset and select roles, edit the advertisement, then Prepare in Trade. Review and press Enter to send. English Trade must be joined; Services is excluded. Two-minute local guild draft cooldown. No automatic sends. /ah recruit opens the panel.

0.5.1: Inclusive recruitment presets welcome players working toward 60
and fresh level 60s; role preferences are priorities, not restrictions.
Existing custom drafts are preserved. Guild hall functions remain level 60, except guild master early access.

0.5.2: Choose Trade or zone General in the Recruitment panel. The addon
resolves the real joined channel number, remembers your choice, shares
the same local cooldown, and never switches channels or sends automatically.

WORK ORDER NOTIFICATIONS (0.5.3)
New guild work orders notify you when the recipe spell ID is in your own
imported profession library and the order is targeted to you or any
guild crafter. Own, unrelated, closed, and previously received orders do
not alert. Orders first received within 5 minutes of creation can alert;
older history stays on the board without a toast. Notifications include a
chat receipt, a dedicated popup with View order, and an optional sound.
Popups are queued and held until combat ends, while fresh and open.
Settings > Work order notifications / Work order sound controls them.
The bundled 1.5-second modern notification tone respects the game SFX
volume; a standard WoW notification is the fallback if playback fails.
/ah demo order previews it locally. Import your professions after learning
new recipes. Compatible with existing 0.5.x guild messages and caches.

WORK ORDER ALERT PLACEMENT AND VOLUME (0.5.4)
The default alert is now near the top-left. Choose Top left or Bottom right
in Settings > Work order position, or drag the toast to a custom position.
The custom center is saved proportionally to the UI and retained across
reloads. The demo stays visible for 30 seconds to make positioning easier.
Use /ah order reset to clear the custom placement. The existing generated
notification is 12 dB louder (roughly 4x sample amplitude); no game volume
settings are changed. It still uses the game's SFX channel and mute toggle.

PROFESSION TABS (0.5.4)
The guild directory includes All, Alchemy, Blacksmithing, Enchanting,
Engineering, Leatherworking, Tailoring, Cooking, and First Aid tabs.
Other imported profession types automatically appear in a dropdown.
Search works within the selected tab. Recipes remain grouped by spell ID
with distinct crafters; the recipe and work order actions are unchanged.
Use All to search across professions. Tabs are a local display filter and
do not change the saved or synced recipes.
