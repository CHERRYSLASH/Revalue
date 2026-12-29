# Revalue design system

Revalue sells second-hand clothes to students. It should feel dark, futuristic and smooth.

One idea carries the look: **color comes only from the clothes.** Screens are plain near-black, controls are grey and white, and each item card takes its tint from its own photo. Do not add an accent color, or a photo behind a whole screen.

The approved mockups: https://claude.ai/artifact/3sNSxW93NynPhHxRdUSDEi ("Chosen design" and "Marketplace" pages, private to the owner).

The Dart files in this folder hold the real values; if this page disagrees with them, the code is right.

| File | What it holds |
|---|---|
| `app_colors.dart` | Fixed colors |
| `photo_tint.dart` | The color a card takes from its photo |
| `app_text.dart` | Text styles |
| `app_dimens.dart` | Spacing, corners, sizes |
| `app_theme.dart` | `appTheme`, which styles Flutter's own widgets |
| `app_widgets.dart` | Shared pieces listed under Components |

## Colors (`AppColors`)

The app is always dark, whatever the phone's setting.

| Token | Value | Use for |
|---|---|---|
| `background` | `#07090B` | Every screen |
| `surface` | `#161B20` | Inputs, chips, bottom bar, toggle, dialogs, cards until their photo loads |
| `surfaceHigh` | `#2A3138` | Snackbars, menus, initials on item and chat pages |
| `selected` | `#454A4E` | Selected tab, selected side of the toggle |
| `textPrimary` | white | Text and icons |
| `textSecondary` | `#D5DDE3` | Supporting text, hints, inactive icons |
| `primary` / `onPrimary` | white / `#07090B` | The main button |
| `outline` | `#7A858E` | Placeholder icons only |
| `error` | `#FF9A8F` | Errors, log out |
| `success` | `#8BE0B4` | The dot in good news, such as "Item listed" or "Reserved for you" |
| `waiting` | `#F2D48A` | The dot for something that still needs an answer. Not for text |

**Tints:** wrap a card in `PhotoTint`. It finds the photo's main color and darkens it until `textSecondary` reaches 4.5:1 on it. Photos with little color, such as a white shirt on a white wall, give a grey card.

**Contrast:** text needs at least 4.5:1 and placeholder icons 3:1. `test/widget_test.dart` checks the tokens and the tints.

## Text (`AppText`)

**Lexend** throughout, bundled in `assets/fonts/` under the Open Font License.

| Token | Size, weight | Use for |
|---|---|---|
| `display` | 32, 400 | Logo, form headings |
| `title` | 28, 400 | Screen titles, profile name; the item page uses it for the name and price |
| `heading` | 18, 500 | Section headings, large item names, prices |
| `body` | 16, 400 | Reading text, inputs, buttons, messages |
| `label` | 14, 500 | Item names, tabs, field labels |
| `caption` | 13, 300 | Item details, sellers, handles |

Styles carry no color, so they inherit it. For another color: `AppText.caption.copyWith(color: AppColors.textSecondary)`.

## Spacing, corners, sizes

| `AppSpacing` | `xs` | `sm` | `md` | `lg` | `xl` | `xxl` | `xxxl` |
|---|---|---|---|---|---|---|---|
| px | 4 | 8 | 12 | 16 | 24 | 32 | 48 |

- **Side padding:** `xl` for forms and the feed, `md` for the rack, deals and profile.
- **Corners (`AppRadius`):** `thumbnail` 14, `control` 18 for buttons, inputs and messages, `card` 24, `large` 32. The bottom bar and toggle are fully round.
- **Main buttons are 58 high.** Anything tappable is at least 48, except bottom bar icons on phones narrower than about 360.
- No shadows and no outlines, except the white outline on a focused input.

## Components

| Component | Rule |
|---|---|
| `ItemCard` | An item on the rack. `large` fills the width and adds the seller and original price. Tapping opens the item's page. In `features/products/presentation/`. |
| `ItemCardRow` | Small cards side by side: three on the rack, two on the profile. Use large cards when `ItemCardRow.fits` is false. |
| Feed | The newest item of each student: name, photo and an `ItemRow`. Tapping the photo or the row opens the item's page. |
| `ItemRow` | Name, details and price, under the item's photo in the feed. |
| Rack | One large card, then a row of three small ones, repeated. Only large cards with large text or on very small phones. |
| `ItemPhoto` | Every item or outfit photo. Shows a hanger while loading or when missing. |
| `FadeOut` | Melts a photo into its tinted card. |
| `PhotoGlow` | Faint glow behind the feed photo. Nowhere else: blur is slow on older phones. |
| `ItemPrice` | The price, with the original price crossed out when it was higher. |
| `PrimaryButton` | One per screen, white, full width. Pass `isLoading` while waiting. |
| `DestructiveButton` | Log out and remove. `surface` fill, `error` text. Ask first when it cannot be undone. |
| `InitialAvatar` | A person's initial in a circle. |
| `PillTabs` | Switches between parts of a screen, as on the rack and in Your deals. |
| `StatusLine` | A colored dot with a few words about a sale. The words come from `saleStatus`, so every screen says the same. |
| Deal cards | Photo, name, price, status and up to three buttons, two in a row, with the main one white. In `features/deals/presentation/`. |
| `Question` | Asks before something that cannot be undone, or that lets another person down. The safe answer comes first. |
| `BusyState` | Mixin that turns buttons off while the server works, and shows why if it refuses. |
| Chat | The user's messages take the item's tint, the other person's are `surface`. The item stays pinned on top. In `features/chat/`. |
| `askToChoose` | A list that slides up, for picking one thing. |
| Code boxes | Six boxes with one invisible text field on top, so pasting works. In `verify_screen.dart`. |
| Choice chips | Pick one, as in the sell form. The chosen one is white. Tapping it again clears it. |
| `AppTextField` | Always a visible label and a hint. Icons only on log in and sign up. |
| `showAppMessage` | Pass the `error` or `success` color as `status` to add a dot. |
| Bottom bar | Floats over the screen. The current tab shows its name; the others show only an icon, with the name as tooltip and screen reader label. |

Screens scroll behind the bottom bar, so give lists `MediaQuery.paddingOf(context).bottom` as extra bottom padding.

## Item details

`Product.details` builds the line "Size M, like new". Show what is known and leave out what is not; never invent a value. Conditions: New with tags, Like new, Good, Well loved.

## Words

- Prices are in rupees with Indian commas: `formatPrice` gives "₹1,499".
- Sentence case everywhere, including buttons: "Log in", not "LOG IN".
- A button says what happens: "List item", then "Item listed".
- An empty screen says what to do next.

## Changing the system

- In screens, use tokens, not `Color(0x...)` or raw colors.
- Add a token only when none fits, with a row in the table above and a contrast check.
- Check new screens with the phone's text size turned up.

## Known gaps

- Settings and the Looks tab are not built yet, and a block cannot be undone in the app.
- There are no notifications: the number on the bag icon only updates while using the app.
- The feed cannot be liked, commented on or shared.
