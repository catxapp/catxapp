# App Store Submission

Submit the app and subscription metadata together for review.

## Prerequisites

- [ ] TestFlight beta complete with no blockers ([`TESTFLIGHT.md`](TESTFLIGHT.md))
- [ ] Screenshots captured (see below)
- [ ] `https://catxapp.com/privacy.html` live

## Screenshots

**Required:** 6.7" iPhone (1290 × 2796 px)

In Simulator: **iPhone 17 Pro Max** (or largest available) → **⌘S** to save screenshot.

| File | Screen |
|------|--------|
| 01-search.png | Home search with results |
| 02-cart.png | Cart with line items |
| 03-pricing.png | Pricing / margin settings |
| 04-paywall.png | Subscription paywall |

Upload in App Store Connect → your app → **App Store** tab → version → **Screenshots**.

## Metadata template

### Name

```
CatXapp: Catalytic Converter
```

(Fallback if you need a shorter name: `CatXapp`.)

### Subtitle (30 chars max)

```
Pricing & Serial Lookup
```

### Promotional text (optional, 170 chars)

```
Live PGM prices, carts, margin, and live chat on Pro. 7-day Pro trial on the App Store.
```

### Description

```
CatXapp is built for scrap yards and catalytic converter buyers who need fast, reliable price lookups in the field.

• Search 20,000+ converter codes — partial matches work when stamps are hard to read
• Live PGM-adjusted pricing tied to platinum, palladium, and rhodium markets
• Cart tools with integrity, totals, and PDF export
• Live chat with a real person on Pro
• Private margin setting so you control your pay price
• Save and recall carts for repeat customers

Try CatXapp Pro free for 7 days through the App Store. After your trial, Pro continues at $17.99/month unless you cancel. Essential lookup-only plans are also available from $9.99/month. New users get 5 free code lookups per week.

Prices are estimates based on catalog data and live metal markets. Always verify before buying.
```

### Keywords (100 chars max, comma-separated)

Do not repeat name/subtitle tokens (`catalytic`, `converter`, `pricing`, `serial`, `lookup`). Astro-tuned (skip high-diff / brand terms):

```
catalyst,scrap,value,platinum,buyer,yard,pgm,worth,palladium,rhodium,codes
```

Full go-to-market playbook (organic-first ASO, ads sequence, weekly metrics): [`GO_TO_MARKET.md`](GO_TO_MARKET.md).
### Support URL

```
https://catxapp.com/support.html
```

### Privacy Policy URL

```
https://catxapp.com/privacy.html
```

### Copyright

```
2026 Quantumficial
```

(Adjust to your legal entity name.)

### Age rating

Complete the questionnaire — expect **4+** (no restricted content).

### App Privacy

- Data not collected (app stores preferences locally on device)
- No tracking

## Review information

**Notes for reviewer:**

```
CatXapp offers a free tier (5 code lookups per week, stored locally), Essential ($9.99/mo, $79.99/yr) for unlimited code lookup with live PGM prices, and Pro ($17.99/mo, $149.99/yr) for cart, margin, saved carts, and PDF export. A 7-day free trial is available on Pro monthly via StoreKit introductory offer. Users start the trial through the App Store.

To test without subscribing in a debug build: Settings → Debug → Access → Subscription Required (and set Tier as needed).

To test purchase/trial: use a Sandbox account on device. Products: quantumficial.catxapp.essential.monthly, quantumficial.catxapp.essential.annual, quantumficial.catxapp.pro.monthly, quantumficial.catxapp.pro.annual.

No login required. All data stored locally on device.
```

**Demo account:** Not required (no server login).

**Contact:** Your email and phone for App Review.

## Submit

1. App Store Connect → your app → **App Store** tab
2. Create version **1.0**
3. Select the TestFlight build
4. Fill metadata, screenshots, privacy, age rating
5. Attach subscription products for review
6. **Add for Review** → **Submit to App Review**

Review typically takes 24–48 hours; first submission may take longer.

## If rejected

- Read resolution center message carefully
- Common fixes: clarify trial in review notes, update privacy policy, subscription metadata mismatch
- Fix, bump build number, re-upload, resubmit

## After approval

Proceed to [`LAUNCH_DAY.md`](LAUNCH_DAY.md).
