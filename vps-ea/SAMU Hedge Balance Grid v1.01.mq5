//+------------------------------------------------------------------+
//|                              SAMU Hedge Balance Grid v1.01.mq5   |
//|                                   Ankush New Vision  (25-Dec-2026)|
//+------------------------------------------------------------------+
//| NIYAM (Ankush 25 Dec 2026, "हाँ, यही है"):                        |
//|  1. Pehla BUY (FirstLot, default 0.01) - is bhaav ko "anchor" maano|
//|  2. Bhaav anchor se LockGap ($3) neeche -> pehla SELL (lock),      |
//|     phir har GridGap ($1) neeche ek SELL.                          |
//|  3. Bhaav palta: sabse upar wale BUY se GridGap upar -> BUY,        |
//|     lot = SELL kul - BUY kul (dono barabar), phir har $1 par 0.01.  |
//|     Neeche palta: sabse neeche wale SELL se GridGap neeche -> SELL, |
//|     lot = BUY kul - SELL kul, phir har $1 par 0.01.                 |
//|     Beech me (sabse upar BUY aur sabse neeche SELL ke beech) koi    |
//|     trade nahi. Har level cycle me ek hi baar.                     |
//|  4. Saare trades ka kul floating (profit + swap) >= +$0.25 -> lock,|
//|     trailing (peak se $0.10 peeche, kam se kam +$0.25),            |
//|     +$0.50 par turant sab band. Koi SL nahi. Phir naya cycle.      |
//| Ye SAMU-BACKTEST-LAB research/both-side-grid engine.mjs ka roop 'D'|
//| (v0.9.65) hai - wahi level aur lot ka hisaab.                      |
//|                                                                    |
//| Misaal (gold, $1 = bhaav 1.00): 100 BUY 0.01 -> 97 SELL 0.01 (lock)|
//|  -> 96, 95, 94 SELL 0.01 (S 0.04) -> 101 BUY 0.03 (B 0.04 = S 0.04)|
//|  -> 102, 103, 104 BUY 0.01 (B 0.07) -> 93 SELL 0.03 -> 92, 91 ...  |
//|  -> 105 balancing BUY -> 106 ... ; kul +$0.25..+$0.50 par sab band.|
//| US OIL: LockGap 0.30, GridGap 0.10 ($1 = bhaav 0.10, 0.01 lot).    |
//|                                                                    |
//| JOKHIM: Lab backtest (gold 6 saal, 0.01) max DD $58,488, ek saath  |
//| 7.92 lot. US OIL par minus. Pehle sirf DEMO.                       |
//| Account HEDGING hona chahiye (BUY + SELL saath).                   |
//|                                                                    |
//| v1.01 (25-Dec-2026) user: ek MT5 (BTCUSDm, Algo OFF) jam gaya:    |
//|   - CLOSE ALL ab koi popup (MessageBox) nahi: pehli baar dabao ->  |
//|     button "PAKKA? DOBARA" 5 sec, dobara dabao -> sab band. Popup  |
//|     peeche chhup jaye to poora MT5 ruk jaata hai.                  |
//|   - Dashboard sirf kuch badle tab (ya minute badle) redraw; purane |
//|     row hi delete; ek saath do redraw nahi. MT5 par bojh kam.      |
//|   - GAP CHHOTA suraksha: GridGap < MinGapSpreadX x spread (2x) to  |
//|     koi naya trade nahi (BTC par $1 gap = har tick dher trade).    |
//|   - Ek tick me max MaxLevelsPerTick (10) naye level.               |
//+------------------------------------------------------------------+
#property copyright "Ankush New Vision"
#property version   "1.01"
#property description "SAMU Hedge Balance Grid v1.01 - BUY, $3 lock, $1 hedge grid, balancing trade, basket +$0.25 lock / +$0.50 close"

#include <Trade\Trade.mqh>

#define EA_NAME "SAMU Hedge Balance Grid"
#define EA_VER  "v1.01"

//------------------------------- INPUTS ------------------------------
input group "=== NIYAM ==="
input bool   EA_On            = true;     // EA chalu (false = naya trade nahi, khuli basket ka band hona chalu)
input double FirstLot         = 0.01;     // Pehla BUY + har grid trade ka lot
input double LockGap          = 3.0;      // Pehla SELL (lock) pehle BUY se kitna neeche (bhaav). US OIL: 0.30
input double GridGap          = 1.0;      // Har agla trade kitne bhaav par. US OIL: 0.10
input double LockUSD          = 0.25;     // Kul floating itna +$ -> lock (trailing chalu)
input double TPUSD            = 0.50;     // Kul floating itna +$ -> sab band
input double TrailUSD         = 0.10;     // Trailing: peak se kitna $ peeche band (kam se kam LockUSD)

input group "=== SURAKSHA (0 = band) ==="
input double MaxSpread        = 0;        // Isse zyada spread (bhaav) par naya trade nahi. Gold ~0.40, oil ~0.03
input double MaxTotalLot      = 0;        // BUY + SELL kul lot ki hadd (Lab jaisa: hadd par level aage, trade nahi)
input double EmergencyLossUSD = 0;        // Kul floating itna -$ -> sab band + PAUSE
input bool   PauseAfterCloseAll = true;   // CLOSE ALL button ke baad PAUSE (naya cycle nahi)
input double MinGapSpreadX    = 2.0;      // GridGap kam se kam spread x itna, warna naya trade nahi (0 = band)
input int    MaxLevelsPerTick = 10;       // Ek tick me zyada se zyada itne naye level
input int    SlippagePoints   = 50;       // Slippage (points)
input ulong  MagicNumber      = 25122026; // Magic number (har chart alag)
input string TradeComment     = "HBG";    // Trade comment (chhota rakho)

input group "=== DASHBOARD ==="
input bool   ShowPanel        = true;     // Gold Luxe dashboard (full screen)
input bool   HideChart        = true;     // Candles chhupao - poora chart dashboard
input double TextScale        = 1.0;      // Akshar bade/chhote (1.2 = 20% bade)
input int    MinFontSize      = 10;       // Sabse chhota akshar (pt)
input bool   BlinkAlerts      = true;     // Laal alert blink

//------------------------------- STATE -------------------------------
CTrade trade;

bool     inCycle   = false;
double   anchor    = 0;      // pehle BUY ka level (bid)
double   hiLvl     = 0;      // sabse upar wala BUY level
double   loLvl     = 0;      // sabse neeche wala SELL level (shuru me anchor - LockGap + GridGap)
datetime cycStart  = 0;
double   peak      = -1e9;   // cycle ka sabse uncha kul
bool     armed     = false;  // +LockUSD pahunch gaya
double   cycMin    = 0;      // cycle ka sabse neeche kul
bool     paused    = false;
bool     closing   = false;
string   closeWhy  = "";
bool     lotCapHit = false;
datetime lastFail  = 0;
string   lastFailTxt = "";
datetime lastCloseT = 0;
double   lastCycPL = 0;
string   lastCycWhy = "";
int      cycToday  = 0;
int      cycDay    = -1;
bool     emergencyHit = false;
double   prevBasket = 0;   // pichhle tick ka kul (trail sirf girte kul par, Lab jaisa)
uint     confirmTick = 0;   // v1.01: CLOSE ALL doosri baar dabane ki samay seema (GetTickCount)
string   panelSig = "";    // v1.01: dashboard pichhli baar kya dikha
bool     panelBusy = false;
int      rowsDrawn = 30, kDrawn = 9;

// positions snapshot
int      nBuy = 0, nSell = 0;
double   lotBuy = 0, lotSell = 0;
double   basket = 0;

// today stats
double   todayPL = 0;
datetime statsAt = 0;

string   gv;   // GV prefix

//+------------------------------------------------------------------+
//| GLOBAL VARIABLE helpers (restart ke baad yaad)                    |
//+------------------------------------------------------------------+
void   GvSet(string k, double v) { GlobalVariableSet(gv + k, v); }
double GvGet(string k, double d = 0) { return GlobalVariableCheck(gv + k) ? GlobalVariableGet(gv + k) : d; }
bool   GvHas(string k) { return GlobalVariableCheck(gv + k); }

void SaveState()
{
   GvSet("inc", inCycle ? 1 : 0);
   GvSet("anc", anchor);
   GvSet("hi", hiLvl);
   GvSet("lo", loLvl);
   GvSet("st", (double)cycStart);
   GvSet("pk", peak);
   GvSet("arm", armed ? 1 : 0);
   GvSet("min", cycMin);
   GvSet("pau", paused ? 1 : 0);
   GvSet("cday", cycDay);
   GvSet("ctod", cycToday);
   GvSet("lpl", lastCycPL);
   GvSet("lct", (double)lastCloseT);
}

void LoadCommon()
{
   paused    = GvGet("pau") > 0.5;
   cycDay    = (int)GvGet("cday", -1);
   cycToday  = (int)GvGet("ctod", 0);
   lastCycPL = GvGet("lpl", 0);
   lastCloseT = (datetime)GvGet("lct", 0);
}

//+------------------------------------------------------------------+
//| SYMBOL helpers                                                    |
//+------------------------------------------------------------------+
double Bid()    { return SymbolInfoDouble(_Symbol, SYMBOL_BID); }
double Ask()    { return SymbolInfoDouble(_Symbol, SYMBOL_ASK); }
double Spread() { return Ask() - Bid(); }
double Eps()    { return _Point * 0.5; }
bool   SpreadOk() { return MaxSpread <= 0 || Spread() <= MaxSpread + Eps(); }
bool   GapOk()    { return MinGapSpreadX <= 0 || GridGap >= MinGapSpreadX * Spread() - Eps(); }   // v1.01
bool   Hedging()  { return (ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE) == ACCOUNT_MARGIN_MODE_RETAIL_HEDGING; }
bool   AlgoOk()   { return MQLInfoInteger(MQL_TESTER) || (TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) && MQLInfoInteger(MQL_TRADE_ALLOWED)); }

double LotStep() { double s = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP); return s > 0 ? s : 0.01; }
double NormLot(double lot)
{
   double st = LotStep();
   double mn = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   lot = MathRound(lot / st) * st;
   if(lot < mn) lot = mn;
   return NormalizeDouble(lot, 2);
}
double NormPrice(double p) { return NormalizeDouble(p, _Digits); }

// $ per 1.00 bhaav per 1 lot
double ValuePerPrice()
{
   double tv = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   return (ts > 0) ? tv / ts : 0;
}

bool IsMine()
{
   return PositionGetString(POSITION_SYMBOL) == _Symbol && (ulong)PositionGetInteger(POSITION_MAGIC) == MagicNumber;
}

void Scan()
{
   nBuy = 0; nSell = 0; lotBuy = 0; lotSell = 0; basket = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong t = PositionGetTicket(i);
      if(t == 0 || !IsMine()) continue;
      double v = PositionGetDouble(POSITION_VOLUME);
      basket += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
      if(PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) { nBuy++; lotBuy += v; }
      else { nSell++; lotSell += v; }
   }
   lotBuy = NormalizeDouble(lotBuy, 2);
   lotSell = NormalizeDouble(lotSell, 2);
}

string Cmt(double lvl)
{
   string c = StringSubstr(TradeComment, 0, 12) + " " + DoubleToString(lvl, _Digits);
   return StringSubstr(c, 0, 31);
}

// comment se level ("HBG 2650.00") - na mile to -1
double LvlFromComment(string c)
{
   int sp = StringFind(c, " ");
   if(sp < 0) return -1;
   double v = StringToDouble(StringSubstr(c, sp + 1));
   return v > 0 ? v : -1;
}

//+------------------------------------------------------------------+
//| TRADE                                                             |
//+------------------------------------------------------------------+
// side +1 BUY, -1 SELL. Bada lot broker ki max hadd se tukdon me.
bool SendMarket(int side, double lot, double lvl)
{
   double mx = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   if(mx <= 0) mx = 100;
   double left = NormLot(lot);
   bool any = false;
   int guard = 0;
   while(left > 1e-9 && guard++ < 50)
   {
      double part = NormLot(MathMin(left, mx));
      bool ok = side > 0 ? trade.Buy(part, _Symbol, 0, 0, 0, Cmt(lvl)) : trade.Sell(part, _Symbol, 0, 0, 0, Cmt(lvl));
      uint rc = trade.ResultRetcode();
      if(!ok || (rc != TRADE_RETCODE_DONE && rc != TRADE_RETCODE_PLACED && rc != TRADE_RETCODE_DONE_PARTIAL))
      {
         lastFail = TimeCurrent();
         lastFailTxt = StringFormat("%s %.2f fail: %u %s", side > 0 ? "BUY" : "SELL", part, rc, trade.ResultRetcodeDescription());
         Print(EA_NAME, ": ", lastFailTxt);
         return any;
      }
      any = true;
      left = NormalizeDouble(left - part, 2);
   }
   return true;
}

bool CanOpenNow()
{
   if(!EA_On || paused || closing || emergencyHit) return false;
   if(!Hedging() || !AlgoOk()) return false;
   if(!SpreadOk()) return false;
   if(!GapOk()) return false;                                       // v1.01
   if(lastFail > 0 && TimeCurrent() - lastFail < 30) return false;  // fail ke baad 30 sec ruko (market band / requote)
   if(!MQLInfoInteger(MQL_TESTER) && !TerminalInfoInteger(TERMINAL_CONNECTED)) return false;
   return true;
}

void StartCycle()
{
   if(!CanOpenNow()) return;
   double b = Bid();
   if(b <= 0) return;
   double lot = NormLot(FirstLot);
   if(MaxTotalLot > 0 && lot > MaxTotalLot + 1e-9) { lotCapHit = true; return; }
   if(!SendMarket(1, lot, b)) return;
   inCycle = true;
   anchor = b;
   hiLvl = b;
   loLvl = b - LockGap + GridGap;       // pehla SELL = anchor - LockGap
   cycStart = TimeCurrent();
   peak = -1e9; armed = false; cycMin = 0; lotCapHit = false; prevBasket = 0;
   SaveState();
   Print(EA_NAME, StringFormat(": naya cycle - BUY %.2f @ %s, lock SELL %s par", lot, DoubleToString(b, _Digits), DoubleToString(b - LockGap, _Digits)));
}

// ek level: lot = max(FirstLot, doosri taraf - is taraf) ; hadd par sirf level aage (Lab jaisa)
bool HitLevel(int dir, double L)
{
   double lot = dir > 0 ? MathMax(FirstLot, lotSell - lotBuy) : MathMax(FirstLot, lotBuy - lotSell);
   lot = NormLot(lot);
   if(MaxTotalLot > 0 && lotBuy + lotSell + lot > MaxTotalLot + 1e-9)
   {
      lotCapHit = true;
      if(dir > 0) hiLvl = L; else loLvl = L;
      SaveState();
      Print(EA_NAME, StringFormat(": MAX LOT hadd - %s %.2f @ %s nahi khula (level aage)", dir > 0 ? "BUY" : "SELL", lot, DoubleToString(L, _Digits)));
      return true;
   }
   if(!SendMarket(dir, lot, L)) return false;
   if(dir > 0) { hiLvl = L; lotBuy = NormalizeDouble(lotBuy + lot, 2); nBuy++; }
   else        { loLvl = L; lotSell = NormalizeDouble(lotSell + lot, 2); nSell++; }
   SaveState();
   Print(EA_NAME, StringFormat(": %s %.2f @ level %s  (BUY %.2f / SELL %.2f)", dir > 0 ? "BUY" : "SELL", lot, DoubleToString(L, _Digits), lotBuy, lotSell));
   return true;
}

void GridTick()
{
   if(!inCycle || !CanOpenNow()) return;
   double b = Bid();
   if(b <= 0) return;
   int guard = 0, lim = MathMax(1, MaxLevelsPerTick);
   while(guard++ < lim)                                             // v1.01: ek tick me hadd
   {
      double up = hiLvl + GridGap, dn = loLvl - GridGap;
      if(b >= up - Eps())      { if(!HitLevel(1, up)) break; }
      else if(b <= dn + Eps()) { if(!HitLevel(-1, dn)) break; }
      else break;
   }
}

// sab band (ek baar me na ho to agle tick par phir)
void CloseAll(string why)
{
   if(!closing) { closing = true; closeWhy = why; GvSet("cls", 1); Print(EA_NAME, ": SAB BAND - ", why, StringFormat("  kul %s", DoubleToString(basket, 2))); }
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong t = PositionGetTicket(i);
      if(t == 0 || !IsMine()) continue;
      if(!trade.PositionClose(t, SlippagePoints))
         Print(EA_NAME, ": close fail #", t, " ", trade.ResultRetcode(), " ", trade.ResultRetcodeDescription());
   }
}

void CycleDone()
{
   lastCycPL = BasketClosedPL();
   lastCycWhy = closeWhy;
   lastCloseT = TimeCurrent();
   int d = IstDay();
   if(d != cycDay) { cycDay = d; cycToday = 0; }
   cycToday++;
   inCycle = false; closing = false; closeWhy = ""; GvSet("cls", 0);
   anchor = 0; hiLvl = 0; loLvl = 0; cycStart = 0; peak = -1e9; armed = false; cycMin = 0; lotCapHit = false;
   SaveState();
   statsAt = 0;
   Print(EA_NAME, StringFormat(": cycle band (%s) P/L %s", lastCycWhy, DoubleToString(lastCycPL, 2)));
}

// cycle ke shuru se is EA ke band deal ka P/L
double BasketClosedPL()
{
   if(cycStart <= 0) return basket;
   if(!HistorySelect(cycStart - 60, TimeCurrent() + 3600)) return basket;
   double s = 0;
   for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
   {
      ulong t = HistoryDealGetTicket(i);
      if(t == 0) continue;
      if(HistoryDealGetString(t, DEAL_SYMBOL) != _Symbol || (ulong)HistoryDealGetInteger(t, DEAL_MAGIC) != MagicNumber) continue;
      s += HistoryDealGetDouble(t, DEAL_PROFIT) + HistoryDealGetDouble(t, DEAL_SWAP) + HistoryDealGetDouble(t, DEAL_COMMISSION);
   }
   return s;
}

void Logic()
{
   Scan();
   int n = nBuy + nSell;

   // band ho raha tha
   if(closing)
   {
      if(n > 0) { CloseAll(closeWhy); return; }
      CycleDone();
   }

   // cycle tha par sab trade bahar se band ho gaye
   if(inCycle && n == 0 && !closing)
   {
      closeWhy = "bahar se band";
      CycleDone();
   }

   if(n > 0)
   {
      if(!inCycle) RebuildFromPositions();   // GV kho gaya ho to
      if(basket < cycMin) cycMin = basket;
      // aapaat hadd
      if(EmergencyLossUSD > 0 && basket <= -EmergencyLossUSD)
      {
         emergencyHit = true; paused = true; SaveState();
         CloseAll(StringFormat("EMERGENCY -$%.2f", EmergencyLossUSD));
         return;
      }
      if(basket >= TPUSD - 1e-9) { CloseAll(StringFormat("TP +$%.2f", TPUSD)); return; }
      bool ch = false;
      if(basket > peak) { peak = basket; ch = true; }
      if(!armed && basket >= LockUSD - 1e-9) { armed = true; ch = true; Print(EA_NAME, StringFormat(": LOCK - kul %s >= +$%.2f, trailing chalu", DoubleToString(basket, 2), LockUSD)); }
      if(armed)
      {
         double fl = MathMax(LockUSD, peak - TrailUSD);
         // sirf jab kul gir raha ho (lock wale pal hi band nahi) - Lab engine jaisa
         if(basket <= fl + 1e-9 && basket < prevBasket - 1e-9) { CloseAll(StringFormat("TRAIL +$%.2f", fl)); return; }
      }
      prevBasket = basket;
      if(ch) SaveState();
      GridTick();
      return;
   }

   // koi trade nahi -> naya cycle
   if(!inCycle) StartCycle();
}

// GV nahi mila, par trade khule hain: comment / bhaav se levels wapas
void RebuildFromPositions()
{
   double hi = -1e18, lo = 1e18, anc = 0;
   datetime first = 0;
   bool anyS = false;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong t = PositionGetTicket(i);
      if(t == 0 || !IsMine()) continue;
      double lv = LvlFromComment(PositionGetString(POSITION_COMMENT));
      if(lv <= 0) lv = PositionGetDouble(POSITION_PRICE_OPEN);
      datetime ot = (datetime)PositionGetInteger(POSITION_TIME);
      if(PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY)
      {
         if(lv > hi) hi = lv;
         if(first == 0 || ot < first) { first = ot; anc = lv; }
      }
      else { anyS = true; if(lv < lo) lo = lv; }
   }
   if(anc <= 0) anc = anyS ? lo + LockGap : Bid();      // BUY nahi mila (haath se band) - andaaza
   if(hi < -1e17) hi = anc;
   inCycle = true;
   anchor = anc; hiLvl = hi;
   loLvl = anyS ? lo : anc - LockGap + GridGap;
   cycStart = first > 0 ? first : TimeCurrent();
   peak = -1e9; armed = false; cycMin = 0;
   SaveState();
   Print(EA_NAME, StringFormat(": trades se cycle wapas - anchor %s, upar BUY %s, neeche SELL %s", DoubleToString(anchor, _Digits), DoubleToString(hiLvl, _Digits), DoubleToString(loLvl, _Digits)));
}

//+------------------------------------------------------------------+
//| INIT / DEINIT                                                     |
//+------------------------------------------------------------------+
int OnInit()
{
   if(GridGap <= 0 || LockGap < GridGap || FirstLot <= 0 || TPUSD <= 0 || LockUSD < 0 || TrailUSD < 0)
   {
      Alert(EA_NAME, ": inputs galat - GridGap > 0, LockGap >= GridGap, FirstLot > 0, TPUSD > 0 chahiye");
      return INIT_PARAMETERS_INCORRECT;
   }
   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(SlippagePoints);
   trade.SetTypeFillingBySymbol(_Symbol);
   trade.LogLevel(LOG_LEVEL_ERRORS);
   gv = "HBG_" + IntegerToString((long)MagicNumber) + "_" + _Symbol + "_";
   if(!Hedging()) Print(EA_NAME, ": WARNING - account HEDGING nahi hai, EA trade nahi karega");

   LoadCommon();
   Scan();
   if(nBuy + nSell > 0)
   {
      if(GvGet("inc") > 0.5 && GvHas("hi") && GvHas("lo"))
      {
         inCycle  = true;
         anchor   = GvGet("anc");
         hiLvl    = GvGet("hi");
         loLvl    = GvGet("lo");
         cycStart = (datetime)GvGet("st");
         peak     = GvGet("pk", -1e9);
         armed    = GvGet("arm") > 0.5;
         cycMin   = GvGet("min");
         Print(EA_NAME, ": restart - purana cycle jaari (anchor ", DoubleToString(anchor, _Digits), ")");
      }
      else RebuildFromPositions();
      if(GvGet("cls") > 0.5) { closing = true; closeWhy = "restart se pehle band shuru hua tha"; }
   }
   else
   {
      inCycle = false;
      SaveState();
   }
   prevBasket = basket;
   Comment("");
   SetupChart();
   EventSetTimer(1);
   if(ShowPanel) Panel();
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   ObjectsDeleteAll(0, "HBG_");
   ChartSetInteger(0, CHART_SHOW, true);
   Comment("");
}

void OnTick()  { Logic(); }

void OnTimer()
{
   Logic();
   if(ShowPanel) Panel();
}

//+------------------------------------------------------------------+
//| BUTTONS                                                           |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   if(id == CHARTEVENT_CHART_CHANGE) { panelSig = ""; if(ShowPanel) Panel(); return; }
   if(id != CHARTEVENT_OBJECT_CLICK || StringFind(sparam, "HBG_BTN_") != 0) return;
   ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
   if(sparam == "HBG_BTN_PAUSE")
   {
      paused = !paused;
      if(!paused) emergencyHit = false;
      SaveState();
      panelSig = "";
      Print(EA_NAME, ": ", paused ? "PAUSE (naya trade band, basket ka band hona chalu)" : "RESUME");
   }
   else if(sparam == "HBG_BTN_CALL")
   {
      // v1.01: popup nahi (MessageBox peeche chhup kar poora MT5 rok deta hai) - do baar dabao
      if(confirmTick == 0 || GetTickCount() > confirmTick)
      {
         confirmTick = GetTickCount() + 5000; if(confirmTick == 0) confirmTick = 1;
         Print(EA_NAME, ": CLOSE ALL - pakka karne ke liye 5 sec me dobara dabao");
      }
      else
      {
         confirmTick = 0;
         Scan();
         if(PauseAfterCloseAll) paused = true;
         SaveState();
         if(nBuy + nSell > 0) CloseAll("CLOSE ALL button");
         Print(EA_NAME, ": CLOSE ALL dabaya", PauseAfterCloseAll ? " - ab PAUSE" : "");
      }
   }
   panelSig = "";
   if(ShowPanel) Panel();
}

//+------------------------------------------------------------------+
//| TIME helpers                                                      |
//+------------------------------------------------------------------+
int IstDay() { MqlDateTime d; TimeToStruct(TimeGMT() + 19800, d); return d.year * 1000 + d.day_of_year; }
string IstHM(datetime serverT)
{
   long off = (long)TimeTradeServer() - (long)TimeGMT();
   return TimeToString((datetime)((long)serverT - off + 19800), TIME_MINUTES);
}
string Dur(long sec)
{
   if(sec < 0) sec = 0;
   int d = (int)(sec / 86400), h = (int)((sec % 86400) / 3600), m = (int)((sec % 3600) / 60);
   if(d > 0) return StringFormat("%dd %dh", d, h);
   if(h > 0) return StringFormat("%dh %02dm", h, m);
   return StringFormat("%dm", m);
}

void TodayStats()
{
   if(TimeCurrent() - statsAt < 10) return;
   statsAt = TimeCurrent();
   // IST din ka shuru (server time me)
   long off = (long)TimeTradeServer() - (long)TimeGMT();
   long istNow = (long)TimeGMT() + 19800;
   long ist0 = istNow - (istNow % 86400);
   datetime day0 = (datetime)(ist0 - 19800 + off);
   todayPL = 0;
   if(!HistorySelect(day0, TimeCurrent() + 3600)) return;
   for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
   {
      ulong t = HistoryDealGetTicket(i);
      if(t == 0) continue;
      if(HistoryDealGetString(t, DEAL_SYMBOL) != _Symbol || (ulong)HistoryDealGetInteger(t, DEAL_MAGIC) != MagicNumber) continue;
      todayPL += HistoryDealGetDouble(t, DEAL_PROFIT) + HistoryDealGetDouble(t, DEAL_SWAP) + HistoryDealGetDouble(t, DEAL_COMMISSION);
   }
   if(IstDay() != cycDay) { cycDay = IstDay(); cycToday = 0; SaveState(); }
}

//+------------------------------------------------------------------+
//| GOLD LUXE DASHBOARD - FULL SCREEN (poora chart window)            |
//| Coordinates chart ke pixel se, font size DPI ke hisaab se.        |
//+------------------------------------------------------------------+
#define C_BG      C'11,11,11'
#define C_PANEL   C'17,16,14'
#define C_LINE    C'70,60,44'
#define C_GOLD    C'240,196,64'
#define C_CREAM   C'250,246,236'
#define C_MUTED   C'185,175,155'
#define C_GREEN   C'0,230,118'
#define C_RED     C'255,90,90'
#define C_AMBER   C'255,190,60'
#define C_TRACK   C'38,34,28'
#define C_GBG     C'10,52,30'
#define C_GBORD   C'0,150,80'
#define C_ABG     C'56,40,8'
#define C_RBG     C'64,16,16'
#define F_B       "Segoe UI Semibold"
#define F_BLK     "Segoe UI Black"
#define F_SERIF   "Georgia"

int    gW = 0, gH = 0;
double gU = 10;
double gDpi = 96;

string Spaced(string s)
{
   string o = "";
   for(int i = 0; i < StringLen(s); i++)
   {
      string ch = StringSubstr(s, i, 1);
      o += (ch == " ") ? "  " : ch;
      if(i < StringLen(s) - 1) o += " ";
   }
   return o;
}

string Money(double v, bool sign = false)
{
   string s = DoubleToString(MathAbs(v), 2);
   int dot = StringFind(s, ".");
   string ip = StringSubstr(s, 0, dot), fp = StringSubstr(s, dot);
   string r = "";
   int cnt = 0;
   for(int i = StringLen(ip) - 1; i >= 0; i--)
   {
      r = StringSubstr(ip, i, 1) + r;
      cnt++;
      if(cnt % 3 == 0 && i > 0) r = "," + r;
   }
   string pre = (v < -0.004) ? "-$" : (sign ? "+$" : "$");
   return pre + r + fp;
}

int PX(double units) { return (int)MathRound(units * gU); }
int FS(double units) { return (int)MathMax(MinFontSize, MathRound(units * TextScale * gU * 72.0 / gDpi)); }

void Rect(string n, int x, int y, int w, int h, color bg, color border)
{
   string nm = "HBG_" + n;
   if(ObjectFind(0, nm) < 0)
   {
      ObjectCreate(0, nm, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, nm, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, nm, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, false);
   }
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, nm, OBJPROP_XSIZE, MathMax(w, 1));
   ObjectSetInteger(0, nm, OBJPROP_YSIZE, MathMax(h, 1));
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR, bg);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, border);
}

void Lbl(string n, int x, int y, string txt, string font, int size, color clr, int align = 0)   // 0 left, 1 right, 2 center
{
   string nm = "HBG_" + n;
   if(ObjectFind(0, nm) < 0)
   {
      ObjectCreate(0, nm, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, nm, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, false);
   }
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR, align == 1 ? ANCHOR_RIGHT_UPPER : (align == 2 ? ANCHOR_UPPER : ANCHOR_LEFT_UPPER));
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetString(0, nm, OBJPROP_TEXT, txt == "" ? " " : txt);
   ObjectSetString(0, nm, OBJPROP_FONT, font);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, size);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
}

void Btn(string n, int x, int y, int w, int h, string txt, color txtc, color bg, color border)
{
   string nm = "HBG_BTN_" + n;
   if(ObjectFind(0, nm) < 0)
   {
      ObjectCreate(0, nm, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, nm, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_ZORDER, 10);
   }
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, nm, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, nm, OBJPROP_YSIZE, h);
   ObjectSetString(0, nm, OBJPROP_TEXT, txt);
   ObjectSetString(0, nm, OBJPROP_FONT, F_B);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, FS(1.6));
   ObjectSetInteger(0, nm, OBJPROP_COLOR, txtc);
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR, bg);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, border);
}

void Bar(string n, int x, int y, int w, int h, double frac, color fill)
{
   frac = MathMax(0.0, MathMin(1.0, frac));
   Rect(n + "_t", x, y, w, h, C_TRACK, C_TRACK);
   int fw = (int)MathRound(w * frac);
   Rect(n + "_f", x, y, MathMax(fw, 1), h, fw < 1 ? C_TRACK : fill, fw < 1 ? C_TRACK : fill);
}

void SetupChart()
{
   if(!ShowPanel) return;
   ChartSetInteger(0, CHART_FOREGROUND, false);
   if(HideChart) ChartSetInteger(0, CHART_SHOW, false);
   ChartSetInteger(0, CHART_COLOR_BACKGROUND, C_BG);
}

// k: 0 hara, 1 peela, 2 laal
void Banner(string &t, string &m, int &k)
{
   int n = nBuy + nSell;
   t = "ALL CLEAR"; k = 0;
   m = StringFormat("Cycle chalu  ·  kul +$%.2f par lock, +$%.2f par sab band  ·  koi SL nahi", LockUSD, TPUSD);
   if(!Hedging())                     { t = "EMERGENCY"; m = "Account HEDGING nahi - BUY + SELL saath nahi chalenge, EA trade nahi karega"; k = 2; }
   else if(!AlgoOk())                 { t = "ALGO OFF"; m = "MT5 me Algo Trading button band hai - naya trade nahi lagega"; k = 2; }
   else if(emergencyHit)              { t = "EMERGENCY"; m = StringFormat("Kul -$%.0f ki hadd lagi - sab band + PAUSE  ·  RESUME dabao", EmergencyLossUSD); k = 2; }
   else if(closing)                   { t = "CLOSING"; m = "Sab trade band ho rahe hain  ·  " + closeWhy; k = 1; }
   else if(EmergencyLossUSD > 0 && basket <= -0.8 * EmergencyLossUSD)
                                      { t = "EMERGENCY"; m = StringFormat("Kul %s  ·  hadd -$%.0f ke paas", Money(basket, true), EmergencyLossUSD); k = 2; }
   else if(!EA_On)                    { t = "EA OFF"; m = "Input EA_On = false  ·  naya trade nahi  ·  khuli basket ka band hona chalu"; k = 1; }
   else if(paused)                    { t = "PAUSED"; m = n > 0 ? "Naya trade band  ·  basket ka lock / TP chalu  ·  RESUME dabao" : "Naya cycle band  ·  RESUME dabao"; k = 1; }
   else if(lotCapHit)                 { t = "MAX LOT"; m = StringFormat("Kul lot hadd %.2f bhari  ·  level aage badh rahe, trade nahi", MaxTotalLot); k = 2; }
   else if(!GapOk())                  { t = "GAP CHHOTA"; m = StringFormat("GridGap %s < spread %s x %.1f  ·  is symbol ke liye gap bahut chhota, naya trade nahi", DoubleToString(GridGap, _Digits), DoubleToString(Spread(), _Digits), MinGapSpreadX); k = 2; }
   else if(!SpreadOk())               { t = "SPREAD"; m = StringFormat("Spread %s > %s  ·  naya trade ruka", DoubleToString(Spread(), _Digits), DoubleToString(MaxSpread, _Digits)); k = 1; }
   else if(lastFail > 0 && TimeCurrent() - lastFail < 60)
                                      { t = "ORDER FAIL"; m = lastFailTxt; k = 1; }
   else if(armed && n > 0)            { t = "LOCKED"; m = StringFormat("Kul %s  ·  peak %s  ·  %s se neeche aaya to sab band", Money(basket, true), Money(peak, true), Money(MathMax(LockUSD, peak - TrailUSD), true)); k = 0; }
   else if(n > 0 && basket < 0)       { t = "HEDGED"; m = StringFormat("Kul %s  ·  BUY %.2f / SELL %.2f  ·  +$%.2f ka intezaar", Money(basket, true), lotBuy, lotSell, LockUSD); k = 1; }
}

void Panel()
{
   if(panelBusy) return;                                           // v1.01: ek saath do redraw nahi
   gW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   gH = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   if(gW < 200 || gH < 150) return;
   Scan();
   TodayStats();
   {
      // v1.01: kuch badla hi nahi to redraw nahi (MT5 par bojh kam)
      string bt0, bm0; int bk0;
      Banner(bt0, bm0, bk0);
      MqlDateTime z; TimeToStruct(TimeGMT(), z);
      string sig = StringFormat("%d|%d|%d|%.2f|%.2f|%.2f|%d|%d|%.2f|%.2f|%d%d%d%d%d|%.2f|%s|%s|%.2f|%d|%.5f|%.5f|%.2f|%s|%d|%d",
                                gW, gH, z.hour * 60 + z.min, AccountInfoDouble(ACCOUNT_BALANCE), AccountInfoDouble(ACCOUNT_EQUITY), basket,
                                nBuy, nSell, lotBuy, lotSell, (int)paused, (int)closing, (int)armed, (int)inCycle, (int)lotCapHit, peak, bt0, bm0, todayPL, cycToday,
                                hiLvl, loLvl, cycMin, DoubleToString(Spread(), _Digits), (int)(confirmTick != 0 && GetTickCount() <= confirmTick),
                                bk0 == 2 && BlinkAlerts ? (int)((GetTickCount() / 600) % 2) : 0);
      if(sig == panelSig) return;
      panelSig = sig;
   }
   panelBusy = true;
   gDpi = (double)TerminalInfoInteger(TERMINAL_SCREEN_DPI);
   if(gDpi < 72) gDpi = 96;
   gU = MathMin(gW / 100.0, gH / 62.0);
   int m = PX(2.2);
   int W = gW, H = gH;
   int CW = W - 2 * m;

   double bal = AccountInfoDouble(ACCOUNT_BALANCE), eq = AccountInfoDouble(ACCOUNT_EQUITY);
   int n = nBuy + nSell;
   double net = NormalizeDouble(lotBuy - lotSell, 2);
   double nbLot = NormLot(MathMax(FirstLot, lotSell - lotBuy));
   double nsLot = NormLot(MathMax(FirstLot, lotBuy - lotSell));
   double nbLvl = inCycle ? hiLvl + GridGap : 0, nsLvl = inCycle ? loLvl - GridGap : 0;

   // ---------- background + frame ----------
   Rect("bg", 0, 0, W, H, C_BG, C_BG);
   Rect("frame", PX(0.8), PX(0.8), W - 2 * PX(0.8), H - 2 * PX(0.8), C_BG, C_LINE);

   // ---------- header ----------
   int y = PX(2.0);
   Lbl("t1", m, y, Spaced("SAMU HEDGE BALANCE GRID") + "   ·   " + Spaced(_Symbol), F_B, FS(1.6), C_GOLD);
   Lbl("eq", m - PX(0.2), y + PX(2.2), Money(eq), F_SERIF, FS(5.0), C_GOLD);
   Lbl("t2", m, y + PX(8.6), "Balance " + Money(bal) + "   ·   Basket " + Money(basket, true), F_B, FS(1.7), basket >= 0 ? C_GREEN : C_MUTED);
   datetime ist = TimeGMT() + 19800;
   MqlDateTime it; TimeToStruct(ist, it);
   string days[7] = {"SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"};
   string mons[12] = {"JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"};
   int rx = W - m;
   Lbl("clk", rx, y + PX(0.6), StringFormat("%02d:%02d", it.hour, it.min), F_SERIF, FS(4.4), C_CREAM, 1);
   Lbl("day", rx, y + PX(6.4), Spaced("IST · " + days[it.day_of_week] + " " + IntegerToString(it.day) + " " + mons[it.mon - 1]), F_B, FS(1.5), C_GOLD, 1);
   Lbl("srv", rx, y + PX(8.6), "Server " + TimeToString(TimeTradeServer(), TIME_MINUTES) + "  ·  " + EA_VER, F_B, FS(1.5), C_MUTED, 1);
   y += PX(11.6);
   Rect("hr1", m, y, CW, 1, C_LINE, C_LINE);
   y += PX(1.0);

   // ---------- alert banner ----------
   string bT, bM; int bk;
   Banner(bT, bM, bk);
   color bClr = bk == 0 ? C_GREEN : (bk == 2 ? C_RED : C_AMBER);
   color bBg  = bk == 0 ? C_GBG : (bk == 2 ? C_RBG : C_ABG);
   color bBorder = bk == 0 ? C_GBORD : bClr;
   if(bk == 2 && BlinkAlerts && (GetTickCount() / 600) % 2 == 0) bClr = C_CREAM;
   Rect("ban", m, y, CW, PX(4.6), bBg, bBorder);
   Lbl("banT", m + PX(1.4), y + PX(0.7), bT, F_BLK, FS(2.2), bClr);
   Lbl("banM", m + PX(17), y + PX(1.0), bM, F_B, FS(1.9), C_CREAM);
   y += PX(5.8);

   // ---------- 4 stat columns ----------
   int cw = CW / 4;
   string cl[4] = {"BASKET", "BUY | SELL", "TODAY", "CYCLE"};
   for(int i = 0; i < 4; i++)
   {
      Lbl("cl" + IntegerToString(i), m + i * cw + (i ? PX(1.6) : 0), y, Spaced(cl[i]), F_B, FS(1.6), C_GOLD);
      if(i > 0) Rect("cv" + IntegerToString(i), m + i * cw, y, 1, PX(8.4), C_LINE, C_LINE);
   }
   int vy = y + PX(2.0), sy = y + PX(6.6);
   int c0 = m, c1 = m + cw + PX(1.6), c2 = m + 2 * cw + PX(1.6), c3 = m + 3 * cw + PX(1.6);
   Lbl("c0", c0, vy, n > 0 ? Money(basket, true) : "-", F_SERIF, FS(3.4), basket >= 0 ? C_GREEN : C_RED);
   Lbl("c0b", c0, sy, n > 0 ? "cycle ka sabse neeche " + Money(cycMin, true) : "koi trade nahi", F_B, FS(1.5), C_MUTED);
   Lbl("c1", c1, vy, StringFormat("%.2f | %.2f", lotBuy, lotSell), F_SERIF, FS(3.4), C_CREAM);
   Lbl("c1b", c1, sy, StringFormat("%d BUY · %d SELL · net %s%.2f", nBuy, nSell, net > 0 ? "+" : "", net), F_B, FS(1.5), C_MUTED);
   Lbl("c2", c2, vy, Money(todayPL, true), F_SERIF, FS(3.4), todayPL >= 0 ? C_GREEN : C_RED);
   Lbl("c2b", c2, sy, StringFormat("aaj %d cycle band (IST)", cycToday), F_B, FS(1.5), C_MUTED);
   Lbl("c3", c3, vy, inCycle ? Dur((long)(TimeCurrent() - cycStart)) : "-", F_SERIF, FS(3.4), C_CREAM);
   Lbl("c3b", c3, sy, inCycle ? "shuru " + DoubleToString(anchor, _Digits) + " · " + IstHM(cycStart) + " IST" : (lastCloseT > 0 ? "pichhla " + Money(lastCycPL, true) : "naya cycle aane wala"), F_B, FS(1.5), C_MUTED);
   y += PX(9.4);

   // ---------- bars: target % | drawdown ----------
   double tf = n > 0 ? MathMax(0, basket) / TPUSD : 0;
   double ddLimit = EmergencyLossUSD;
   double ddNow = MathMax(0, -basket);
   double df = ddLimit > 0 ? ddNow / ddLimit : (bal > 0 ? (bal - eq) / bal : 0);
   int bh = MathMax(PX(0.7), 4);
   int hw = CW / 2 - PX(1.5), sx = m + CW / 2 + PX(1.5);
   Lbl("b1l", m, y, StringFormat("TARGET  %s / +$%.2f%s", Money(MathMax(0, basket), true), TPUSD, armed ? "  ·  LOCKED" : ""), F_B, FS(1.7), C_CREAM);
   Lbl("b1r", m + hw, y, StringFormat("%.0f%%", tf * 100), F_B, FS(1.7), C_MUTED, 1);
   Bar("b1", m, y + PX(2.6), hw, bh, tf, armed ? C_GREEN : C_GOLD);
   Lbl("b2l", sx, y, ddLimit > 0 ? StringFormat("DRAWDOWN  %s / -$%.0f hadd", Money(-ddNow, true), ddLimit) : StringFormat("DRAWDOWN  %s  ·  balance ka", Money(MathMin(0, eq - bal), true)), F_B, FS(1.7), C_CREAM);
   Lbl("b2r", sx + hw, y, StringFormat("%.1f%%", df * 100), F_B, FS(1.7), C_MUTED, 1);
   Bar("b2", sx, y + PX(2.6), hw, bh, df, df > 0.5 ? C_RED : C_AMBER);
   y += PX(4.2);

   // ---------- info line ----------
   string info = StringFormat("%d trades  ·  lot %.2f  ·  next BUY %s (%.2f)  ·  next SELL %s (%.2f)  ·  spread %s  ·  news filter nahi",
                              n, lotBuy + lotSell,
                              inCycle ? DoubleToString(nbLvl, _Digits) : "-", nbLot,
                              inCycle ? DoubleToString(nsLvl, _Digits) : "-", nsLot,
                              DoubleToString(Spread(), _Digits));
   Lbl("info", m, y, info, F_B, FS(1.6), C_MUTED);
   y += PX(2.6);
   Rect("hr2", m, y, CW, 1, C_LINE, C_LINE);
   y += PX(0.9);

   // ---------- lower: trade table (left) + details (right) ----------
   int btnH = PX(4.2);
   int yBtn = H - m - btnH;
   int lowTop = y, lowBot = yBtn - PX(1.0);
   int tblW = (int)(CW * 0.60);
   int rpX = m + tblW + PX(1.8), rpW = W - m - rpX;
   Rect("tbl", m, lowTop, tblW, lowBot - lowTop, C_PANEL, C_LINE);
   Rect("rp", rpX, lowTop, rpW, lowBot - lowTop, C_PANEL, C_LINE);

   int tx = m + PX(1.2), tw = tblW - PX(2.4);
   int cx0 = tx, cx1 = tx + (int)(tw * 0.09), cx2 = tx + (int)(tw * 0.27), cx3 = tx + (int)(tw * 0.42), cx4 = tx + (int)(tw * 0.66), cxR = tx + tw;
   int ty0 = lowTop + PX(0.8);
   Lbl("th0", cx0, ty0, "#", F_B, FS(1.5), C_GOLD);
   Lbl("th1", cx1, ty0, Spaced("TYPE"), F_B, FS(1.5), C_GOLD);
   Lbl("th2", cx2, ty0, Spaced("LOT"), F_B, FS(1.5), C_GOLD);
   Lbl("th3", cx3, ty0, Spaced("PRICE"), F_B, FS(1.5), C_GOLD);
   Lbl("th4", cx4, ty0, Spaced("TIME"), F_B, FS(1.5), C_GOLD);
   Lbl("th5", cxR, ty0, Spaced("P&L"), F_B, FS(1.5), C_GOLD, 1);
   double rowH = 2.75;
   int maxRows = (int)MathMax(1, MathFloor((lowBot - (ty0 + PX(2.9)) - PX(0.3)) / (rowH * gU)));
   maxRows = MathMin(maxRows, 30);

   int rows = 0;
   int ty[]; double lt[], pr[], pl[]; datetime ot[];
   for(int i = 0; i < PositionsTotal(); i++)
   {
      ulong t = PositionGetTicket(i);
      if(t == 0 || !IsMine()) continue;
      ArrayResize(ty, rows + 1); ArrayResize(lt, rows + 1); ArrayResize(pr, rows + 1); ArrayResize(pl, rows + 1); ArrayResize(ot, rows + 1);
      ty[rows] = (int)PositionGetInteger(POSITION_TYPE); lt[rows] = PositionGetDouble(POSITION_VOLUME);
      pr[rows] = PositionGetDouble(POSITION_PRICE_OPEN); pl[rows] = PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
      ot[rows] = (datetime)PositionGetInteger(POSITION_TIME);
      rows++;
   }
   for(int i = 0; i < rows; i++)                              // naye upar
      for(int j = i + 1; j < rows; j++)
         if(ot[j] > ot[i])
         {
            int c = ty[i]; ty[i] = ty[j]; ty[j] = c;
            double x = lt[i]; lt[i] = lt[j]; lt[j] = x;
            x = pr[i]; pr[i] = pr[j]; pr[j] = x;
            x = pl[i]; pl[i] = pl[j]; pl[j] = x;
            datetime q = ot[i]; ot[i] = ot[j]; ot[j] = q;
         }
   bool more = rows > maxRows;
   int shown = more ? maxRows - 1 : rows;
   int rowLim = MathMax(rowsDrawn, shown);
   for(int r = 0; r < rowLim && r < 30; r++)
   {
      string rn = "r" + IntegerToString(r) + "_";
      int ry = ty0 + PX(2.9) + (int)(r * rowH * gU);
      if(r < shown)
      {
         Lbl(rn + "0", cx0, ry, IntegerToString(rows - r), F_B, FS(1.85), C_MUTED);
         Lbl(rn + "1", cx1, ry, ty[r] == POSITION_TYPE_BUY ? "BUY" : "SELL", F_B, FS(1.85), ty[r] == POSITION_TYPE_BUY ? C_GREEN : C_RED);
         Lbl(rn + "2", cx2, ry, DoubleToString(lt[r], 2), F_B, FS(1.85), C_CREAM);
         Lbl(rn + "3", cx3, ry, DoubleToString(pr[r], _Digits), F_B, FS(1.85), C_CREAM);
         Lbl(rn + "4", cx4, ry, IstHM(ot[r]), F_B, FS(1.85), C_MUTED);
         Lbl(rn + "5", cxR - PX(0.5), ry, Money(pl[r], true), F_B, FS(1.85), pl[r] >= 0 ? C_GREEN : C_RED, 1);
      }
      else
         for(int c = 0; c < 6; c++) ObjectDelete(0, "HBG_" + rn + IntegerToString(c));
   }
   rowsDrawn = shown;
   if(rows == 0) Lbl("tnone", cx0, ty0 + PX(2.9), paused ? "Koi khula trade nahi  ·  PAUSED" : "Koi khula trade nahi  ·  naya cycle agle tick par", F_B, FS(1.7), C_MUTED);
   else ObjectDelete(0, "HBG_tnone");
   if(more) Lbl("tmore", cx0, ty0 + PX(2.9) + (int)(shown * rowH * gU), "+ " + IntegerToString(rows - shown) + " purane trades aur", F_B, FS(1.6), C_GOLD);
   else ObjectDelete(0, "HBG_tmore");

   // right DETAILS
   int px0 = rpX + PX(1.2), px1 = rpX + rpW - PX(1.2);
   int ry0 = lowTop + PX(0.8);
   Lbl("rpT", px0, ry0, Spaced("DETAILS"), F_B, FS(1.5), C_GOLD);
   // +TP kis bhaav par (basket bhaav ke saath seedha badalta hai)
   double vpp = ValuePerPrice();
   string tpAt = "-";
   if(n > 0 && MathAbs(net) > 1e-9 && vpp > 0)
      tpAt = DoubleToString(Bid() + (TPUSD - basket) / (net * vpp), _Digits);
   else if(n > 0) tpAt = "BUY = SELL (bhaav se farq nahi)";
   string kL[9], kV[9]; color kC[9];
   kL[0] = "Next BUY";   kV[0] = inCycle ? StringFormat("%.2f @ %s", nbLot, DoubleToString(nbLvl, _Digits)) : "-"; kC[0] = C_GREEN;
   kL[1] = "Next SELL";  kV[1] = inCycle ? StringFormat("%.2f @ %s%s", nsLot, DoubleToString(nsLvl, _Digits), nSell == 0 ? " (lock)" : "") : "-"; kC[1] = C_RED;
   kL[2] = "+$" + DoubleToString(TPUSD, 2) + " bhaav"; kV[2] = tpAt; kC[2] = C_CREAM;
   kL[3] = "Lock / Trail"; kV[3] = armed ? StringFormat("LOCKED · band %s", Money(MathMax(LockUSD, peak - TrailUSD), true)) : StringFormat("+$%.2f par · $%.2f peeche", LockUSD, TrailUSD); kC[3] = armed ? C_GREEN : C_MUTED;
   kL[4] = "Gap";        kV[4] = StringFormat("lock %s · grid %s", DoubleToString(LockGap, _Digits), DoubleToString(GridGap, _Digits)); kC[4] = C_CREAM;
   kL[5] = "Spread";     kV[5] = DoubleToString(Spread(), _Digits) + (MaxSpread > 0 ? " (max " + DoubleToString(MaxSpread, _Digits) + ")" : " (hadd off)"); kC[5] = SpreadOk() ? C_CREAM : C_AMBER;
   kL[6] = "Max lot";    kV[6] = MaxTotalLot > 0 ? StringFormat("%.2f / %.2f", lotBuy + lotSell, MaxTotalLot) : "off"; kC[6] = lotCapHit ? C_RED : C_MUTED;
   kL[7] = "Emergency";  kV[7] = EmergencyLossUSD > 0 ? "-$" + DoubleToString(EmergencyLossUSD, 0) : "off (koi SL nahi)"; kC[7] = EmergencyLossUSD > 0 ? C_CREAM : C_AMBER;
   kL[8] = "Pichhla cycle"; kV[8] = lastCloseT > 0 ? Money(lastCycPL, true) + " · " + IstHM(lastCloseT) + " IST" : "-"; kC[8] = lastCycPL >= 0 ? C_GREEN : C_RED;
   double kh = 2.75;
   int kRows = (int)MathFloor((lowBot - (ry0 + PX(2.9)) - PX(0.3)) / (kh * gU));
   int kLim = MathMax(kDrawn, MathMin(9, kRows));
   for(int i = 0; i < kLim && i < 9; i++)
   {
      string kn = "k" + IntegerToString(i);
      int ky = ry0 + PX(2.9) + (int)(i * kh * gU);
      if(i < kRows)
      {
         Lbl(kn + "l", px0, ky, kL[i], F_B, FS(1.75), C_MUTED);
         Lbl(kn + "v", px1, ky, kV[i], F_B, FS(1.75), kC[i], 1);
      }
      else { ObjectDelete(0, "HBG_" + kn + "l"); ObjectDelete(0, "HBG_" + kn + "v"); }
   }
   kDrawn = MathMax(0, MathMin(9, kRows));

   // ---------- buttons ----------
   int bw = PX(15);
   Btn("PAUSE", m, yBtn, bw, btnH, paused ? "RESUME" : "PAUSE", paused ? C_GREEN : C_GOLD, C_BG, paused ? C_GREEN : C_GOLD);
   bool cf = confirmTick != 0 && GetTickCount() <= confirmTick;
   Btn("CALL", W - m - bw, yBtn, bw, btnH, cf ? "PAKKA? DOBARA" : "CLOSE ALL", C_CREAM, cf ? C'200,50,40' : C'140,36,30', C_RED);
   ChartRedraw(0);
   panelBusy = false;
}
//+------------------------------------------------------------------+
