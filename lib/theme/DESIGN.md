# Revalue design system

Near-black and quiet, so the clothes are the brightest thing on screen. White marks the one main action. Shapes are soft and rounded. Color appears only to report an error or a success.

Dark theme only, system font. The Dart files in this folder hold the real values; if this page disagrees with them, the code is right.

| File | What it holds |
|---|---|
| `app_colors.dart` | Colors |
| `app_text.dart` | Text styles |
| `app_dimens.dart` | Spacing, corner radii, control and icon sizes |
| `app_theme.dart` | `appTheme`, which styles Flutter's own widgets |
| `app_widgets.dart` | `AppTextField`, `PrimaryButton`, `showAppMessage` |

## Colors (`AppColors`)

| Token | Value | Use for |
|---|---|---|
| `background` | `#0A0A0A` | Screens, app bar |
| `surface` | `#121212` | Cards, bottom bar |
| `surfaceHigh` | `#1E1E1E` | Inputs, image placeholders, toggle track, messages |
| `border` | white 10% | Input and bottom bar outlines |
| `faint` | white 24% | Decoration: placeholder icons, chip outlines, avatar fill |
| `scrim` | black 60% | Behind labels on photos |
| `primary` / `onPrimary` | white / black | Main action and selected state / text on it |
| `textPrimary` | white | Main text and icons |
| `textSecondary` | `#9E9E9E` | Supporting text, hints, inactive icons, focused input outline |
| `error` | `#FF5252` | Errors, validation, destructive actions |
| `success` | `#4CAF50` | Completed actions |
| `onStatus` | black | Text on `error` or `success` |

**Contrast:** text needs at least 4.5:1 against its background. `test/widget_test.dart` checks these pairs. Never use `faint` or `border` for text or for an icon that carries meaning.

## Text (`AppText`)

| Token | Size / weight | Use for |
|---|---|---|
| `wordmark` | 32 / 900, wide spacing | The REVALUE name only |
| `headline` | 32 / 700 | The heading of a full-page form |
| `title` | 18 / 700 | App bar titles, profile name |
| `body` | 16 / 400 | Reading text |
| `bodySecondary` | 16 / 400, grey | Subtitles, hints, empty states |
| `label` | 14 / 600 | Item names, prices, field labels, messages |
| `button` | 14 / 700, spaced | Buttons and toggles, written in CAPITALS |
| `caption` | 12 / 400, grey | Handles, chips, photo tags |

To change a color: `AppText.caption.copyWith(color: AppColors.textPrimary)`.

## Spacing, corners, sizes

| `AppSpacing` | `xs` | `sm` | `md` | `lg` | `xl` | `xxl` | `xxxl` |
|---|---|---|---|---|---|---|---|
| px | 4 | 8 | 12 | 16 | 24 | 32 | 48 |

- **Side padding:** `xl` for forms and checkout, `lg` for lists, grids and the feed.
- **`navBarClearance` (100):** leave this at the bottom of tab screens, because the bottom bar floats over content.
- **`AppRadius`:** `md` 16 for buttons, inputs, images and messages; `lg` 24 for cards; `pill` for chips, photo tags, the toggle and the bottom bar.
- **`AppSizes`:** buttons and inputs are `controlHeight` 56 high. Icons are 16 (inside a tag), 20 (in fields, back, remove) or 24 (app bar, bottom bar, post actions).
- Image dimensions and large illustration icons (50, 80) are set where they are used.

## Components

| Component | Rule |
|---|---|
| Main button | `PrimaryButton`. One per screen, full width. Pass `isLoading` while waiting. |
| Destructive button | `OutlinedButton` with `error` text and outline, as on the profile screen. |
| Input | `AppTextField`. Always has a visible label, a hint and an icon. |
| Message | `showAppMessage`. Neutral by default; `status` for `error` or `success`. |
| Card | `surface`, radius `lg`, padding `lg`, no shadow. |
| Chip | `faint` outline, no fill, `pill`, `caption` text. |
| Photo tag | `scrim` fill, `pill`, `caption` text in `textPrimary`. |
| Toggle | `surfaceHigh` track; selected side is `primary` with `onPrimary` text. |
| Bottom bar | `surface`, `border` outline, `pill`. Selected icon `primary`, the rest `textSecondary`. |
| Missing image | `surfaceHigh` with a `faint` icon. |

Chip, photo tag and toggle live in the one screen that uses them. Move one to `app_widgets.dart` when a second screen needs it.

## Changing the system

- In screens, use tokens, not `Color(0x...)`, `Colors.*` or raw font sizes. `Colors.transparent` is fine.
- Add a token only when no existing one fits, and add it to the table here.
- A new text color or background also goes into the contrast test.

## Known gaps

- Bottom bar icons, the cart's remove icon and the sign-up screen's "Log In" link are smaller than the recommended 48 px touch target.
- Bottom bar icons have no labels for screen readers.
