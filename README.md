# Banker addon

Addon for World of Warcraft Forever for tracking gold and items across characters.

![Addon preview](./img/screenshot.png)

## Installation

```bash
git clone \
    git@github.com:jimmyl0l3c/wow.banker.git \
    "C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/Banker"
```

## Tracking the difference

The addon also tracks, what you spend/make your gold on during your sessions. It is capable of detecting the following categories:

- ClassTrainer
- ProfessionTrainer
- Taxi (flight paths)
- Mail (non-auction, auction has separate category)
- Auction
- Vendor
- Quests
- Loot (includes gold from containers)

Everything else gets added to the `Unknown` category. Planned categories:

- Trade

## (WIP) Tracking items across characters

The addon also keeps track of all the items you have in your inventory and bank across all characters.

**NOTE:** This feature is a work-in-progress and off by default. The UI is subject to change.

![Storage feature preview](./img/storage.png)
