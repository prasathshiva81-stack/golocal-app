# GoLocal — Production Setup Guide (Final)

---

## Your keys are already filled in ✅

The `.env` file in this zip already has your Supabase keys:
```
SUPABASE_URL=https://txjuyucznkprmdwiqzxk.supabase.co
SUPABASE_ANON_KEY=eyJhbGci...  (your key)
GEMINI_API_KEY=your_gemini_api_key_here  ← only this one needs filling
```

**You only need to fill in `GEMINI_API_KEY`** — get it free at https://aistudio.google.com

---

## Step 1 — Run the SQL (if not done already)

Supabase Dashboard → SQL Editor → New Query → paste `supabase_setup.sql` → Run

You should see: `GoLocal database setup complete! ✅`

---

## Step 2 — Add redirect URL for email verification (IMPORTANT)

Without this, the email verification link won't open your app.

1. Supabase Dashboard → **Authentication** → **URL Configuration**
2. Under **Redirect URLs**, click **Add URL**
3. Add: `io.supabase.golocal://login-callback`
4. Click **Save**

---

## Step 3 — Get Gemini API key (free)

1. Go to **https://aistudio.google.com**
2. Sign in with Google → **Get API Key** → **Create API key**
3. Copy the key (starts with `AIzaSy...`)
4. Open `.env` → replace `your_gemini_api_key_here` with your key

---

## Step 4 — Install & run

```bash
flutter pub get
flutter run
```

---

## Full user flow (end to end)

```
1. Open app → Welcome screen
2. Tap Sign Up → fill name, email, password (min 6 chars) → Sign Up
3. See "Check your inbox" screen → open email → click verification link
4. Link opens app (or browser) → now email is confirmed
5. Go back to app → Login → enter same email + password → Home screen ✅
6. Browse artisans, food, folklore on home feed
7. Tap map tab → see pins on OpenStreetMap
8. Tap chat button → ask Naradha anything → real AI response
9. Tap ♥ on any artisan → saved to favorites (persists after app restart)
```

---

## What's fixed in this version

| Bug | Fix |
|---|---|
| "No network connection" false error | Fixed error detection — catches SocketException properly |
| Keys not filled in | `.env` now has your real Supabase keys pre-filled |
| Google Maps meta-data causing crash | Removed from AndroidManifest |
| OSM map tiles blocked on Android | Added network_security_config.xml |
| Email verification deep link broken | AndroidManifest deep link scheme fixed |
| App label was "golocal_app" | Changed to "GoLocal" |
| Favorites lost on restart | shared_preferences loaded on startup |
| Supabase version too old | Bumped to ^2.8.4 (PKCE support) |

---

## Cost — ₹0 forever

| Service | Free limit |
|---|---|
| Supabase | 500 MB DB · 50k monthly users · 50k emails/month |
| OpenStreetMap | Unlimited |
| Google Gemini 1.5 Flash | 1,500 requests/day |
| shared_preferences | Local, unlimited |
