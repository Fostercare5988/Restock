# Restock

Rogue poison reagents and Flash Powder, bought for you.

For **World of Warcraft 1.12.1** with [ClassicAPI](https://github.com/brues-code/ClassicAPI). Rogues only.

- **Set once how many of each poison you carry.** Eight poisons, one number each, and Flash Powder. 0 means none.
- **Open a vendor and it buys.** The reagents for the poisons you are below target on, pooled over all of them and minus what your bags hold, plus Flash Powder up to its target. One chat line names what is bought and what it costs. No window, no click.
- **Only where it works.** A poison is bought for only where the vendor sells all its reagents. Money, stock and free general bag slots are checked first; if something is missing, nothing is bought and the line says why.
- **Careful buying.** One purchase at a time, at most one stack each; the next goes out when the last is in your bags. A purchase that does not arrive is sent again; three in a row stop with a line. Closing the vendor stops it.
- **It learns your recipes.** Open your Poisons window once: each poison's highest rank, its item and its reagents are saved for that character. New ranks need no update. Crafting stays yours.

## Install

[Download Restock](https://github.com/Fostercare5988/Restock/releases/latest/download/Restock.zip) and extract it into `Interface/AddOns/`. The folder should be `Interface/AddOns/Restock/`.

## Use

Type **`/restock`**, or open **Game Menu > AddOn Options > Restock**, and set the numbers.

The two vials on the minimap: **point** at them for what you carry against each number, **click** for the settings, **drag** to move them. The settings can hide the button.

## What it calls

ClassicAPI: `C_MerchantFrame.GetItemInfo`, `C_Container.GetContainerItemInfo`, `C_Container.CalculateTotalNumberOfFreeBagSlots`, `C_Item.GetItemCount`, `C_Item.GetItemMaxStackSizeByID`, `C_Item.GetItemNameByID`, `GetTradeSkillItemID`, `GetTradeSkillReagentItemID`, `GetCoinTextureString`, `C_Timer.After`, the `BAG_UPDATE_DELAYED` event and the Settings window.

The client: `BuyMerchantItem`, `GetMerchantNumItems`, `GetMerchantItemMaxStack`, the trade skill reads and the merchant events.

Nothing runs while you are not at a vendor or in the Poisons window.
