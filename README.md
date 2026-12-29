# Tote

Tote is a private, offline shopping list for Android. Plan trips with multiple lists, shop from reusable templates, and keep a purchase history on your device.

![Tote overview showing list options, saved templates, manual ordering, and Quick add in light and dark mode](releases/preview.png)

## Install

Download `Tote.apk` from the [latest GitHub release](https://github.com/Wildfox1601/tote-shopping-list/releases/latest). The APK supports Android 7 or later on ARM64 and x86-64. To keep your existing lists, open the APK and choose **Update** when prompted. The APK shipped with v1.3.0 uses the same signing key as earlier Tote previews.

## A shopping trip with Tote

The list shows how many items you've bought, how much you need of each item, and which items are still **To buy**. The screenshots show the same list in both themes, including 1 kg of rice, a bunch of flowers, and six eggs.

| Light mode | Dark mode |
| :---: | :---: |
| <img src="screenshots/Screenshot_1798532085.png" width="210" alt="Tote in light mode showing a five-item list, progress, quantities, and Quick add below the list"> | <img src="screenshots/Screenshot_1798531942.png" width="210" alt="The same five-item list in dark mode, with rice, flowers, eggs, bread, and milk"> |

- Type a name and tap **+**. Include a measure before or after the name, such as `1kg dosa batter`, `milk 2ltrs` or `0.5 kg rice`. Tap the edit icon beside **+** to review details before adding.
- Tap an item to change its name, illustration, quantity, unit, category, group or note. Quantities support up to three decimal places. Repeated entries combine compatible quantities in the same group. Adding 500 g to 1 kg gives 1500 g.
- Tap the circle to mark a purchase. Tap the checkmark to move it back. **Clear bought** removes purchased items. **Undo** restores them.
- Choose **Sort** to order items by name, category or newest first. Choose **Manual order** to drag items into the order you plan to pick them up. Each list saves its sort choice and manual arrangement.

## Multiple lists and reusable templates

| My lists | Templates |
| :---: | :---: |
| <img src="screenshots/Screenshot_1798532106.png" width="210" alt="My lists menu showing two separate lists, how many items are left to buy, and buttons for New list and Templates"> | <img src="screenshots/Screenshot_1798532112.png" width="210" alt="Templates screen showing a saved five-item list and buttons to save, create, edit, and use templates"> |

### Organize your lists

Use **My lists** to switch between trips or start a new list. The number under each list tells you how many items you still need to buy. Use **⋯ → Manage groups** to organize a list by shop or errand. For example, create **Market** and **Pharmacy** groups to see what you need at each stop.

Set **Add to** before adding new items, or tap an existing item and change its **Group**. With group headings visible, you can drag items within their group in **Manual order**. Removing a group moves its items to **Ungrouped**. Groups belong to one list.

Use **⋯** to rename a list, uncheck every item, or clear the list and keep its groups. With two or more lists, the menu also offers **Delete list**. Clearing or deleting a list asks for confirmation and offers **Undo**.

### Reuse a regular shopping list

Open **My lists → Templates** or **⋯ → Templates**. Choose **Save current list** to include every item, even ones you already bought, or **New template** to start from scratch.

Give the template a name such as **Weekly groceries**, adjust the items and groups, and drag the handles to arrange the items. Tap **Save template**. Use the pencil icon to edit or delete a saved template.

Tap **Use template** and confirm a new list name. The new list copies amounts, illustrations, notes, categories, groups and sort order. Every item starts unchecked so you can use the template again for your next trip.

## Quick add and purchase history

| Quick add | Purchase history |
| :---: | :---: |
| <img src="screenshots/Screenshot_1798532097.png" width="210" alt="Quick add catalog with category filters and illustrated tiles for milk, bread, eggs, produce, and pantry items"> | <img src="screenshots/Screenshot_1798532144.png" width="210" alt="Purchase history grouped by date, showing six eggs and one kilogram of rice with their list and purchase time"> |

### Find and add items

Tap an illustrated tile to add an item to the current list. Swipe the category row to browse shortcuts, use the magnifier to search, or open **⋯ → Search Quick add** from a long list. The search and illustration picker work offline in English, Tamil and common Tanglish spellings. Try **arisi** for rice, **paal** for milk, **muttai** for eggs, or **pudina** for mint.

- **Frequent** automatically shows items checked off at least twice across your lists. One purchase counts once regardless of quantity. Items are ranked by purchase count, then by most recent purchase. Tap a tile to reuse its saved shortcut or the last amount you purchased. Long-press a frequent item to customize it.
- Use the sliders beside **Quick add** to create shortcuts, edit them or manage categories. Long-press any tile to edit it directly. Set a default amount and choose **Move to top of Quick add** for frequent purchases.
- Tap the illustration in the item editor to browse 84 bundled designs. Use the smiley button to pick an emoji from your keyboard. Deleting a shortcut leaves the artwork and existing list entries available.
- Choose **Save to Quick add** when editing an item that does not have a shortcut yet. Shortcuts and categories are shared across lists. Removing a category moves its contents to **Other**.

### Look up what you bought

Open **⋯ → Purchase history** to see purchases across your lists, grouped by date with the newest first. Each check-off records the time, item, amount, note, list and group at purchase. Older purchases with no recorded time appear under **Before this update**.

Unchecking an item retracts that purchase. **Clear bought**, **Clear list**, **Uncheck all**, deleting a list, and adding a bought item again keep past purchases. Use the trash icon in Purchase history to clear purchase records and reset **Frequent**.

## Appearance

Open **⋯ → Settings** to choose **Light**, **Dark** or **System**. The selection is saved on this device.

Android automatically receives a request for the highest supported refresh rate at the current resolution when Tote gains focus. Battery and display settings can limit the actual rate.

## Manual backup and restore

Open **⋯ → Settings → Backup and restore**.

1. Tap **Save backup** and choose a private local folder. Keep the unencrypted JSON file safe. It includes lists, templates, manual ordering, groups, categories, shortcuts, history and appearance settings. Tote 1.3 also reads backups exported by Tote 1.2.
2. Tap **Choose backup** to select a Tote JSON file (up to 32 MB). Tote checks the file and shows its date and contents before asking for confirmation.
3. **Replace and restore** replaces all current data. Save a copy of the current data first if you want to keep it. Cancelling leaves everything unchanged.

## Privacy and storage

Tote needs no account or network connection. Artwork and fonts are bundled. There is no analytics or sync service. The Android APK requests no permissions. Flutter development builds have the standard tooling permission for debugging.

Tote saves lists as JSON in the app sandbox, in the Android no-backup directory or a backup-excluded iOS Application Support folder. Each write goes to a temporary file before replacing the previous one. Data protection relies on the device and its lock screen. There is no separate app password or app-level encryption. Clearing app data or uninstalling removes all lists.

## Development

The Android project uses Flutter 3.50.1, Dart 3.14.0 and Android SDK 36.

`testing` is the development branch. Send changes there. When a version is ready, merge `testing` into `main`, tag the release commit (for example, `v1.3.0`), and attach the signed Android APK to the corresponding GitHub Release.

```sh
git switch testing
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```

The distributed APK uses the maintainer's local signing key. Keep that key private so future APKs can update installed copies.

## Licenses

Tote's original code, documentation, and illustrations are available under the [MIT License](LICENSE). The illustration sources are in [artwork](artwork/). Adwaita Sans is available under the [SIL Open Font License 1.1](assets/font-license.txt). See [third-party notices](THIRD_PARTY_NOTICES.md) for Flutter and the other bundled dependencies.
