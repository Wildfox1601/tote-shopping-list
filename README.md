# Tote

Tote is a private, offline shopping list for Android. Plan trips with multiple lists, shop from reusable templates, and keep a purchase history on your device.

## Screenshots

![Four Tote screens showing list options, saved templates, manual sorting, and Quick add in light and dark mode](releases/preview.png)

## Install

Download `Tote.apk` from the [latest GitHub release](https://github.com/Wildfox1601/tote-shopping-list/releases/latest). The APK supports Android 7 or later on ARM64 and x86-64. To keep your existing lists, open the APK and choose **Update** when prompted. The APK shipped with v1.3.0 uses the same signing key as earlier Tote previews.

## Shopping

- Type a name and tap **+**. Include a measure before or after the name, such as `1kg dosa batter`, `milk 2ltrs` or `0.5 kg rice`. Tap the edit icon beside **+** to review details before adding.
- Tap an item to change its name, illustration, quantity, unit, category, group or note. Quantities support up to three decimal places. Repeated entries combine compatible quantities in the same group. Adding 500 g to 1 kg gives 1500 g.
- Tap the circle to mark a purchase. Tap the checkmark to move it back. **Clear bought** removes purchased items. **Undo** restores them.
- Open **My lists** to create or switch lists. The top menu lets you rename, reset, clear or delete a list. **Clear list** keeps its name and groups. **Delete list** removes the list and its groups and is available when you have more than one list. Both actions ask for confirmation and offer **Undo**.
- Choose **Sort → Manual order** and drag the handles beside items under **To buy**. With group headings on, drag within each group. To move an item to another group, tap it and change **Group**. Each list remembers its sort choice and manual order, even if you switch to sorting by name, category or newest first.

## Templates

Open **My lists → Templates** or **⋯ → Templates**. Choose **Save current list** to include every item, even ones you already bought, or **New template** to start from scratch.

Name the template, add or edit items and groups, and drag the handles to arrange the items. Tap **Save template**. Use the pencil icon to edit a saved template or delete it.

Tap **Use template** and confirm a new list name. The new list retains amounts, illustrations, notes, categories, groups and sort order. Every item starts unchecked. Shopping with the new list leaves the template intact. Changing a template leaves previous trips intact.

## Purchase history

Open **⋯ → Purchase history** to see purchases from all lists by local date, newest first. Each check-off records the time, item, amount, note, list and group at purchase. Bought items imported from older versions appear under **Before this update** because the previous app did not record their purchase times.

Unticking one item retracts that purchase. **Clear bought**, **Clear list**, **Uncheck all**, deleting a list or adding a bought item again keeps past purchases. Use the trash icon in Purchase history to clear all records and reset Frequent. Existing lists and previously exported backup files stay unchanged.

## Quick add

Tap a tile to add it. Search with the magnifier, or open **⋯ → Search Quick add** from anywhere in a long list. Search works offline with English, Tamil and common Tanglish spellings. Try *arisi*, *paal*, *muttai*, *pazham*, *thengai*, *poovu*, *vengaiyam*, *thakaali*, *pundu*, *manjal* or *pudina*. The illustration picker uses the same dictionary. Swipe the category row to see more filters.

- **Frequent** automatically shows items checked off at least twice across your lists. One purchase counts once regardless of quantity. Items are ranked by purchase count, then by most recent purchase. Tap a tile to reuse its saved shortcut or the last amount you purchased. Long-press a frequent item to customize it.
- Use the sliders beside **Quick add** to create shortcuts, edit them or manage categories. Long-press any tile to edit it directly. Set a default amount and choose **Move to top of Quick add** for frequent purchases.
- Tap the illustration in the item editor to browse 84 bundled designs. Use the smiley button to pick an emoji from your keyboard. Deleting a shortcut leaves the artwork and existing list entries available.
- Choose **Save to Quick add** when editing an item that does not have a shortcut yet. Shortcuts and categories are shared across lists. Removing a category moves its contents to **Other**.

## Shops and appearance

Use **⋯ → Manage groups** to create groups for shops or errands. **Add to** sets the destination for new items. You can move an existing item in its editor. Disabling group headings keeps the assignments. Removing a group moves its items to **Ungrouped**. Groups belong to one list.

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
