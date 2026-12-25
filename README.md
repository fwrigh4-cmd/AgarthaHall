# Agartha Hall

![Agartha Forever crest](branding/AgarthaHall-crest.png)

Agartha Hall is a guild coordination addon built for Agartha Forever on World of Warcraft: Forever. It brings guild progression, profession recipes, work orders and dungeon assistance into one place.

## Features

- Level 60 guild contract board, Horde attunements and Tier 0.5 objectives
- Guild profession directory with profession tabs and crafting work orders
- Targeted crafting notifications with a custom sound, chat receipt and order details
- Character progression profiles, specialization, equipment and availability
- Guild-first endgame group alerts
- Authorized officer recruitment drafts for General or Trade chat (manual send)
- Guild syncing and crest minimap launcher
- Full early access for the current guild master; other members unlock at level 60

## Install with WowUp

Choose World of Warcraft: Forever, then **Get Addons > Install from URL**. Enter the repository URL:

https://github.com/fwrigh4-cmd/AgarthaHall

Use the repository URL, not a direct ZIP link, so WowUp can check future releases.

## Manual installation

Download the latest `AgarthaHall-*-forever.zip` from Releases. Extract the single AgarthaHall folder into `World of Warcraft/_forever_/Interface/AddOns/`. Restart the game and type `/ah` as a level 60 guild member or the current guild master. Both sides need v0.5.5 or later to sync a lower-level guild master. Endgame LFG alerts remain level 60.

To import recipes, open a learned crafting profession and type `/ah import`. Repeat for each profession, then `/ah sync`.

Eligible crafters get a notification when a fresh work order arrives. Disable the popup and sound independently under Settings. Choose a top-left or bottom-right position in Settings, or drag the alert to a custom location. Type `/ah demo order` for a local alert preview.

## Releases

A release ZIP contains only the AgarthaHall addon folder. No player SavedVariables, account credentials, guild caches or local development files are distributed. Release automation validates the version and packages the Forever addon whenever a matching version tag is pushed.

Fira Sans fonts are distributed under the SIL Open Font License 1.1; see AgarthaHall/Media/FiraSans-OFL.txt.
