<p align="center">
  <img src="docs/screenshots/hero.webp" alt="Revalue: second-hand clothes, from students on your campus. Shows the rack and an item page." width="100%">
</p>

<p align="center">
  A marketplace app where students buy and sell second-hand clothes, then meet on campus to hand them over.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-07090B?logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/FastAPI-07090B?logo=fastapi&logoColor=white" alt="FastAPI">
  <img src="https://img.shields.io/badge/PostgreSQL-07090B?logo=postgresql&logoColor=white" alt="PostgreSQL">
  <img src="https://img.shields.io/badge/status-in_development-F2D48A?labelColor=07090B" alt="Status: in development">
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#how-a-sale-works">How a sale works</a> ·
  <a href="#getting-started">Getting started</a> ·
  <a href="#project-structure">Project structure</a> ·
  <a href="#status">Status</a>
</p>

## Features

- **Student sign-up:** new accounts are confirmed with an emailed code, and can be limited to one college's addresses.
- **Sell in a minute:** add up to five photos, a price and the condition.
- **Reserve, then meet:** ask for an item, and the seller accepts one buyer. There are no in-app payments.
- **Chat:** opens once a request is accepted, with the item pinned on top.
- **Safety:** report or block someone from the chat. Reports include a copy of the conversation.
- **Color from the clothes:** the app is near-black, and each card takes its tint from its own photo.

<table>
  <tr>
    <td align="center" width="33%"><img src="docs/screenshots/deals.webp" alt="Your deals, with one request to answer and one reserved item"><br><b>Your deals</b><br>Answer requests, track reservations</td>
    <td align="center" width="33%"><img src="docs/screenshots/chat.webp" alt="A chat about a reserved denim jacket"><br><b>Chat</b><br>Agree on where to meet</td>
    <td align="center" width="33%"><img src="docs/screenshots/sell.webp" alt="The form for selling an item"><br><b>Sell</b><br>List something you no longer wear</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/feed.webp" alt="The feed, showing a student and the denim jacket they are selling"><br><b>Feed</b><br>The newest item from each student</td>
    <td align="center"><img src="docs/screenshots/profile.webp" alt="A profile with a confirmed student email and two items"><br><b>Profile</b><br>Everything you are selling</td>
    <td align="center"><img src="docs/screenshots/login.webp" alt="The login screen"><br><b>Log in</b><br>With your email and password</td>
  </tr>
</table>

<p align="center"><sub>Real screens of the app, filled with sample people and items.</sub></p>

## How a sale works

```mermaid
stateDiagram-v2
    direction LR
    state "For sale" as ForSale
    [*] --> ForSale: seller lists it
    ForSale --> Reserved: seller accepts a request
    Reserved --> ForSale: either person cancels
    Reserved --> Sold: seller marks it as sold
    Sold --> [*]
```

Several people can ask for the same item. Accepting one request declines the others.

## Getting started

You need:

- [Flutter](https://docs.flutter.dev/get-started/install) with Dart 3.9.2 or newer
- An Android emulator
- Python 3.12 and PostgreSQL, for the [backend](https://github.com/CHERRYSLASH/revalue_backend)

### 1. Start the backend

```bash
git clone https://github.com/CHERRYSLASH/revalue_backend.git
cd revalue_backend
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
createdb -U postgres revaluedb
```

Copy `.env.example` to `.env` and set at least these two:

| Setting | Value |
|---|---|
| `DATABASE_URL` | `postgresql://user:password@localhost:5432/revaluedb`, with your own user and password |
| `SECRET_KEY` | The output of `python -c "import secrets; print(secrets.token_urlsafe(48))"` |

Then start it. The tables are created on the first run.

```bash
uvicorn main:app --reload
```

The API's own documentation is now at <http://localhost:8000/docs>.

To fill the app with made-up students, items and chats, run `python seed_demo.py` in the backend folder. It also prints a login for looking around. `python seed_demo.py --remove` takes them all out again; do that before real students join.

> [!TIP]
> You don't need an email account to try the app. Without one, sign-up codes are printed in the backend's window.

### 2. Run the app

With an Android emulator open:

```bash
git clone https://github.com/CHERRYSLASH/Revalue.git
cd Revalue
flutter pub get
flutter run
```

<details>
<summary><b>Using a real Android phone or the iOS simulator</b></summary>

<br>

The app looks for the backend at `http://10.0.2.2:8000`, an address that only works in the Android emulator. Give it another one when you start it:

```bash
adb reverse tcp:8000 tcp:8000    # only for an Android phone over USB
flutter run --dart-define=SERVER_URL=http://localhost:8000
```

The app is mainly developed for Android. The backend does not accept requests from browsers yet, so the web version cannot load any data.

</details>

### Tests

```bash
flutter test    # in this repository
pytest          # in the backend
```

Neither needs a running server or database.

## Project structure

```
lib/
├── main.dart          Starts the app and shares its state
├── server.dart        The backend's address (SERVER_URL)
├── features/
│   ├── auth/          Log in, sign up, emailed codes, password reset
│   ├── products/      Feed, rack, item page, sell form, profile
│   ├── deals/         Saved items, requests and reservations
│   └── chat/          Messages, reporting and blocking
└── theme/             Colors, text styles and shared widgets
```

State is handled with [`flutter_bloc`](https://pub.dev/packages/flutter_bloc). Before changing a screen, read the [design system](lib/theme/DESIGN.md): it covers the colors, spacing, components and wording.

## Status

Revalue is still being built. Not there yet:

- [ ] Likes, comments and sharing in the feed
- [ ] The Looks tab and the Settings page
- [ ] Notifications
- [ ] Unblocking someone in the app

### Release builds

A release build needs a backend that uses `https`. Without one, the app stops as soon as it opens.

```bash
flutter build apk --dart-define=SERVER_URL=https://your-backend.example
```

## Credits

The typeface is [Lexend](https://www.lexend.com), used under the [Open Font License](assets/fonts/Lexend-OFL.txt).
