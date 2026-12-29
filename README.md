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
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#how-a-sale-works">How a sale works</a> ·
  <a href="#getting-started">Getting started</a>
</p>

## Features

- **Student sign-up:** new accounts are confirmed with an emailed code, and can be limited to one college's addresses.
- **Sell in a minute:** add up to five photos, a price and the condition.
- **Reserve, then meet:** ask for an item, and the seller accepts one buyer. There are no in-app payments.
- **Chat:** opens once a request is accepted, with the item pinned on top.
- **Safety:** report or block someone from the chat. Reports include a copy of the conversation.
- **Color from the clothes:** the app is near-black, and each card takes its tint from its own photo.

<p align="center">
  <img src="docs/screenshots/demo.gif" alt="Six screens of the app in turn: feed, sell form, deals, chat, profile and login" width="280">
</p>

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

You need [Flutter](https://docs.flutter.dev/get-started/install), an Android emulator, Python 3.12 and PostgreSQL.

**1. Start the [backend](https://github.com/CHERRYSLASH/revalue_backend)**

```bash
git clone https://github.com/CHERRYSLASH/revalue_backend.git
cd revalue_backend
pip install -r requirements.txt
createdb -U postgres revaluedb
cp .env.example .env
```

Set `DATABASE_URL` and `SECRET_KEY` in `.env`, then run:

```bash
uvicorn main:app --reload
```

**2. Run the app**

```bash
git clone https://github.com/CHERRYSLASH/Revalue.git
cd Revalue
flutter pub get
flutter run
```
