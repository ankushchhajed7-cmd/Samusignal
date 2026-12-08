# PERSONAL FX — Strategy 6 (Hedge Ladder): पूरा हाल — **अभी का EA v10.95** (8 Dec 2026)

नए Claude session / account के लिए handover। पहले ये file पढ़ो, फिर `STATE.md` (repo का पूरा इतिहास)।

> **27 Nov शाम:** user ने कहा "v9.0 तक का सब रखो, उसके बाद के सारे बदलाव हटाओ"। v9.1 / v9.2 / v9.3 हटाए गए।
> **27 Nov रात:** user का नया प्लान backtest (round 17) के बाद **Final** → **EA v10.1** बना।
> नाम 10.1 क्यों: पुरानी v9.1 file पहले VPS पर जा चुकी हो सकती है। उसी नाम से नई file भेजें तो गड़बड़ होती, इसलिए 10.1 से नई गिनती।
> **27 Nov रात:** v10.1 में bug मिला → **v10.2** (नीचे 3.11)। फिर SELL अटकने की वजह मिली → **v10.3** (नीचे 3.13)। फिर user ने पूरे नियम दोबारा बताए → **v10.4** (नीचे 3.14, यही असली नियम)। **v10.5** = वही नियम + बारी वाले hedge पर S/L (phone पर दिखे)। **v10.6** (1 Dec) = + net trail, lock arm 1.2, safety fixes, target भाव line। **v10.7** (1 Dec) = v10.6 + Strategy default 6 + FirebaseAuth paste fix। **v10.8** (2 Dec) = + उसी pair का हाथ का extra trade cycle के हिसाब में। **v10.9** (5 Dec) = user का अपना नियम (S6_KeepFirstHedge, नीचे 21)। **v10.91** = ऊपर वाले lock का trail $0.20 के कदम में (नीचे 22)। **v10.92** (6 Dec) = v10.91 + app को "किस भाव पर सब बंद" (नीचे 23)। **v10.93** (6 Dec) = 2 SELL खुले हों तो ऊपर वाला नया BUY 0.02 (नीचे 26)। **v10.94** (6 Dec) = Firebase LOG — हर trade / pending / EA line (नीचे 27)। **v10.95** (8 Dec) = दोनों तरफ़ सीढ़ी, switch `S6_BothLadder` (नीचे 29)। **अगला version: v10.96**।

---

## 0. 🔑 नए account / नए session के लिए PROMPT (copy-paste)

नीचे वाला पूरा block नए Claude Code session (repos: Samusignal, GRID-STARTAGY-2, SAMUSIGNAL-AI, INVESTOR-ID) में पहला message बनाकर paste करो:

```
तुम मेरे trading projects पर काम कर रहे हो। सबसे पहले ये पढ़ो, फिर काम:
1) Samusignal/S6_HANDOVER.md (पूरा) — PERSONAL FX EA Strategy 6, VPS Helper, apps, बाकी काम
2) Samusignal/STATE.md — हर version का कारण
3) SAMUSIGNAL-AI/STATE.md — नया app (PATTERN, DECIDE, GOLD, COPY)

मेरे नियम (हमेशा):
- जवाब हिंदी (देवनागरी), numbered points, असली भाव के उदाहरण, आसान भाषा।
- पहले सुझाव, बनाना सिर्फ़ मेरे "Final" या साफ़ "बना दो" पर। Strategy बदलने से पहले backtest (Samusignal/research/s6sim)।
- हर बदलाव पर version बढ़ाओ। Flow: branch ccr-… पर commit → PR (gh api REST) → squash-merge खुद → branch को main पर reset।
- सच बोलो, गलत नंबर नहीं। असली पैसे के जोखिम से पहले चेतावनी। असली MT5 पर auto order कभी नहीं, बिना अलग "Final"।
- **सबसे बड़ी प्राथमिकता (6 Dec): DD control।** Profit बाद में; हर आइडिया / backtest में सबसे पहले max DD, औसत DD, Basket SL गिनती दिखाओ। दूसरा फोकस: अटका SELL कैसे संभलें (sec 3 point 28)।
- **हाँ में हाँ मत मिलाओ:** मेरी बात सही हो तो सही कहो, गलत हो तो सीधे टोको ("ये गलत है, क्योंकि…") — code / backtest से जाँचकर। पक्का न हो तो "पता नहीं, backtest से पता चलेगा"। "100% profit" / "कभी SL नहीं" जैसी बात पर तुरंत टोको।
- Experts screenshot मत माँगो — पहले app S6 LIVE के 🧾 LOG (EA v10.94+) से पूछो / पढ़ो।
- Secrets (FirebaseAuth, TwelveData, Telegram, Gemini key) कभी chat / commit में नहीं, chat में माँगना भी नहीं। Public GitHub log में balance / login / server / ticket नहीं।
- SAMUSIGNAL-PRO (paid repo) को मत छूना।

अभी की हालत (6 Dec 2026):
- PERSONAL FX EA = v10.94 (vps-ea/PERSONAL FX v10.94 - GRID.mq5; trade नियम = v10.93 + Firebase LOG, app S6 LIVE 🧾 LOG tab): मेरा अपना S6 नियम (S6_KeepFirstHedge=true) + app को target भाव + 2 SELL खुले हों तो ऊपर वाला BUY 0.02 (S6_UpLot2Sell)।
- खुला सवाल: 2 SELL (पहला पक्का + एक अटका) वाली हालत — v10.93 में ऊपर BUY 0.02 बन चुका; अब "0.02 के बाद बाज़ार लौटे / cycle −$13 के आसपास जम जाए" का हल। sec 3 point 28 पढ़ो (A, B खारिज; C बाकी)। पहले मौजूदा नियम का backtest: cycle कितनी बार / कितने घंटे जमे, अपने आप +$2 पर कितने निकले।
- SAMUSIGNAL-AI app = v1.47.5 (PATTERN page पर 🚀 TRADE TO MT5 · PERSONAL FX, "नहीं भरा" अपने आप हटते)।
- Scheduled tasks (रोज़ की paper report रात ~10 बजे, GOLD START 20 वाली जाँच) पुराने account के session में थे — इस account में चाहिए तो S6_HANDOVER sec 25 देखकर दोबारा बनाने को पूछो।
```

---

## 1. काम करने का तरीका (user की पसंद)
1. जवाब **हिंदी (देवनागरी)** में दो, Hinglish भी चलता है। कुछ पूछना हो तो **नंबर वाले format (1, 2, 3…)** में।
2. समझाते समय **trade नंबर** (1 नंबर, 2 नंबर…) और असली भाव के उदाहरण दो, जैसे "BUY 0.02 @ 4000 → 1 नंबर SELL 3997"।
3. **पहले सुझाव दो, बनाओ सिर्फ़ "Final" बोलने पर।** नियम बदलने से पहले **backtest** करो, फिर Final।
4. हर बदलाव पर version बढ़ाओ। Flow:
   - branch `ccr-de58b3c2-9qoj0z` पर commit
   - PR खोलो
   - squash-merge खुद करो
   - branch को main पर reset करो
5. सच बोलो। गलत नंबर मत दो। Real पैसे के जोखिम से पहले चेतावनी दो।
5a. **हाँ में हाँ मत मिलाओ (user, 6 Dec):** user की बात सही हो तो "सही" (code / हिसाब से जाँचकर), गलत हो तो सीधे "गलत है, क्योंकि…"। पक्का न हो तो साफ़ कहो। "100% profit", "60 का SL कभी नहीं" जैसी बात पर टोकना ज़रूरी।
5b. Claude message के बीच अपने आप काम नहीं करता — "समय है, सोचते रहो" पर साफ़ बताओ; अगली बार ठोस backtest / नंबर लाओ।
6. **Secrets कभी chat या commit में नहीं:** FirebaseAuth, TwelveData key, Telegram token, Gemini key। Public GitHub Actions log (INVESTOR-ID) में balance, login या server मत छापो।
7. SAMUSIGNAL-PRO (paid repo) को मत छूना।

---

---

## 2. Repos और files
| चीज़ | जगह |
|---|---|
| **EA (अभी का, आखिरी)** | `Samusignal/vps-ea/PERSONAL FX v10.94 - GRID.mq5` (= v10.93 + Firebase LOG) · `PERSONAL FX v10.93 - GRID.mq5` (= v10.92 + 2 SELL पर ऊपर BUY 0.02) · `PERSONAL FX v10.92 - GRID.mq5` (= v10.91 + target भाव app को) · `PERSONAL FX v10.91 - GRID.mq5` (= v10.9 + trail $0.20 कदम) · `PERSONAL FX v10.9 - GRID.mq5` (= v10.8 + user नियम S6_KeepFirstHedge=true; false = बिल्कुल v10.8) · पिछला `PERSONAL FX v10.8 - GRID.mq5` (= v10.6 नियम + default 6 + Firebase fix + हाथ का extra trade हिसाब में) (v10.4 नियम — नीचे 3.14 — + S/L + net trail — 3.16) |
| EA पिछला (backup, पुराने नियम) | `Samusignal/vps-ea/PERSONAL FX v9.0 - GRID.mq5` |
| नए प्लान की बातचीत + backtest table | `Samusignal/S6_NEW_PLAN.md` |
| इतिहास / हर version का कारण | `Samusignal/STATE.md` |
| Backtest simulator (research) | `Samusignal/research/s6_bt2.py` + `.github/workflows/s6-research.yml` (branch `ccr-de58b3c2-9qoj0z` पर push होते ही असली gold GC=F 1m 7 दिन + 5m 60 दिन; local: `python3 research/s6_bt2.py --synthetic 1500`) |
| App **S6 LIVE** (PWA) v2.5.0 | repo `GRID-STARTAGY-2/index.html` — LIVE · LADDER · RISK · HISTORY · 🩺 CHECK · SETUP; LIVE में 🔮 आगे का अंदाज़ा; CHECK में 📝 सुधार सूची; `?demo=1` |
| Live data जाँच (public log) | repo `INVESTOR-ID/.github/workflows/feed-check.yml` → `S6_HB / S6_DIAG / S6_ERR / S6_HAAL / S6_LIVE / S6_HEDGES / S6_PEND / S6_EV / S6_CY / S6_NOTE` |
| Firebase | `/personalfx/s6live/<S6_LiveKey=s6>/` → `hb`, `live/<pair>`, `events`, `cycles`, `notes` |

---

## 3. v10.1 / v10.2 के trade नियम (अभी के) — user का नया प्लान (B)
उदाहरण: **main BUY 0.01 @ 4000** (हाथ से)। SELL 0.01 हर $3।

1. **Main lot 0.01** (पहले 0.02)। अकेला हो तो TP **+$2** (4002)। `S6_TP_Usd` = 2 per 0.01।
2. **SELL hedge:** 3997, 3994, 3991… हर $3 पर 0.01। Pending STOP आगे के 5 levels पर (v9.0 जैसा)।
3. **हर SELL (1 नंबर भी) पर $1 नियम:** +$2 पार → lock, **+$1** पर बंद — **नीचे से** (v10.4; v10.3 में बिना क्रम था, हटाया); जोड़ी (आखिरी 2) +$1; तिकड़ी (आखिरी 3) +$1। नया SELL तभी जब ऊपर वाले profit में (v10.4)।
4. **दूसरा BUY 0.01 (नया):**
   - कब: SELL खुले हों और भाव लौटकर **main के भाव 4000** पर आए।
   - कैसे: EA 4000 पर BUY STOP (comment **"PFX6HB"**) रखता है। भरते ही दूसरा BUY।
   - **एक cycle में एक ही बार** (GV `PFX6B2_<main ticket>`)।
   - अकेला बंद नहीं होता। सिर्फ़ cycle के साथ बंद।
   - सारे SELL बंद हो जाएँ और दूसरा BUY न भरा हो → pending हटता है।
   - `S6_SecondBuyOn` = false करो तो ये बंद (बाकी नियम वही)।
5. **Cycle बंद (सारे trade), जो पहले आए:**
   1. पक्का + खुले ≥ **$2** (Net)
   2. main profit में और खुले ≥ **$2** (Cycle TP)
   3. main घाटे में और खुले ≥ **$2** (Basket TP)
   4. SELL सब बंद, सिर्फ़ main + दूसरा BUY बचे → दोनों मिलाकर ≥ **$2** (TP)
   5. खुले ≤ **−$60** (Basket SL)
6. कोई घाटे वाला कट नहीं (−$2 कट नहीं), lock 1.2 नहीं।
7. **Inputs (v10.1 default):**
   - Strategy = 6, `S6_HedgeLot` = 0.01, `S6_Gap_Usd` = 3
   - `S6_TP_Usd` = **2**, `S6_CycleNetUsd` = **2**, `S6_CycleTP_Usd` = **2**, `S6_BasketTP_Usd` = **2**
   - `S6_SecondBuyOn` = **true** (नया)
   - `S6_LockArmUsd` = 2, `S6_LockUsd` = 1, `S6_PendingAhead` = 5, `S6_BasketSL_Usd` = 60
   - `S6_LiveOn` = true, `S6_LiveKey` = s6, `S6_LivePushSec` = 5, FirebaseAuth (सिर्फ़ MT5 में)
   - **Main trade हाथ से 0.01 लगाना** (0.02 नहीं)।
8. **Backtest round 17** (असली gold, `research/s6_bt2.py`):

   | | 1m: $/cycle · $/घंटा · SL | 5m: $/cycle · $/घंटा · SL |
   |---|---|---|
   | v9.0 (main 0.02, $6/$3/$5) | $3.86 · 2.25 · 17 | $5.31 · 2.64 · 8 |
   | **v10.1 (B)** | $1.55 · 1.62 · 5 | $1.96 · 1.77 · 2 |
   | (A) 1 नंबर सिर्फ़ cycle पर (नहीं चुना) | $1.51 · 0.54 · 1 | $1.77 · 0.51 · 1 |

   - v10.1: प्रति घंटा ~30% कम कमाई, पर SL कम (1m 17 → 5, 5m 8 → 2)। main lot आधा।
9. **Code में कहाँ (S6ManageSymbol):**
   - scan: `PFX6HB` → `b2Tk / b2PL` (hedge list में नहीं)
   - `total = mPL + sumH + b2PL`
   - Net / basket / cycle / SL close में b2 भी बंद
   - `hn==0` branch: main + b2 मिलाकर TP / SL
   - "v10.1: doosra trade" block: pending रखना / हटाना
   - hedge pending loop और app की pend list "PFX6HB" छोड़ते हैं
10. **ध्यान दो:**
   - App की LIVE ladder में दूसरा BUY अलग row में नहीं दिखता। पर कुल (total) में उसका P/L जुड़ा है।
   - EA यहाँ compile नहीं हुआ (MetaEditor नहीं)। VPS पर compile नतीजा देखना।
   - पहले **demo** पर चलाओ।
11. **v10.2 bug fix** (27 Nov रात, user "A Final"):
   - Live में दिखा: main + दूसरा BUY @ 3650.273, सारे SELL बंद, भाव ~3645 → pending सिर्फ़ 3641.27 से नीचे, **2 नंबर 3644.273 नहीं लगा**।
   - वजह: SELL न हों और दूसरा BUY खुला हो तो EA $2 जाँचकर हर बार लौट जाता था, pending वाला हिस्सा चलता ही नहीं था।
   - Fix: लौटना सिर्फ़ बंद करने पर। दूसरा BUY खुला हो तो main अकेला TP पर बंद नहीं होता और broker TP नहीं लगता।
   - Backtest simulator में ये bug नहीं था, यानी round 17 का (B) = v10.2।
16. **v10.6** (1 Dec, user "yes"): cycle अब fixed $2 पर नहीं — **net trail**: पक्का + खुले $2 पार → peak से $0.50 नीचे आए तो सब बंद (कम से कम $1.50)। Lock arm **1.2**। Cycle बंद करते समय पहले pending हटें, अधूरा बंद → दोबारा। Main बंद होने पर भी SL −60। Pending safety (tick size, 2× spread, 10 sec cooldown)। Broker S/L में swap। Chart पर "$ band @ भाव" + "SL @ भाव" line + phone push। Backtest gold 5m: $2.06 → $5.37 / cycle। STATE.md में पूरा।
17. **v10.61** (1 Dec, user): उसी v10.6 file में `Strategy` का default अब **6** — chart पर लगाते ही Strategy 6, सारी S6 settings default, user को कुछ नहीं बदलना (सिर्फ़ `FirebaseAuth` secret, अगर ज़रूरत हो)।
18. **v10.62** (1 Dec, user): FirebaseAuth paste कटता था → अब 4 हिस्से (`FirebaseAuth`..`FirebaseAuth4`) जुड़ते हैं, या file `MQL5\Files\pfx_firebase_auth.txt` (कोई सीमा नहीं); space/नई line/quote अपने आप हटते हैं; Experts log में लंबाई + आखिरी 4 अक्षर।
19. **v10.7** (1 Dec, user): 10.61 + 10.62 का नया नाम `PERSONAL FX v10.7 - GRID.mq5`। Trading नियम वही।
20. **v10.8** (2 Dec, user "Final"): उसी pair पर main के बाद लिया हाथ का extra trade अब cycle में — उसका P/L net / trail / Cycle / Basket TP में, अलग $2 TP नहीं, cycle के साथ बंद, हाथ से बंद किया तो "पक्का" में, Basket SL −$60 में भी, target line में उसका lot। Hedge सिर्फ़ main से। Extra न हो तो v10.7 जैसा।
21. **v10.9** (5 Dec, user: "अभी से बनाइए, live पर देखेंगे") — input `S6_KeepFirstHedge=true` (false = बिल्कुल v10.8):
   - **पहला hedge** (cycle में सबसे पहले भरा, GV `PFX6FH_<main>`) कभी अकेला बंद नहीं — न lock, न जोड़ी, न तिकड़ी। सिर्फ़ net +$2 या Basket SL −$60 पर पूरे cycle के साथ।
   - दूसरे hedge से पुराने नियम (हर $3, lock 1.2 → +1, नया hedge सिर्फ़ जब सारे खुले hedge profit में, जोड़ी/तिकड़ी पहले hedge को छोड़कर)।
   - भाव main की दिशा में: आखिरी main-दिशा trade से +$3 (`S6_UpGap_Usd`) → नया 0.01 (comment `PFX6U`, pending STOP; भाव पहले ही आगे हो तो market) — सिर्फ़ जब पहला hedge खुला हो। पुराना b2 (`PFX6HB`, main के भाव पर) इस mode में बंद।
   - नया खुलते ही पिछले हर main-दिशा trade पर lock: +$2 (`S6_UpLockUsd`) पार → चालू, peak से $1 (`S6_UpTrailGap_Usd`) पीछे trail, कम से कम +$2 (GV `PFX6UA_/PFX6UP_<ticket>`)। सबसे नया (anchor) अकेला कभी बंद नहीं।
   - main भी lock से बंद हो सकता है → cycle चालू: main का ticket/भाव/दिशा/समय GV `PFX6VT/VO/VD/VM_<magic>_<sym>` में; net में main का पक्का (`S6PosClosedPL`); app का cycle तभी "बंद" जब pair पर कुछ न बचे।
   - cycle: net (पक्का + खुले) ≥ +$2 → सब बंद, fixed (net trail बंद)। Cycle/Basket TP (`total`) इस mode में नहीं। Basket SL −$60 वैसा।
   - OCO `PFX6U` को नहीं छूता। Cycle चलते हाथ से नया trade **मत** लेना (main बदल जाएगा)।
   - Pending: 0.02 lot वाला point; ऊपर जाने के बाद के नियम live देखकर। Backtest (s6u.js): chain net +65 बनाम v10.8 975, DD 186/310 — कमज़ोर, इसलिए **पहले demo**।
22. **v10.91** (5 Dec, user): ऊपर वाले lock का trail **$0.20 के कदम** में — input `S6_UpTrailStep_Usd=0.20`: lock = max($2, floor((peak − $1)/0.20) × 0.20) प्रति 0.01 lot → +$3.20 पर lock $2.20, +$3.40 पर $2.40, +$5 पर $4। Default settings ही user की final (कुछ बदलना नहीं)। बाकी v10.9 जैसा।
23. **v10.92** (6 Dec, user: "app बताए किस point पर सारे trade बंद होंगे"): trade नियम बिल्कुल v10.91। EA का target भाव (chart की हरी line: net +$2 / trail lock) और Basket SL भाव (लाल line) अब live JSON `tg` में (`p, usd, tr, pk, net, sl, slUsd`); hisaab `S6_ShowTarget` off हो तब भी। hb `cfg` में `trail, tgap, tmin`। App S6 LIVE v2.6.0 → LIVE में 🎯 "सब trade कहाँ बंद होंगे" (पुराने EA पर app खुद वही सीधी line निकालता है)।
24. **5–6 Dec live (BTC demo) — cycle ऊपर बंद नहीं हुआ, सुधार अभी PENDING (backtest बाकी):**
   - हालत (6 Dec, भाव 45,156): SELL 43,413.71 (−$17.43) + SELL 42,548.73 (−$26.08) + BUY 45,280.79 (−$1.31) = खुले **−$44.82**। Pending: BUY STOP 45,580.79 (= आखिरी BUY + $3, नियम सही) + SELL STOP 42,257 / 41,957 / 41,657 / 41,357 (एक-दूसरे से $3 पर; ये 44,957 पर लगे main के level से मिलते हैं)।
   - अंदाज़ा (पक्का नहीं — Experts log / comment चाहिए थे, user ने अभी नहीं भेजे): user का BUY LIMIT ~44,957 भरा → +$3 पर 45,280 वाला दूसरा BUY खुला → भाव लौटा → main $2+ lock पर बंद (नियम सही)। **असली दिक्कत:** 2 पुराने SELL (पिछले cycle के बचे, पहले से घाटे में) नए cycle में जुड़ गए; 43,413 "पहला SELL" बना। 2 SELL vs 1 BUY → ऊपर हर $1 पर −$1; 45,580 पर BUY2 → बराबर (~−$49 पर अटका); +$2 के लिए ~51,000 बिना रुके चाहिए; नीचे से ~40,500। हर गिरावट पर पुराना BUY $2 lock पर बंद → BUY की गिनती नहीं बढ़ती ("loop का घाटा", backtest में भी)।
   - User ने अपना नियम दोबारा बताया (6 Dec) — **EA में वैसा ही है:** BUY 100 → 97 SELL1 → वापस 103 → नया BUY 103 + 100 वाले पर $2 lock; ऊपर जाए तो cycle +$2 पर (1 SELL हो तो ~107 पर: 7+4+1−10), नीचे आए तो 100 वाला +$2 पर बंद।
   - **सुझाए आइडिया (user को बताए, कुछ नहीं बना; backtest `research/s6sim` पर करना है):**
     - **A.** नया main लगते समय पुराने (पिछले cycle के) hedge नए cycle में न जुड़ें — अलग अपने lock / Basket SL पर; या app/EA पहले चेतावनी दे।
     - **B.** पहला SELL + सबसे ज़्यादा profit वाला BUY (या पक्का मिलाकर) ≥ $0 → दोनों बंद (ऊपर SELL का बोझ हटे)।
     - **C.** cycle net घाटे में हो तो पुराने BUY का lock नहीं (BUY गिनती बढ़े) — खतरा: गिरावट में ये भी घाटे में।
     - **D.** 0.02 point (BUY lot = खुले SELL के बराबर) — पिछला backtest खराब (−96)।
     - **E.** छोटा Basket SL (−$25/−$30)।
     - मेरी सलाह: **A + B**, C/D/E से तुलना करके backtest, फिर user "Final"।
   - **6 Dec बाद में (user ने सुधारा):** नया trade तभी खुलता है जब पिछले सब बंद हों — इसलिए "पुराने cycle के SELL जुड़े" वाला अंदाज़ा **गलत**, आइडिया A बेकार। सही तस्वीर (अंदाज़ा, main ~43,757): पहला SELL 97 (43,413) पक्का, 94/91 वाले +$1 पर बंद, 88 वाला (42,548) $1.20 तक नहीं गया → atka; ऊपर BUY chain (103, 106…) lock से profit में बंद होती रही, पर 2 SELL vs 1 BUY → हर $1 ऊपर −$1 → Basket SL −60 लगा। 1 ही SELL होता तो DD ~−$3 पर रुकता और cycle ~106.5 पर +$2। 3 SELL अटक नहीं सकते (तीसरा भरते ही 2+3 जोड़ी lock, v8.8)। → user Final: **v10.93 (point 26)**।
   - User को कहा: हाथ से एक-दो SELL बंद मत करो (घाटा "पक्का" में जुड़कर cycle कभी +$2 नहीं); बंद करना हो तो पूरा cycle।
26. **v10.93** (6 Dec, user Final, backtest बाद में "real backtest में देखेंगे"): **सिर्फ़ एक बदलाव** — ऊपर +$3 वाला नया main-दिशा trade (PFX6U) खुलते / pending लगते समय cycle में **2 (या ज़्यादा) hedge खुले** हों → lot **2 × S6_HedgeLot = 0.02** (max 2x); 1 hedge → 0.01 (पहले जैसा)। हर नए trade पर फिर गिनती; पहले से लगा pending गलत lot का हो तो हटाकर सही lot का। Lock / trail lot के हिसाब से (0.02 पर कम से कम $4, $0.40 के कदम — पुराना code `f = vol/0.01`)। उदाहरण: BUY 100, SELL 97 + 94 (अटका) → 103 पर BUY 0.02 → हर $1 ऊपर net +$1 (पहले −$1)। खतरा: 0.02 खुलने के बाद नीचे लौटे तो हर $1 −$1। Switch `S6_UpLot2Sell` (false = v10.92)। hb `cfg` में `kfh, ugap, u2`। App S6 LIVE v2.6.1 नियम card में दिखाता है। **बाकी (बाद में):** इसका backtest (`s6u.js` में hn≥2 → 0.02) + SELL वाले नियम पर विचार।
27. **v10.94** (6 Dec, user "Yes": "Experts tab का screenshot माँगना न पड़े, आप खुद ढूँढो — BUY LIMIT कब / कहाँ लगा"): trade नियम बिल्कुल v10.93। Firebase `/personalfx/s6live/<S6_LiveKey>/log/<IST दिन YYYYMMDD>/l<ms>_<n>` = `{t, k, s, m, …}`: **k=D** हर trade खुला / बंद (`io` in/out, `d` BUY/SELL, `p`, `v`, `pl`, `pos`, `c` comment, कारण TP/S/L/EA/haath) · **k=O** हर pending लगा / भरा / हटा / expire (BUY LIMIT भी — हाथ, app या EA; magic अपना या 0) · **k=L** EA की मुख्य lines (PEHLA hedge, LOCK S/L, UPAR LOCK chalu, UPAR trade lot, jodi lock, pending level / FAILED, bina main pending hataya) — `S6Log(sym, m)` = Print + log · **k=E** हर push संदेश · **k=H** हर 60 sec HAAL (`b` भाव, `tot`, `net`, `h`)। 10 sec में एक PATCH (या 20 जमा), fail पर अगली बार; `S6_LogKeepDays` (7) से पुराने दिन PUT null से मिटते। Inputs `S6_LogOn`, `S6_LogKeepDays`। Balance / login नहीं। App S6 LIVE **v2.7.0**: 🧾 LOG tab — 7 दिन, filter (सब / Trade / EA / HAAL), cycle चुनो तो सिर्फ़ उसका log। **Claude के लिए:** यह session Firebase host तक नहीं पहुँचता (Default environment; "SamuSignal projects" environment में host allowed है — उस पर switch user ने 6 Dec को मना किया)। Firebase `?auth=` माँगता है, proxy वाला credential header में जाता है — काम करे यह पक्का नहीं; तब तक user app के LOG tab से पढ़कर बताए।
28. **6 Dec बातचीत — 2 SELL / 0.02 BUY के बाद क्या (user के साथ तय):**
   - **हालत (100 / 97 उदाहरण):** BUY 0.01 @100, SELL @97 पक्का, SELL @94 अटका, 103 पर BUY 0.02 (v10.93)। 103 पर main +$3 → $2 lock। भाव 102 → main +$2 बंद → बचे BUY 0.02 vs SELL 0.02 = **बराबर, cycle ~−$13 पर जमा** (खुले −15 + पक्का +2)। 94 से 106 के बीच net नहीं बदलता। (पहले Claude ने "हर $1 नीचे −$1" कहा था — वो सिर्फ़ ~$1 तक सही, सुधारा।)
   - **निकलना:** ऊपर 106 पर नया 0.02, 103 वाला $4 lock से बंद, हर झटका ~+$4 पक्का → net +2 पर cycle बंद (~113 तक सीधा)। नीचे 92.80 पर 94 वाले का lock, 91 पर नया SELL + जोड़ी। **कमज़ोरी:** 97–105 में छोटे कदम → कोई lock नहीं → cycle घंटों / दिनों जमा।
   - **A (थैली: BUY lock की कमाई से अटका SELL काटो) — खारिज:** user ने सही पकड़ा — net = पक्का (cycle के सारे बंद trade, main lock भी) + खुले; BUY की lock-कमाई पहले से net +$2 में जुड़ती है। A से net नहीं बढ़ता, उल्टा BUY 0.02 vs SELL 0.01 बचकर गिरावट में −$1/$।
   - **B / F (अटके SELL पर −$3 SL) — खारिज:** user ने सही पकड़ा — 94↔97 झूलने पर हर बार नया SELL + −$3 पक्का (5 झूले = −$15)। बिना SL झूलना कुछ नहीं बिगाड़ता।
   - **C (cycle बराबर lot पर बहुत देर जमा → छोटे घाटे पर निकलो) — बाकी, सिर्फ़ सुरक्षा;** तभी जब backtest दिखाए कि cycle सच में लंबे जमते हैं। **D zone recovery (हर बार lot बढ़ाना) — मत करो** (martingale)।
   - **Claude ने user को टोका:** "0.02 के बाद profit 100%" और "60 का SL इसके आगे नहीं होगा" — दोनों पक्के नहीं (जमाव, weekend gap, BTC slippage, बार-बार पलटना); DD कम ज़रूर होगा।
   - **DD control के आइडिया (6 Dec, सिर्फ़ सुझाव):** (1) **DD पर ताला** — net −X (जैसे −$20) पर BUY lot = SELL lot कर दो, DD वहीं रुके (घाटा पक्का नहीं), फिर खोलने का नियम; खतरा: BTC swap रोज़ कटता है + cycle जमता है। (2) छोटा Basket SL (−$25/−30) — DD सीमित पर घाटा पक्का। (3) main लेने से पहले filter (news, तेज़ volatility, weekend)। (4) C समय वाला निकास। (5) account के हिसाब से lot (Basket SL = balance का छोटा %)। Backtest में तुलना: max DD पहले, फिर profit।
   - **Backtest नतीजे (6 Dec, `research/s6sim`: `vdd.js`, `vdd2.js`, `dd_why.js`, `dd_dir.js`; `s6u.js` में trailStep / u2 / defFlips / timeExitH / exitFlip; 8 महीने BTC, 0.01 lot, chain = cycle के बाद cycle):**
     - v10.92 → **v10.94 (0.02 नियम): account DD 192→152 (spread 0.18), 350→172 (0.25)** — user का बदलाव DD में फ़ायदेमंद; कमाई +17→+33 / −204→−32; पर Basket SL 22→33 / chain, 7 दिन बाद भी खुले 49→90।
     - Basket SL −30: हर चीज़ खराब (DD 262 / 427)। बचाव मोड (2 / 3 पलटाव): फ़ायदा नहीं। समय निकास 12h: 0.18 पर DD 125 पर 0.25 पर 250 — भरोसेमंद नहीं।
     - **पलटाव पर सब बंद:** पहले पलटाव पर — cycle का DD छोटा (5% बुरा −13) पर छोटे घाटे जुड़कर कमाई −449, account DD 623 (4 गुना खराब)। दूसरे / तीसरे पर भी फ़ायदा नहीं। **सबक: जल्दी काटना = DD को पक्के घाटे में बदलना।**
     - **User की बात सही:** बाद का बाज़ार sideways → BSL 11.3% बनाम trend 3.5%। **पर पहले से पता नहीं चलता:** पिछले 6h का बाज़ार / range, IST घंटा, दिन, पिछली 1/4/12h की दिशा के साथ या उल्टा — कोई साफ़ फ़र्क नहीं (ADX जैसा)।
     - **असली संकेत = पलटाव:** 0 पलटाव → कभी बड़ा DD नहीं (avg +$2.06); 1 → 62% बड़ा DD (BSL 34%); 3+ → ~99%। पर पलटाव पर बंद करना ऊपर खराब निकला।
     - **सच्ची तस्वीर:** random entry पर v10.94 ≈ बराबर (+33 / −32), account DD ~150–200 / 0.01 lot, ~32 Basket SL / 8 महीने। User की AI entry इससे बेहतर है या नहीं — live 🧾 LOG बताएगा।
     - **बचाव मोड + ताला (user ने पूछा, `vdd3.js`, `defLock`):** 2 पलटाव पर नए trade बंद + lot बराबर, range ±$3 टूटे तो सामान्य: spread 0.18 पर DD 152→**105** (अच्छा), पर 0.25 पर 172→**203** (खराब); 7 दिन से लंबे cycle 90→102, सबसे लंबा 48 दिन; swap simulator में नहीं (असल में और खराब)। तोड़ना $6 / 3 पलटाव भी यही — spread पर उलटता है → **भरोसेमंद नहीं, अभी नहीं बनाना**। पहले असली BTC spread (app LIVE `sp`) + swap देखो।
     - **⚠️ सुधार (6 Dec, user का MT5 screenshot): असली BTCUSDm spread = 640 point = $6.40 (simulator में 0.064), हमने 0.18 / 0.25 माना था — ऊपर के नंबर ज़्यादा spread के।** असली spread पर (`SPREADS=0.064,0.12 node run_u.js vdd4.js`): **v10.94 = कमाई +199 / +252, account DD 73 (max 76 / 115)** बनाम v10.92 +34 / +42, DD 183 / 182 → **0.02 नियम DD आधे से कम**। बचाव (सिर्फ़ नए बंद) DD 63 / 93, बचाव + ताला 76 / 72, ताला $6 74 / 65, 3 पलटाव + ताला 78 / 83, समय निकास 12h 122 / 139 → **कोई भी v10.94 से साफ़ बेहतर नहीं → अभी कुछ नहीं बदलना**। Swap अब भी नहीं गिना; spread रात / weekend में बढ़ता है।
     - **User का नया आइडिया "दोनों तरफ़ सीढ़ी" (sym, 6 Dec, सिर्फ़ backtest, बना नहीं):** main BUY 100 + पहला SELL 97 दोनों पक्के (अकेले कभी बंद नहीं); नीचे SELL सीढ़ी 94, 91… और ऊपर BUY सीढ़ी 103, 106… दोनों पर एक जैसा नियम (+$1.20 छूकर +$1 पर बंद, जोड़ी, नया तभी जब उस तरफ़ के सब profit में); पुराना "ऊपर BUY + $2 lock / trail / 0.02" बंद; cycle net +$2, Basket SL −60। `s6u.js` `sym`, `swapDay`; `vsym.js`, `deep.js` (6 chain, हर महीना)। **नतीजे** (कमाई / DD med / Basket SL / घाटे के महीने): spread $6.40 swap 0 — v10.94 +199 / 73 / 27 / 2 बनाम **नया +446 / 65 / 14 / 1**; swap $0.15/दिन — 172 / 93 / 27 / 1 बनाम 230 / 90 / 17 / 3; spread $12 + swap 0.15 — 175 / 73 / 29 / 2 बनाम 172 / **110** / 15 / 3; spread $12 + swap 0.30 — −4 / 171 बनाम 64 / 160। नया: Basket SL आधे, कमाई ज़्यादा (कम खर्च पर), पर DD लगभग वही और खर्च बढ़े तो ज़्यादा; cycle 44 दिन तक → **swap पर टिका**। असली BTCUSDm swap (MT5 Specification) चाहिए, फिर फ़ैसला।
     - **अगला test:** "DD पर ताला" (net −X पर lot बराबर, फिर खोलने का नियम) — अभी नहीं बना।
   - **अगला:** मौजूदा नियम (v10.94) का backtest — cycle कितनी बार जमे, औसत घंटे, अपने आप +$2 पर बनाम Basket SL; + live 🧾 LOG। ज़्यादातर अपने आप निकलें तो कुछ नहीं बदलना। User भी सोच रहा है — नए आइडिया पर ऊपर वाला "हाँ में हाँ नहीं" नियम।
25. **Scheduled tasks (पुराने account के session में; नए account में अपने आप नहीं आते):**
   - रोज़ ~22:00 IST: SAMUSIGNAL AI paper report — INVESTOR-ID में `paper-sync.yml` + `feed-check.yml` चलाओ (`gh api -X POST repos/ankushchhajed7-cmd/INVESTOR-ID/actions/workflows/<file>/dispatches -f ref=main`), `data/paper/summary.json` + `paper.json` (origin/main) पढ़ो, 11 point Hindi report, "📈 नए trade: X / 100" (6 Dec: 82 / 100)। Candle (S5) का हिसाब मत देना।
   - GOLD START जाँच: GK repo `live/journal.json` + `status.json`, `JR_FROM` 1796268600 से START गिनो; 20 होते ही (6 Dec: 15) एक बार विश्लेषण + notification, फिर task बंद।
15. **v10.5** (user "1"): सिर्फ़ सबसे नीचे वाला hedge जिसका lock चालू है, उस पर असली **S/L = +$1 वाला भाव** (phone के Trade tab में दिखे)। ऊपर वालों पर S/L नहीं (क्रम न टूटे)। Broker S/L से बंद हो तो EA slot free करता है (वहीं दोबारा) + push। जोड़ी / तिकड़ी पर S/L नहीं।
14. **v10.4 = user के असली नियम (27 Nov रात, Final)** — उदाहरण main BUY 0.01 @ 4000:
   - **A. Main:** (1) BUY 0.01 हाथ से, EA खुद नहीं खोलता। (2) SELL न खुला हो → +$2 (4002) पर बंद।
   - **B. SELL खुलना:** (3) पहला 3997। (4) हर $3: 3994, 3991…। (5) **नया SELL तभी जब ऊपर वाले सारे खुले SELL उस भाव पर profit में** (2 नंबर तब जब 1 profit में; 3 तब जब 1+2…)। (6) एक जगह दो SELL नहीं — कम से कम 1.5 point दूरी।
   - **C. SELL बंद (ऊपर आते समय, सिर्फ़ profit में, नीचे से):** (7) +$2 पार → lock, +$1 पर बंद। (8) **सबसे नीचे वाला पहले**। (9) न बने → जोड़ी (आखिरी 2) +$1। (10) न बने → तिकड़ी (आखिरी 3) +$1। (11) घाटे में कट कभी नहीं। (12) बंद के बाद भाव फिर नीचे → **जहाँ बंद हुआ वहीं** नया SELL (नियम 5, 6 के साथ)।
   - **D. दूसरा BUY:** (13) cycle में SELL खुले थे और भाव main के भाव (4000) पर लौटा → वहीं BUY 0.01 (तब भी जब तब तक सारे SELL बंद हो चुके)। (14) cycle में एक बार, सिर्फ़ cycle के साथ बंद। `S6_SecondBuyOn` = **true**।
   - **E. Cycle बंद ($2, जो पहले):** (15) Net = पक्का (बंद SELL) + खुले ≥ $2 (balance 200 → 202)। (16) Cycle TP (main profit में) खुले ≥ $2। (17) Basket TP (main घाटे में) खुले ≥ $2। (18) Basket SL −$60। (19) सिर्फ़ main + दूसरा BUY बचे → मिलाकर ≥ $2।
   - Main SELL हो तो सब उल्टा (BUY hedges ऊपर, दूसरा trade SELL)।
   - Backtest round 22: 1m $4.22/घंटा (v10.3 1.74), 1m noise SL 9 → 3, 5m 60 दिन SL **0**, 5m noise SL 4 → 3। कम से कम दूरी $3 करने पर खराब, इसलिए 1.5।
13. **v10.3** (27 Nov रात, user "E Final") — **v10.4 में "कोई क्रम नहीं" वापस हटाया (user: नीचे से ही)**:
   - Live में: 4 SELL (3637 / 3634 / 3629.5 / 3626.5) खुले, भाव 3644 गया → −$41। 3637 और 3634 वाले +$6.71 / +$3.71 (lock चालू) थे, पर **बंद नहीं हो सकते थे**, क्योंकि v8.4 से सिर्फ़ सबसे नीचे वाला अकेला बंद होता था।
   - User: "कोई नियम नहीं हटाया — जोड़ी, तिकड़ी, जो ज़रूरी हो सब allow"।
   - अब: (1) **हर SELL** +$2 → lock, +$1 पर बंद (ऊपर या नीचे, कोई क्रम नहीं); (2) **जोड़ी** (आखिरी 2 मिलाकर +$1) वही; (3) **तिकड़ी** नई: जोड़ी न बने तो आखिरी 3 मिलाकर +$1 → +$1 पर तीनों।
   - Backtest round 20: 1m SL 3 → 1, 5m $/घंटा 1.76 → 1.88; SL बंद पर 5m सबसे बुरा −$229 → −$7.6। "जोड़ी भी नहीं" वाला (D) बहुत बुरा — जोड़ी ज़रूरी।
12. **User का विचार (B), round 18 में कमज़ोर (SL 5m 2 → 11), EA में नहीं** (`S6_NEW_PLAN.md`): कोई SELL खुला न हो तो ladder अभी के भाव से $3 (3645.09 → 3642.09, 3639.09…), भाव main की तरफ़ आए तो ladder साथ ऊपर। Research में `pxreset=True`।

---

29. **v10.95** (8 Dec, user **Final**: "दोनों तरफ़ सीढ़ी" — user का 6 Dec वाला sym idea, backtest point 28 में): switch `S6_BothLadder` (default **true**; false = बिल्कुल v10.94)। सिर्फ़ जब पहला hedge (SELL) खुला हो:
    - main BUY भी पक्का — अकेला lock / trail से बंद नहीं। पुराना "ऊपर +$3 BUY + पिछले पर $2 lock / trail" और v10.93 का 0.02 नियम इस mode में **बंद**।
    - BUY सीढ़ी = SELL सीढ़ी का उल्टा: main + $3, +$6, +$9 … (`S6_UpGap_Usd`) पर BUY STOP 0.01 (`S6_HedgeLot`), comment `PFX6U<n>`। Pending अगले खाली level पर, तभी जब उस भाव पर सब BUY (main + सीढ़ी) spread के बाद profit में हों।
    - Lock: सबसे ऊपर वाला +$1.2 (`S6_LockArmUsd`) पार → +$1 (`S6_LockUsd`) पर बंद (GV `PFX6LA_<tk>`)। खुद +$1.2 न पहुँचे तो ऊपर के 2 मिलाकर +$1 पार → +$1 पर दोनों बंद (GV `PFX6PB_<magic>_<sym>`)। बंद level पर नया BUY तभी जब भाव उस level से नीचे जाकर फिर आए (pending हमेशा भाव से आगे, इसलिए अपने आप)।
    - Cycle net +$2 पर सब बंद, Basket SL −$60 — वैसे ही। अकेला main (कोई SELL नहीं) पहले जैसा +$2 पर बंद।
    - Push: "BUY SEEDHI level n", "BUY SEEDHI LOCK"; log k=L में pending / jodi lines। Live JSON `ups` (n, o, pl, lot, a) + `upend`; hb `v` अब असली "10.95" (पहले हमेशा "10.6" जाता था), cfg `sym`।
    - App S6 LIVE **v2.8.0**: ⬆️ BUY सीढ़ी card, 🎯 card में अगला सीढ़ी pending, नियम card में नया USER नियम; 🔮 अंदाज़ा BUY सीढ़ी नहीं गिनता (चेतावनी)।
    - Backtest (point 28, spread $6.4, swap नहीं): Basket SL ~27 → ~14 (8 महीने), profit लगभग दुगना; spread $12 पर DD v10.94 से बुरा; swap का असर बाकी (MT5 Specification से BTCUSDm swap चाहिए)। **पहले DEMO**। MQL5 compile यहाँ नहीं हो सकता — VPS helper / MetaEditor पर 0 error देखना।

## 3b. v9.0 के trade नियम (पुराने, backup) (= v8.9 के नियम + app का CHECK data)
उदाहरण main BUY 0.02 @ 4000, SELL 0.01 हर 3 point:

1. **Main:** हाथ का trade। अकेला हो तो TP **+$6** (4003)। Hedge खुलते ही TP हटता है।
2. **Hedge levels:** 3997, 3994, 3991… (हर $3 / 0.01)।
3. **Pending:** आगे के **5** खाली levels पर STOP। खुले hedge से **1.5 point** के अंदर नहीं।
4. **4b:** बंद hedge अपने बंद भाव पर दोबारा (level से 1.5 point तक)। भाव level के पार लौटे तो ठीक level।
5. **Lock:** hedge **+$2** पार करे → lock, **+$1** पर बंद। **सबसे दूर वाला पहले** (LIFO)।
6. **जोड़ी:** सबसे दूर वाले का lock न हो तो आखिरी 2 मिलकर +$1 पार करें, फिर **+$1** पर दोनों बंद। v8.8 से: नया hedge भरते ही जोड़ी > +$1 हो तो उसी पल चालू।
7. **कोई घाटे वाला कट नहीं।** Hedge सिर्फ़ profit (+$1) में या cycle बंद होने पर बंद होते हैं।
8. **Cycle बंद:**
   1. पक्का + खुले ≥ **+$6**
   2. main profit में और खुले ≥ **+$3**
   3. main घाटे में और खुले ≥ **+$5**
   4. खुले ≤ **−$60** (सीधा $, lot से गुणा नहीं — v8.9 से)
9. **Inputs (v9.0):**
   - Strategy = 6
   - `S6_LockArmUsd` = **2.0**, `S6_LockUsd` = 1
   - `S6_PendingAhead` = 5
   - `S6_CycleNetUsd` = 6, `S6_CycleTP_Usd` = 3, `S6_BasketTP_Usd` = 5
   - `S6_BasketSL_Usd` = 60
   - `S6_LiveOn` = true, `S6_LiveKey` = s6, `S6_LivePushSec` = 5
   - FirebaseAuth (सिर्फ़ MT5 में)

**सीधी गिरावट का पक्का हिसाब** (Exness XAUUSDm, 0.01 lot = $1/point, spread $0.20):
- 5 SELL खुलने के बाद, main से **17.0 point** नीचे (4000 → bid 3983.000), basket +$5 पर cycle बंद।
- main −$34; SELLs +13.8 +10.8 +7.8 +4.8 +1.8; कुल **+$5.00**।

---

## 4. Version इतिहास
| version | बदलाव |
|---|---|
| v8.3–v8.5 | pending STOP, नीचे से बंद, 4b, 5 pending आगे |
| v8.6 | market re-open हटाया, 1.5 point दूरी, Basket SL 60 |
| v8.7 | S6 LIVE app data (26 Nov 22:16 IST — रात भर यही चला) |
| v8.8 | जोड़ी lock नया hedge भरते ही |
| v8.9 | app upload EA नहीं रोकता, Basket SL सीधा $ |
| v9.0 | app का CHECK tab data (algo, ping, margin, गलतियाँ, HAAL) — trade नियम v8.9 जैसे |
| (v9.1–v9.3) | हटाए गए (user को पसंद नहीं) |
| **v10.1** | नया प्लान: main 0.01, सब target $2, दूसरा BUY main के भाव पर, SL 60 |

रात v8.7 और सुबह v8.9 / v9.0 पर profit (200 → 245):
- 26 Nov 22:57 TP +$6
- 23:34 → 05:31 CYCLE +$3.09
- 07:38 CYCLE +$3.11
- 09:02–10:59: +$12.91, +$6, +$6, +$6, +$6, +$6

---

## 5. आज़माकर हटाया गया (दोबारा मत आज़माना, जब तक user न कहे)
v9.1–v9.3 में ये आज़माए गए। Demo पर user को पसंद नहीं आए (sideways में 208 → ~200), इसलिए हटाए:
1. "जोड़ी −$2 पर घाटे में कट"
2. lock +$1.20
3. pending reject / ताज़ा भाव वाले तकनीकी fixes
4. "नया hedge सिर्फ़ सबसे गहरे से आगे"

Backtest (research) में ये भी कमज़ोर निकले:
1. trailing lock (हर रूप)
2. "हर hedge खुद बंद"
3. STOP + LIMIT से ठीक level
4. "hedge न हो तो reset"
5. हर hedge +$1 TP
6. 2-hedge तरीका
7. overlap close
8. recovery mode
9. gap $4 / $5
10. तिकड़ी
11. मदद वाला BUY 0.01

पूरे नंबर `STATE.md` में हैं।
**सबक:** sideways (ऊपर-नीचे) बाज़ार इस strategy के लिए सबसे बुरा है। अगला सुधार शायद **"main trade कब लें" (समय / हालात)** में है, नियमों में नहीं।

---

## 6. VPS Helper: नया EA VPS पर कैसे पहुँचता है
**File:** `Samusignal/vps-helper/SamuVpsHelper.ps1` (v1.07)। Install script: `vps-helper/install.ps1`।

**Install (VPS पर एक बार):** VPS पर PowerShell खोलकर ये एक line चलाओ:
```
[Net.ServicePointManager]::SecurityProtocol='Tls12';iex(iwr https://raw.githubusercontent.com/ankushchhajed7-cmd/samusignal/main/vps-helper/install.ps1 -UseBasicParsing).Content
```
ये तीन काम करता है:
- `C:\SamuVpsHelper` में helper रखता है।
- Windows Task Scheduler में **"SamuVpsHelper"** task बनाता है (हर 2 min, छुपा हुआ)।
- एक बार तुरंत चलाकर नतीजा दिखाता है।

**ये हर 2 min में क्या करता है:**
1. GitHub repo `samusignal` की **main** branch पर नया commit आया? तो `vps-ea/` और `copytrade-ea/` की हर `.mq5` file VPS के **हर MT5 terminal** के `MQL5\Experts` में copy करता है।
2. हर terminal के **MetaEditor से compile** करता है और errors पढ़ता है। `.ex5` files सीधे copy होती हैं, compile नहीं।
3. `vps-files/*.json` → हर terminal के `MQL5\Files` में।
4. Report बनाता है (compile नतीजा, Experts log की आखिरी lines, RAM): `<Common>\Files\SamuCopy\vps.json`।
5. ये report **CopyTrade Bridge EA (v1.02+)** Firebase `/copytrade/vps` पर भेजता है। App में दिखता है:
   - S6 LIVE → 🩺 CHECK → "VPS Helper · compile"
   - पुराने app में COPY tab → "VPS Helper" card
6. अपना नया version भी GitHub से खुद ले लेता है।

**नया EA version VPS पर भेजने का तरीका (हर बार):**
1. नई file `vps-ea/PERSONAL FX v10.x - GRID.mq5` (अगला: v10.9) repo में commit → PR → **main में merge**।
2. ~2 min में Helper उसे हर terminal के `MQL5\Experts` में डालकर compile कर देगा।
3. **Chart पर लगाना user का काम है।** Helper कभी trade नहीं करता, chart पर EA नहीं लगाता या हटाता, MT5 restart नहीं करता।
   - MT5 में Navigator → Expert Advisors → नया version chart पर लगाओ (inputs जाँचकर)।
4. Compile OK हुआ या नहीं: app CHECK में देखो, या VPS पर `C:\SamuVpsHelper\helper.log`।

**अभी की समस्या:** app में VPS Helper report ~55 दिन पुरानी (v1.02) दिख रही है। मतलब Helper task नहीं चल रहा, या Bridge EA किसी chart पर नहीं लगा।

ठीक करने के लिए:
1. VPS पर Task Scheduler में "SamuVpsHelper" है और चालू है, ये जाँचो। नहीं है तो ऊपर वाली install line दोबारा चलाओ।
2. CopyTrade Bridge EA (v1.02+) किसी chart पर लगाओ। ये report Firebase तक भेजता है।
3. तब तक नया EA हाथ से डालना होगा: file download → `MQL5\Experts` में रखो → MetaEditor में F7 (compile)।

**Helper हटाना हो तो** (PowerShell में):
```
Unregister-ScheduledTask -TaskName SamuVpsHelper -Confirm:$false
```

---

## 7. बाकी काम / खुले सवाल
0. **सबसे पहले:** point 28 — मौजूदा नियम (v10.94) का backtest: cycle कितनी बार / कितने घंटे जमे (BUY lot = SELL lot, net < 0), अपने आप +$2 पर कितने निकले, Basket SL कितने; ज़रूरत हो तो C। (A, B/F खारिज।) पुराना नोट: sec 3 point 24 के आइडिया A–E का backtest (`research/s6sim`, `s6u.js` में जोड़कर, `run_u.js` से तुलना) → user को Hindi table → "Final" पर v10.93। साथ में user से Experts log ("S6 HAAL / UPAR / PEHLA hedge / LOCK") + खुले trades के comment माँगो ताकि 5–6 Dec वाली कहानी पक्की हो। 0.02 lot point भी pending।
1. **Chart पर अभी v10.94 चलना चाहिए** (log के साथ; app 🧾 LOG tab) (default settings = user की final; `S6_KeepFirstHedge` true)। पुराने cycle के खुले hedge हों तो नया main लेने से पहले देखो (point 24)।
2. **VPS Helper report ~55 दिन पुरानी (v1.02):** Helper / Bridge EA चालू करना है, ताकि compile नतीजा app CHECK में दिखे। तब तक file हाथ से।
3. **News नियम:** high-impact news के ±30 min नया main trade न लेना। पूरा block या सिर्फ़ चेतावनी? User का जवाब बाकी।
4. **Sideways / chop से बचाव:** main trade कब लें (समय या हालात)। ADX/ATR filter से फ़ायदा नहीं मिला। नया सोचना है।
5. App में दूसरा BUY अलग row में दिखाना (ज़रूरत हो तो, अगला app version)।
6. App की सुधार सूची (Firebase `notes`): net DD दिखाना, Friday close का नियम, SL 0 पर "test mode" वगैरह।
7. पुराने pending: AI AUTO v1.14, "top up small pack", XM real status।
8. User S6 की कुछ जानकारी **SAMUSIGNAL AI** app में भी डालना चाहता है → नीचे section 9 देखो।

---

## 8. SamuSignal app (पुराना मुख्य app)
- Repo **`ankushchhajed7-cmd/Samusignal`** (public), GitHub Pages से चलता है (main branch की root)।
- Files: `index.html` (पूरा app, ~800 KB), `sw.js` (`VERSION = '10.10.0'`, cache `samusignal-v10-10-0`), `manifest.json`, `kavach.js` (tests)
- Version बदलना: `index.html` का `VERSION` + `sw.js` का `VERSION` दोनों एक जैसे।
- काम:
  - forex / crypto signal (ADX, 4H / Daily confluence), Trade tracker, Alerts, Trading Gyaan
  - COPY tab (VPS Helper card), MT5 order भेजना (Firebase `/personalfx/orders`, `/personalfx/accounts`)
  - **🎯 BUY YA SELL? (v10.10.0):** header button → 5 AI agent + behes + Judge (scalp $1/$2; 1H/15m/5m/1m) → BUY/SELL % → 🚀 MT5 MARKET (`/personalfx/orders`, src DECIDE) + 📒 record (pehle +$1/−$1)
  - Settings: TwelveData key, Gemini key (AI Analysis), Data source (MT5 feed / TwelveData)
  - **"🔑 SAMUSIGNAL AI (naya app) ke liye keys"**: सारी keys एक code में (`SAI1:` + base64 JSON) → नए app में paste। Chat / WhatsApp में मत भेजना।
- इसी repo में सारे EA (`vps-ea/`), VPS Helper (`vps-helper/`), VPS scanner (`vps-scanner/scanner.mjs` v1.13), `STATE.md` (सब versions की table "Abhi ka version")।

---

## 9. SAMUSIGNAL AI app (नया app)
- Repo **`ankushchhajed7-cmd/SAMUSIGNAL-AI`** (public), GitHub Pages: `https://ankushchhajed7-cmd.github.io/SAMUSIGNAL-AI/`
- **Version 1.47.5** (6 Dec 2026; पहले 1.45.0 / 3 Dec) — तीन जगह एक जैसा रखना: `src/app.js` (`VERSION`), `sw.js` (`VERSION`), `package.json`। `tests/version.test.mjs` जाँचता है।
- अपना `STATE.md` है (हर version का इतिहास) — काम से पहले पढ़ो।
- Tests: `npm test` (engine, version, flow, candle, sentinel, decide, s6paper, copy, gold) — 3 Dec: **85 / 85 pass**, सारी `src/*.js` syntax ठीक। (news tests v1.43.0 में हटे।)
- **Pages:**
  1. `index.html` + `src/app.js`: चार्ट signal (सिर्फ़ BUY / SELL LIMIT, Grade A/B/C; 15m + 1H trend → impulse → Fib 50–61.8%; SL 78.6% पार; TP 1R/2R/3R; 60 min valid), 📋 Scanner (सारे pair), History, 🚀 MT5 पे लगाओ (`/personalfx/orders` → PERSONAL FX EA), ✋ मैंने trade लिया, Gemini AI (दूसरी राय + screenshot से signal), Council, Order Flow
  2. ~~`news.html`~~ और ~~`sentinel.html`~~ — **v1.43.0 (2 Dec) में हटाए** (user: "अभी ज़रूरत नहीं")। `news.js`, `newsrules.js`, `newsbrief.js`, `sentinel.js` + उनके tests भी गए। **रखा:** `src/sentinelrules.js` (+ test, `tools/sentinel-report.mjs`) — VPS scanner यही file Pages से पढ़ता है (FX SENTINEL auto paper), हटाया तो scanner टूटेगा।
  2b. **🧩 PATTERN (`pattern.html`, `src/pattern.js`, `patternrules.js`; PATTERN v1.4.1, app v1.47.5):** TradingView chart + 14 pattern → एक ⭐ FINAL trade (MARKET/LIMIT/STOP + SL/TP) + Backtest Lab record (✅/⚠/ℹ), 📝 Paper / ✋ लिया। **v1.47.4 (5 Dec, user):** हरा बटन **🚀 TRADE TO MT5 · PERSONAL FX** — सिर्फ़ entry (dir + type + भाव) `/personalfx/orders` (src `SAMUSIGNAL AI PATTERN`), lot / SL / TP / hedge / cycle EA के; गलत तरफ़ / पास का pending → MARKET; REAL पर चेतावनी; Setting में ON/OFF + account (default पहला DEMO)। **v1.47.5:** "⌛ नहीं भरा" trade list से अपने आप हटते (गिनती `sai_pt_expN`)। Tests 107।
  3. `decide.html` (`src/decide.js` v1.41.x, `deciderules.js`, `s6paper.js`): 🤖 AI agents BUY/SELL + MT5 button + 📝 paper trading (S6 नियम); verdict 5 मिनट बाद अपने आप हटता (v1.41.2)।
  4. `copy.html` (`src/copy.js`, `copyrules.js`, copy page v1.1.3) — **🔁 COPY TRADING (v1.42.0, 2 Dec)**: कोई भी MASTER + कई SLAVE, VPS पर कुछ बदले बिना। Firebase `/copy2/acc/<login>` (cfg: lotMode, mult, fixLot, maxLot, reverse, sltp, copyOld, copyPend, maxDev, maxPos, ddUsd, ddClose, symMap, suffix…), VPS लिखता `/copy2/st/<login>`, `/copy2/vps`, `/copy2/vpsl/<chaabi>`, `/copy2/pin`। Password phone पर ही VPS की public चाबी (RSA-OAEP-SHA256) से ताला; चाबी pin `sai_copy_fp`। Tabs: COPY / अकाउंट / VPS (disk GB — 3 GB से कम पर लाल; login न हो तो असली वजह AUTH / NOCONN / CHART / EA)। VPS side: Samusignal `copy-manager/` (Copy Manager v1.05) + Reader v1.03 + Executor v1.07, VPS Helper v1.08 रखता है। पुराना Samusignal COPY tab (`/copytrade/*`) अलग चलता रहता है।
  5. **🥇 GOLD (v1.44.0–1.44.1, 2–3 Dec)**: SAMU GOLD KILLER Command app इसी app में — `gold-killer/` = repo SAMU-GOLD-KILLER-COMMAND की app files की हू-ब-हू copy (3 Dec: दोनों v1.4.4)। **v1.45.0 (3 Dec, user): SAMUSIGNAL AI ही primary app — GOLD का code (`gold-killer/index.html`, sw, manifest, icons) अब यहीं बदलता है** (GK app v1.5.0: ANALYSIS के हर कदम का असली नतीजा; SAFE EXIT 30 min के अंदर / 5 min $6+ / 15 min $12+ → AVOID; EA शांत-check fail → चेतावनी)। Workflow `gold-killer-sync.yml` अब GK repo से **सिर्फ़ `data/` + `strategy/`** लाता है, code कभी overwrite नहीं। GK repo के app में किए बदलाव अब अपने आप नहीं आते। Home पर "🥇 SAMU GOLD KILLER · START / STOP" (`#gkBtn`), नीचे पट्टी 6 button (Chart · History · ANALYZE · GOLD · Pairs · Settings), screen `s-gold` = iframe; ऊपर ← BACK (v1.44.1, phone का back भी)। सीधा link `#gold`। GK का PIN token `sgkc_tok`, settings `sgkc_cfg` (same domain)। EA = GK repo `live` branch, कुछ नहीं बदला। (Samusignal v10.12.0 में गलती से लगा GOLD वहाँ से हटाया।)
  6. **🥇 GOLD START RECORD (SAI v1.45.1 / GK app v1.5.1, 3 Dec) — user का नियम:** RED आने पर भी user START दबाता है; हर START का record (उस वक़्त RED/GREEN, score, क्यों + EA `cyc` से नतीजा: TP / SAFE EXIT, $ P/L, level, DD)। Phone `sgkc_jr` + GK repo `live/journal.json` (public raw, balance नहीं)। गिनती 3 Dec 09:00 IST (`JR_FROM` 1796268600) से — 09:01 वाला RED START (`s` 1796268674) = #1। **20 START होते ही user को notification + विश्लेषण: RED पर START जीते तो faisla कहाँ गलत (SPIKE5 6 / SPIKE15 12 / SAFE_WAIT 30 / calm), क्या बदलें — सिर्फ़ सुझाव, Final पर ही बदलाव।** सीमा: EA सिर्फ़ आख़िरी 3 cycle रखता है → record तभी बनता जब app खुला हो। 3 Dec reference (गिनती से पहले): 3 RED cycle, तीनों SAFE EXIT पर profit (+7.27 / +3.81 / +5.89, DD −28.72 तक)।
  7c. **🥇 GOLD KILLER EA v1.17 + GOLD app v1.8.1 (4 Dec) — GREEN alert:** EA khud app jaisi GREEN jaanch karta hai (har 15 sec) aur GREEN 2 min tikne par MT5 mobile push + Telegram bhejta hai (RED ki khabar nahi, 30 min me ek). Setup: MT5 MetaQuotes ID, Telegram bot token + WebRequest `https://api.telegram.org` + bot ko /start.
  7b. **🥇 GOLD KILLER EA v1.16 MEL + GOLD app v1.8.0 (4 Dec) — user ka Final:** v1.15 + reducer (side 4+ trade → naya + sabse ghata jod ≥ $1 par dono band), chaal wala gap (max $0.80, 0.3 × 5 min range), TP chhota ($30 / 3+ $10 / 6+ $2), START 60 min / 1 TP, loss hadd $1500. Backtest 100 din median: +7,898 (v1.15 +4,322), DD max −1,499, bada loss 0, recovery 3.3 din. Pehle demo 1–2 hafte.
  7a. **🥇 GOLD KILLER EA v1.15 + GOLD app v1.7.0 (4 Dec) — user ka Final:** lot ab jodi me (0.01×2, 0.02×2 … L22 0.11), 0.20 bounce band (`UseDeepBounce` false), 30 min range ≥ $7 par START mana (EA `StartRangeMax` + app sidha RED). Backtest 73 din GREEN-only: bade (−$1000) loss 5 / 9 → 1 / 1. Live chart par v1.15 lagana zaroori. Aage: auto-GOLD (EA app ka faisla khud chalaye, 30 min / 1 TP, roz 2% target, emergency exit) — user pehle app poora Final karna chahta hai.
  7. **🥇 GOLD KILLER EA v1.14 + GK app v1.6.0 (SAI 1.46.0, 3 Dec) — user ka Final:** `vps-ea/SAMU GOLD KILLER v1.14.mq5` (v1.13 + ): `BasketLossUSD` 1000 = BUY+SELL ka KUL floating loss −$1000 par sab band + START band (pehle sirf deep side −$4000); `UseNightStop` 00:00–07:00 IST = app / chart START mana ("RAAT" jawab), chalu START 12 baje band; status.json `night`, `loss`. App: raat 12–7 START button band, verdict RED "raat 12–7 baje START band", loss hadd alert; v1.5.3 ka risk 85+ block **hataya** (backtest: 85+ par 95 START sab plus). Backtest (Exness M1 101 din, har 30 min START, simulator scratchpad `gkbt.js`): abhi −$1,863 / −$9,538 → +$6,253 / −$252, sabse bura START −$3,973 → −$1,002. Seekh: RED/GREEN (jhatka-based) bade loss nahi pakadta — 4/4 bade loss GREEN waqt (raat / shaant dikhta market); RED par START 587/587 plus. Live chart par abhi EA **v1.12** tha → v1.14 chart par lagana zaroori. $5 mini-TP (6 baar) backtest me faydemand nahi (profit −27%, worst DD wahi) — nahi banaya.
  6. Candle page v1.36.0 में हटाया (`candlerules.js` Pages पर रहता है — scanner इस्तेमाल करता है)
- Home toolbar (v1.42.3): Scan · Council · Flow · Refresh · Data + 🔁 COPY TRADING + 🥇 GOLD।
- ⚠️ 3 Dec 03:08 UTC जाँच: `gold-killer-sync.yml` का schedule अब तक एक बार भी नहीं चला (सिर्फ़ 2 Dec 18:28 का हाथ वाला run)। अभी copy बराबर है, पर GK app में नया version आए तो अपने आप नहीं आएगा जब तक schedule न चले — ज़रूरत पर "Run workflow"।
- **Data:** MT5 Data Feed EA (Firebase `/feed`, Exness भाव) → न मिले तो TwelveData।
- **Keys:** repo में कोई key नहीं। SamuSignal app की localStorage (`samu_*`) से या "SAI1:" code paste से। localStorage `sai_*`।
- VPS scanner (`Samusignal/vps-scanner/scanner.mjs`) इसी app का engine (`src/{symbols,data,engine,ai}.js`, `sentinelrules.js`, `candlerules.js`) GitHub Pages से हर 6 घंटे लेता है। इसलिए इन files को बदलना = VPS scanner का बर्ताव भी बदलना।
- **S6 जानकारी SAMUSIGNAL AI में डालनी हो तो** (user का इरादा, अभी कुछ नहीं बना):
  - S6 का live data Firebase `/personalfx/s6live/s6/` में है (`hb`, `live/<pair>`, `events`, `cycles`, `notes`) — S6 LIVE app (`GRID-STARTAGY-2/index.html`) यही पढ़ता है।
  - सबसे आसान: SAMUSIGNAL AI में नया अलग page (जैसे `s6.html`) जो यही path पढ़े, या home पर S6 LIVE app का link button। बाकी app मत छूना (जैसे news / sentinel page अलग बने)।
  - App version bump (1.39.0) तीनों files में + sw SHELL में नई files।
  - पहले user से पूछो कि कौन सी जानकारी दिखानी है (live P/L, cycles, नियम, backtest), फिर Final पर बनाओ।
