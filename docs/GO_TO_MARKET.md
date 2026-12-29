# CatXapp Go-to-Market System

Organic-first playbook for a niche B2B tool: scrap yards and catalytic converter buyers — not a mass-consumer app.

**Bottom line:** Highest-ROI work is free — App Store optimization, yard communities, and direct outreach. Paid ads come after those foundations, cheapest/highest-intent first (**Apple Search Ads → Meta App installs → Google**). Lead with the **yard workflow** (cart, margin, PDF) plus live PGM pricing — that’s what competitors struggle to copy.

**Live links**

| Asset | URL |
|-------|-----|
| App Store | `https://apps.apple.com/us/app/catxapp/id6784522794` |
| Website | `https://catxapp.com` |
| Support | `https://catxapp.com/support.html` |
| Privacy | `https://catxapp.com/privacy.html` |
| Apple ID (numeric) | `6784522794` |

**Related docs:** [`TESTFLIGHT.md`](TESTFLIGHT.md) · [`APP_STORE_SUBMISSION.md`](APP_STORE_SUBMISSION.md) · [`LAUNCH_DAY.md`](LAUNCH_DAY.md) · [`FACEBOOK_ADS.md`](FACEBOOK_ADS.md) · [`../website/README.md`](../website/README.md)

---

## Positioning (vs competitors)

Established App Store apps (Cat DB, Eco Cat, Catalytic Converter Guide, etc.) validate demand. Your edge:

- Live **Pt · Pd · Rh** spot-adjusted prices (refresh on tap)
- Partial-code search when stamps are hard to read
- **Pro yard workflow:** cart, integrity, margin, saved loads, PDF receipts

Market the workflow in ASO, ads, and organic posts — not only “another code list.”

---

## Weekly operating rhythm

| Day | Focus |
|-----|--------|
| **Monday** | Metrics sheet. Adjust ASO or ad spend (one change). |
| **Tue–Wed** | Organic: groups, forums, texts, yard visits. |
| **Thu** | Creative / demo video / screenshot captions. |
| **Fri** | Ship crash fixes if any; otherwise plan next week. |

**North star:** Pro trials started (App Store Connect → Subscriptions). Installs lead; paid subs lag the 7-day trial.

---

## Phase 0 — Release loop (every code change)

ASO text/screenshots alone do **not** need a new binary — edit in App Store Connect. For code changes:

1. Xcode → bump **Marketing Version** (e.g. `1.0` → `1.0.1`) and **Build** (`CURRENT_PROJECT_VERSION` must increase).
2. Destination: **Any iOS Device** (not Simulator).
3. **Product → Archive** → Organizer → **Distribute App** → **App Store Connect** → **Upload**.
4. Optional: TestFlight internal install ([`TESTFLIGHT.md`](TESTFLIGHT.md)).
5. App Store Connect → **+ Version** → What’s New → select build → **Submit**.
6. After approval: confirm website + [`AppLinks.swift`](../catxapp/Support/AppLinks.swift) still use the live App Store URL.

---

## Phase 1 — App Store ASO (do this first — free)

Highest leverage: buyers already search the App Store for converter pricing.

### Listing checklist

| Field | Action |
|-------|--------|
| **Name** (30) | Pack brand + “cat converter” + “price” — paste below |
| **Subtitle** (30) | Pricing / serial lookup — paste below |
| **Promotional text** | Refresh anytime (no review) |
| **Description** | Workflow + 20,000+ codes + trial + disclaimer |
| **Keywords** (100) | No repeats of words already in name/subtitle |
| **Screenshots** | Caption overlays; order below |
| **Ratings** | Native review prompt after PDF / 3rd search (next app build); ask first 10–20 users personally |
| **Reviews** | Reply to every review — yards use them as legitimacy checks |

### ASO weekly rules

- Check **Analytics**: impressions → product page views → downloads.
- Change **one** field per week (name **or** subtitle **or** keywords **or** screenshot order).
- Confirm character counts in Connect before publishing — Apple truncates silently.

### Seller name

To show **Quantumficial LLC**, request Individual → Organization at [developer.apple.com/contact](https://developer.apple.com/contact) (D-U-N-S required). Does not block ads.

---

## Ready-to-paste App Store metadata

Paste into App Store Connect. Counts verified ≤ Apple limits.

### Name (30 chars max) — 28 chars (live)

```
CatXapp: Catalytic Converter
```

Fallback if you ever need a shorter name:

```
CatXapp
```

### Subtitle (30 chars max) — 23 chars (live)

```
Pricing & Serial Lookup
```

### Promotional text (170 chars max — editable anytime)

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

### Keywords (100 chars max) — 74 chars (Astro-tuned)

Do **not** repeat name/subtitle (`catalytic`, `converter`, `pricing`, `serial`, `lookup`).

**Keep (pop/diff worth it):** `catalyst` (39/13), `scrap` (33/9), `value` (35/11), `platinum` (35/19), `buyer` (31/17), `yard` (30/19), `pgm` (30/17), `worth` (26/9), `palladium` (22/15), `rhodium` (already #25), `codes`.

**Skip:** `iscrap` / `cat db` (brand walls), `identify` (diff 49), `dpf` (42), `salvage` (34), `recycling` (pop 9). Fix typo `catalytst` → `catalyst`.

```
catalyst,scrap,value,platinum,buyer,yard,pgm,worth,palladium,rhodium,codes
```

### What’s New (next binary)

```
Faster search and pricing for the yard. If CatXapp helps your buys, please leave a short review — it helps other yards find us.
```

### Screenshots

Use Simulator shots in `website/assets/screenshots/`. Order:

1. `01-search-result.png` — live price on a real code (must stay first)
2. `02-partial-search.png` — partial match
3. `03-market-home.png` — Pt · Pd · Rh strip
4. `04-cart.png` — build a load
5. `06-margin.png` or `05-pdf-receipt.png` — margin / PDF

**Caption overlays** (add in Connect or image editor):

| Shot | Caption idea |
|------|----------------|
| 1 | 20,000+ Codes, Instant Match |
| 2 | Partial Code Search |
| 3 | Live Pt · Pd · Rh Pricing |
| 4 | Build a Load |
| 5 | Set Margin · Export PDF |

Later: 15–20s preview video in a real yard (hands + stamp → price). Authenticity beats polish here.

### Support / Privacy / Copyright

```
https://catxapp.com/support.html
https://catxapp.com/privacy.html
2026 Quantumficial
```

---

## Phase 2 — Organic & community (run with ASO, before heavy ads)

Word of mouth in this trade often beats ads on a bootstrapped budget.

| Channel | What to do |
|---------|------------|
| **Waitlist email** | [`LAUNCH_DAY.md`](LAUNCH_DAY.md) template + App Store link |
| **Facebook groups** | Join and participate (not spam): Catalytic Converter Buyers USA, regional We Buy Cats / DPF groups. Answer pricing questions; mention CatXapp when relevant |
| **Scrap Metal Forum** | [scrapmetalforum.com](https://scrapmetalforum.com) — introduce yourself; offer the app as a tool in relevant threads |
| **iScrap App** | Reach out about listing / guest post / partnership ([iscrapapp.com](https://iscrapapp.com)) |
| **ScrapMonster** | Resource/directory listing ([scrapmonster.com](https://scrapmonster.com)) |
| **Reddit** | r/Scrapping — honest “I built this” post, not hard sell |
| **YouTube / TikTok** | 30–60s demos: partial search + PDF receipt; optional free Pro month for 2–3 scrapping creators |
| **Direct yards** | Call or visit 10–20 local yards with a live phone demo — high conversion for B2B niche |
| **Print** | Cards/flyers: catxapp.com + QR → App Store |
| **ISRI** | Longer-term: regional events / booth when budget allows |

### Organic post template

```
CatXapp is live on iPhone — catalytic converter price lookup for the yard.

• 20,000+ codes (partial search works)
• Live Pt / Pd / Rh pricing
• Cart, margin & PDF on Pro — 7-day trial

Download: https://apps.apple.com/us/app/catxapp/id6784522794
Web: https://catxapp.com

Prices are estimates — always verify before you buy.
```

Tag shared links with UTMs when useful, e.g. `?utm_source=facebook&utm_medium=organic&utm_campaign=yard_group`.

---

## Phase 3 — Paid ads (sequence after organic foundations)

**Order:** Apple Search Ads → Meta App installs → Google. Do not scale spend until you know CPA for **trials**.

### A. Apple Search Ads (first paid test) — $5–10/day

Pay per tap/install from App Store search. Intent is maximal (“catalytic converter price”).

- Exact match: `catalytic converter`, `converter prices`, `scrap catalytic`, `cat converter`
- Start **$5–10/day**
- Watch cost per tap vs install rate

### B. Meta (Facebook / Instagram) — after ~20–30 installs or if organic is slow

Full Pixel setup: [`FACEBOOK_ADS.md`](FACEBOOK_ADS.md).

1. Pause waitlist / Lead campaigns.
2. Campaign: **App promotion / App installs** → iOS → App ID `6784522794`.
3. Audience: US; scrap metal / recycling / auto salvage interests; ages 25–64.
4. Creative: screenshots + panels; CTA Install/Download; no waitlist; no “guaranteed ACC” claims.
5. Start **$15–20/day**. Optional: retarget catxapp.com visitors.
6. Refresh creatives every ~2 weeks or when frequency > ~3.

### C. Google — last among paid

1. Prefer **App campaigns** (iOS) once Apple + Meta have a baseline — **$15–20/day**.
2. **Search → website** is lower priority: scrap-buying advertisers inflate CPCs on “sell catalytic converter” style queries. Only after Apple + Meta work.
3. Wire conversions in [`website/site-config.js`](../website/site-config.js) when ready:

```js
googleAdsId: "AW-XXXXXXXXX",
googleAdsConversionLabel: "XXXX"
```

4. Search Console: verify `catxapp.com` → submit `https://catxapp.com/sitemap.xml`.

Suggested UTM for Search → site:

```
https://catxapp.com/?utm_source=google&utm_medium=cpc&utm_campaign=catxapp_search
```

**Default total paid once all three run:** still keep it modest (~$30–50/day). Raise only on winning campaigns with known CPA trial.

---

## Phase 4 — Website SEO (does not block week 1)

Homepage already has solid on-page SEO and JSON-LD (`SoftwareApplication` + `FAQPage`). Next content (after ASO + organic outreach):

1. Guide: “How to price a catalytic converter”
2. Landing: “Catalytic converter code lookup” → App Store CTA
3. “Live Pt · Pd · Rh prices for scrap buyers”
4. Optional later: sample lookup demo (hard — pricing lives in the iOS app; don’t block GTM on this)

Publish 1–2 honest practical posts/month when bandwidth allows. Seek trade backlinks (iScrap, ScrapMonster), not generic directories.

---

## Phase 5 — Weekly metrics sheet

Google Sheet, one row per week:

| Metric | Source | Aim |
|--------|--------|-----|
| App Store impressions | ASC Analytics | Up week over week |
| Product page views → download % | ASC | > ~30% if traffic is targeted |
| Installs | ASC / ads | Learn baseline |
| Trials started | ASC Subscriptions | **Primary KPI** |
| Trial → paid | ASC Sales | Quality of acquisition |
| Ad spend | Apple / Meta / Google | Stay in budget |
| CPA install / CPA trial | Spend ÷ events | Cut losers, scale winners |
| Organic site sessions + top referrers | Analytics / Search Console | Forums & groups |
| Crashes | Xcode Organizer | Zero critical |
| Ratings count / average | ASC | 5+ honest reviews ASAP |

**Kill rule:** ad set spend > 3× target CPA trial with zero trials → pause.  
**Ship rule:** critical crash → fix within **7 days**.

---

## Phase 6 — Later product upgrades

- In-app **StoreKit review** after 3 successful code lookups (ships in app; Apple still rate-limits the dialog)
- Share sheet (“Send App Store link to another yard”)
- Seller name → Quantumficial LLC
- Do **not** prioritize Android, content farms, or Ads API automation until CPA is stable

---

## 30 / 60 / 90 day plan

### Days 1–30

- [ ] Paste ASO name / subtitle / keywords / promo / description into Connect
- [ ] Screenshot order + captions; reply to existing reviews
- [ ] Email waitlist; text 10 yards; visit a few with a live demo
- [ ] Join 5–10 Facebook groups + Scrap Metal Forum (participate, don’t spam)
- [ ] Reach out to iScrap / ScrapMonster about listings
- [ ] Search Console verify + sitemap
- [ ] Create metrics sheet
- [ ] Optional: start drafting “How to price a catalytic converter” page
- [ ] **Do not** dump budget into Google Search yet

### Days 31–60

- [ ] Stay active in groups/forums; request reviews from real users
- [ ] Ship 2–3 short demo videos
- [ ] Publish 1–2 SEO posts if capacity allows
- [ ] Plan in-app review prompt for next app version
- [ ] If organic traction exists, start **Apple Search Ads** at $5–10/day

### Days 61–90

- [ ] Review ASC analytics; one ASO tweak
- [ ] If Apple Search Ads CPA is sane, add **Meta App installs** ($15–20/day)
- [ ] Consider Google App campaigns last
- [ ] Reassess trial → paid; cut losers; scale winners only

---

## Do not

- Claim guaranteed or “official ACC” prices.
- Use waitlist CTAs now that the app is live.
- Change multiple ASO fields the same day.
- Lead paid with Google Search before Apple Search Ads + organic.
- Scale spend before you know CPA for **trials**.
- Block launch work on a web price-demo or a big blog before ASO + yard outreach.
