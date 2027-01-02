//+------------------------------------------------------------------+
//|                              PERSONAL FX v11.38 - GRID.mq5        |
//|        PERSONAL FX v11.38 — SIRF STRATEGY 1: HEDGE BALANCE GRID   |
//+------------------------------------------------------------------+
//|  v11.38 (2 Jan 2027, user "रियल अकाउंट ... रिकॉर्ड में पुराना ही  |
//|         रिकॉर्ड दिख रहा है"): trade ke niyam v11.37 jaise.         |
//|         App ka saara data ab HAR KHATE KA ALAG:                    |
//|         s6live/<key>/a/<login>/ hb, s1/live, s1/cyc, s1/csv, log.  |
//|         acc/<login>: khata, server, demo/real, bal, eq (app me     |
//|         khata chunne ke liye). Purana saanjha s1/ aur log/ ab      |
//|         nahi likhte (mitate bhi nahi). "hb" purani jagah bhi.      |
//+------------------------------------------------------------------+
//|  v11.37 (1 Jan 2027, user "मुझे सारा रिकॉर्ड चाहिए इसका ... G2   |
//|         ऐप ... बाकी सारा रिकॉर्ड कैंसिल करके ये रिकॉर्ड"):        |
//|         Trade ke niyam v11.36 jaise. Sirf app (S1 LIVE, pehle S6   |
//|         LIVE) ke liye Firebase s6live/<key>/s1/ me data:           |
//|         - s1/live/<pair>: chalti cycle (kul, BUY/SELL, lock, lock  |
//|           ke baad sabse neeche, peak, trail, agle level) har 5 sec |
//|         - s1/cyc/<shuru>_<pair>: band cycle ki CSV line + har      |
//|           trade (kab, BUY/SELL, lot, bhaav, kisne: haath / app /   |
//|           panel / grid, nateeja)                                   |
//|         - s1/csv: poori PFX_S7Cycles CSV (purani cycle bhi)        |
//|         - hb cfg ab Strategy 1 ki setting.                         |
//+------------------------------------------------------------------+
//|  v11.36 (1 Jan 2027, user "सिर्फ अभी जो रनिंग स्ट्रेटजीज है 7    |
//|         नंबर की ... वो रखे, बाकी सारी स्ट्रेटजी अभी रिमूव कर देना |
//|         और इनपुट में भी सिर्फ लिमिटेड" + "$2.5 कर देते उसको"):    |
//|         - Purani Strategy 7 ab STRATEGY 1 (akeli). Strategy 1-6,   |
//|           8, 9, martingale grid, profit lock, pair / candle /      |
//|           order flow trade, news / trend pending cancel, din ke    |
//|           +$100 par sab band - sab hataye.                         |
//|         - Lock gap default $3 -> $2.5 (S7_LockGapUsd).             |
//|         - Sirf 23 input; baaki pakki setting (const).              |
//|         - Andar ke naam (PFX7 global variable, PFX7B / PFX7S       |
//|           comment, PFX_S7Cycles CSV) wahi - chalti cycle aur       |
//|           VPS Helper ka record bina badlaav chalte rahein.         |
//|         Purana itihaas: v11.35 file aur STATE.md me.               |
//|                                                                  |
//|  STRATEGY 1 NIYAM (jaise code chalata hai):                       |
//|  1. Pehla trade aap (haath / MT5 app / panel F6-F7 / SAMU FX     |
//|     PRIME app). Kul +$0.25 -> trail; peak se $0.10 gire -> band  |
//|     (kam se kam +$0.25); kul +$0.50 -> seedha band.              |
//|  2. Pehla trade $2.5 (0.01 lot par) ulta -> ulti taraf LOCK.     |
//|  3. Phir bhaav jis taraf sabse aage wale trade se $1 aage, us    |
//|     taraf naya trade: lot = max(0.01, doosri taraf - is taraf)   |
//|     (palatne par pehla trade dono taraf barabar karta hai).      |
//|  4. Kul (khule + is cycle me haath se band) par wahi lock /      |
//|     trail / cap. SL nahi. Band = ek ulta trade + CloseBy.        |
//|  5. Har cycle ka record: Common\Files\PFX_S7Cycles_<login>.csv  |
//|     + phone par "S1 NATEEJA" (lock ke baad max DD, max lot).     |
//+------------------------------------------------------------------+
#property copyright   "PERSONAL FX"
#property description "PERSONAL FX v11.38 — sirf Strategy 1: hedge balance grid (pehla trade aap, $2.5 par lock, har $1 grid, kul +$0.25 trail / +$0.50 band, SL nahi)"
#property version     "11.38"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>

CTrade        trade;
CPositionInfo posInfo;

enum ENUM_OCO_MODE
{
   OCO_OFF       = 0,   // OFF - pending orders are never touched
   OCO_SAME_PAIR = 1,   // SAME PAIR - fill removes opposite pending of that pair only
   OCO_ALL_PAIRS = 2    // ALL PAIRS - first fill removes every older pending on all pairs
};

//+------------------------------------------------------------------+
//|  INPUTS                                                           |
//+------------------------------------------------------------------+
input group "========== STRATEGY 1 - HEDGE BALANCE GRID =========="
input double  S7_LockGapUsd        = 2.5;       // Lock: pehla trade itna $ ulta -> ulti taraf LOCK (0.01 lot par)
input double  S7_GridGapUsd        = 1.0;       // Grid: lock ke baad har itne $ par naya trade
input double  S7_GridLot           = 0.01;      // Grid trade ka lot
input double  S7_LockUsd           = 0.25;      // Kul itna +$ -> trailing chalu
input bool    S7_TPCapOn           = true;      // Cap chalu: kul neeche wale $ par sab band
input double  S7_TPUsd             = 0.50;      // Cap: kul itna +$ -> sab band
input double  S7_TrailUsd          = 0.10;      // Trail: peak se itna $ gire -> sab band (kam se kam +$0.25)
input double  S7_EmergencyUsd      = 0;         // Aapaat: kul itna -$ -> sab band (0 = band, koi SL nahi)
input double  S7_MaxTotalLot       = 0;         // BUY + SELL kul lot ki hadd (0 = koi hadd nahi)
input bool    S7_WaitOn            = false;     // BTC: lock ke baad trend + volume ka intezaar (abhi band)
input bool    S7_CountClosed       = true;      // Haath / app se band kiye trade ka nafa-nuksaan bhi kul me
input bool    S7_CycleLog          = true;      // Har cycle ka record CSV me (lock ke baad max DD)

input group "========== GENERAL =========="
input int     MagicNumber          = 111222;    // Magic number (mat badlo - khule trade isi se pehchane jaate hain)
input bool    ManageManualTrades   = true;      // Haath / mobile app wale trade bhi sambhalo
input string  AllowedSymbolsCSV    = "";        // Sirf ye pair, comma se (khali = sab pair)
input int     MaxOpenTrades        = 30;        // Max khule trade
input bool    UsePushNotify        = true;      // Phone par notification

input group "========== APP (SAMU FX PRIME) =========="
input bool    UseAppBridge         = true;      // SAMU FX PRIME app se order lo
input string  FirebaseAuth         = "";        // App secret (app Settings se Copy)
input string  FirebaseAuth2        = "";        // App secret 2nd hissa (poora na aaye tab)
input string  FirebaseAuth3        = "";        // App secret 3rd hissa
input string  FirebaseAuth4        = "";        // App secret 4th hissa
input double  AppMaxLot            = 0.01;      // App order ka max lot (bada ho to nahi lagta)

//--- v11.36: baaki sab pakki setting (input nahi) - sirf Strategy 1 ke liye zaroori
const bool            S6_LogOn               = true;
const int             S6_LogKeepDays         = 7;
const bool            S6_LiveOn              = true;
const string          S6_LiveKey             = "s6";
const int             S6_LivePushSec         = 5;
const double          S7_MaxSpreadUsd        = 0;
const double          S7_MinGapSpreadX       = 2.0;
const int             S7_MaxLevelsPerTick    = 10;
const string          S7_WaitPairs           = "BTC";
const double          S7_WaitVolX            = 2.0;
const bool            SmartClose_On          = true;
const int             FastCheckMs            = 250;
const bool            TradeLog_On            = true;
const double          FixedLot               = 0.01;
const double          MinLot                 = 0.01;
const double          MaxLot                 = 10.0;
const bool            UsePriceDistanceGap    = true;
const double          Grid_Gap_Usd           = 5.0;
const double          Grid_Gap_Price         = 5.0;
const double          Grid_Gap_Dollar        = 10.0;
const int             Grid_MaxAdds           = 6;
const bool            UseDailyLimits         = false;
const double          MaxDailyProfit         = 100.0;
const ENUM_OCO_MODE   OCO_Mode               = OCO_SAME_PAIR;
const string          FirebaseURL            = "https://forexdiagnosis-default-rtdb.asia-southeast1.firebasedatabase.app";
const string          AppSymbolSuffix        = "";
const int             AppPollSec             = 3;
const int             AppPendingExpiryMin    = 60;
const int             AppMaxOrderAgeMin      = 10;
const bool            AppAlignToBroker       = true;
const double          AppMaxShiftPct         = 0.5;
const bool            AppAcceptUntagged      = true;
const bool            AppBatchOCO            = true;
const bool            UseSpreadFilter        = true;
const int             MaxSpread_Points       = 300;
const double          MaxSpread_Usd          = 0.50;
const bool            ShowPanel              = true;
const int             Panel_X                = 10;
const int             Panel_Y                = 25;
const bool            EnableFKeys            = true;
const int             Panel_FontSize         = 10;
const double          Panel_Scale            = 0.0;

//+------------------------------------------------------------------+
//|  THEME                                                            |
//+------------------------------------------------------------------+
#define QT_AMBER   C'255,176,0'
#define QT_AMBERD  C'170,125,30'
#define QT_DOTS    C'82,66,26'
#define QT_BG      C'8,8,8'
#define QT_BORDER  C'70,64,40'
#define QT_SECT    C'34,27,7'
#define QT_WHITE   C'230,230,222'
#define QT_GREEN   C'80,220,100'
#define QT_RED     C'255,90,80'
#define QT_DARKBTN C'12,12,10'
#define QFONT      "Consolas"
#define PANEL_W    808
#define COL_W      260
#define MAX_GRID_ROWS 12

//+------------------------------------------------------------------+
//|  GLOBALS                                                           |
//+------------------------------------------------------------------+
double   g_DayStartBalance = 0;
double   g_DailyPL         = 0;
int      g_DailyTradeCount = 0;
bool     g_DailyLimitHit   = false;
string   g_FbAuth = "";       // v10.62: saaf kiya hua poora secret (input hisse / file)
string   g_FbAuthSrc = "";    // v10.62: kahan se aaya
datetime g_LastDayReset    = 0;
double   g_LotInput        = 0.01;
string   g_ActiveSymbol    = "";   // symbol manual trades go to; set from panel edit box
double   g_S               = 1.0;   // panel scale factor (screen DPI / 96)
double   g_DpiS            = 1.0;   // real screen DPI / 96 (used for text width estimate)
int      g_CW              = 400;   // column width in px (set in BuildPanel)
int      g_LabChars        = 16;    // chars used by "LABEL ......" part of a row
int      g_ValX            = 200;   // x offset of value inside a column
int      g_LastChartW      = 0;     // chart width the panel was built for

// ===== MARTINGALE GRID state (per symbol, dynamic) =====
#define MAX_GRID_SYMS 30
string   g_GSym[MAX_GRID_SYMS];
int      g_GDir[MAX_GRID_SYMS];    // 1 = buy grid, -1 = sell grid
int      g_GAdds[MAX_GRID_SYMS];   // martingale adds done so far (0 = only original trade)
double   g_GLot[MAX_GRID_SYMS];    // lot used for every trade in this grid
double   g_GEntry[MAX_GRID_SYMS];  // ORIGINAL entry price of the grid (level 0) — used for price-distance gap
int      g_GCount = 0;

// ===== APP BRIDGE state (v5.4) =====
datetime g_AppLastPoll  = 0;
datetime g_AppLastOk    = 0;
string   g_AppStatus    = "OFF";
bool     g_AppUrlWarned = false;
bool     g_AppHttpOk1 = false;                               // v11.06 (v11.00 fix wapas): HTTP 200 sirf ek baar
bool     g_AppAuthWarned = false;
string   g_AppDone[300];             // keys already handled this session (no double orders)
int      g_AppDoneN     = 0;
// v5.9: abhi ke Firebase poll me kaun sa key kis batch ka hai (EA restart ke baad bhi sahi — Firebase se aata hai)
string   g_PollKey[];
string   g_PollBatch[];
int      g_PollN        = 0;

// session log (last 5 closed deals)
string g_LogTime[5];
string g_LogText[5];
double g_LogPL[5];
int    g_LogN = 0;

const string BT_BUY  = "PFX_BUY";
const string BT_SELL = "PFX_SELL";
const string BT_LDN  = "PFX_LDN";
const string BT_LUP  = "PFX_LUP";
const string BT_CALL = "PFX_CALL";
const string BT_F6   = "PFX_F6";
const string BT_F7   = "PFX_F7";
const string BT_F8   = "PFX_F8";
const string ED_SYM   = "PFX_SYM_EDIT";
const string BT_SYMSET= "PFX_SYM_SET";

//+------------------------------------------------------------------+
//|  INIT / DEINIT                                                    |
//+------------------------------------------------------------------+
int OnInit()
{
   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(10);
   trade.SetTypeFillingBySymbol(_Symbol);

   g_DayStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   g_LastDayReset    = TimeCurrent();
   g_LotInput        = FixedLot;
   g_ActiveSymbol    = _Symbol;
   g_DailyLimitHit   = false;
   g_DailyTradeCount = 0;
   g_DailyPL         = 0;
   g_GCount = 0;
   g_LogN   = 0;

   int dpi = (int)TerminalInfoInteger(TERMINAL_SCREEN_DPI);
   if(dpi<=0) dpi=96;
   g_DpiS = dpi/96.0;
   g_S = (Panel_Scale>0.0) ? Panel_Scale : (dpi/96.0);
   g_S = MathMax(0.75, MathMin(3.0, g_S));
   Print("PERSONAL FX: screen DPI ",dpi," -> panel scale ",DoubleToString(g_S,2),
         (Panel_Scale>0.0 ? " (manual)" : " (auto)"));

   FbAuthLoad();                                                 // v10.62
   S1CsvPush();                                                  // v11.37: poora cycle record app (S1 LIVE) ko
   EventSetMillisecondTimer(MathMax(100, MathMin(1000, FastCheckMs)));   // v11.31: tez jaanch (pehle EventSetTimer(1))
   if(ShowPanel) BuildPanel();

   if((ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
      Alert("PERSONAL FX v11.38: Strategy 1 ke liye HEDGING account chahiye - ye account netting hai!");
   Print("PERSONAL FX v11.38 Loaded | STRATEGY 1 (hedge balance grid: pehla trade aap, lock $"+DoubleToString(S7_LockGapUsd,2)+", grid $"+DoubleToString(S7_GridGapUsd,2)+", lot "+DoubleToString(S7_GridLot,2)
         +", kul +$"+DoubleToString(S7_LockUsd,2)+" lock / trail $"+DoubleToString(S7_TrailUsd,2)+(S7_TPCapOn ? " / +$"+DoubleToString(S7_TPUsd,2)+" sab band" : " / CAP OFF")
         +", aapaat "+(S7_EmergencyUsd > 0 ? "-$"+DoubleToString(S7_EmergencyUsd,2) : "band")+")",
         " | App bridge: ", (UseAppBridge && FirebaseURL!="") ? "ON" : "OFF",
         " | FirebaseAuth: ", FbAuthInfo());
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   ObjectsDeleteAll(0, "PFX_");
   ObjectDelete(0, "PFXS6NOW");                                  // v11.10 SARAL label
}

ulong g_SlowAt = 0;                                             // v11.31: app / Firebase / panel ka 1-sec kaam
void OnTimer()
{
   ManageMartingaleGrids();     // v8.9: trade niyam SABSE PEHLE (app / Firebase ke kaam baad me) | v11.31: har FastCheckMs
   ulong nowMs = GetTickCount64();
   if(g_SlowAt != 0 && nowMs - g_SlowAt < 950) return;           // v11.31: baaki kaam pehle jaise har 1 sec
   g_SlowAt = nowMs;
   ManageAppBatchOCO();         // v5.9: app batch ka ek order bhara -> usi pair ke baaki app pending cancel
   ManageOCOPending();          // every second -> catches fills on ALL pairs, not just chart pair
   PollAppOrders();             // v5.4: SamuSignal orders from Firebase
   CheckAppPendingExpiry();     // v5.4: app pendings not filled in 60 min -> delete
   ManageMartingaleGrids();     // v5.4: grid TP/adds for ALL pairs even if chart pair is quiet (v8.9: dobara - poll ke baad taaza)
   TradeLogTick();              // v11.29: haath / app trade ka record (sirf likhna)
   if(ShowPanel) UpdatePanel();
   S6LvFlush();                 // v8.9: S6 LIVE app ka data - sabse aakhir, ek request
}

//+------------------------------------------------------------------+
//|  MAIN TICK                                                        |
//+------------------------------------------------------------------+
void OnTick()
{
   CheckDailyReset();

   ManageAppBatchOCO();         // v5.9
   ManageOCOPending();
   ManageMartingaleGrids();
   TradeLogTick();              // v11.29

   if(ShowPanel) UpdatePanel();
}

//+------------------------------------------------------------------+
//|  SESSION LOG — capture closed deals                                |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
{
   S6LgTrans(trans);            // v10.94: har trade / pending Firebase log me
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD) return;
   ManageAppBatchOCO();         // v5.9: app batch — pehle ye (status CANCELLED likhta hai)
   ManageOCOPending();          // a pending may have just filled -> remove leftovers instantly
   if(!HistoryDealSelect(trans.deal)) return;

   long entry = HistoryDealGetInteger(trans.deal, DEAL_ENTRY);
   if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY) return;

   long mg = HistoryDealGetInteger(trans.deal, DEAL_MAGIC);
   if(mg != MagicNumber && !(ManageManualTrades && mg==0)) return;

   double pl = HistoryDealGetDouble(trans.deal, DEAL_PROFIT)
             + HistoryDealGetDouble(trans.deal, DEAL_SWAP)
             + HistoryDealGetDouble(trans.deal, DEAL_COMMISSION);
   datetime dt = (datetime)HistoryDealGetInteger(trans.deal, DEAL_TIME);

   for(int i=4;i>0;i--)
   { g_LogTime[i]=g_LogTime[i-1]; g_LogText[i]=g_LogText[i-1]; g_LogPL[i]=g_LogPL[i-1]; }
   g_LogTime[0] = StringSubstr(TimeToString(dt, TIME_SECONDS), 11, 8);
   g_LogText[0] = "CLOSE";
   g_LogPL[0]   = pl;
   if(g_LogN < 5) g_LogN++;
}

//+------------------------------------------------------------------+
//|  WHICH POSITIONS BELONG TO US                                     |
//|  EA magic  OR  (manual / mobile-app trades with magic 0)          |
//+------------------------------------------------------------------+
bool IsAllowedSymbol(string sym)
{
   if(AllowedSymbolsCSV=="") return true;   // whitelist off -> everything allowed
   string list = AllowedSymbolsCSV;
   StringToUpper(list);
   string symU = sym;
   StringToUpper(symU);
   string parts[];
   int n = StringSplit(list, ',', parts);
   for(int i=0;i<n;i++)
   {
      string p = parts[i];
      StringTrimLeft(p); StringTrimRight(p);
      if(p=="") continue;
      if(symU==p) return true;
   }
   return false;
}

// v6.9: app Pair tab ka leg? (comment "PFXP...") -> grid niyam se bahar
string PosComment()                    // broker ne position ka comment hata diya ho to kholne wale order ka
{
   string c = posInfo.Comment();
   if(c!="") return c;
   if(HistoryOrderSelect((ulong)posInfo.Identifier())) return HistoryOrderGetString((ulong)posInfo.Identifier(), ORDER_COMMENT);
   return "";
}
bool IsPairPos()
{
   return (posInfo.Magic()==MagicNumber && StringFind(PosComment(),"PFXP")==0);
}

// v7.6: app Candle page ka trade? (comment "PFXN<tf><key>") -> Strategy 5, grid / S1-S4 se bahar
bool IsCandlePos()
{
   return (posInfo.Magic()==MagicNumber && StringFind(PosComment(),"PFXN")==0);
}

// v11.33: app Order Flow page ka trade? (comment "PFXO<key>") -> Strategy 9, grid / S1-S8 se bahar
bool IsFlowPos()
{
   return (posInfo.Magic()==MagicNumber && StringFind(PosComment(),"PFXO")==0);
}

bool IsOurPos()
{
   long m = posInfo.Magic();
   if(!IsAllowedSymbol(posInfo.Symbol())) return false;   // not on the whitelist -> leave it alone
   if(IsPairPos()) return false;                          // v6.9: pair leg - ManagePairTrades sambhalta hai
   if(IsCandlePos()) return false;                        // v7.6: candle trade - ManageCandleTrades sambhalta hai
   if(IsFlowPos()) return false;                          // v11.33: order flow trade - ManageFlowTrades sambhalta hai
   if(m==MagicNumber) return true;
   if(ManageManualTrades && m==0) return true;
   return false;
}

// Re-syncs grid state from real open positions (works for trades placed
// from mobile/terminal and survives EA restarts).
void SyncGridState(string sym, int gi, int cnt)
{
   datetime firstT=0; double lot=0; int dir=0; double entryPx=0;
   for(int i=0;i<PositionsTotal();i++)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(!IsOurPos()) continue;
      if(posInfo.Symbol()!=sym) continue;
      if(firstT==0 || posInfo.Time()<firstT)
      {
         firstT  = posInfo.Time();
         lot     = posInfo.Volume();
         dir     = (posInfo.PositionType()==POSITION_TYPE_BUY) ? 1 : -1;
         entryPx = posInfo.PriceOpen();
      }
   }
   if(dir==0) return;
   if(cnt==1 || g_GLot[gi]<=0 || g_GDir[gi]==0)
   { g_GDir[gi]=dir; g_GLot[gi]=lot; g_GEntry[gi]=entryPx; }
   g_GAdds[gi] = MathMax(0, cnt-1);
}

//+------------------------------------------------------------------+
//|  GRID STATE HELPERS                                               |
//+------------------------------------------------------------------+
int GridIndex(string sym, bool createIfMissing)
{
   for(int i=0; i<g_GCount; i++) if(g_GSym[i]==sym) return i;
   if(createIfMissing && g_GCount<MAX_GRID_SYMS)
   {
      g_GSym[g_GCount]  = sym;
      g_GDir[g_GCount]  = 0;
      g_GAdds[g_GCount] = 0;
      g_GLot[g_GCount]  = 0;
      g_GEntry[g_GCount]= 0;
      return g_GCount++;
   }
   return -1;
}


double GetSymbolFloatingPL(string sym)
{
   double t=0;
   for(int i=0; i<PositionsTotal(); i++)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(!IsOurPos()) continue;
      if(posInfo.Symbol()!=sym) continue;
      t += posInfo.Profit()+posInfo.Swap();
   }
   return t;
}

int GetSymbolPositionCount(string sym)
{
   int c=0;
   for(int i=0; i<PositionsTotal(); i++)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(!IsOurPos()) continue;
      if(posInfo.Symbol()!=sym) continue;
      c++;
   }
   return c;
}


//+------------------------------------------------------------------+
//|  OPEN NEXT GRID ADD (same direction, same lot as the grid start)  |
//+------------------------------------------------------------------+
// v6.3: spread $ me (0.01 lot pe) — har pair pe ek jaisa (BTC ke 1800 points bhi sirf ~$0.18)
bool SpreadTooHigh(string sym, string &txt)
{
   if(!UseSpreadFilter) return false;
   double ask = SymbolInfoDouble(sym, SYMBOL_ASK), bid = SymbolInfoDouble(sym, SYMBOL_BID);
   if(MaxSpread_Usd > 0)
   {
      double k = ProfitPerPriceUnitPerLot(sym);
      if(k > 0 && ask > bid)
      {
         double usd = (ask - bid) * k * 0.01;
         txt = "$"+DoubleToString(usd,2)+" / 0.01 lot";
         return usd > MaxSpread_Usd;
      }
   }
   long sp = SymbolInfoInteger(sym, SYMBOL_SPREAD);
   txt = IntegerToString(sp)+" pts";
   return sp > MaxSpread_Points;
}
datetime g_SpreadWarnAt = 0;


double ProfitPerPriceUnitPerLot(string sym)
{
   double pt    = SymbolInfoDouble(sym, SYMBOL_POINT);
   double price = SymbolInfoDouble(sym, SYMBOL_BID);
   if(pt<=0 || price<=0) return 0;
   double delta = pt*100.0;
   double p=0;
   if(OrderCalcProfit(ORDER_TYPE_BUY, sym, 1.0, price, price+delta, p) && p>0)
      return p/delta;
   double tv = SymbolInfoDouble(sym, SYMBOL_TRADE_TICK_VALUE);
   double ts = SymbolInfoDouble(sym, SYMBOL_TRADE_TICK_SIZE);
   if(ts>0 && tv>0) return tv/ts;
   return 0;
}

// v5.8: one grid step as a PRICE distance for this pair
//   Grid_Gap_Usd > 0 : the move that loses Grid_Gap_Usd on 0.01 lot (gold $5 -> 5.00, GBPUSD -> 0.0050)
//   Grid_Gap_Usd = 0 : old raw-price Grid_Gap_Price
double GridGapDistance(string sym)
{
   if(Grid_Gap_Usd > 0)
   {
      double k = ProfitPerPriceUnitPerLot(sym);          // $ per 1.0 price per 1.00 lot
      if(k > 0) return Grid_Gap_Usd / (k*0.01);
   }
   return Grid_Gap_Price;
}


//+------------------------------------------------------------------+
//|  v7.5 STRATEGY 4 - Strategy 3 jaisa scalp + RECOVERY               |
//|  Baaki ghata (aaj, server din): har loss jodo, uske baad ki har    |
//|  jeet ghatao (0 se neeche nahi). > 0 = recovery chalu.             |
//|  Recovery me "abhi yogya" trade (umar <= S4_FastMin, 15m ADX >=    |
//|  S4_AdxMin): broker TP $0.50 par; +$0.25 chhoote hi SL +$0.10,     |
//|  +$0.30 par SL +$0.20. Yogya nahi -> aam $0.25 TP. Jis trade ka SL |
//|  profit me hai = "badhaya hua" (restart ke baad bhi pehchan).      |
//+------------------------------------------------------------------+
double   g_S4Debt = 0;
datetime g_S4DebtAt = 0;
string   g_S4AdxSym[]; int g_S4AdxH[];


string S6Gv(string what, string sym) { return "PFX6"+what+"_"+IntegerToString(MagicNumber)+"_"+sym; }

double S6GvGet(string name) { return GlobalVariableCheck(name) ? GlobalVariableGet(name) : 0; }

ulong g_S6ActAt = 0;                                            // v8.9: aakhri trade action (ms)
void S6Push(string m)
{
   Print(m);
   if(UsePushNotify) SendNotification(m);
   g_S6ActAt = GetTickCount64();                                 // v8.9: abhi trade hua - app ka data thoda ruke
   if(StringFind(m,"nahi laga")>=0 || StringFind(m,"nahi khula")>=0) S6LvErr(m);   // v9.0: margin / max trades
   S6LvEvent(m);                                                 // v8.7: app ke events me bhi (v8.9: queue)
   S6LgAdd("E", "", m, "");                                      // v10.94: log me bhi
}

//+------------------------------------------------------------------+
//|  v8.7 S6 LIVE APP - Firebase /personalfx/s6live/<key>/...         |
//+------------------------------------------------------------------+
string   g_LvSym[30]; ulong g_LvMain[30]; long g_LvStart[30]; double g_LvMinTot[30];
double   g_LvTgP[30], g_LvTgS[30], g_LvTgU[30], g_LvTgPk[30], g_LvTgN[30]; int g_LvTgTr[30]; datetime g_LvTgAt[30];   // v10.92: target bhaav app ko
int      g_LvHedges[30]; string g_LvWhy[30]; datetime g_LvWhyAt[30]; ulong g_LvPushAt[30];
datetime g_S6PrevWarn = 0;                                      // v11.08: "pichhli plus me nahi" print har 60 sec
double   g_LvMinNet[30], g_LvWorstPx[30]; datetime g_LvWorstAt[30]; int g_LvMaxPos[30];   // v10.99 (v11.07 wapas): cycle MAX DD sandesh
int      g_LvDir[30]; double g_LvLot[30], g_LvOpen[30]; int g_LvN = 0; ulong g_LvHbAt = 0; ulong g_LvLogAt[30];

bool S6LiveBase()                                                // v9.0: app tak bhejna mumkin (Strategy kuch bhi)
{
   return (S6_LiveOn && UseAppBridge && FirebaseURL!="" && S6_LiveKey!="" && !MQLInfoInteger(MQL_TESTER));
}
bool S6LiveOK()
{
   return false;                                                  // v11.36: S6 nahi
}
// v9.0: aakhri 20 galti + aakhri 30 HAAL (sirf yaad - hb ke saath app ko)
string g_ErrM[20]; long g_ErrT[20]; int g_ErrN = 0, g_ErrPos = 0;
string g_HaalJ[30]; int g_HaalN = 0, g_HaalPos = 0;
void S6LvErr(string m)
{
   g_ErrM[g_ErrPos] = m; g_ErrT[g_ErrPos] = (long)TimeGMT()*1000;
   g_ErrPos = (g_ErrPos+1) % 20; if(g_ErrN < 20) g_ErrN++;
}

string S6LvKey(string k)                                         // Firebase key me . $ # [ ] / nahi chalte
{
   string bad = ".$#[]/ "; for(int i=0; i<StringLen(bad); i++) StringReplace(k, StringSubstr(bad,i,1), "_");
   return k;
}
string S6LvUrl(string path) { return AppUrl("s6live/"+S6LvKey(S6_LiveKey)+"/"+path); }
string S1Login() { return IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)); }
string S1A(string p) { return "a/"+S1Login()+"/"+p; }            // v11.38: har khate ka alag data
string S6N(double v, int dg) { return DoubleToString(v, dg); }
int S6LvIdx(string sym, bool create)
{
   for(int i=0; i<g_LvN; i++) if(g_LvSym[i]==sym) return i;
   if(!create || g_LvN>=30) return -1;
   g_LvSym[g_LvN]=sym; g_LvMain[g_LvN]=0; g_LvStart[g_LvN]=0; g_LvMinTot[g_LvN]=0; g_LvHedges[g_LvN]=0;
   g_LvWhy[g_LvN]=""; g_LvWhyAt[g_LvN]=0; g_LvPushAt[g_LvN]=0; g_LvLogAt[g_LvN]=0; g_LvDir[g_LvN]=0; g_LvLot[g_LvN]=0; g_LvOpen[g_LvN]=0;
   return g_LvN++;
}
void S6LvWhy(string sym, string why)                             // EA ne cycle kis niyam se band kiya
{
   int i = S6LvIdx(sym, true); if(i<0) return;
   g_LvWhy[i] = why; g_LvWhyAt[i] = TimeCurrent();
}
// v8.9: koi bhi Firebase likhna yahan sirf QUEUE me - asli bhejna S6LvFlush (OnTimer ke aakhir) se
string g_QPath[40], g_QBody[40]; int g_QN = 0;
string g_EvQ = ""; int g_EvN = 0, g_EvSeq = 0; ulong g_EvAt = 0;
void S6LvPut(string path, string body)
{
   if(!S6LiveBase()) return;
   for(int q=0; q<g_QN; q++) if(g_QPath[q]==path){ g_QBody[q] = body; return; }   // wahi path - naya data
   if(g_QN >= 40){ for(int q=1; q<g_QN; q++){ g_QPath[q-1]=g_QPath[q]; g_QBody[q-1]=g_QBody[q]; } g_QN--; }
   g_QPath[g_QN] = path; g_QBody[g_QN] = body; g_QN++;
}
void S6LvEvent(string m)
{
   if(!S6LiveOK()) return;
   long ms = (long)TimeGMT()*1000;
   string k = "e"+IntegerToString(ms)+"_"+IntegerToString(g_EvSeq++ % 1000);
   if(g_EvN >= 60) { g_EvQ = ""; g_EvN = 0; }                   // bahut jama - purane chhodo
   g_EvQ += (g_EvN++ ? "," : "") + "\""+k+"\":{\"t\":"+IntegerToString(ms)+",\"m\":\""+AppJsonSafe(m)+"\"}";
}
// ---------- v10.94 S6 LOG: Firebase log/<IST din>/ (app 📜 LOG tab) ----------
ulong g_LgHaalAt[30];                                         // v10.94: har pair ka HAAL log samay
string g_LgQ = ""; int g_LgN = 0, g_LgSeq = 0, g_LgDelK = 10; ulong g_LgAt = 0; string g_LgDelDay = "";
string S6LgDay(long gmtSec)
{
   MqlDateTime d; TimeToStruct((datetime)(gmtSec + 19800), d);   // IST din (GMT + 5:30)
   return StringFormat("%04d%02d%02d", d.year, d.mon, d.day);
}
void S6LgAdd(string kind, string sym, string m, string extra)
{
   if(!S6_LogOn || !S6LiveBase()) return;
   long sec = (long)TimeGMT(), ms = sec*1000 + (long)(GetTickCount64() % 1000);
   string k = S6LgDay(sec)+"/l"+IntegerToString(ms)+"_"+IntegerToString(g_LgSeq++ % 1000);
   if(g_LgN >= 200) { g_LgQ = ""; g_LgN = 0; }                   // bahut jama (net band?) - purane chhodo
   g_LgQ += (g_LgN++ ? "," : "") + "\""+k+"\":{\"t\":"+IntegerToString(ms)+",\"k\":\""+kind+"\",\"s\":\""+AppJsonSafe(sym)+"\",\"m\":\""+AppJsonSafe(m)+"\""+extra+"}";
}
void S6Log(string sym, string m) { Print(m); S6LgAdd("L", sym, m, ""); }
string S6LgOType(long t)
{
   switch((int)t)
   {
      case ORDER_TYPE_BUY_LIMIT:  return "BUY LIMIT";
      case ORDER_TYPE_SELL_LIMIT: return "SELL LIMIT";
      case ORDER_TYPE_BUY_STOP:   return "BUY STOP";
      case ORDER_TYPE_SELL_STOP:  return "SELL STOP";
      case ORDER_TYPE_BUY_STOP_LIMIT:  return "BUY STOP LIMIT";
      case ORDER_TYPE_SELL_STOP_LIMIT: return "SELL STOP LIMIT";
   }
   return "ORDER";
}
// har trade khula / band + har pending laga / bhara / hata (apna magic ya haath ka)
void S6LgTrans(const MqlTradeTransaction &tr)
{
   if(!S6_LogOn || !S6LiveBase()) return;
   if(tr.type == TRADE_TRANSACTION_ORDER_ADD || tr.type == TRADE_TRANSACTION_ORDER_DELETE)
   {
      if(tr.order_type == ORDER_TYPE_BUY || tr.order_type == ORDER_TYPE_SELL || tr.order_type == ORDER_TYPE_CLOSE_BY) return;   // market = deal me aata hai
      long mg = -1; string cm = ""; double vol = tr.volume, px = tr.price;
      if(tr.type == TRADE_TRANSACTION_ORDER_ADD && OrderSelect(tr.order))
      { mg = OrderGetInteger(ORDER_MAGIC); cm = OrderGetString(ORDER_COMMENT); vol = OrderGetDouble(ORDER_VOLUME_INITIAL); px = OrderGetDouble(ORDER_PRICE_OPEN); }
      else if(HistoryOrderSelect(tr.order))
      { mg = HistoryOrderGetInteger(tr.order, ORDER_MAGIC); cm = HistoryOrderGetString(tr.order, ORDER_COMMENT); vol = HistoryOrderGetDouble(tr.order, ORDER_VOLUME_INITIAL); px = HistoryOrderGetDouble(tr.order, ORDER_PRICE_OPEN); }
      if(mg != -1 && mg != MagicNumber && mg != 0) return;
      int dg = (int)SymbolInfoInteger(tr.symbol, SYMBOL_DIGITS);
      string st = (tr.type == TRADE_TRANSACTION_ORDER_ADD) ? "PENDING LAGA"
                : tr.order_state == ORDER_STATE_FILLED ? "PENDING BHARA"
                : tr.order_state == ORDER_STATE_EXPIRED ? "PENDING EXPIRE" : "PENDING HATA";
      string m = st+" "+S6LgOType(tr.order_type)+" "+DoubleToString(vol,2)+" "+tr.symbol+" @ "+DoubleToString(px,dg)
               +" #"+IntegerToString((long)tr.order)+(cm!="" ? " ["+cm+"]" : "")+(mg==0 ? " (haath)" : "");
      S6LgAdd("O", tr.symbol, m, ",\"p\":"+DoubleToString(px,dg)+",\"v\":"+DoubleToString(vol,2)+",\"c\":\""+AppJsonSafe(cm)+"\"");
      return;
   }
   if(tr.type != TRADE_TRANSACTION_DEAL_ADD || !HistoryDealSelect(tr.deal)) return;
   long mg = HistoryDealGetInteger(tr.deal, DEAL_MAGIC);
   if(mg != MagicNumber && mg != 0) return;
   long ty = HistoryDealGetInteger(tr.deal, DEAL_TYPE);
   if(ty != DEAL_TYPE_BUY && ty != DEAL_TYPE_SELL) return;
   long en = HistoryDealGetInteger(tr.deal, DEAL_ENTRY), rs = HistoryDealGetInteger(tr.deal, DEAL_REASON);
   string sym = HistoryDealGetString(tr.deal, DEAL_SYMBOL), cm = HistoryDealGetString(tr.deal, DEAL_COMMENT);
   int dg = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);
   double px = HistoryDealGetDouble(tr.deal, DEAL_PRICE), vol = HistoryDealGetDouble(tr.deal, DEAL_VOLUME);
   double pl = HistoryDealGetDouble(tr.deal, DEAL_PROFIT)+HistoryDealGetDouble(tr.deal, DEAL_SWAP)+HistoryDealGetDouble(tr.deal, DEAL_COMMISSION);
   long pos = HistoryDealGetInteger(tr.deal, DEAL_POSITION_ID);
   bool isIn = (en == DEAL_ENTRY_IN);
   string why = rs==DEAL_REASON_TP ? "TP" : rs==DEAL_REASON_SL ? "S/L" : rs==DEAL_REASON_SO ? "STOP OUT" : rs==DEAL_REASON_EXPERT ? "EA"
              : (rs==DEAL_REASON_CLIENT || rs==DEAL_REASON_MOBILE || rs==DEAL_REASON_WEB) ? "haath" : "";
   // band deal ki disha ulti hoti hai (BUY band = SELL deal) - trade ki disha dikhao
   string side = isIn ? (ty==DEAL_TYPE_BUY ? "BUY" : "SELL") : (ty==DEAL_TYPE_BUY ? "SELL" : "BUY");
   string m = (isIn ? "KHULA " : "BAND ")+side+" "+DoubleToString(vol,2)+" "+sym+" @ "+DoubleToString(px,dg)+" #"+IntegerToString(pos)
            +(isIn ? "" : " $"+DoubleToString(pl,2))+(cm!="" ? " ["+cm+"]" : "")+(why!="" ? " ("+why+")" : "");
   S6LgAdd("D", sym, m, ",\"p\":"+DoubleToString(px,dg)+",\"v\":"+DoubleToString(vol,2)+",\"pl\":"+DoubleToString(isIn ? 0 : pl,2)
          +",\"io\":\""+(isIn?"in":"out")+"\",\"d\":\""+side+"\",\"pos\":"+IntegerToString(pos)+",\"c\":\""+AppJsonSafe(cm)+"\"");
}

// OnTimer ke aakhir: ek baar me sirf EK request, aur trade action ke 1.5 sec baad hi
void S6LvFlush()
{
   if(!S6LiveBase()) return;
   ulong now = GetTickCount64();
   if(g_S6ActAt != 0 && now - g_S6ActAt < 1500) return;
   string resp; int code;
   if(g_EvN > 0 && (g_EvN >= 10 || g_EvAt == 0 || now - g_EvAt >= 10000))
   {
      g_EvAt = now;
      AppHttp("POST", S6LvUrl("events"), "{"+g_EvQ+"}", "X-HTTP-Method-Override: PATCH\r\n", resp, code);
      g_EvQ = ""; g_EvN = 0;
      return;
   }
   if(g_LgN > 0 && (g_LgN >= 20 || g_LgAt == 0 || now - g_LgAt >= 10000))   // v10.94: log
   {
      g_LgAt = now;
      AppHttp("POST", S6LvUrl(S1A("log")), "{"+g_LgQ+"}", "X-HTTP-Method-Override: PATCH\r\n", resp, code);
      if(code == 200) { g_LgQ = ""; g_LgN = 0; }                 // fail -> agli baar phir (200 tak jama)
      return;
   }
   if(S6_LogOn && S6_LogKeepDays > 0)                              // v10.94: purane din mitao (shuru me 10 din peeche tak, phir roz ek)
   {
      long nowS = (long)TimeGMT();
      if(g_LgDelK >= 0)
      {
         string dK = S6LgDay(nowS - (long)(S6_LogKeepDays + g_LgDelK)*86400); g_LgDelK--;
         AppHttp("POST", S6LvUrl(S1A("log/"+dK)), "null", "X-HTTP-Method-Override: PUT\r\n", resp, code);
         return;
      }
      string d0 = S6LgDay(nowS - (long)S6_LogKeepDays*86400);
      if(d0 != g_LgDelDay)
      {
         g_LgDelDay = d0;
         AppHttp("POST", S6LvUrl(S1A("log/"+d0)), "null", "X-HTTP-Method-Override: PUT\r\n", resp, code);
         return;
      }
   }
   if(g_QN > 0)
   {
      string p = g_QPath[0], b = g_QBody[0];
      for(int q=1; q<g_QN; q++){ g_QPath[q-1]=g_QPath[q]; g_QBody[q-1]=g_QBody[q]; }
      g_QN--;
      AppHttp("POST", S6LvUrl(p), b, "X-HTTP-Method-Override: PUT\r\n", resp, code);
   }
}


// har 30 sec: EA chalu hai + balance / equity
void S6LvHeartbeat()
{
   if(!S6LiveBase()) return;
   ulong now = GetTickCount64();
   if(g_LvHbAt!=0 && now - g_LvHbAt < 15000) return;
   g_LvHbAt = now;
   string er = "";
   for(int e=0; e<g_ErrN; e++){ int ix = (g_ErrPos - 1 - e + 20) % 20; er += (e>0?",":"")+"{\"t\":"+IntegerToString(g_ErrT[ix])+",\"m\":\""+AppJsonSafe(g_ErrM[ix])+"\"}"; }
   string hl = "";
   for(int e=0; e<g_HaalN; e++){ int ix = (g_HaalPos - 1 - e + 30) % 30; hl += (e>0?",":"")+g_HaalJ[ix]; }
   string body = "{\"at\":"+IntegerToString((long)TimeGMT()*1000)+",\"v\":\"11.38\",\"strat\":"+"1"
               +",\"ta\":"+(TerminalInfoInteger(TERMINAL_TRADE_ALLOWED)?"true":"false")+",\"ea\":"+(MQLInfoInteger(MQL_TRADE_ALLOWED)?"true":"false")
               +",\"conn\":"+(TerminalInfoInteger(TERMINAL_CONNECTED)?"true":"false")+",\"ping\":"+IntegerToString((int)(TerminalInfoInteger(TERMINAL_PING_LAST)/1000))
               +",\"ml\":"+S6N(AccountInfoDouble(ACCOUNT_MARGIN_LEVEL),1)+",\"fm\":"+S6N(AccountInfoDouble(ACCOUNT_MARGIN_FREE),2)
               +",\"liveOn\":"+(S6_LiveOn?"true":"false")+",\"push\":"+IntegerToString(S6_LivePushSec)+",\"manual\":"+(ManageManualTrades?"true":"false")
               +",\"errs\":["+er+"],\"haal\":["+hl+"]"
               +",\"bal\":"+S6N(AccountInfoDouble(ACCOUNT_BALANCE),2)
               +",\"eq\":"+S6N(AccountInfoDouble(ACCOUNT_EQUITY),2)+",\"cur\":\""+AccountInfoString(ACCOUNT_CURRENCY)+"\",\"demo\":"
               +((AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_REAL)?"false":"true")
               +",\"cfg\":{\"s\":1,\"lg\":"+S6N(S7_LockGapUsd,2)+",\"gg\":"+S6N(S7_GridGapUsd,2)+",\"gl\":"+S6N(S7_GridLot,2)+",\"lk\":"+S6N(S7_LockUsd,2)
               +",\"cap\":"+(S7_TPCapOn?"1":"0")+",\"tp\":"+S6N(S7_TPUsd,2)+",\"tr\":"+S6N(S7_TrailUsd,2)+",\"em\":"+S6N(S7_EmergencyUsd,2)+",\"ml\":"+S6N(S7_MaxTotalLot,2)
               +",\"wait\":"+(S7_WaitOn?"1":"0")+",\"cc\":"+(S7_CountClosed?"1":"0")+",\"log\":"+(S7_CycleLog?"1":"0")+",\"mot\":"+IntegerToString(MaxOpenTrades)+"}"
               +",\"login\":\""+S1Login()+"\",\"srv\":\""+AppJsonSafe(AccountInfoString(ACCOUNT_SERVER))+"\"}";   // v11.38: khata
   S6LvPut(S1A("hb"), body);                                     // v11.38: is khate ka
   S6LvPut("hb", body);                                          // purani jagah (dusre app ke liye)
   S6LvPut("acc/"+S1Login(), "{\"login\":\""+S1Login()+"\",\"srv\":\""+AppJsonSafe(AccountInfoString(ACCOUNT_SERVER))+"\",\"demo\":"
               +((AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_REAL)?"false":"true")+",\"cur\":\""+AccountInfoString(ACCOUNT_CURRENCY)+"\""
               +",\"bal\":"+S6N(AccountInfoDouble(ACCOUNT_BALANCE),2)+",\"eq\":"+S6N(AccountInfoDouble(ACCOUNT_EQUITY),2)
               +",\"v\":\"11.38\",\"at\":"+IntegerToString((long)TimeGMT()*1000)+"}");
}


// har pass: jiska main ab khula nahi -> cycle band likho
void S6LvCheck()
{
   S6LvHeartbeat();                                              // v11.36: sirf heartbeat (app me dikhe)
}


// broker TP: open se itne $ (swap milake) par; zaroorat ho tabhi badlo
datetime g_S6TpWarn = 0, g_S6WarnMax = 0, g_S6WarnMg = 0, g_S6SlWarn = 0, g_S6PdWarn = 0;


// v8.3: bina main ke (ya Strategy 6 band) bache S6 pending hatao - har second
void S6CleanPendings()
{
   for(int i=OrdersTotal()-1; i>=0; i--)
   {
      ulong ot = OrderGetTicket(i);
      if(ot==0) continue;
      if(OrderGetInteger(ORDER_MAGIC)!=MagicNumber) continue;
      string cmC = OrderGetString(ORDER_COMMENT);
      if(StringFind(cmC,"PFX6H")!=0 && StringFind(cmC,"PFX6U")!=0) continue;   // v10.9
      string sym = OrderGetString(ORDER_SYMBOL);
      bool hasMain = false;                                       // v11.36: S6 nahi - bacha S6 pending hatao
      if(!hasMain && OrderSelect(ot))
         if(trade.OrderDelete(ot)) S6Log(sym, "PERSONAL FX S6: bina main ka pending hataya "+sym+" #"+IntegerToString((long)ot));
   }
}


//+------------------------------------------------------------------+
//| v11.05 USER "NAYA PLAN" Final (10.96 se): main 100 -> lock 97,    |
//| dono taraf har $1 seedhi (96, 95.. / 104, 105..), har taraf max 6, |
//| nayi seedhi sirf jab us taraf ki sab khuli seedhi munafe me,      |
//| seedhi +$1 ke baad trail ($0.5 peeche, kam se kam +$0.5) + jod,   |
//| GULLAK (ghate wali seedhi pakke se band), cycle net +$1 se trail  |
//| ($0.3 peeche, kam se kam +$0.7), net -$40 / khule -$60 SL.        |
//| Comment: lock "PFX6HNK", seedhi "PFX6HNM<n>" (main ki disha) /    |
//| "PFX6HNL<n>" (lock ki disha). Sab "PFX6H" -> pakka me gine jaate. |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|  v11.31 SMART CLOSE - cycle ke saare trade ek jhatke me band      |
//|  (user 27 Dec: BTC S7 TRAIL peak +0.46 / lock +0.36, band -0.71)  |
//|  1) BUY aur SELL lot ka farak EK ulte trade ("PFXCX") se barabar  |
//|     -> usi pal kul ruk jaata hai, bhaav hile to bhi farak nahi.   |
//|  2) BUY-SELL jodi CloseBy (broker spread nahi leta, fisalan nahi).|
//|  3) CloseBy na ho to bache trade ek saath (async), bhaari taraf   |
//|     pehle; phir jo bache unhe seedha band.                        |
//+------------------------------------------------------------------+
int PfxOurList(string sym, ulong &tk[], int &dr[], double &vl[])
{
   int n = 0; ArrayResize(tk, 0); ArrayResize(dr, 0); ArrayResize(vl, 0);
   for(int i=0; i<PositionsTotal(); i++)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Symbol()!=sym || !IsOurPos()) continue;
      ArrayResize(tk, n+1); ArrayResize(dr, n+1); ArrayResize(vl, n+1);
      tk[n] = posInfo.Ticket(); dr[n] = (posInfo.PositionType()==POSITION_TYPE_BUY) ? 1 : -1; vl[n] = posInfo.Volume(); n++;
   }
   return n;
}
bool PfxCloseByOK(string sym)
{
   if((ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING) return false;
   return ((SymbolInfoInteger(sym, SYMBOL_ORDER_MODE) & SYMBOL_ORDER_CLOSEBY) != 0);
}
int PfxSmartClose(string sym)                                     // band na hue trade ginti lautata
{
   ulong tk[]; int dr[]; double vl[];
   int n = PfxOurList(sym, tk, dr, vl);
   if(n == 0) return 0;
   trade.SetTypeFillingBySymbol(sym);
   if(!SmartClose_On || n == 1)                                  // purana tareeka
   {
      int left0 = 0;
      for(int i=n-1; i>=0; i--) if(!trade.PositionClose(tk[i])) left0++;
      return left0;
   }
   ulong t0 = GetTickCount64();
   double lB = 0, lS = 0;
   for(int i=0; i<n; i++){ if(dr[i]==1) lB += vl[i]; else lS += vl[i]; }
   lB = NormalizeDouble(lB, 2); lS = NormalizeDouble(lS, 2);
   double ex = NormalizeDouble(lB - lS, 2);
   bool cb = PfxCloseByOK(sym) && lB > 0 && lS > 0;
   string how = "";
   if(cb && MathAbs(ex) > 1e-9)                                   // (1) farak ka ulta trade = poora lock
   {
      double hl = MathAbs(ex);
      double vmin = SymbolInfoDouble(sym, SYMBOL_VOLUME_MIN), vstep = SymbolInfoDouble(sym, SYMBOL_VOLUME_STEP), vmax = SymbolInfoDouble(sym, SYMBOL_VOLUME_MAX);
      bool exact = (vstep > 0 && MathAbs(MathRound(hl/vstep)*vstep - hl) < 1e-7 && hl >= vmin - 1e-9 && (vmax <= 0 || hl <= vmax + 1e-9));
      bool ok = false;
      if(exact)
      {
         ok = (ex > 0) ? trade.Sell(hl, sym, 0, 0, 0, "PFXCX") : trade.Buy(hl, sym, 0, 0, 0, "PFXCX");
         ok = ok && (trade.ResultRetcode()==TRADE_RETCODE_DONE || trade.ResultRetcode()==TRADE_RETCODE_PLACED);
      }
      if(ok)
      {
         ulong ht = trade.ResultOrder();
         while(ht > 0 && !PositionSelectByTicket(ht) && GetTickCount64() - t0 < 2000) Sleep(20);
         how = "LOCK "+(ex > 0 ? "SELL " : "BUY ")+DoubleToString(hl,2)+" @ "+DoubleToString(trade.ResultPrice(), (int)SymbolInfoInteger(sym, SYMBOL_DIGITS))+" + CloseBy";
      }
      else
      {
         cb = false;
         Print("PERSONAL FX SMART CLOSE: ", sym, " lock trade nahi khula [", (int)trade.ResultRetcode(), "] ", trade.ResultRetcodeDescription(), " - seedha band");
      }
   }
   else if(cb) how = "CloseBy (pehle se barabar)";
   if(cb)                                                         // (2) BUY-SELL jodi CloseBy
   {
      int fails = 0;
      for(int it=0; it<100; it++)
      {
         n = PfxOurList(sym, tk, dr, vl);
         int bi = -1, si = -1;
         for(int i=0; i<n; i++){ if(dr[i]==1 && bi < 0) bi = i; if(dr[i]==-1 && si < 0) si = i; }
         if(bi < 0 || si < 0) break;
         if(!trade.PositionCloseBy(tk[bi], tk[si]))
         {
            fails++;
            Print("PERSONAL FX SMART CLOSE: ", sym, " CloseBy nahi hua [", (int)trade.ResultRetcode(), "] ", trade.ResultRetcodeDescription());
            if(fails >= 3) break;
            Sleep(100);
         }
      }
   }
   n = PfxOurList(sym, tk, dr, vl);                               // (3) jo bache: ek saath, bhaari taraf pehle
   if(n > 0)
   {
      double b2 = 0, s2 = 0;
      for(int i=0; i<n; i++){ if(dr[i]==1) b2 += vl[i]; else s2 += vl[i]; }
      int first = (b2 > s2 + 1e-9) ? 1 : ((s2 > b2 + 1e-9) ? -1 : 0);
      trade.SetAsyncMode(true);
      for(int pass=0; pass<2; pass++)
         for(int i=0; i<n; i++) if((pass==0) == (dr[i]==first)) trade.PositionClose(tk[i]);
      trade.SetAsyncMode(false);
      while(GetTickCount64() - t0 < 4000){ if(PfxOurList(sym, tk, dr, vl) == 0) break; Sleep(50); }
      n = PfxOurList(sym, tk, dr, vl);
      for(int i=0; i<n; i++) trade.PositionClose(tk[i]);
      n = PfxOurList(sym, tk, dr, vl);
      how += (how != "" ? " + " : "")+"seedha band";
   }
   Print("PERSONAL FX SMART CLOSE: ", sym, " | ", how, " | ", IntegerToString((int)(GetTickCount64() - t0)), " ms | bache ", n);
   return n;
}


//+------------------------------------------------------------------+
//| v11.10 USER "SARAL PLAN" (14 Dec 2026)                            |
//| Main haath se (signal, aapka SL $3). Akela main +$1 par trail     |
//| (+$0.50 pakka, peak se $0.50 peeche band). -$3 par lock. Lock /   |
//| main ki disha me har $3: nayi seedhi tab jab us taraf ki sabse    |
//| aage wali trade +$3 me ho + M5 filter (ADX >= 20, ulta strong     |
//| trend nahi). Seedhi +$1 -> +$0.50 lock -> trail (akeli / jod).    |
//| Seedhi -$0.50 -> ulti trade se thami (DD na badhe), gullak ya     |
//| cycle ke saath band. Cycle net (pakka + khule) +$1 -> sab band.   |
//| Cycle me ek baar: lock +$1 par book, bhaav lock ke bhaav par      |
//| wapas -> naya lock. Comment thami: "PFX6HNF<seedhi ticket>".      |
//+------------------------------------------------------------------+
string g_SrlSym[]; int g_SrlAdx[], g_SrlEf[], g_SrlEs[]; int g_SrlN = 0;
datetime g_SrlWarn = 0;


void S6SrlNow(string sym, string txt, color c)                     // chart par "abhi sab band = $X"
{
   if(sym != _Symbol) return;
   string n = "PFXS6NOW";
   if(ObjectFind(0,n) < 0)
   {
      ObjectCreate(0, n, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, n, OBJPROP_CORNER, CORNER_LEFT_LOWER);
      ObjectSetInteger(0, n, OBJPROP_ANCHOR, ANCHOR_LEFT_LOWER);
      ObjectSetInteger(0, n, OBJPROP_XDISTANCE, 12);
      ObjectSetInteger(0, n, OBJPROP_YDISTANCE, 30);
      ObjectSetInteger(0, n, OBJPROP_FONTSIZE, 12);
      ObjectSetString (0, n, OBJPROP_FONT, "Arial Bold");
      ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, n, OBJPROP_HIDDEN, true);
   }
   ObjectSetString (0, n, OBJPROP_TEXT, txt);
   ObjectSetInteger(0, n, OBJPROP_COLOR, c);
}


//+------------------------------------------------------------------+
//| v11.12 USER "MANUAL PLAN" (15 Dec 2026)                           |
//| Pehla trade aap haath se (BUY 100): EA TP $1 lagata hai, SL nahi. |
//| -$3 (97) par SL ki jagah ulti LOCK (SELL 97, "PFX6HMK") -> DD     |
//| ~-$3.25 par ruka. Aage ke sab trade aap haath se (koi bhi disha): |
//| EA har ek par TP $1 + SL $3. Kul (pakka + khule) 0 se upar -> sab |
//| band. Lock ke baad koi trade $3 SL par kata -> sab band.          |
//| Koi seedhi / filter / trail nahi. Aapaat: net -$10 -> sab band.   |
//+------------------------------------------------------------------+
datetime g_MnlHaal = 0;
string   g_MnlPSym[]; double g_MnlPNet[], g_MnlPReal[], g_MnlPOpen[]; bool g_MnlPLock[]; int g_MnlPTP[]; datetime g_MnlPAt[]; int g_MnlPN = 0;   // v11.21 panel: cycle ka haal
string   g_MnlPSt[];                                                                                                                                   // v11.22: AUTO UNLOCK haalat
void S6MnlPanelSet(string sym, double net, double real, double open, bool lk, int ntp, string st)
{
   int k = -1; for(int i=0; i<g_MnlPN; i++) if(g_MnlPSym[i]==sym){ k = i; break; }
   if(k < 0){ k = g_MnlPN++; ArrayResize(g_MnlPSym,g_MnlPN); ArrayResize(g_MnlPNet,g_MnlPN); ArrayResize(g_MnlPReal,g_MnlPN); ArrayResize(g_MnlPOpen,g_MnlPN);
              ArrayResize(g_MnlPLock,g_MnlPN); ArrayResize(g_MnlPTP,g_MnlPN); ArrayResize(g_MnlPAt,g_MnlPN); ArrayResize(g_MnlPSt,g_MnlPN); g_MnlPSym[k] = sym; }
   g_MnlPNet[k] = net; g_MnlPReal[k] = real; g_MnlPOpen[k] = open; g_MnlPLock[k] = lk; g_MnlPTP[k] = ntp; g_MnlPAt[k] = TimeCurrent(); g_MnlPSt[k] = st;
}


// v11.13 USER: haath ke trade par profit trail - v11.24: +$0.70 par +$0.50 pakka, har +$0.20 par lock +$0.20 aage, +$2 par band (input se)
// v11.17: broker SL har tick dobara koshish (sirf kadam badalne par nahi), stops + freeze level dono, na lage to Experts me wajah
datetime g_MnlTrWarn = 0;


string   g_AuSym[]; datetime g_AuBar[]; int g_AuN = 0; datetime g_AuWarn = 0;


// ===================== v11.23 S6 RE-LOCK (user: "loss me cut nahi karna") =====================
// Pehle unlock ke baad (GV MRS) ye chakkar chalta hai:
//   UNLOCKED : ek pair bacha (MUK), SL nahi. Kul (pakka + khule) <= unlock wala kul (MRL) - S6_RL_BufferUsd -> ulta 0.01 ("PFX6HRL") = RE-LOCK (MRK).
//   RE-LOCKED: do pair (MUK + MRK). Re-lock wali M1 candle ke baad har band M1 close: 16x15m high ke upar -> SELL band / low ke neeche -> BUY band, doosra bacha -> UNLOCKED.
//   Kul >= S6_RL_TargetUsd -> sab band. Aur koi ghate wala band nahi (S6_RL_EmergencyUsd > 0 ho tabhi).
datetime g_RlModAt = 0, g_RlWarn = 0;


//+------------------------------------------------------------------+
//|  v7.6 STRATEGY 5 - CANDLE (app Candle page, comment "PFXN<tf><key>")|
//|  TP +$S5_TP / SL -$S5_SL (0.01 lot pe) broker pe + software backup. |
//|  Candle band (S5_MaxCandles) -> jo bhi P/L, band. Nateeja app ko.   |
//+------------------------------------------------------------------+
ulong    g_S5WhyPid[]; string g_S5Why[];
datetime g_S5LastMod = 0;


//+------------------------------------------------------------------+
//|  v11.33 STRATEGY 9 - ORDER FLOW (user 29 Dec 2026)                |
//|  SL: app ki doori se order ke saath hi broker par. Nafa           |
//|  S9_LockAtUsd -> SL +S9_LockUsd, phir har S9_StepUsd par utna     |
//|  aage (sirf nafe ki taraf). Candle band tak lock nahi -> band.    |
//|  Lock GV "PFX9L_<position id>" me yaad: broker SL na lage to bhi  |
//|  EA khud us nafe par band karta hai (restart ke baad bhi).        |
//+------------------------------------------------------------------+
datetime g_S9FailAt = 0;


//+------------------------------------------------------------------+
//|  v11.27 STRATEGY 7 - HEDGE BALANCE GRID (user 25 Dec 2026)        |
//|  Pehla trade AAP (BUY ya SELL, haath / app / F6-F7). Uske baad EA:|
//|  - ulti taraf S7_LockGapUsd ($3 / 0.01 lot) par LOCK, phir har    |
//|    S7_GridGapUsd ($1) par usi taraf trade                         |
//|  - bhaav palta: sabse door wale BUY / SELL se $1 aage pehla trade |
//|    dono taraf barabar (lot = doosri taraf - is taraf), phir 0.01  |
//|  - beech me koi trade nahi, har level cycle me ek baar            |
//|  - SAB trade (aapke + EA ke) ka kul floating +$0.25 -> lock,      |
//|    trail $0.10 (sirf girte kul par), +$0.50 -> SAB BAND. SL nahi. |
//|  SAMU-BACKTEST-LAB research/both-side-grid roop 'D' ka niyam.     |
//|  EA trade comment: "PFX7B <level>" / "PFX7S <level>".             |
//+------------------------------------------------------------------+
string S7Gv(string what, string sym) { return "PFX7"+what+"_"+IntegerToString(MagicNumber)+"_"+sym; }

void S7Clear(string sym)
{
   string k[] = {"A","H","L","D","P","R","S","M","B","C","W","F","X","Z","Y","K","J","G","N","O","Q"};   // v11.35: K lock samay, J lock ke baad sabse neeche, G max lot, N max trade, O band ki wajah, Q haath ka band nafa   // v11.31: X = band ke pal ka kul | v11.34: Z = lock ka samay (recovery ruki), Y = recovery shuru
   for(int i=0; i<ArraySize(k); i++) GlobalVariableDel(S7Gv(k[i],sym));
}

// comment "PFX7B 2650.00" -> 2650.00 ; nahi to -1
double S7LvlFromCm(string cm)
{
   if(StringFind(cm,"PFX7")!=0) return -1;
   int sp = StringFind(cm," ");
   if(sp < 0) return -1;
   double v = StringToDouble(StringSubstr(cm, sp+1));
   return v > 0 ? v : -1;
}

int S7CloseAll(string sym)                                       // band na hue trade ginti lautata
{
   return PfxSmartClose(sym);                                    // v11.31: lock + CloseBy (SmartClose_On false = purana ek-ek)
}

// v11.35: deal is cycle ki S7 tokri ka hai? (order flow / candle / pair trade nahi)
// HistorySelect pehle ho chuka ho. Position ka khulne wala order cycle shuru (cs) ke baad ka ho.
bool S7DealInCycle(ulong d, string sym, datetime cs)
{
   if(HistoryDealGetString(d, DEAL_SYMBOL)!=sym) return false;
   long en = HistoryDealGetInteger(d, DEAL_ENTRY);
   if(en!=DEAL_ENTRY_OUT && en!=DEAL_ENTRY_OUT_BY && en!=DEAL_ENTRY_INOUT) return false;
   if((datetime)HistoryDealGetInteger(d, DEAL_TIME) < cs) return false;
   ulong pid = (ulong)HistoryDealGetInteger(d, DEAL_POSITION_ID);
   if(pid == 0) return false;
   long ot = HistoryOrderGetInteger(pid, ORDER_TIME_DONE);
   if(ot <= 0 || (datetime)ot < cs - 1) return false;            // cycle se pehle ka / list me nahi
   long om = HistoryOrderGetInteger(pid, ORDER_MAGIC);
   if(om!=MagicNumber && !(ManageManualTrades && om==0)) return false;
   string oc = HistoryOrderGetString(pid, ORDER_COMMENT);
   if(StringFind(oc,"PFXP")==0 || StringFind(oc,"PFXN")==0 || StringFind(oc,"PFXO")==0) return false;   // smart-close ka PFXCX gina jata (cycle ka asli hissa)
   return true;
}
double S7DealUsd(ulong d)
{
   return HistoryDealGetDouble(d, DEAL_PROFIT) + HistoryDealGetDouble(d, DEAL_SWAP) + HistoryDealGetDouble(d, DEAL_COMMISSION) + HistoryDealGetDouble(d, DEAL_FEE);
}
// v11.35: cycle ke beech band hue (haath / phone / app) trade ka kul nafa / nuksaan
double S7Realized(string sym, datetime cs)
{
   if(cs <= 0 || !HistorySelect(cs - 5, TimeCurrent() + 3600)) return 0;
   double r = 0;
   for(int i=0; i<HistoryDealsTotal(); i++)
   {
      ulong d = HistoryDealGetTicket(i);
      if(d == 0 || !S7DealInCycle(d, sym, cs)) continue;
      r += S7DealUsd(d);
   }
   return r;
}
string   g_S7rSym[];
int      g_S7rN[];
double   g_S7rV[];
double   g_S7rOld[];
datetime g_S7rAt[];
datetime g_S7rCs[];
datetime g_S7rHold[];
int S7rIdx(string sym)
{
   int n = ArraySize(g_S7rSym);
   for(int i=0; i<n; i++) if(g_S7rSym[i]==sym) return i;
   ArrayResize(g_S7rSym, n+1); ArrayResize(g_S7rN, n+1); ArrayResize(g_S7rV, n+1); ArrayResize(g_S7rOld, n+1);
   ArrayResize(g_S7rAt, n+1); ArrayResize(g_S7rCs, n+1); ArrayResize(g_S7rHold, n+1);
   g_S7rSym[n] = sym; g_S7rN[n] = -1; g_S7rV[n] = 0; g_S7rOld[n] = 0; g_S7rAt[n] = 0; g_S7rCs[n] = 0; g_S7rHold[n] = 0;
   return n;
}
// n = abhi khule tokri trade. hold = true -> koi trade abhi band hua par History me nahi dikha: band karne ka niyam is tick ruke
double S7RealizedGet(string sym, datetime cs, int n, bool &hold)
{
   hold = false;
   int k = S7rIdx(sym);
   bool fresh = (g_S7rCs[k] != cs || g_S7rN[k] < 0);
   bool dropped = (!fresh && n < g_S7rN[k]);
   if(dropped && g_S7rHold[k] == 0){ g_S7rHold[k] = TimeCurrent() + 5; g_S7rOld[k] = g_S7rV[k]; }
   if(fresh || g_S7rHold[k] > 0 || TimeCurrent() - g_S7rAt[k] >= 2)
   {
      g_S7rV[k] = S7Realized(sym, cs); g_S7rAt[k] = TimeCurrent(); g_S7rCs[k] = cs;
      GlobalVariableSet(S7Gv("Q",sym), g_S7rV[k]);
   }
   if(g_S7rHold[k] > 0)
   {
      if(MathAbs(g_S7rV[k] - g_S7rOld[k]) > 1e-9 || TimeCurrent() >= g_S7rHold[k]) g_S7rHold[k] = 0;   // History me aa gaya / 5 sec
      else hold = true;
   }
   g_S7rN[k] = n;
   return g_S7rV[k];
}
string S7Why(int c) { return c==1 ? "TP" : c==2 ? "TRAIL" : c==3 ? "AAPAAT" : c==4 ? "BAHAR SE BAND" : "?"; }
string S7CycFile() { return "PFX_S7Cycles_"+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+".csv"; }
void S7CycWrite(string line)
{
   int h = FileOpen(S7CycFile(), FILE_READ|FILE_WRITE|FILE_TXT|FILE_ANSI|FILE_COMMON|FILE_SHARE_READ);
   if(h == INVALID_HANDLE){ Print("PERSONAL FX S1: cycle record file nahi khuli ", S7CycFile(), " err ", GetLastError()); return; }
   if(FileSize(h) == 0) FileWriteString(h, "band_ist,pair,shuru_ist,pehla,lock_ist,lock_se_band_min,max_trade,max_lot,max_dd_lock_ke_baad,sabse_neeche_kul,haath_band_usd,ea_kul,history_usd,kaise_band,deal\r\n");
   FileSeek(h, 0, SEEK_END);
   FileWriteString(h, line+"\r\n");
   FileClose(h);
}
// v11.31: cycle poora band hone par phone par asli nateeja (MT5 History) - EA ke kul ke saath
// v11.35: + lock ke baad sabse neeche kul (max DD), max lot, haath ka band nafa; har cycle CSV record
void S7Report(string sym)
{
   string gX = S7Gv("X",sym);
   if(!GlobalVariableCheck(gX)) return;
   double dec = GlobalVariableGet(gX);
   GlobalVariableDel(gX);
   datetime cs = (datetime)S6GvGet(S7Gv("S",sym));
   if(cs <= 0 || !HistorySelect(cs - 5, TimeCurrent() + 3600)) return;
   double r = 0; int nd = 0;
   for(int i=0; i<HistoryDealsTotal(); i++)
   {
      ulong d = HistoryDealGetTicket(i);
      if(d == 0 || !S7DealInCycle(d, sym, cs)) continue;
      r += S7DealUsd(d);
      nd++;
   }
   bool lk = GlobalVariableCheck(S7Gv("K",sym));
   datetime kt = (datetime)S6GvGet(S7Gv("K",sym));
   double dd = lk ? S6GvGet(S7Gv("J",sym)) : 0, mn = S6GvGet(S7Gv("M",sym)), ml = S6GvGet(S7Gv("G",sym)), hq = S6GvGet(S7Gv("Q",sym));
   int    mt = (int)S6GvGet(S7Gv("N",sym)), wc = (int)S6GvGet(S7Gv("O",sym)), fd = (int)S6GvGet(S7Gv("D",sym));
   string m = "PERSONAL FX S1 NATEEJA "+sym+": EA ne kul $"+DoubleToString(dec,2)+" par band kiya, MT5 History me asli $"+DoubleToString(r,2)+" (farak $"+DoubleToString(r - dec,2)+", "+IntegerToString(nd)+" deal)"
            + (lk ? " | LOCK ke baad sabse neeche $"+DoubleToString(dd,2)+" (max DD), max lot "+DoubleToString(ml,2) : " | LOCK nahi laga")
            + (MathAbs(hq) > 0.004 ? " | haath se band $"+DoubleToString(hq,2) : "") + " | "+S7Why(wc);
   S6Push(m); S6Log(sym, m);
   if(S7_CycleLog && !MQLInfoInteger(MQL_TESTER))
   {
      datetime now = TimeCurrent();
      string ln = TlIst(now)+","+sym+","+TlIst(cs)+","+(fd==1 ? "BUY" : fd==-1 ? "SELL" : "")
                + ","+(lk ? TlIst(kt) : "")+","+(lk ? IntegerToString((long)(now - kt)/60) : "")
                + ","+IntegerToString(mt)+","+DoubleToString(ml,2)+","+(lk ? DoubleToString(dd,2) : "")+","+DoubleToString(mn,2)
                + ","+DoubleToString(hq,2)+","+DoubleToString(dec,2)+","+DoubleToString(r,2)+","+S7Why(wc)+","+IntegerToString(nd);
      S7CycWrite(ln);
      S1CycPut(sym, cs, ln);                                     // v11.37: app ko cycle + har trade
   }
}

bool S7Open(string sym, int dir, double lot, double lvl, int dg)
{
   string gvF = S7Gv("F",sym);
   if(TimeCurrent() - (datetime)S6GvGet(gvF) < 10) return false;      // pichhla order fail - 10 sec ruko
   if(PositionsTotal() >= MaxOpenTrades)
   {
      if(TimeCurrent()-g_S6WarnMax >= 300){ g_S6WarnMax = TimeCurrent(); S6Push("PERSONAL FX S1: MaxOpenTrades ("+IntegerToString(MaxOpenTrades)+") poora - "+sym+" naya trade nahi khula"); }
      return false;
   }
   lot = NormalizeLot(sym, lot + 1e-7);
   string cm = (dir==1 ? "PFX7B " : "PFX7S ")+DoubleToString(lvl, dg);
   trade.SetTypeFillingBySymbol(sym);
   bool ok = (dir==1) ? trade.Buy(lot, sym, 0, 0, 0, cm) : trade.Sell(lot, sym, 0, 0, 0, cm);
   if(!ok || (trade.ResultRetcode()!=TRADE_RETCODE_DONE && trade.ResultRetcode()!=TRADE_RETCODE_PLACED))
   {
      GlobalVariableSet(gvF, (double)TimeCurrent());
      S6LvErr("S1 trade nahi khula "+sym+" ["+IntegerToString((int)trade.ResultRetcode())+"] "+trade.ResultRetcodeDescription());
      Print("PERSONAL FX S1: ", (dir==1?"BUY ":"SELL "), DoubleToString(lot,2), " ", sym, " nahi khula [", (int)trade.ResultRetcode(), "] ", trade.ResultRetcodeDescription());
      return false;
   }
   Print("PERSONAL FX S1: ", (dir==1?"BUY ":"SELL "), DoubleToString(lot,2), " ", sym, " level ", DoubleToString(lvl,dg), " @ ", DoubleToString(trade.ResultPrice(),dg));
   return true;
}

// v11.28: khali pair (koi trade nahi) ke S7 nishaan + S6 adhura-band nishaan har second mitao.
// ManageMartingaleGrids sirf trade wale pair jaanchta hai, isliye S7Manage ka "n == 0" kabhi nahi chalta tha.
datetime g_S7SweepAt = 0;
void S7Sweep()
{
   if(TimeCurrent() == g_S7SweepAt) return;                       // ek second me ek baar
   g_S7SweepAt = TimeCurrent();
   string tag = "_"+IntegerToString(MagicNumber)+"_";
   string syms[]; int ns = 0;
   for(int i=GlobalVariablesTotal()-1; i>=0; i--)
   {
      string nm = GlobalVariableName(i);
      bool s7 = (StringFind(nm,"PFX7")==0), s6c = (StringFind(nm,"PFX6C"+tag)==0);
      if(!s7 && !s6c) continue;
      int p = StringFind(nm, tag);
      if(p < 0 || (s7 && p != 5)) continue;                       // PFX7<x>_<magic>_<sym> (x = ek akshar)
      string sym = StringSubstr(nm, p + StringLen(tag));
      if(sym == "") continue;
      bool have = false;
      for(int k=0; k<ns; k++) if(syms[k]==sym){ have = true; break; }
      if(!have){ ArrayResize(syms, ns+1); syms[ns++] = sym; }
   }
   for(int k=0; k<ns; k++)
   {
      if(GetSymbolPositionCount(syms[k]) > 0) continue;
      bool had = GlobalVariableCheck(S7Gv("A",syms[k])) || GlobalVariableCheck(S7Gv("C",syms[k])) || GlobalVariableCheck(S6Gv("C",syms[k]));
      // v11.35: cycle ka nateeja / record reh gaya ho to pehle wo
      {
         if(!GlobalVariableCheck(S7Gv("X",syms[k])) && GlobalVariableCheck(S7Gv("A",syms[k])) && !GlobalVariableCheck(S7Gv("C",syms[k])))
         {                                                         // aapne poori cycle khud band ki (EA ne nahi)
            GlobalVariableSet(S7Gv("X",syms[k]), S6GvGet(S7Gv("B",syms[k])));
            GlobalVariableSet(S7Gv("O",syms[k]), 4);
         }
         if(GlobalVariableCheck(S7Gv("X",syms[k]))) S7Report(syms[k]);
      }
      S7Clear(syms[k]);
      GlobalVariableDel(S6Gv("C",syms[k]));
      if(had)
      {
         Print("PERSONAL FX S1: ", syms[k], " par koi trade nahi - purane cycle ke nishaan mitaye (agla trade naya cycle)");
         S6SrlNow(syms[k], "S1 HEDGE BALANCE "+syms[k]+": koi trade nahi - aapke pehle trade (BUY / SELL) ka intezaar", clrSilver);
      }
   }
}

//+------------------------------------------------------------------+
//|  v11.34 S7 RECOVERY START (sirf S7_WaitPairs, abhi BTC)           |
//|  Lab: research/s7-recovery-start, niyam "T2 + VOL", mode "fresh"  |
//+------------------------------------------------------------------+
bool S7WaitPair(string sym)
{
   if(!S7_WaitOn) return false;
   string u = sym; StringToUpper(u);
   string p[]; int n = StringSplit(S7_WaitPairs, ',', p);
   for(int i=0; i<n; i++)
   {
      StringTrimLeft(p[i]); StringTrimRight(p[i]); StringToUpper(p[i]);
      if(p[i] != "" && StringFind(u, p[i]) == 0) return true;
   }
   return false;
}

// samay T tak BAND hui candles ka EMA (0 = data kam)
double S7Ema(string sym, ENUM_TIMEFRAMES tf, int len, datetime T)
{
   MqlRates r[]; ArraySetAsSeries(r, false);
   int n = CopyRates(sym, tf, 0, 420, r), c = 0;
   int sec = PeriodSeconds(tf);
   double a = 2.0/(len + 1), e = 0;
   for(int i=0; i<n; i++)
   {
      if(r[i].time + sec > T) break;
      e = (c==0) ? r[i].close : e + a*(r[i].close - e);
      c++;
   }
   return (c >= 3*len) ? e : 0;
}

string   g_S7wSym[20]; datetime g_S7wBar[20]; int g_S7wSig[20], g_S7wTr[20], g_S7wN = 0; double g_S7wVr[20];

// aakhri BAND 5m candle: 1 = upar shuru, -1 = neeche shuru, 0 = abhi nahi, 2 = data nahi aaya. bt = us candle ka samay, tr = trend, vr = volume guna
int S7StartSig(string sym, datetime &bt, int &tr, double &vr)
{
   MqlRates m[]; ArraySetAsSeries(m, false);
   int n = CopyRates(sym, PERIOD_M5, 0, 60, m);
   bt = 0; tr = 0; vr = 0;
   if(n < 52) return 2;
   int j = n - 2;                                               // aakhri band candle (n-1 = chalu)
   bt = m[j].time;
   int k = -1;
   for(int i=0; i<g_S7wN; i++) if(g_S7wSym[i]==sym){ k = i; break; }
   if(k >= 0 && g_S7wBar[k]==bt){ tr = g_S7wTr[k]; vr = g_S7wVr[k]; return g_S7wSig[k]; }
   datetime T = bt + 300;
   double f15 = S7Ema(sym, PERIOD_M15, 20, T), s15 = S7Ema(sym, PERIOD_M15, 50, T);
   double f60 = S7Ema(sym, PERIOD_H1,  20, T), s60 = S7Ema(sym, PERIOD_H1,  50, T);
   if(f15 <= 0 || s15 <= 0 || f60 <= 0 || s60 <= 0) return 2;    // history aa rahi hai - agli baar
   double cl = m[j].close;
   if(f15 > s15 && f60 > s60 && cl > f15) tr = 1;
   else if(f15 < s15 && f60 < s60 && cl < f15) tr = -1;
   double sm = 0;
   for(int i=j-48; i<j; i++) sm += (double)m[i].tick_volume;
   vr = (sm > 0) ? (double)m[j].tick_volume/(sm/48.0) : 0;
   double rg = m[j].high - m[j].low, bd = cl - m[j].open;
   int vd = (vr >= S7_WaitVolX && rg > 0 && MathAbs(bd) >= 0.6*rg) ? (bd > 0 ? 1 : -1) : 0;
   int sg = (tr != 0 && tr==vd) ? tr : 0;
   if(k < 0 && g_S7wN < 20){ k = g_S7wN++; g_S7wSym[k] = sym; }
   if(k >= 0){ g_S7wBar[k] = bt; g_S7wSig[k] = sg; g_S7wTr[k] = tr; g_S7wVr[k] = vr; }
   return sg;
}

void S7WaitStart(string sym, double bid, double &hiL, double &loL)   // level = purana sabse door wala ya abhi ka bhaav (jo zyada door)
{
   hiL = MathMax(hiL, bid); loL = MathMin(loL, bid);
   GlobalVariableSet(S7Gv("H",sym), hiL); GlobalVariableSet(S7Gv("L",sym), loL);
   GlobalVariableSet(S7Gv("Y",sym), 1); GlobalVariableDel(S7Gv("Z",sym));
}

void S7WaitBegin(string sym, datetime at)
{
   GlobalVariableSet(S7Gv("Z",sym), (double)at);
   S6Push("PERSONAL FX S1: "+sym+" LOCK laga - recovery ruki hai. 15m + 1h trend aur 5m volume ("+DoubleToString(S7_WaitVolX,1)+"x) ek taraf hote hi shuru hogi.");
}

// true = recovery abhi ruki rahe (naya trade nahi). tx = dashboard ki line
bool S7Wait(string sym, int nB, int nS, datetime lastT, double bid, int dg, double &hiL, double &loL, string &tx)
{
   string gZ = S7Gv("Z",sym), gY = S7Gv("Y",sym);
   if(!S7WaitPair(sym))
   {
      if(GlobalVariableCheck(gZ)) S7WaitStart(sym, bid, hiL, loL);   // niyam beech me band kiya - abhi ke bhaav se shuru
      return false;
   }
   if(nB==0 || nS==0 || GlobalVariableCheck(gY)) return false;       // LOCK abhi nahi laga / recovery shuru ho chuki
   if(!GlobalVariableCheck(gZ))
   {
      if(nB + nS > 2){ GlobalVariableSet(gY, 1); return false; }     // purane version se chal rahi recovery - mat roko
      S7WaitBegin(sym, lastT);
   }
   datetime lockT = (datetime)GlobalVariableGet(gZ), bt; int tr; double vr;
   int sg = S7StartSig(sym, bt, tr, vr);
   if((sg==1 || sg==-1) && bt + 300 > lockT)
   {
      S7WaitStart(sym, bid, hiL, loL);
      S6Push("PERSONAL FX S1: "+sym+" RECOVERY SHURU @ "+DoubleToString(bid,dg)+" - trend "+(sg==1 ? "UPAR" : "NEECHE")+", volume "+DoubleToString(vr,1)+"x. Agla BUY / SELL yahan se $"+DoubleToString(S7_GridGapUsd,2)+" par.");
      return false;
   }
   int mn = (int)((TimeCurrent() - lockT)/60); if(mn < 0) mn = 0;
   tx = "RECOVERY RUKI "+IntegerToString(mn/60)+"h "+IntegerToString(mn%60)+"m | "
      + (sg==2 ? "candle data aa raha hai" : "trend "+(tr==1 ? "UPAR" : tr==-1 ? "NEECHE" : "SAAF NAHI")+" | vol "+DoubleToString(vr,1)+"x / "+DoubleToString(S7_WaitVolX,1)+"x");
   return true;
}

void S7Manage(string sym)
{
   int    nB = 0, nS = 0, nX = 0; double lB = 0, lS = 0, bsk = 0;
   double hiB = -1e18, loS = 1e18;
   long   fMs = LONG_MAX; int fDir = 0; double fLvl = 0; datetime fT = 0, lT = 0;   // v11.34: lT = sabse naya trade
   double bid = SymbolInfoDouble(sym, SYMBOL_BID), ask = SymbolInfoDouble(sym, SYMBOL_ASK);
   int    dg  = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);
   double spr = (bid > 0 && ask > 0) ? ask - bid : 0;
   for(int i=0; i<PositionsTotal(); i++)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(!IsOurPos() || posInfo.Symbol()!=sym) continue;
      if(PosComment()=="PFXCX"){ nX++; continue; }               // v11.31: smart close ka lock trade - cycle ka hissa nahi
      bsk += posInfo.Profit() + posInfo.Swap();
      int    d  = (posInfo.PositionType()==POSITION_TYPE_BUY) ? 1 : -1;
      double lv = S7LvlFromCm(PosComment());
      if(lv <= 0) lv = (d==1) ? posInfo.PriceOpen() - spr : posInfo.PriceOpen();   // aapka trade: BUY ask par khulta, level = bid
      if(d==1){ nB++; lB += posInfo.Volume(); if(lv > hiB) hiB = lv; }
      else    { nS++; lS += posInfo.Volume(); if(lv < loS) loS = lv; }
      if(posInfo.TimeMsc() < fMs){ fMs = posInfo.TimeMsc(); fDir = d; fLvl = lv; fT = posInfo.Time(); }
      if(posInfo.Time() > lT) lT = posInfo.Time();
   }
   lB = NormalizeDouble(lB, 2); lS = NormalizeDouble(lS, 2);
   int n = nB + nS;
   string gA = S7Gv("A",sym), gH = S7Gv("H",sym), gL = S7Gv("L",sym), gD = S7Gv("D",sym), gP = S7Gv("P",sym), gR = S7Gv("R",sym);
   string gS = S7Gv("S",sym), gM = S7Gv("M",sym), gB = S7Gv("B",sym), gC = S7Gv("C",sym), gW = S7Gv("W",sym);

   // v11.28: band-nishaan ke BAAD khula trade = naya cycle (purana nishaan mitao, band mat karo)
   if(GlobalVariableCheck(gC) && n > 0 && fT >= (datetime)GlobalVariableGet(gC))
   {
      Print("PERSONAL FX S1: ", sym, " purana band-nishaan mila, par sabse purana trade uske baad khula - naya cycle maana");
      S7Clear(sym);
   }
   // band ho raha tha -> poora karo
   if(GlobalVariableCheck(gC))
   {
      if(n + nX > 0)
      {
         if(TimeCurrent() - (datetime)GlobalVariableGet(gC) > 600){ S6LvErr("S1 cycle band 10 min me poora nahi hua "+sym+" - haath se dekho"); GlobalVariableSet(gC, (double)TimeCurrent()); }
         if(S7CloseAll(sym) == 0) S7Report(sym);                // v11.31
         return;
      }
      S7Clear(sym);
      S6SrlNow(sym, "S1 HEDGE BALANCE "+sym+": cycle band - aapke agle trade (BUY / SELL) ka intezaar", clrSilver);
      return;
   }
   if(n == 0)
   {
      if(GlobalVariableCheck(gA)){ Print("PERSONAL FX S1: ", sym, " sab trade band (bahar se) - cycle khatam"); S7Clear(sym); }
      S6SrlNow(sym, "S1 HEDGE BALANCE "+sym+": koi trade nahi - aapke pehle trade (BUY / SELL) ka intezaar", clrSilver);
      return;
   }
   double kT = ProfitPerPriceUnitPerLot(sym);
   if(kT <= 0 || bid <= 0) return;
   double u     = 1.0/(kT*0.01);                                 // $1 (0.01 lot par) = itna bhaav (gold 1.00, US OIL 0.10)
   double gridP = MathMax(S7_GridGapUsd, 0.01) * u;
   double lockP = MathMax(S7_LockGapUsd, S7_GridGapUsd) * u;
   double eps   = SymbolInfoDouble(sym, SYMBOL_POINT) * 0.5;

   // naya cycle: pehla (sabse purana) trade aapka
   if(!GlobalVariableCheck(gA))
   {
      double hi, lo;
      if(fDir == 1){ hi = MathMax(hiB, fLvl); lo = (nS > 0) ? loS : fLvl - lockP + gridP; }
      else         { lo = MathMin(loS, fLvl); hi = (nB > 0) ? hiB : fLvl + lockP - gridP; }
      GlobalVariableSet(gA, fLvl); GlobalVariableSet(gD, fDir); GlobalVariableSet(gH, hi); GlobalVariableSet(gL, lo);
      GlobalVariableSet(gP, -1e9); GlobalVariableSet(gR, 0); GlobalVariableSet(gS, (double)fT); GlobalVariableSet(gM, 0); GlobalVariableSet(gB, bsk);
      S6Push("PERSONAL FX S1: naya cycle "+sym+" - aapka pehla "+(fDir==1 ? "BUY" : "SELL")+" @ "+DoubleToString(fLvl,dg)+" | LOCK "+(fDir==1 ? "SELL " : "BUY ")+DoubleToString(fDir==1 ? fLvl-lockP : fLvl+lockP, dg)
             +" | phir har $"+DoubleToString(S7_GridGapUsd,2)+" | kul +$"+DoubleToString(S7_LockUsd,2)+" lock, "+(S7_TPCapOn ? "+$"+DoubleToString(S7_TPUsd,2)+" sab band" : "upar seema nahi, peak - $"+DoubleToString(S7_TrailUsd,2)+" par band"));
   }
   // v11.35: cycle ke beech aapne jo trade band kiye unka nafa / nuksaan bhi kul me
   double rz = 0; bool rzHold = false;
   if(S7_CountClosed) rz = S7RealizedGet(sym, (datetime)S6GvGet(gS), n, rzHold);
   bsk += rz;
   double hiL  = GlobalVariableGet(gH), loL = GlobalVariableGet(gL);
   double peak = GlobalVariableGet(gP), prevB = S6GvGet(gB), cMin = S6GvGet(gM);
   bool   arm  = S6GvGet(gR) > 0.5;
   string gK = S7Gv("K",sym), gJ = S7Gv("J",sym), gG = S7Gv("G",sym), gN = S7Gv("N",sym);
   if(!rzHold)
   {
      if(bsk < cMin){ cMin = bsk; GlobalVariableSet(gM, cMin); }
      if(nB > 0 && nS > 0 && !GlobalVariableCheck(gK)){ GlobalVariableSet(gK, (double)(lT > 0 ? lT : TimeCurrent())); GlobalVariableSet(gJ, bsk); }   // v11.35: LOCK laga (lock trade ka samay)
      if(GlobalVariableCheck(gK) && bsk < S6GvGet(gJ)) GlobalVariableSet(gJ, bsk);
   }
   if(lB + lS > S6GvGet(gG) + 1e-9) GlobalVariableSet(gG, lB + lS);
   if(n > (int)S6GvGet(gN)) GlobalVariableSet(gN, n);

   // ---- band karne ke niyam ----
   string why = ""; int whyC = 0;
   if(rzHold) { }                                                // v11.35: trade abhi band hua, History me aane tak ruko
   else if(S7_EmergencyUsd > 0 && bsk <= -S7_EmergencyUsd) { why = "AAPAAT: kul $"+DoubleToString(bsk,2)+" (hadd -$"+DoubleToString(S7_EmergencyUsd,2)+")"; whyC = 3; }
   else if(S7_TPCapOn && bsk >= S7_TPUsd - 1e-9){ why = "TP: kul +$"+DoubleToString(bsk,2)+" (lakshya +$"+DoubleToString(S7_TPUsd,2)+")"; whyC = 1; }
   else
   {
      if(bsk > peak){ peak = bsk; GlobalVariableSet(gP, peak); }
      if(!arm && bsk >= S7_LockUsd - 1e-9){ arm = true; GlobalVariableSet(gR, 1); Print("PERSONAL FX S1: ", sym, " LOCK - kul $", DoubleToString(bsk,2), " >= +$", DoubleToString(S7_LockUsd,2), ", trailing chalu"); }
      if(arm)
      {
         double fl = MathMax(S7_LockUsd, peak - S7_TrailUsd);
         if(bsk <= fl + 1e-9 && bsk < prevB - 1e-9){ why = "TRAIL: kul $"+DoubleToString(bsk,2)+" (peak $"+DoubleToString(peak,2)+", lock $"+DoubleToString(fl,2)+")"; whyC = 2; }
      }
   }
   if(!rzHold) GlobalVariableSet(gB, bsk);
   if(why != "")
   {
      GlobalVariableSet(gC, (double)TimeCurrent());
      GlobalVariableSet(S7Gv("O",sym), whyC);                    // v11.35: band ki wajah (record ke liye)
      GlobalVariableSet(S7Gv("X",sym), bsk);                     // v11.31: band ke pal ka kul (nateeja sandesh ke liye)
      int left = S7CloseAll(sym);
      S6LvWhy(sym, "S1 "+why);
      S6Push("PERSONAL FX S1: "+why+" - "+sym+" ke "+IntegerToString(n)+" trade band"+(left > 0 ? " ("+IntegerToString(left)+" baaki, dobara)" : "")+". Naya cycle aapke agle trade se.");
      if(left == 0) S7Report(sym);                               // v11.31
      return;
   }

   // ---- naye trade ----
   string block = "", wtx = "";
   double sprUsd = spr / u;                                      // spread $ me (0.01 lot par)
   bool ruki = S7Wait(sym, nB, nS, lT, bid, dg, hiL, loL, wtx);  // v11.34: BTC - lock ke baad trend + volume ka intezaar
   if(ruki) block = wtx;
   else if(S7_MaxSpreadUsd > 0 && sprUsd > S7_MaxSpreadUsd + 1e-9) block = "SPREAD $"+DoubleToString(sprUsd,2)+" > $"+DoubleToString(S7_MaxSpreadUsd,2);
   else if(S7_MinGapSpreadX > 0 && gridP < S7_MinGapSpreadX * spr - eps) block = "GAP CHHOTA: grid "+DoubleToString(gridP,dg)+" < spread x"+DoubleToString(S7_MinGapSpreadX,1);
   else if(UseDailyLimits && g_DailyLimitHit) block = "DAILY LIMIT";
   bool cap = false;
   if(block == "")
   {
      int lim = MathMax(1, S7_MaxLevelsPerTick);
      for(int g=0; g<lim; g++)
      {
         double up = hiL + gridP, dn = loL - gridP;
         int dir = 0; double lvl = 0;
         if(bid >= up - eps){ dir = 1; lvl = up; }
         else if(bid <= dn + eps){ dir = -1; lvl = dn; }
         else break;
         double lot = (dir==1) ? MathMax(S7_GridLot, lS - lB) : MathMax(S7_GridLot, lB - lS);
         lot = NormalizeLot(sym, lot + 1e-7);
         if(S7_MaxTotalLot > 0 && lB + lS + lot > S7_MaxTotalLot + 1e-9)
         {
            cap = true;                                          // Lab jaisa: hadd par level aage, trade nahi
            Print("PERSONAL FX S1: MAX LOT hadd ", DoubleToString(S7_MaxTotalLot,2), " - ", (dir==1?"BUY ":"SELL "), DoubleToString(lot,2), " level ", DoubleToString(lvl,dg), " nahi khula");
         }
         else if(!S7Open(sym, dir, lot, lvl, dg)) break;
         else
         {
            bool ek = (nB==0 || nS==0);                          // v11.34: abhi tak ek hi taraf trade the
            if(dir==1){ lB = NormalizeDouble(lB + lot, 2); nB++; } else { lS = NormalizeDouble(lS + lot, 2); nS++; }
            if(ek && nB > 0 && nS > 0 && S7WaitPair(sym) && !GlobalVariableCheck(S7Gv("Y",sym))) ruki = true;   // yahi LOCK hai
            if(nB > 0 && nS > 0 && !GlobalVariableCheck(gK)){ GlobalVariableSet(gK, (double)TimeCurrent()); GlobalVariableSet(gJ, bsk); }   // v11.35: LOCK isi pal
         }
         if(dir==1){ hiL = lvl; GlobalVariableSet(gH, hiL); } else { loL = lvl; GlobalVariableSet(gL, loL); }
         if(ruki){ S7WaitBegin(sym, TimeCurrent()); wtx = "RECOVERY RUKI 0h 0m | LOCK abhi laga"; break; }
      }
   }

   // ---- dikhana ----
   double nbLot = NormalizeLot(sym, MathMax(S7_GridLot, lS - lB) + 1e-7), nsLot = NormalizeLot(sym, MathMax(S7_GridLot, lB - lS) + 1e-7);
   string st = ruki ? "B "+DoubleToString(lB,2)+" / S "+DoubleToString(lS,2)+" | "+wtx
             : (arm ? "LOCKED | band $"+DoubleToString(MathMax(S7_LockUsd, peak - S7_TrailUsd),2) : "B "+DoubleToString(lB,2)+" / S "+DoubleToString(lS,2))
             + " | agla BUY "+DoubleToString(hiL+gridP,dg)+" ("+DoubleToString(nbLot,2)+") / SELL "+DoubleToString(loL-gridP,dg)+" ("+DoubleToString(nsLot,2)+")"
             + (block != "" ? " | RUKA: "+block : "") + (cap ? " | MAX LOT" : "")
             + (MathAbs(rz) > 0.004 ? " | haath band $"+DoubleToString(rz,2) : "")                                  // v11.35
             + (GlobalVariableCheck(gK) ? " | lock ke baad neeche $"+DoubleToString(S6GvGet(gJ),2) : "");           // v11.35
   S6MnlPanelSet(sym, bsk, 0, bsk, arm, n, st);
   S1LivePut(sym, bsk, rz, nB, nS, lB, lS, arm, peak, cMin, hiL + gridP, loL - gridP, nbLot, nsLot, dg, bid, fDir, fLvl, block != "" ? block : (ruki ? wtx : ""));   // v11.37: app
   S6SrlNow(sym, "S1 HEDGE BALANCE "+sym+": KUL $"+DoubleToString(bsk,2)+(S7_TPCapOn ? " / +$"+DoubleToString(S7_TPUsd,2) : " | CAP OFF (peak $"+DoubleToString(MathMax(peak,0.0),2)+")")+" | "+st+" | sabse neeche $"+DoubleToString(cMin,2),
            arm ? clrLime : (bsk >= 0 ? clrLime : (bsk > -4 ? clrOrange : clrRed)));
   if(TimeCurrent() - (datetime)S6GvGet(gW) >= 10)
   {
      GlobalVariableSet(gW, (double)TimeCurrent());
      Print("PERSONAL FX S1 HAAL ", sym, " | bhaav ", DoubleToString(bid,dg), " | kul $", DoubleToString(bsk,2), " | BUY ", nB, " (", DoubleToString(lB,2), ") / SELL ", nS, " (", DoubleToString(lS,2), ") | ", st);
   }
}

//+------------------------------------------------------------------+
//|  v11.29 TRADE LOG - aapke haath / panel / app ke trade ka record  |
//|  (user 26 Dec 2026: "एक लॉग और जोड़ देना ... मेरे एंट्री किस तरह से|
//|  सही हो रहे हैं"). Sirf likhta hai - koi trade nahi kholta/band    |
//|  karta. File: Common\Files\PFX_TradeLog_<login>.csv               |
//|  OPEN row: entry ke pal ka bazaar (5m candle, pichhli 3, EMA, RSI,|
//|  ATR, 1m dabav, din ka high/low). CLOSE row: exit, $, samay,      |
//|  sabse zyada plus / minus, kaise band hua.                        |
//+------------------------------------------------------------------+
ulong    g_TlPid[];  double g_TlMax[], g_TlMin[]; int g_TlN = 0; bool g_TlInit = false;
datetime g_TlAt = 0;

string TlFile() { return "PFX_TradeLog_"+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+".csv"; }

string TlHeader()
{
   return "event,pos_id,server_time,ist_time,symbol,side,lot,price,spread,src,comment,strategy,late,"
          "m5_open,m5_high,m5_low,m5_now,m5_secs,"
          "p1_o,p1_h,p1_l,p1_c,p2_o,p2_h,p2_l,p2_c,p3_o,p3_h,p3_l,p3_c,"
          "ema20_m5,ema50_m5,rsi14_m5,atr14_m5,ema50_h1,"
          "m1_up5,m1_dn5,m1_volup5,m1_voldn5,day_high,day_low,usd_per_price_001,"
          "exit_ist,exit_price,result_usd,duration_min,max_plus_usd,max_minus_usd,close_how";
}

void TlWrite(string line)
{
   int h = FileOpen(TlFile(), FILE_READ|FILE_WRITE|FILE_TXT|FILE_ANSI|FILE_COMMON|FILE_SHARE_READ);
   if(h == INVALID_HANDLE){ Print("PERSONAL FX LOG: file nahi khuli ", TlFile(), " err ", GetLastError()); return; }
   if(FileSize(h) == 0) FileWriteString(h, TlHeader()+"\r\n");
   FileSeek(h, 0, SEEK_END);
   FileWriteString(h, line+"\r\n");
   FileClose(h);
}

string TlD(double v, int dg) { return (v == EMPTY_VALUE || v != v) ? "" : DoubleToString(v, dg); }
string TlIst(datetime srv)
{
   long off = (long)TimeTradeServer() - (long)TimeGMT();
   return TimeToString((datetime)((long)srv - off + 19800), TIME_DATE|TIME_SECONDS);
}
string TlCsv(string s) { StringReplace(s, ",", ";"); StringReplace(s, "\"", ""); return s; }

double TlEma(const double &c[], int n, int per)                   // c[] purane -> naye
{
   if(n < per + 1) return EMPTY_VALUE;
   double k = 2.0/(per + 1.0), e = 0;
   for(int i=0; i<per; i++) e += c[i];
   e /= per;
   for(int i=per; i<n; i++) e = c[i]*k + e*(1.0 - k);
   return e;
}
double TlRsi(const double &c[], int n, int per)                   // Wilder
{
   if(n < per + 2) return EMPTY_VALUE;
   double g = 0, l = 0;
   for(int i=1; i<=per; i++){ double d = c[i]-c[i-1]; if(d > 0) g += d; else l -= d; }
   g /= per; l /= per;
   for(int i=per+1; i<n; i++){ double d = c[i]-c[i-1]; g = (g*(per-1) + MathMax(d,0.0))/per; l = (l*(per-1) + MathMax(-d,0.0))/per; }
   if(l <= 0) return 100.0;
   return 100.0 - 100.0/(1.0 + g/l);
}

// haath (magic 0), panel F6/F7 (PFX_MANUAL) ya app (PFXA) ka trade? -> src, warna ""
string TlSrc()
{
   long m = posInfo.Magic();
   if(m == 0) return IsAllowedSymbol(posInfo.Symbol()) ? "HAATH" : "";
   if(m != MagicNumber) return "";
   string cm = PosComment();
   if(StringFind(cm,"PFX_MANUAL")==0) return "PANEL";
   if(StringFind(cm,"PFXA")==0) return "APP";
   return "";
}

int TlIdx(ulong pid) { for(int i=0; i<g_TlN; i++) if(g_TlPid[i]==pid) return i; return -1; }
void TlAdd(ulong pid, double mx, double mn)
{
   ArrayResize(g_TlPid, g_TlN+1); ArrayResize(g_TlMax, g_TlN+1); ArrayResize(g_TlMin, g_TlN+1);
   g_TlPid[g_TlN] = pid; g_TlMax[g_TlN] = mx; g_TlMin[g_TlN] = mn; g_TlN++;
}
void TlDel(int i)
{
   GlobalVariableDel("PFXL_O_"+IntegerToString((long)g_TlPid[i]));
   GlobalVariableDel("PFXL_H_"+IntegerToString((long)g_TlPid[i]));
   GlobalVariableDel("PFXL_L_"+IntegerToString((long)g_TlPid[i]));
   for(int k=i; k<g_TlN-1; k++){ g_TlPid[k]=g_TlPid[k+1]; g_TlMax[k]=g_TlMax[k+1]; g_TlMin[k]=g_TlMin[k+1]; }
   g_TlN--;
   ArrayResize(g_TlPid, g_TlN); ArrayResize(g_TlMax, g_TlN); ArrayResize(g_TlMin, g_TlN);
}

void TlOpenRow(ulong pid, string src)
{
   string sym = posInfo.Symbol();
   int    dg  = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);
   double bid = SymbolInfoDouble(sym, SYMBOL_BID), ask = SymbolInfoDouble(sym, SYMBOL_ASK);
   datetime ot = posInfo.Time();
   bool late = (TimeCurrent() - ot > 15);                        // EA band tha / der se dekha
   string L = "OPEN,"+IntegerToString((long)pid)+","+TimeToString(ot, TIME_DATE|TIME_SECONDS)+","+TlIst(ot)+","+sym+","
            + (posInfo.PositionType()==POSITION_TYPE_BUY ? "BUY" : "SELL")+","+DoubleToString(posInfo.Volume(),2)+","+DoubleToString(posInfo.PriceOpen(),dg)+","
            + TlD(ask - bid, dg)+","+src+","+TlCsv(PosComment())+","+"1"+","+(late ? "1" : "0")+",";
   MqlRates r5[];
   ArraySetAsSeries(r5, true);
   int n5 = CopyRates(sym, PERIOD_M5, 0, 4, r5);
   if(n5 >= 4)
   {
      L += TlD(r5[0].open,dg)+","+TlD(r5[0].high,dg)+","+TlD(r5[0].low,dg)+","+TlD(r5[0].close,dg)+","+IntegerToString((int)(TimeCurrent()-r5[0].time))+",";
      for(int k=1; k<=3; k++) L += TlD(r5[k].open,dg)+","+TlD(r5[k].high,dg)+","+TlD(r5[k].low,dg)+","+TlD(r5[k].close,dg)+",";
   }
   else L += ",,,,,,,,,,,,,,,,,";
   // band 5m candle se EMA / RSI / ATR
   MqlRates h5[];
   int nh = CopyRates(sym, PERIOD_M5, 1, 200, h5);                // purane -> naye
   double cl[]; ArrayResize(cl, MathMax(nh,0));
   for(int i=0; i<nh; i++) cl[i] = h5[i].close;
   double atr = EMPTY_VALUE;
   if(nh >= 15){ double s = 0; for(int i=nh-14; i<nh; i++) s += MathMax(h5[i].high, h5[i-1].close) - MathMin(h5[i].low, h5[i-1].close); atr = s/14.0; }
   MqlRates hh[];
   int n1h = CopyRates(sym, PERIOD_H1, 1, 120, hh);
   double ch[]; ArrayResize(ch, MathMax(n1h,0));
   for(int i=0; i<n1h; i++) ch[i] = hh[i].close;
   L += TlD(TlEma(cl,nh,20),dg)+","+TlD(TlEma(cl,nh,50),dg)+","+TlD(TlRsi(cl,nh,14),1)+","+TlD(atr,dg)+","+TlD(TlEma(ch,n1h,50),dg)+",";
   // pichhli 5 band 1m candle ka dabav
   MqlRates m1[];
   int nm = CopyRates(sym, PERIOD_M1, 1, 5, m1);
   int up = 0, dn = 0; long vu = 0, vd = 0;
   for(int i=0; i<nm; i++){ if(m1[i].close > m1[i].open){ up++; vu += m1[i].tick_volume; } else if(m1[i].close < m1[i].open){ dn++; vd += m1[i].tick_volume; } }
   L += IntegerToString(up)+","+IntegerToString(dn)+","+IntegerToString(vu)+","+IntegerToString(vd)+",";
   L += TlD(iHigh(sym, PERIOD_D1, 0),dg)+","+TlD(iLow(sym, PERIOD_D1, 0),dg)+",";
   double kT = ProfitPerPriceUnitPerLot(sym);
   L += (kT > 0 ? DoubleToString(kT*0.01, 4) : "")+",,,,,,,";
   TlWrite(L);
}

void TlCloseRow(int i)
{
   ulong pid = g_TlPid[i];
   if(!HistorySelectByPosition(pid)) return;
   int nd = HistoryDealsTotal();
   if(nd < 2) return;                                            // band deal abhi history me nahi
   double res = 0, inPx = 0, outPx = 0, vol = 0; datetime tIn = 0, tOut = 0; string sym = "", side = "", how = ""; long rs = -1;
   bool closed = false;
   for(int d=0; d<nd; d++)
   {
      ulong t = HistoryDealGetTicket(d);
      if(t == 0) continue;
      long en = HistoryDealGetInteger(t, DEAL_ENTRY);
      res += HistoryDealGetDouble(t, DEAL_PROFIT) + HistoryDealGetDouble(t, DEAL_SWAP) + HistoryDealGetDouble(t, DEAL_COMMISSION) + HistoryDealGetDouble(t, DEAL_FEE);
      if(en == DEAL_ENTRY_IN)
      {
         sym = HistoryDealGetString(t, DEAL_SYMBOL); inPx = HistoryDealGetDouble(t, DEAL_PRICE); vol = HistoryDealGetDouble(t, DEAL_VOLUME);
         tIn = (datetime)HistoryDealGetInteger(t, DEAL_TIME);
         side = (HistoryDealGetInteger(t, DEAL_TYPE)==DEAL_TYPE_BUY) ? "BUY" : "SELL";
      }
      else if(en == DEAL_ENTRY_OUT || en == DEAL_ENTRY_OUT_BY || en == DEAL_ENTRY_INOUT)
      {
         closed = true; outPx = HistoryDealGetDouble(t, DEAL_PRICE); tOut = (datetime)HistoryDealGetInteger(t, DEAL_TIME);
         rs = HistoryDealGetInteger(t, DEAL_REASON);
      }
   }
   if(!closed) return;
   if(rs==DEAL_REASON_CLIENT || rs==DEAL_REASON_MOBILE || rs==DEAL_REASON_WEB) how = "HAATH";
   else if(rs==DEAL_REASON_EXPERT) how = "EA S"+"1";
   else if(rs==DEAL_REASON_SL) how = "SL";
   else if(rs==DEAL_REASON_TP) how = "TP";
   else if(rs==DEAL_REASON_SO) how = "STOP OUT";
   else how = "OTHER";
   int dg = (sym != "") ? (int)SymbolInfoInteger(sym, SYMBOL_DIGITS) : 5;
   string L = "CLOSE,"+IntegerToString((long)pid)+","+TimeToString(tIn, TIME_DATE|TIME_SECONDS)+","+TlIst(tIn)+","+sym+","+side+","+DoubleToString(vol,2)+","+DoubleToString(inPx,dg)
            + ",,,,"+"1"+",,"
            + ",,,,,"+",,,,,,,,,,,,"+",,,,,"+",,,,,,,"
            + TlIst(tOut)+","+DoubleToString(outPx,dg)+","+DoubleToString(res,2)+","+DoubleToString((tOut - tIn)/60.0,1)+","
            + DoubleToString(MathMax(g_TlMax[i], MathMax(res,0.0)),2)+","+DoubleToString(MathMin(g_TlMin[i], MathMin(res,0.0)),2)+","+how;
   TlWrite(L);
   TlDel(i);
}

void TradeLogTick()
{
   if(!TradeLog_On || MQLInfoInteger(MQL_TESTER)) return;
   if(!g_TlInit)                                                 // restart: pehle se dekhe trade yaad
   {
      g_TlInit = true;
      for(int g=GlobalVariablesTotal()-1; g>=0; g--)
      {
         string nm = GlobalVariableName(g);
         if(StringFind(nm,"PFXL_O_")!=0) continue;
         ulong pid = (ulong)StringToInteger(StringSubstr(nm, 7));
         if(pid == 0 || TlIdx(pid) >= 0) continue;
         string sp = IntegerToString((long)pid);
         TlAdd(pid, GlobalVariableCheck("PFXL_H_"+sp) ? GlobalVariableGet("PFXL_H_"+sp) : 0, GlobalVariableCheck("PFXL_L_"+sp) ? GlobalVariableGet("PFXL_L_"+sp) : 0);
      }
   }
   if(TimeCurrent() == g_TlAt) return;                           // ek second me ek baar
   g_TlAt = TimeCurrent();
   // khule trade: naye ko OPEN row, sab ka sabse zyada plus / minus
   int seen[]; ArrayResize(seen, g_TlN); if(g_TlN > 0) ArrayInitialize(seen, 0);
   for(int p=0; p<PositionsTotal(); p++)
   {
      if(!posInfo.SelectByIndex(p)) continue;
      string src = TlSrc();
      if(src == "") continue;
      ulong pid = (ulong)posInfo.Identifier();
      double pl = posInfo.Profit() + posInfo.Swap();
      int i = TlIdx(pid);
      if(i < 0)
      {
         TlOpenRow(pid, src);
         GlobalVariableSet("PFXL_O_"+IntegerToString((long)pid), (double)TimeCurrent());
         TlAdd(pid, MathMax(pl,0.0), MathMin(pl,0.0));
         ArrayResize(seen, g_TlN); seen[g_TlN-1] = 1;
         Print("PERSONAL FX LOG: ", src, " trade #", pid, " ", posInfo.Symbol(), " ka entry record likha (", TlFile(), ")");
         continue;
      }
      seen[i] = 1;
      if(pl > g_TlMax[i]){ g_TlMax[i] = pl; GlobalVariableSet("PFXL_H_"+IntegerToString((long)pid), pl); }
      if(pl < g_TlMin[i]){ g_TlMin[i] = pl; GlobalVariableSet("PFXL_L_"+IntegerToString((long)pid), pl); }
   }
   // jo ab khule nahi -> CLOSE row (deal history aane par)
   for(int i=g_TlN-1; i>=0; i--)
   {
      if(i < ArraySize(seen) && seen[i] == 1) continue;
      bool open = false;
      for(int p=0; p<PositionsTotal() && !open; p++) if(posInfo.SelectByIndex(p) && (ulong)posInfo.Identifier()==g_TlPid[i]) open = true;
      if(!open) TlCloseRow(i);
   }
}

//+------------------------------------------------------------------+
//|  MAIN GRID ENGINE — runs every tick for every symbol currently    |
//|  holding our positions.                                            |
//|  cnt==1 : single trade -> individual TP ($3 / 0.01 lot)           |
//|  cnt>=2 : grid active  -> basket TP (flat $3, combined) only      |
//|  either : if price moves against us by the next gap step AND      |
//|           adds < max -> open next same-side same-lot grid trade   |
//+------------------------------------------------------------------+
// v11.31: smart close ka lock trade ("PFXCX") akela bach gaya (broker ne CloseBy / band mana kiya) -> band
void PfxOrphanSweep(string sym)
{
   int nAll = 0, nX = 0; ulong xt[];
   for(int i=0; i<PositionsTotal(); i++)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Symbol()!=sym || !IsOurPos()) continue;
      nAll++;
      if(posInfo.Magic()==MagicNumber && PosComment()=="PFXCX"){ ArrayResize(xt, nX+1); xt[nX++] = posInfo.Ticket(); }
   }
   if(nX == 0) return;
   bool closing = GlobalVariableCheck(S6Gv("C",sym)) || GlobalVariableCheck(S7Gv("C",sym)) || GlobalVariableCheck(S8GvC(sym));   // v11.32: S8 bhi
   if(closing && nX < nAll) return;                              // cycle band ho raha hai - saath me band honge
   for(int i=0; i<nX; i++)
      if(trade.PositionClose(xt[i])) Print("PERSONAL FX SMART CLOSE: ", sym, " bacha lock trade #", xt[i], " band");
}

//+------------------------------------------------------------------+
//|  v11.32 STRATEGY 8 - SIRF $5 TP (user 27 Dec 2026)               |
//|  Har pair alag. 1 trade: +$S8_TP_Usd par band. Ek pair par 2 ya   |
//|  zyada trade: sab milakar (averaging, BUY + SELL ho to net)       |
//|  +$S8_TP_Usd par sab ek saath band (SMART CLOSE). Na SL, na grid, |
//|  na lock / trail, na hedge, na recovery, na auto entry.           |
//+------------------------------------------------------------------+
datetime g_S8FailAt = 0;
string S8GvC(string sym){ return "PFX8C_"+IntegerToString(MagicNumber)+"_"+sym; }


void ManageMartingaleGrids()
{
   S6CleanPendings();                                            // v8.3: bina main ke / Strategy 6 band -> S6 pending hatao
   S7Sweep();                                                    // v11.28: khali pair ke S7 / S6C nishaan mitao
   S6LvCheck();                                                  // v8.7: app - cycle band / heartbeat
   string symsOpen[50]; int symCount=0;
   for(int i=0; i<PositionsTotal(); i++)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(!IsOurPos()) continue;
      string sym = posInfo.Symbol();
      bool found=false;
      for(int k=0; k<symCount; k++) if(symsOpen[k]==sym){ found=true; break; }
      if(!found && symCount<50) symsOpen[symCount++]=sym;
   }

   for(int k=0; k<symCount; k++)
   {
      string sym = symsOpen[k];
      int    gi  = GridIndex(sym, true);
      int    cnt = GetSymbolPositionCount(sym);
      if(cnt==0) continue;
      PfxOrphanSweep(sym);                                        // v11.31

      SyncGridState(sym, gi, cnt);

      S7Manage(sym); g_GAdds[gi] = 0;                            // v11.36: sirf Strategy 1 (hedge balance grid)
   }
}

//+------------------------------------------------------------------+
//|  OCO PENDING (v5.3)                                               |
//|  You place Buy Limit + Sell Limit (stops also work) on one or     |
//|  many pairs. When one of them FILLS:                              |
//|   SAME PAIR : the OPPOSITE-side pending on THAT pair is deleted.  |
//|               Other pairs keep their pendings and work the same.  |
//|   ALL PAIRS : every pending (all pairs) placed BEFORE that fill   |
//|               is deleted -> only one pair gets traded.            |
//|  Only pendings placed BEFORE the fill are removed, so a fresh     |
//|  pending you place later is never touched. Works after EA/VPS     |
//|  restart too (fill is read from the position's opening order).    |
//|  The filled trade itself runs on the normal grid rules.           |
//+------------------------------------------------------------------+
bool IsPendingType(long t)
{
   return (t==ORDER_TYPE_BUY_LIMIT  || t==ORDER_TYPE_SELL_LIMIT ||
           t==ORDER_TYPE_BUY_STOP   || t==ORDER_TYPE_SELL_STOP  ||
           t==ORDER_TYPE_BUY_STOP_LIMIT || t==ORDER_TYPE_SELL_STOP_LIMIT);
}

int PendingDir(long t)
{
   if(t==ORDER_TYPE_BUY_LIMIT  || t==ORDER_TYPE_BUY_STOP  || t==ORDER_TYPE_BUY_STOP_LIMIT)  return 1;
   if(t==ORDER_TYPE_SELL_LIMIT || t==ORDER_TYPE_SELL_STOP || t==ORDER_TYPE_SELL_STOP_LIMIT) return -1;
   return 0;
}

bool IsOurMagicOnSymbol(string sym, long mg)
{
   if(!IsAllowedSymbol(sym)) return false;
   if(mg==MagicNumber) return true;
   if(ManageManualTrades && mg==0) return true;
   return false;
}


int CountOurPendings()
{
   int c=0;
   for(int i=0;i<OrdersTotal();i++)
   {
      ulong tk=OrderGetTicket(i);
      if(tk==0) continue;
      if(!IsPendingType(OrderGetInteger(ORDER_TYPE))) continue;
      if(!IsOurMagicOnSymbol(OrderGetString(ORDER_SYMBOL), OrderGetInteger(ORDER_MAGIC))) continue;
      c++;
   }
   return c;
}

void ManageOCOPending()
{
   if(OCO_Mode==OCO_OFF) return;
   if(OrdersTotal()==0)  return;

   // 1) our open positions that were opened by a PENDING order (= a fill)
   string fSym[60]; int fDir[60]; long fTime[60]; int nF=0;
   for(int i=0; i<PositionsTotal() && nF<60; i++)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(!IsOurPos()) continue;
      long ident = posInfo.Identifier();          // = ticket of the order that opened it
      if(!HistoryOrderSelect((ulong)ident)) continue;
      long ot = HistoryOrderGetInteger((ulong)ident, ORDER_TYPE);
      if(!IsPendingType(ot)) continue;            // market / grid-add trade -> not an OCO trigger
      string ocm = HistoryOrderGetString((ulong)ident, ORDER_COMMENT);
      if(StringFind(ocm,"PFX6H")==0 || StringFind(ocm,"PFX6U")==0) continue;   // v8.3: S6 hedge OCO nahi chalata; v10.9: upar wala bhi
      fSym[nF]  = posInfo.Symbol();
      fDir[nF]  = (posInfo.PositionType()==POSITION_TYPE_BUY) ? 1 : -1;
      fTime[nF] = posInfo.TimeMsc();
      nF++;
   }
   if(nF==0) return;

   // 2) delete leftover pendings that belong to the same batch (placed before the fill)
   for(int i=OrdersTotal()-1; i>=0; i--)
   {
      ulong tk = OrderGetTicket(i);
      if(tk==0) continue;
      long ot = OrderGetInteger(ORDER_TYPE);
      if(!IsPendingType(ot)) continue;
      string sym = OrderGetString(ORDER_SYMBOL);
      if(!IsOurMagicOnSymbol(sym, OrderGetInteger(ORDER_MAGIC))) continue;
      string pcm = OrderGetString(ORDER_COMMENT);
      if(StringFind(pcm,"PFX6H")==0 || StringFind(pcm,"PFX6U")==0) continue;   // v8.3: S6 pending OCO se nahi hatta; v10.9: upar wala bhi
      long setup = OrderGetInteger(ORDER_TIME_SETUP_MSC);
      int  odir  = PendingDir(ot);
      string otxt = EnumToString((ENUM_ORDER_TYPE)ot);
      double opx  = OrderGetDouble(ORDER_PRICE_OPEN);

      string trigSym=""; int trigDir=0;
      for(int f=0; f<nF; f++)
      {
         if(setup >= fTime[f]) continue;          // placed AFTER that fill -> new order, keep it
         if(OCO_Mode==OCO_ALL_PAIRS)
         { trigSym=fSym[f]; trigDir=fDir[f]; break; }
         if(fSym[f]==sym && fDir[f]==-odir)
         { trigSym=fSym[f]; trigDir=fDir[f]; break; }
      }
      if(trigSym=="") continue;

      int dg = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);
      if(trade.OrderDelete(tk))
      {
         string msg = "PERSONAL FX OCO: "+trigSym+" "+(trigDir==1?"BUY":"SELL")+
                      " filled -> removed "+sym+" "+otxt+" @ "+DoubleToString(opx,dg);
         Print(msg);
         if(UsePushNotify) SendNotification(msg);
      }
      else
         Print("PERSONAL FX OCO: delete FAILED ",sym," #",tk," [",trade.ResultRetcode(),"] ",
               trade.ResultRetcodeDescription());
   }
}

//+------------------------------------------------------------------+
//|  SAMUSIGNAL APP BRIDGE (v5.4)                                     |
//|  App (Chart Analysis) writes orders to Firebase:                  |
//|    /personalfx/orders/<key> = {pair, type, entry, at, status:NEW} |
//|    v5.9: + batch, leg, legs (ek analysis ke 2 order = ek batch)    |
//|  type = BUYMARKET / BUYLIMIT / BUYSTOP / SELLMARKET / SELLLIMIT /  |
//|         SELLSTOP. entry = 0 for MARKET.                           |
//|  EA: every AppPollSec reads the list, places each NEW order once  |
//|  with THIS EA's lot (no SL/TP -> grid rules manage it) and writes |
//|  status back: PLACED / FAILED / SKIP / STALE / EXPIRED.           |
//|  MT5: Tools > Options > Expert Advisors > "Allow WebRequest" and  |
//|  add the Firebase URL (same as FirebaseURL input).                |
//+------------------------------------------------------------------+
// v10.62: paste me aaye space / naya line / quote / "auth=" hatao
string FbClean(string a)
{
   string o = "";
   for(int i=0; i<StringLen(a); i++)
   {
      ushort c = StringGetCharacter(a, i);
      if(c<=32 || c>=127 || c=='"' || c=='\'' || c=='<' || c=='>' || c=='`') continue;
      o += ShortToString(c);
   }
   int k = StringFind(o, "auth=");
   if(k>=0 && k<=1) o = StringSubstr(o, k+5);
   return o;
}
string FbEnc(string a)          // URL me '+', '/', '=', '&', '#', '%', '?' safe
{
   string o = "";
   for(int i=0; i<StringLen(a); i++)
   {
      ushort c = StringGetCharacter(a, i);
      if(c=='+'||c=='/'||c=='='||c=='&'||c=='#'||c=='%'||c=='?') o += StringFormat("%%%02X", c);
      else o += ShortToString(c);
   }
   return o;
}
string FbReadFile(int flag)
{
   int h = FileOpen("pfx_firebase_auth.txt", FILE_READ|FILE_TXT|FILE_ANSI|FILE_SHARE_READ|flag);
   if(h==INVALID_HANDLE) return "";
   string t = "";
   while(!FileIsEnding(h)) t += FileReadString(h);
   FileClose(h);
   return FbClean(t);
}
void FbAuthLoad()
{
   g_FbAuth = FbClean(FirebaseAuth+FirebaseAuth2+FirebaseAuth3+FirebaseAuth4);
   int parts = (FirebaseAuth!="" ? 1 : 0)+(FirebaseAuth2!="" ? 1 : 0)+(FirebaseAuth3!="" ? 1 : 0)+(FirebaseAuth4!="" ? 1 : 0);
   g_FbAuthSrc = parts>1 ? "inputs ("+IntegerToString(parts)+" hisse)" : "input";
   if(g_FbAuth=="")
   {
      g_FbAuth = FbReadFile(0);              g_FbAuthSrc = "file MQL5\\Files";
      if(g_FbAuth==""){ g_FbAuth = FbReadFile(FILE_COMMON); g_FbAuthSrc = "file Common\\Files"; }
   }
   if(g_FbAuth=="") g_FbAuthSrc = "";
}
string FbAuthInfo()             // poora secret kabhi print nahi - sirf lambai + aakhri 4
{
   int n = StringLen(g_FbAuth);
   if(n==0) return "KHAALI";
   return "set ("+IntegerToString(n)+" akshar, aakhri 4: ..."+StringSubstr(g_FbAuth, (n>4 ? n-4 : 0))+", "+g_FbAuthSrc+")";
}

string AppBase()
{
   string u = FirebaseURL;
   StringTrimLeft(u); StringTrimRight(u);
   while(StringLen(u)>0 && StringGetCharacter(u, StringLen(u)-1)=='/')
      u = StringSubstr(u, 0, StringLen(u)-1);
   if(u!="" && StringFind(u,"http")!=0) u = "https://"+u;
   return u;
}

string AppUrl(string path)
{
   string u = AppBase()+"/personalfx/"+path+".json";
   if(g_FbAuth!="") u += "?auth="+FbEnc(g_FbAuth);
   return u;
}

// method: GET / POST. extraHdr e.g. "X-HTTP-Method-Override: PATCH\r\n"
bool AppHttp(string method, string url, string body, string extraHdr, string &resp, int &code)
{
   char data[], result[];
   string rh;
   string hdr = "Content-Type: application/json\r\n" + extraHdr;
   if(body!="")
   {
      int n = StringToCharArray(body, data, 0, WHOLE_ARRAY, CP_UTF8);
      if(n>0) ArrayResize(data, n-1);              // drop trailing 0
   }
   ResetLastError();
   string prevSt = g_AppStatus;
   code = WebRequest(method, url, hdr, 4000, data, result, rh);
   if(code==-1)
   {
      int err = GetLastError();
      if(err==4014)
      {
         g_AppStatus = "URL ALLOW KARO";
         if(!g_AppUrlWarned)
         {
            g_AppUrlWarned = true;
            Alert("PERSONAL FX: MT5 > Tools > Options > Expert Advisors > 'Allow WebRequest' ON karke ye URL add karo: ", AppBase());
         }
      }
      else g_AppStatus = "NET ERR "+IntegerToString(err);
      S6LvErr("Firebase WebRequest error "+IntegerToString(err)+(err==4014?" (MT5 me WebRequest URL allow karo)":""));
      if(g_AppStatus!=prevSt) Print("PERSONAL FX APP: WebRequest error ", err, " (", g_AppStatus, ")");
      return false;
   }
   resp = CharArrayToString(result, 0, WHOLE_ARRAY, CP_UTF8);
   if((code<200 || code>=300) && method!="GET")      // GET errors are printed by PollAppOrders (only on change)
   {                                                  // v11.06: v11.00 ka fix wapas - Print sirf galti par
      S6LvErr("Firebase HTTP "+IntegerToString(code)+" "+method+" "+StringSubstr(url, StringFind(url,"/personalfx/")<0?0:StringFind(url,"/personalfx/"), StringFind(url,"?")<0?60:MathMin(60,StringFind(url,"?")-MathMax(0,StringFind(url,"/personalfx/")))));
      Print("PERSONAL FX APP: HTTP ", code, " on ", method, " ", StringSubstr(url,0,StringFind(url,"?")<0?StringLen(url):StringFind(url,"?")),
            " | reply: ", StringSubstr(resp,0,160));
   }
   else if(code>=200 && code<300 && !g_AppHttpOk1){ g_AppHttpOk1 = true; Print("PERSONAL FX APP: Firebase se jud gaya (HTTP ", code, ") - aage sirf galti par Experts me likhega"); }
   return (code>=200 && code<300);
}

string AppJsonSafe(string t)
{
   StringReplace(t, "\\", "/");
   StringReplace(t, "\"", "'");
   StringReplace(t, "{", "(");
   StringReplace(t, "}", ")");
   return t;
}

// write status back to the app (PATCH via method override — works on every MT5 build)
void AppSetStatus(string key, string status, string msg)
{
   long nowMs = (long)TimeGMT()*1000;
   string body = "{\"status\":\""+status+"\",\"msg\":\""+AppJsonSafe(msg)+"\",\"done\":"+IntegerToString(nowMs)+"}";
   string resp; int code;
   if(!AppHttp("POST", AppUrl("orders/"+key), body, "X-HTTP-Method-Override: PATCH\r\n", resp, code))
      Print("PERSONAL FX APP: status write failed for ", key, " (", code, ")");
   Print("PERSONAL FX APP: ", key, " -> ", status, " | ", msg);
}

bool AppIsDone(string key)
{
   for(int i=0;i<g_AppDoneN;i++) if(g_AppDone[i]==key) return true;
   return false;
}
// v6.7: dobara try ke liye done list se hatao
void AppUnmarkDone(string key)
{
   for(int i=0;i<g_AppDoneN;i++)
      if(g_AppDone[i]==key){ for(int j=i+1;j<g_AppDoneN;j++) g_AppDone[j-1]=g_AppDone[j]; g_AppDoneN--; return; }
}

// v6.7: symbol abhi Market Watch me juda ho to pehla tick aane me thoda waqt lagta hai
bool AppWaitPrice(string sym, int maxMs)
{
   MqlTick tk;
   int waited = 0;
   while(true)
   {
      if(SymbolInfoTick(sym, tk) && tk.bid > 0 && tk.ask > 0) return true;
      if(waited >= maxMs) return false;
      Sleep(100); waited += 100;
   }
   return false;
}

// v11.18: ek account me EA kai chart par ho to app ka ek order sirf EK chart lagaye.
// Terminal global variable par atomic pakad (GlobalVariableSetOnCondition).
bool AppClaim(string key)
{
   string gv = "PFXC_"+key;
   if(StringLen(gv) > 63) gv = StringSubstr(gv, 0, 63);
   double me = (double)(ChartID() % 1000000000) + 1.0;
   if(!GlobalVariableCheck(gv)) GlobalVariableTemp(gv);
   if(GlobalVariableSetOnCondition(gv, me, 0.0)) return true;
   if(GlobalVariableGet(gv) == me) return true;          // apna hi (dobara koshish wala order)
   Print("PERSONAL FX APP: ", key, " doosre chart ka EA le chuka - yahan nahi lagaya");
   return false;
}

void AppMarkDone(string key)
{
   if(AppIsDone(key)) return;
   if(g_AppDoneN>=300)                       // keep the newest 299
   { for(int i=1;i<300;i++) g_AppDone[i-1]=g_AppDone[i]; g_AppDoneN=299; }
   g_AppDone[g_AppDoneN++] = key;
}

// ---- tiny JSON readers (flat objects written by the app) ----
string JsonStr(string obj, string key)
{
   string pat = "\""+key+"\"";
   int p = StringFind(obj, pat);
   if(p<0) return "";
   p = StringFind(obj, ":", p+StringLen(pat));
   if(p<0) return "";
   p++;
   int n = StringLen(obj);
   while(p<n && (StringGetCharacter(obj,p)==' ')) p++;
   if(p>=n || StringGetCharacter(obj,p)!='"') return "";
   int q = p+1;
   while(q<n)
   {
      ushort c = StringGetCharacter(obj,q);
      if(c=='\\') { q+=2; continue; }
      if(c=='"') break;
      q++;
   }
   return StringSubstr(obj, p+1, q-p-1);
}

double JsonNum(string obj, string key)
{
   string pat = "\""+key+"\"";
   int p = StringFind(obj, pat);
   if(p<0) return 0;
   p = StringFind(obj, ":", p+StringLen(pat));
   if(p<0) return 0;
   p++;
   int n = StringLen(obj);
   while(p<n && (StringGetCharacter(obj,p)==' ' || StringGetCharacter(obj,p)=='"')) p++;
   int q = p;
   while(q<n)
   {
      ushort c = StringGetCharacter(obj,q);
      if((c>='0' && c<='9') || c=='.' || c=='-' || c=='+' || c=='e' || c=='E') q++;
      else break;
   }
   if(q==p) return 0;
   return StringToDouble(StringSubstr(obj, p, q-p));
}

// split {"k1":{...},"k2":{...}} into keys[] / objs[]
int AppSplitRecords(string s, string &keys[], string &objs[])
{
   int n = StringLen(s), cnt = 0;
   ArrayResize(keys,0); ArrayResize(objs,0);
   int i = StringFind(s, "{");
   if(i<0) return 0;
   i++;
   while(i<n)
   {
      // find next key
      while(i<n && StringGetCharacter(s,i)!='"' && StringGetCharacter(s,i)!='}') i++;
      if(i>=n || StringGetCharacter(s,i)=='}') break;
      int k1 = i+1, k2 = StringFind(s, "\"", k1);
      if(k2<0) break;
      string key = StringSubstr(s, k1, k2-k1);
      i = StringFind(s, ":", k2);
      if(i<0) break;
      i++;
      while(i<n && StringGetCharacter(s,i)==' ') i++;
      if(i>=n) break;
      if(StringGetCharacter(s,i)!='{')
      {  // not an object -> skip value
         while(i<n && StringGetCharacter(s,i)!=',' && StringGetCharacter(s,i)!='}') i++;
         continue;
      }
      int depth=0; bool inStr=false; int start=i;
      for(; i<n; i++)
      {
         ushort c = StringGetCharacter(s,i);
         if(inStr){ if(c=='\\'){ i++; continue; } if(c=='"') inStr=false; continue; }
         if(c=='"') inStr=true;
         else if(c=='{') depth++;
         else if(c=='}'){ depth--; if(depth==0){ i++; break; } }
      }
      ArrayResize(keys,cnt+1); ArrayResize(objs,cnt+1);
      keys[cnt]=key; objs[cnt]=StringSubstr(s, start, i-start);
      cnt++;
   }
   return cnt;
}

// v7.2: chart ke symbol ka suffix (XAUUSDc -> "c", EURUSD -> "")
string AppChartSuffix()
{
   string s = _Symbol;
   if(StringLen(s) <= 6) return "";
   return StringSubstr(s, 6);
}
bool AppSymTradable(string s)
{
   long m = SymbolInfoInteger(s, SYMBOL_TRADE_MODE);
   return (m == SYMBOL_TRADE_MODE_FULL || m == SYMBOL_TRADE_MODE_LONGONLY || m == SYMBOL_TRADE_MODE_SHORTONLY);
}
string g_AppResLog = "|";     // kis jodi ka chunav log me likh chuke
string AppResolve(string pair)
{
   if(AppSymbolSuffix!="")
   {
      string s = pair+AppSymbolSuffix;
      if(SymbolSelect(s,true)) return s;
      return "";
   }
   // v7.2: us jodi ke saare naam dekho, sirf trade-chalu wala chuno; chart ka suffix / bina suffix pehle
   string want = pair;
   StringToUpper(want); StringTrimLeft(want); StringTrimRight(want);
   if(want=="") return "";
   string suf = AppChartSuffix();
   StringToUpper(suf);
   string best = "", firstAny = "";
   int bestScore = -1, seen = 0;
   int total = SymbolsTotal(false);
   for(int i=0;i<total;i++)
   {
      string s = SymbolName(i,false);
      string up = s;
      StringToUpper(up);
      if(StringFind(up,want)!=0) continue;
      if(StringLen(up) > StringLen(want)+4) continue;          // GBPJPY ke naam par koi lamba alag symbol nahi
      seen++;
      if(firstAny=="") firstAny = s;
      if(!AppSymTradable(s)) continue;                         // is account pe trade band -> chhodo
      string rest = StringSubstr(up, StringLen(want));
      int score = 1 + (rest==suf ? 2 : 0) + (rest=="" ? 1 : 0);
      if(score > bestScore){ bestScore = score; best = s; }
   }
   if(best=="") best = firstAny;                               // koi trade-chalu nahi mila -> purana tareeka (MT5 error batayega)
   if(best=="") return "";
   if(!SymbolSelect(best,true)) return "";
   if(StringFind(g_AppResLog, "|"+want+"|")<0)
   {
      g_AppResLog += want+"|";
      Print("PERSONAL FX APP: ", want, " -> ", best, " (", seen, " naam mile", (bestScore<0 ? ", koi trade-chalu nahi!" : ", trade chalu"),
            ", chart suffix '", AppChartSuffix(), "')");
   }
   return best;
}

// already placed earlier (EA restart / status write failed)? -> look for our comment
bool AppAlreadyPlaced(string tag, ulong &ticket)
{
   for(int i=OrdersTotal()-1;i>=0;i--)
   {
      ulong tk = OrderGetTicket(i);
      if(tk==0) continue;
      if(OrderGetString(ORDER_COMMENT)==tag){ ticket=tk; return true; }
   }
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Comment()==tag){ ticket=posInfo.Ticket(); return true; }
   }
   return false;
}

// v5.9: is poll me ye app key kis batch ka hai ("" = batch nahi / pata nahi)
string AppKeyBatch(string key)
{
   for(int i=0;i<g_PollN;i++) if(g_PollKey[i]==key) return g_PollBatch[i];
   return "";
}

// a fresher app order on the same pair replaces the older app pending (called only right before sending)
// v5.9: SAME batch ke pending ko nahi hatata (2 order ek saath rehte hain)
void AppReplaceOld(string sym, string batch)
{
   for(int i=OrdersTotal()-1;i>=0;i--)
   {
      ulong tk = OrderGetTicket(i);
      if(tk==0) continue;
      if(OrderGetString(ORDER_SYMBOL)!=sym) continue;
      string cm = OrderGetString(ORDER_COMMENT);
      if(StringFind(cm,"PFXA")!=0) continue;
      if(batch!="" && AppKeyBatch(StringSubstr(cm,4))==batch) continue;   // v5.9: apna hi batch — rehne do
      if(trade.OrderDelete(tk))
      {
         string k = StringSubstr(cm,4);
         if(StringLen(k)>=19) AppSetStatus(k, "REPLACED", "#"+IntegerToString((long)tk)+" naye order ne jagah li");
      }
   }
}

void ProcessAppOrder(string key, string obj)
{
   string pair = JsonStr(obj, "pair");
   string typ  = JsonStr(obj, "type");
   double entry = JsonNum(obj, "entry");
   long   atMs  = (long)JsonNum(obj, "at");
   string batch = JsonStr(obj, "batch");       // v5.9: "" = purana app (ek order)
   string tag   = "PFXA"+key;                  // order comment = link back to the app record
   string pr    = JsonStr(obj, "pr");          // v6.9: pair trade jodi id ("" = normal)
   int    prLeg = (int)JsonNum(obj, "leg");
   if(pr!="") tag = "PFXP"+pr+"_"+IntegerToString(prLeg);
   bool   cs    = (JsonStr(obj, "strat")=="CANDLE");   // v7.6: app Candle page -> Strategy 5
   int    csTf  = (int)JsonNum(obj, "tf");
   if(cs){ if(csTf!=5) csTf = 1; tag = "PFXN"+IntegerToString(csTf)+key; pr = ""; }
   bool   fl    = (!cs && JsonStr(obj, "strat")=="OFLOW");   // v11.33: app Order Flow page -> Strategy 9
   double flSl  = JsonNum(obj, "sld");                       // SL ki doori (bhaav me)
   if(fl){ tag = "PFXO"+key; pr = ""; }
   AppMarkDone(key);                           // never handle the same key twice in this session

   ulong oldTk=0;
   if(AppAlreadyPlaced(tag, oldTk))
   { AppSetStatus(key, "PLACED", "#"+IntegerToString((long)oldTk)+" (pehle se laga hua)"); return; }

   long nowMs = (long)TimeGMT()*1000;
   if(cs || fl || pr!="")                                         // v11.36: Candle / Order Flow / Pair page is version me nahi
   { AppSetStatus(key, "SKIP", "PERSONAL FX v11.38 me sirf Strategy 1 - Candle / Order Flow / Pair order nahi lagta"); return; }
   if(atMs>0 && nowMs-atMs > (long)AppMaxOrderAgeMin*60000)
   { AppSetStatus(key, "STALE", IntegerToString((nowMs-atMs)/60000)+" min purana - EA band tha? dobara bhejo"); return; }

   bool isBuy = (StringFind(typ,"BUY")==0);
   bool isSell= (StringFind(typ,"SELL")==0);
   string kind = isBuy ? StringSubstr(typ,3) : (isSell ? StringSubstr(typ,4) : "");
   if((!isBuy && !isSell) || (kind!="MARKET" && kind!="LIMIT" && kind!="STOP"))
   { AppSetStatus(key, "FAILED", "type samajh nahi aaya: "+typ); return; }

   string sym = AppResolve(pair);
   if(sym=="")
   { AppSetStatus(key, "FAILED", pair+" symbol broker pe nahi mila (AppSymbolSuffix check karo)"); return; }
   // v6.7: symbol mila par price abhi 0 (Market Watch me abhi juda) -> rukko, Fail mat likho
   if(!AppWaitPrice(sym, 2000))
   {
      if(atMs>0 && nowMs-atMs < 30000)
      {
         AppUnmarkDone(key);                    // agle poll (AppPollSec) me dobara
         Print("PERSONAL FX APP: ", sym, " ka price abhi nahi aaya - ", key, " agle poll me dobara");
         return;
      }
      AppSetStatus(key, "FAILED", sym+" ka price nahi aaya (market band? symbol Market Watch me hai?)"); return;
   }
   if(!IsAllowedSymbol(sym))
   { AppSetStatus(key, "SKIP", sym+" AllowedSymbolsCSV me nahi"); return; }
   if(UseDailyLimits && g_DailyLimitHit)
   { AppSetStatus(key, "SKIP", "daily limit hit - aaj naya trade nahi"); return; }
   if(GetSymbolPositionCount(sym) > 0)                             // v11.36: cycle chal rahi hai - app ka naya trade nahi (EA khud sambhalta hai)
   { AppSetStatus(key, "SKIP", sym+" pe grid pehle se chal raha hai"); return; }
   if(PositionsTotal() >= MaxOpenTrades)
   { AppSetStatus(key, "SKIP", "MaxOpenTrades poora"); return; }

   int    dg  = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);
   double pt  = SymbolInfoDouble(sym, SYMBOL_POINT);
   double bid = SymbolInfoDouble(sym, SYMBOL_BID);
   double ask = SymbolInfoDouble(sym, SYMBOL_ASK);
   double lot = NormalizeLot(sym, g_LotInput);                    // lot = is EA ka lot (panel +/- se badla ho to wahi)
   // v11.18 USER: app ka lot kabhi bada nahi - broker min lot upar kheenche ya AppMaxLot se bada ho to SKIP
   double lotWant = g_LotInput;
   double lotMin  = SymbolInfoDouble(sym, SYMBOL_VOLUME_MIN);
   double lotStp  = SymbolInfoDouble(sym, SYMBOL_VOLUME_STEP);
   string lotInfo = " (broker min "+DoubleToString(lotMin,2)+" / step "+DoubleToString(lotStp,2)+")";
   if(lot > lotWant + 0.0000001)
   { AppSetStatus(key, "SKIP", "LOT: EA ka lot "+DoubleToString(lotWant,2)+" "+sym+" par nahi chalta"+lotInfo+" - bada lot nahi lagaya"); return; }
   if(AppMaxLot > 0 && lot > AppMaxLot + 0.0000001)
   { AppSetStatus(key, "SKIP", "LOT: EA ka lot "+DoubleToString(lot,2)+" > AppMaxLot "+DoubleToString(AppMaxLot,2)+" (dashboard LOT SIZE / FixedLot dekho) - bada lot nahi lagaya"); return; }
   trade.SetTypeFillingBySymbol(sym);

   // ---------- MARKET ----------
   if(kind=="MARKET")
   {
      string spTxt = "";
      if(SpreadTooHigh(sym, spTxt))
      { AppSetStatus(key, "SKIP", "spread zyada: "+spTxt); return; }
      ENUM_ORDER_TYPE ot = isBuy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
      double px = isBuy ? ask : bid;
      double marginReq=0;
      if(OrderCalcMargin(ot, sym, lot, px, marginReq) && marginReq>0 && marginReq>AccountInfoDouble(ACCOUNT_MARGIN_FREE))
      { AppSetStatus(key, "FAILED", "margin nahi - chahiye $"+DoubleToString(marginReq,2)); return; }
      AppReplaceOld(sym, batch);
      double slPx = 0;
      bool ok = isBuy ? trade.Buy(lot, sym, px, slPx, 0, tag) : trade.Sell(lot, sym, px, slPx, 0, tag);
      if(!ok)
      { AppSetStatus(key, "FAILED", "MT5 error "+IntegerToString(trade.ResultRetcode())+" "+trade.ResultRetcodeDescription()); return; }
      g_DailyTradeCount++;
      int gi = GridIndex(sym, true);
      if(gi>=0){ g_GDir[gi]=isBuy?1:-1; g_GAdds[gi]=0; g_GLot[gi]=lot; g_GEntry[gi]=trade.ResultPrice()>0?trade.ResultPrice():px; }
      string m = "#"+IntegerToString((long)trade.ResultOrder())+" "+(isBuy?"BUY":"SELL")+" "+DoubleToString(lot,2)+" @ "+DoubleToString(trade.ResultPrice()>0?trade.ResultPrice():px,dg)
                 +" | lot"+lotInfo;
      AppSetStatus(key, "PLACED", m);
      if(UsePushNotify) SendNotification("PERSONAL FX APP: "+sym+" "+m);
      return;
   }

   // ---------- PENDING (LIMIT / STOP) ----------
   if(entry<=0)
   { AppSetStatus(key, "FAILED", "entry price nahi mila"); return; }
   entry = NormalizeDouble(entry, dg);
   // v6.2: app ka level TwelveData price pe bana hai — broker ka price alag (BTC pe ~$100).
   //       Farak (broker mid - app live) level me jodo, taaki live se doori wahi rahe.
   double appLive = JsonNum(obj, "live");
   int    expMin  = (int)JsonNum(obj, "exp");                 // v11.25: app ki apni seema (SAMU FX PRIME LIMIT = 5 min); 0 = AppPendingExpiryMin
   string shiftTxt = "";
   if(AppAlignToBroker && appLive > 0)
   {
      double mid = (bid + ask) / 2.0;
      double off = mid - appLive;
      Print("PERSONAL FX APP: ", sym, " app live ", DoubleToString(appLive,dg), " | broker ", DoubleToString(mid,dg),
            " | farak ", DoubleToString(off,dg));
      if(MathAbs(off) <= appLive * AppMaxShiftPct / 100.0)
      {
         if(MathAbs(off) >= pt)
         {
            entry = NormalizeDouble(entry + off, dg);
            shiftTxt = " | broker farak "+(off>0?"+":"")+DoubleToString(off,dg)+" jod diya";
         }
      }
      else shiftTxt = " | farak "+DoubleToString(off,dg)+" bahut bada - level nahi khiskaya";
   }
   double minD = (double)SymbolInfoInteger(sym, SYMBOL_TRADE_STOPS_LEVEL)*pt;
   double fz   = (double)SymbolInfoInteger(sym, SYMBOL_TRADE_FREEZE_LEVEL)*pt;
   if(fz>minD) minD=fz;
   string wrong="";
   if(isBuy  && kind=="LIMIT" && entry >= ask-minD) wrong="price pehle hi entry ke neeche/paas aa gaya";
   if(isBuy  && kind=="STOP"  && entry <= ask+minD) wrong="price pehle hi entry ke upar/paas chala gaya";
   if(isSell && kind=="LIMIT" && entry <= bid+minD) wrong="price pehle hi entry ke upar/paas chala gaya";
   if(isSell && kind=="STOP"  && entry >= bid-minD) wrong="price pehle hi entry ke neeche/paas aa gaya";
   if(wrong!="")
   { AppSetStatus(key, "FAILED", wrong+" (entry "+DoubleToString(entry,dg)+", live "+DoubleToString(isBuy?ask:bid,dg)+shiftTxt+") - dobara analyze karo"); return; }

   ENUM_ORDER_TYPE pot = isBuy ? (kind=="LIMIT"?ORDER_TYPE_BUY_LIMIT:ORDER_TYPE_BUY_STOP)
                               : (kind=="LIMIT"?ORDER_TYPE_SELL_LIMIT:ORDER_TYPE_SELL_STOP);
   double marginReq=0;
   if(OrderCalcMargin(isBuy?ORDER_TYPE_BUY:ORDER_TYPE_SELL, sym, lot, entry, marginReq) && marginReq>0
      && marginReq>AccountInfoDouble(ACCOUNT_MARGIN_FREE))
   { AppSetStatus(key, "FAILED", "margin nahi - chahiye $"+DoubleToString(marginReq,2)); return; }

   AppReplaceOld(sym, batch);
   bool ok=false;
   if(pot==ORDER_TYPE_BUY_LIMIT)  ok = trade.BuyLimit (lot, entry, sym, 0, 0, ORDER_TIME_GTC, 0, tag);
   if(pot==ORDER_TYPE_BUY_STOP)   ok = trade.BuyStop  (lot, entry, sym, 0, 0, ORDER_TIME_GTC, 0, tag);
   if(pot==ORDER_TYPE_SELL_LIMIT) ok = trade.SellLimit(lot, entry, sym, 0, 0, ORDER_TIME_GTC, 0, tag);
   if(pot==ORDER_TYPE_SELL_STOP)  ok = trade.SellStop (lot, entry, sym, 0, 0, ORDER_TIME_GTC, 0, tag);
   if(!ok)
   { AppSetStatus(key, "FAILED", "MT5 error "+IntegerToString(trade.ResultRetcode())+" "+trade.ResultRetcodeDescription()); return; }
   g_DailyTradeCount++;
   if(expMin > 0 && AppPendingExpiryMin > 0 && expMin >= AppPendingExpiryMin) expMin = 0;   // sirf chhoti seema maano (purane app 60 bhejte the)
   if(expMin > 0) GlobalVariableSet("PFXAX_"+IntegerToString((long)trade.ResultOrder()), (double)(TimeCurrent() + expMin*60));
   string m = "#"+IntegerToString((long)trade.ResultOrder())+" "+(isBuy?"BUY ":"SELL ")+kind+" "+DoubleToString(lot,2)+" @ "+DoubleToString(entry,dg)
              +" | "+IntegerToString(expMin > 0 ? expMin : AppPendingExpiryMin)+" min"
              +(batch!="" ? " | batch "+IntegerToString((int)JsonNum(obj,"leg"))+"/"+IntegerToString((int)JsonNum(obj,"legs")) : "")
              +shiftTxt;
   AppSetStatus(key, "PLACED", m);
   if(UsePushNotify) SendNotification("PERSONAL FX APP: "+sym+" "+m);
}


// v6.8: app ko batao ye EA kis account pe chal raha hai (har 60 sec)
datetime g_AppLastBeat = 0;
string AppMyLogin(){ return IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)); }
void AppHeartbeat()
{
   if(TimeLocal()-g_AppLastBeat < 60) return;
   g_AppLastBeat = TimeLocal();
   long nowMs = (long)TimeGMT()*1000;
   string body = "{\"login\":\""+AppMyLogin()+"\""
      +",\"name\":\""+AppJsonSafe(AccountInfoString(ACCOUNT_NAME))+"\""
      +",\"server\":\""+AppJsonSafe(AccountInfoString(ACCOUNT_SERVER))+"\""
      +",\"cur\":\""+AppJsonSafe(AccountInfoString(ACCOUNT_CURRENCY))+"\""
      +",\"real\":"+(AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_REAL?"true":"false")
      +",\"bal\":"+DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2)
      +",\"eq\":"+DoubleToString(AccountInfoDouble(ACCOUNT_EQUITY),2)
      +",\"lot\":"+DoubleToString(g_LotInput,2)
      +",\"amax\":"+DoubleToString(AppMaxLot,2)+",\"ea\":\"11.38\",\"flow\":true"
      +",\"ver\":\"6.9\",\"pair\":true,\"at\":"+IntegerToString(nowMs)+"}";
   string resp; int code;
   if(!AppHttp("POST", AppUrl("accounts/"+AppMyLogin()), body, "X-HTTP-Method-Override: PUT\r\n", resp, code))
      Print("PERSONAL FX APP: account heartbeat fail (", code, ")");
}

void PollAppOrders()
{
   if(!UseAppBridge || FirebaseURL=="") { g_AppStatus="OFF"; return; }
   if(MQLInfoInteger(MQL_TESTER)) return;                       // WebRequest not allowed in tester
   if(TimeLocal()-g_AppLastPoll < MathMax(1,AppPollSec)) return;
   g_AppLastPoll = TimeLocal();

   string resp; int code;
   string before = g_AppStatus;
   if(!AppHttp("GET", AppUrl("orders"), "", "", resp, code))
   {
      if(code>0) g_AppStatus = (code==401 || code==403) ? "AUTH CHAHIYE" : "HTTP "+IntegerToString(code);
      if(g_AppStatus!=before)
      {
         Print("PERSONAL FX APP: Firebase read FAIL -> ", g_AppStatus, " | code ", code, " | reply: ", StringSubstr(resp,0,160));
         if((code==401 || code==403) && !g_AppAuthWarned)
         {
            g_AppAuthWarned = true;
            Alert("PERSONAL FX: Firebase rules band hain (", code, "). EA ka FirebaseAuth: ", FbAuthInfo(), " - SamuSignal Settings me 'Dikhao' karke lambai + aakhri 4 akshar milao. Kata ho to baaki hissa FirebaseAuth2 me daalo, ya file MQL5\\Files\\pfx_firebase_auth.txt me poora paste karo.");
         }
      }
      return;
   }
   if(StringFind(before,"ON")!=0) Print("PERSONAL FX APP: Firebase connected - account ", AppMyLogin(), " ke app orders padh raha hoon (har ", AppPollSec, " sec)");
   AppHeartbeat();   // v6.8
   g_AppLastOk = TimeLocal();
   g_AppStatus = "ON | "+TimeToString(g_AppLastOk, TIME_SECONDS);
   StringTrimLeft(resp); StringTrimRight(resp);
   if(resp=="" || resp=="null") return;

   string keys[], objs[];
   int n = AppSplitRecords(resp, keys, objs);
   // v5.9: key -> batch map (AppReplaceOld isi se apna batch pehchaanta hai)
   ArrayResize(g_PollKey, n); ArrayResize(g_PollBatch, n); g_PollN = n;
   for(int i=0;i<n;i++){ g_PollKey[i]=keys[i]; g_PollBatch[i]=JsonStr(objs[i],"batch"); }
   // oldest first, so orders are placed in the order you sent them
   for(int a=0;a<n-1;a++)
      for(int b=a+1;b<n;b++)
         if(JsonNum(objs[b],"at") < JsonNum(objs[a],"at"))
         { string tk=keys[a]; keys[a]=keys[b]; keys[b]=tk; string to=objs[a]; objs[a]=objs[b]; objs[b]=to; }
   for(int i=0;i<n;i++)
   {
      if(JsonStr(objs[i],"status")!="NEW") continue;
      if(AppIsDone(keys[i])) continue;
      // v6.8: order kis account ka hai? dusre account ka -> chhuo bhi mat
      string acct = JsonStr(objs[i],"acct");
      if(acct=="" && JsonNum(objs[i],"acct")>0) acct = DoubleToString(JsonNum(objs[i],"acct"),0);
      if(acct!="" && acct!=AppMyLogin()) continue;
      if(acct=="" && !AppAcceptUntagged) continue;
      if(!AppClaim(keys[i])) { AppMarkDone(keys[i]); continue; }   // v11.18: doosra chart le chuka
      ProcessAppOrder(keys[i], objs[i]);
   }
}

//+------------------------------------------------------------------+
//|  v5.9 APP BATCH OCO                                               |
//|  App ka koi pending (comment "PFXA<key>") BHAR gaya -> usi pair ke |
//|  baaki saare app pending (jo us fill se PEHLE lage the) cancel,    |
//|  direction chahe kuch bhi ho. Naya order (fill ke BAAD laga) nahi  |
//|  chhuta. EA/VPS restart ke baad bhi chalta hai (MT5 history se).   |
//+------------------------------------------------------------------+
string OpeningOrderComment()
{
   long ident = posInfo.Identifier();                 // = ticket of the order that opened it
   if(HistoryOrderSelect((ulong)ident))
   {
      string c = HistoryOrderGetString((ulong)ident, ORDER_COMMENT);
      if(c!="") return c;
   }
   return posInfo.Comment();
}

void ManageAppBatchOCO()
{
   if(!AppBatchOCO) return;
   if(OrdersTotal()==0) return;

   // 1) app pending se khule positions (= fill)
   string fSym[60]; long fTime[60]; ulong fTk[60]; int nF=0;
   for(int i=0; i<PositionsTotal() && nF<60; i++)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(!IsOurPos()) continue;
      if(StringFind(OpeningOrderComment(),"PFXA")!=0) continue;
      fSym[nF]  = posInfo.Symbol();
      fTime[nF] = posInfo.TimeMsc();
      fTk[nF]   = posInfo.Ticket();
      nF++;
   }
   if(nF==0) return;

   // 2) usi pair ke baaki app pending (fill se pehle lage) -> cancel
   for(int i=OrdersTotal()-1; i>=0; i--)
   {
      ulong tk = OrderGetTicket(i);
      if(tk==0) continue;
      if(!IsPendingType(OrderGetInteger(ORDER_TYPE))) continue;
      string cm = OrderGetString(ORDER_COMMENT);
      if(StringFind(cm,"PFXA")!=0) continue;
      string sym  = OrderGetString(ORDER_SYMBOL);
      long  setup = OrderGetInteger(ORDER_TIME_SETUP_MSC);
      ulong trig  = 0;
      for(int f=0; f<nF; f++)
         if(fSym[f]==sym && setup < fTime[f]) { trig = fTk[f]; break; }
      if(trig==0) continue;

      int dg = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);
      string otxt = EnumToString((ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE));
      double opx  = OrderGetDouble(ORDER_PRICE_OPEN);
      if(trade.OrderDelete(tk))
      {
         string msg = "PERSONAL FX BATCH: "+sym+" app order bhara (#"+IntegerToString((long)trig)+
                      ") -> baaki "+otxt+" @ "+DoubleToString(opx,dg)+" cancel";
         Print(msg);
         if(UsePushNotify) SendNotification(msg);
         if(UseAppBridge && FirebaseURL!="" && !MQLInfoInteger(MQL_TESTER) && StringLen(cm)>=23)
            AppSetStatus(StringSubstr(cm,4), "CANCELLED", "#"+IntegerToString((long)tk)+" dusra order (#"+IntegerToString((long)trig)+") pehle bhara");
      }
      else
         Print("PERSONAL FX BATCH: cancel FAILED ",sym," #",tk," [",trade.ResultRetcode(),"] ",
               trade.ResultRetcodeDescription());
   }
}

// app pendings (comment "PFXA<key>") not filled in AppPendingExpiryMin -> delete + tell app
//+------------------------------------------------------------------+
//|  v7.3: NEWS FILTER — MT5 calendar se aane wali High news          |
//+------------------------------------------------------------------+
datetime g_NewsT[];  string g_NewsCur[], g_NewsName[];
datetime g_NewsLoaded = 0;


//+------------------------------------------------------------------+
//|  v7.4: APP PENDING TREND JAANCH (15m EMA)                         |
//+------------------------------------------------------------------+
string g_AtSym[]; int g_AtH[];


void CheckAppPendingExpiry()
{
   for(int i=OrdersTotal()-1;i>=0;i--)
   {
      ulong tk = OrderGetTicket(i);
      if(tk==0) continue;
      string cm = OrderGetString(ORDER_COMMENT);
      if(StringFind(cm,"PFXA")!=0) continue;
      datetime setup = (datetime)OrderGetInteger(ORDER_TIME_SETUP);
      string gX = "PFXAX_"+IntegerToString((long)tk);          // v11.25: app ne apni seema bheji ho to wahi
      bool own = GlobalVariableCheck(gX);
      if(own){ if(TimeCurrent() < (datetime)GlobalVariableGet(gX)) continue; }
      else { if(AppPendingExpiryMin<=0 || TimeCurrent()-setup < AppPendingExpiryMin*60) continue; }
      int mins = own ? (int)MathRound(((datetime)GlobalVariableGet(gX) - setup)/60.0) : AppPendingExpiryMin;
      string sym = OrderGetString(ORDER_SYMBOL);
      if(trade.OrderDelete(tk))
      {
         GlobalVariableDel(gX);
         Print("PERSONAL FX APP: ", sym, " pending #", tk, " ", mins, " min me nahi bhara -> hata diya");
         if(UseAppBridge && FirebaseURL!="" && !MQLInfoInteger(MQL_TESTER) && StringLen(cm)>=23)
            AppSetStatus(StringSubstr(cm,4), "EXPIRED", "#"+IntegerToString((long)tk)+" "+IntegerToString(mins)+" min me nahi bhara - hata diya");
      }
   }
}

//+------------------------------------------------------------------+
//|  MANUAL TRADE ENTRY — starts a fresh grid on this symbol          |
//+------------------------------------------------------------------+
void ExecuteManualTrade(ENUM_ORDER_TYPE type)
{
   string sym = (g_ActiveSymbol!="") ? g_ActiveSymbol : _Symbol;

   if(sym=="" || SymbolInfoDouble(sym,SYMBOL_BID)<=0)
   { Alert("PERSONAL FX: Invalid/unknown symbol \""+sym+"\" — type it correctly and press SET"); return; }

   if(!IsAllowedSymbol(sym))
   { Alert("PERSONAL FX: \""+sym+"\" is not in AllowedSymbolsCSV — add it in inputs or clear the whitelist"); return; }

   if(UseDailyLimits && g_DailyLimitHit)
   { Alert("PERSONAL FX: DAILY LIMIT HIT — no new trades today"); return; }

   if(GetSymbolPositionCount(sym) > 0)                             // v11.36: cycle chal rahi hai - EA khud trade kholta hai
   { Alert("PERSONAL FX: "+sym+" par Strategy 1 cycle chal rahi hai - uske band hone ka intezaar karo."); return; }

   string spTxt = "";
   if(SpreadTooHigh(sym, spTxt))
   { Alert("PERSONAL FX: SPREAD TOO HIGH: "+spTxt); return; }

   if(PositionsTotal() >= MaxOpenTrades)
   { Alert("PERSONAL FX: MAX OPEN TRADES REACHED"); return; }

   double price = (type==ORDER_TYPE_BUY) ? SymbolInfoDouble(sym,SYMBOL_ASK)
                                         : SymbolInfoDouble(sym,SYMBOL_BID);
   double lot = NormalizeLot(sym, g_LotInput);
   trade.SetTypeFillingBySymbol(sym);   // v5.4

   double marginReq=0, freeMargin=AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   if(!OrderCalcMargin(type, sym, lot, price, marginReq))
      Print("PERSONAL FX: OrderCalcMargin failed, err ", GetLastError());

   if(marginReq>0 && marginReq>freeMargin)
   {
      Alert("PERSONAL FX: NO MONEY! Lot ", DoubleToString(lot,2),
            " needs $", DoubleToString(marginReq,2),
            " margin, Free = $", DoubleToString(freeMargin,2));
      return;
   }

   bool ok=(type==ORDER_TYPE_BUY) ?
           trade.Buy(lot,sym,price,0,0,"PFX_MANUAL"):
           trade.Sell(lot,sym,price,0,0,"PFX_MANUAL");

   if(ok)
   {
      g_DailyTradeCount++;
      int gi = GridIndex(sym, true);
      g_GDir[gi]   = (type==ORDER_TYPE_BUY) ? 1 : -1;
      g_GAdds[gi]  = 0;
      g_GLot[gi]   = lot;
      g_GEntry[gi] = price;
      Print("PERSONAL FX: ", EnumToString(type), " opened on ", sym,
            " | Lot ", DoubleToString(lot,2), " | Grid started");
   }
   else
      Alert("PERSONAL FX: Trade FAILED [", trade.ResultRetcode(), "] ",
            trade.ResultRetcodeDescription());
}


void CloseAllOurTrades()
{
   for(int i=PositionsTotal()-1; i>=0; i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(!IsOurPos()) continue;
      trade.PositionClose(posInfo.Ticket());
   }
   for(int g=0; g<g_GCount; g++) g_GAdds[g]=0;
}

//+------------------------------------------------------------------+
//|  DAILY RESET  (v6.1: weekend band hataya)                         |
//+------------------------------------------------------------------+

void CheckDailyReset()
{
   MqlDateTime now,last;
   TimeToStruct(TimeCurrent(),now);
   TimeToStruct(g_LastDayReset,last);
   if(now.day!=last.day)
   {
      g_DayStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
      g_DailyPL=0; g_DailyTradeCount=0; g_DailyLimitHit=false;
      g_LastDayReset = TimeCurrent();
      g_LogN=0;
      Print("PERSONAL FX: New trading day — daily limits reset");
   }
}

//+------------------------------------------------------------------+
//|  HELPERS                                                           |
//+------------------------------------------------------------------+
double NormalizeLot(string sym, double lot)
{
   double vmin = SymbolInfoDouble(sym, SYMBOL_VOLUME_MIN);
   double vmax = SymbolInfoDouble(sym, SYMBOL_VOLUME_MAX);
   double vstp = SymbolInfoDouble(sym, SYMBOL_VOLUME_STEP);
   if(vstp <= 0) vstp = 0.01;
   lot = MathFloor(lot/vstp) * vstp;
   lot = MathMax(vmin, MathMin(vmax, lot));
   return NormalizeDouble(lot, 2);
}

void AdjustLot(int dir)
{
   double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(step<=0) step=0.01;
   g_LotInput = NormalizeDouble(g_LotInput + dir*step, 2);
   g_LotInput = MathMax(MinLot, MathMin(MaxLot, g_LotInput));
}

// Resolves user-typed text (e.g. "gbpusd") to the broker's exact symbol
// name (e.g. "GBPUSD.m"). Returns "" if nothing matches.
string ResolveSymbol(string typed)
{
   string want = typed;
   StringToUpper(want);
   StringTrimLeft(want);
   StringTrimRight(want);
   if(want=="") return "";

   // exact match first
   if(SymbolSelect(want,true)) return want;

   // else scan the full symbol list for one that STARTS WITH the typed text
   int total = SymbolsTotal(false);
   for(int i=0;i<total;i++)
   {
      string s = SymbolName(i,false);
      string sUp = s;
      StringToUpper(sUp);
      if(StringFind(sUp,want)==0)
      {
         if(SymbolSelect(s,true)) return s;
      }
   }
   return "";
}


double GetTotalFloatingPL()
{
   double t=0;
   for(int i=0;i<PositionsTotal();i++)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(!IsOurPos()) continue;
      t += posInfo.Profit()+posInfo.Swap();
   }
   return t;
}

//+------------------------------------------------------------------+
//|  CHART EVENTS — buttons + F-keys                                  |
//+------------------------------------------------------------------+
void OnChartEvent(const int id,const long &lp,const double &dp,const string &sp)
{
   if(id==CHARTEVENT_CHART_CHANGE)
   {
      int w=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
      if(ShowPanel && MathAbs(w-g_LastChartW)>4) RebuildPanel();
      return;
   }

   if(id==CHARTEVENT_KEYDOWN && EnableFKeys)
   {
      if(lp==117) ExecuteManualTrade(ORDER_TYPE_BUY);    // F6
      if(lp==118) ExecuteManualTrade(ORDER_TYPE_SELL);   // F7
      if(lp==119) CloseAllOurTrades();                   // F8
      return;
   }

   if(id==CHARTEVENT_OBJECT_ENDEDIT && sp==ED_SYM)
   { ApplySymbolFromEdit(); return; }

   if(id!=CHARTEVENT_OBJECT_CLICK) return;

   if(sp==BT_BUY  || sp==BT_F6) ExecuteManualTrade(ORDER_TYPE_BUY);
   if(sp==BT_SELL || sp==BT_F7) ExecuteManualTrade(ORDER_TYPE_SELL);
   if(sp==BT_LDN)                AdjustLot(-1);
   if(sp==BT_LUP)                AdjustLot(+1);
   if(sp==BT_CALL || sp==BT_F8)  CloseAllOurTrades();
   if(sp==BT_SYMSET)             ApplySymbolFromEdit();

   ObjectSetInteger(0,sp,OBJPROP_STATE,false);
   ChartRedraw(0);
}

// Reads whatever is typed in the symbol box, resolves it against the
// broker's symbol list, and if valid makes it the active trading symbol.
void ApplySymbolFromEdit()
{
   string typed = ObjectGetString(0, ED_SYM, OBJPROP_TEXT);
   string resolved = ResolveSymbol(typed);
   if(resolved=="")
   {
      Alert("PERSONAL FX: Symbol \""+typed+"\" not found with this broker");
      ObjectSetInteger(0, ED_SYM, OBJPROP_COLOR, QT_RED);
      return;
   }
   g_ActiveSymbol = resolved;
   ObjectSetString(0, ED_SYM, OBJPROP_TEXT, resolved);
   ObjectSetInteger(0, ED_SYM, OBJPROP_COLOR, QT_GREEN);
   Print("PERSONAL FX: Active trading symbol set to ", resolved);
   ChartRedraw(0);
}

//+------------------------------------------------------------------+
//|  PANEL — BUILD  (FULL-WIDTH 3 columns, DPI-aware)                 |
//|  [1] ACTIVE PAIR & ORDER ENTRY | [3] ACCOUNT        | [6] MONITOR  |
//|  [2] GRID SETTINGS             | [4] RISK CONTROL   |              |
//|                                | [5] RECENT CLOSES  |              |
//+------------------------------------------------------------------+
int SC(int v) { return (int)MathRound(v*g_S); }

string DotPad(string label, int n)
{
   string r = label + " ";
   while(StringLen(r) < n) r += ".";
   return r;
}

void Sect(string n, string txt, int colx, int y)
{
   Rect("PFX_S_"+n, colx, y, g_CW, SC(24), QT_SECT);
   Lbl("PFX_SL_"+n, txt, colx+SC(8), y+SC(4), QT_AMBER, Panel_FontSize, QFONT);
}

void MakeRow(string id, string label, int colx, int y)
{
   Lbl("PFX_"+id+"_L", DotPad(label,g_LabChars), colx+SC(10), y, QT_AMBERD, Panel_FontSize, QFONT);
   Lbl("PFX_"+id+"_V", "--", colx+g_ValX, y, QT_WHITE, Panel_FontSize, QFONT);
}

void SetV(string id, string txt, color c)
{
   ObjectSetString(0,"PFX_"+id+"_V",OBJPROP_TEXT,txt);
   ObjectSetInteger(0,"PFX_"+id+"_V",OBJPROP_COLOR,c);
}

void OutBtn(string inner, string txt, int x, int y, int w, int h,
            color border, color fg, int fsz)
{
   int b=MathMax(2,SC(2));
   Rect("PFX_BR_"+inner, x, y, w, h, border);
   Btn(inner, txt, x+b, y+b, w-2*b, h-2*b, QT_DARKBTN, fg, fsz);
}

void RebuildPanel()
{
   ObjectsDeleteAll(0, "PFX_");
   BuildPanel();
   UpdatePanel();
}

void BuildPanel()
{
   int x=Panel_X, y=Panel_Y;
   int fs=Panel_FontSize;

   // ---- fit to the chart width ----
   int chartW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   g_LastChartW = chartW;
   int PW  = MathMax(SC(760), chartW - 2*Panel_X);
   int gap = SC(8);
   int cw  = (PW - 2*SC(8) - 2*gap)/3;
   g_CW = cw;

   int c1=x+SC(8);
   int c2=c1+cw+gap;
   int c3=c2+cw+gap;

   int RH=SC(fs*2+4);            // row pitch
   int SH=SC(24);                // section header height
   int y0=y+SC(40);

   // text metrics (Consolas is monospaced, ~0.55 em wide)
   int charW = (int)MathRound(fs*96.0/72.0*g_DpiS*0.55);
   if(charW<6) charW=6;
   int avail = (cw-SC(20))/charW;
   g_LabChars = MathMax(14, MathMin(22, avail-18));
   g_ValX     = SC(10) + (g_LabChars+1)*charW;

   // background + borders (resized to real height at the end)
   Rect("PFX_BG",  x, y, PW, 100, QT_BG);
   Rect("PFX_B1",  x, y, PW, 2, QT_BORDER);
   Rect("PFX_B2",  x, y+98, PW, 2, QT_BORDER);
   Rect("PFX_B3",  x, y, 2, 100, QT_BORDER);
   Rect("PFX_B4",  x+PW-2, y, 2, 100, QT_BORDER);

   Rect("PFX_TITLE_BG", x, y, PW, SC(32), QT_AMBER);
   Lbl ("PFX_TITLE",   "PERSONAL FX v11.38 - STRATEGY 1 HEDGE BALANCE GRID  |  PEHLA TRADE AAP  |  ULTI TARAF $"+DoubleToString(S7_LockGapUsd,(S7_LockGapUsd==MathFloor(S7_LockGapUsd)) ? 0 : 1)+" PAR LOCK, HAR $"+DoubleToString(S7_GridGapUsd,0)+" TRADE  |  PALATNE PAR DONO TARAF BARABAR, PHIR "+DoubleToString(S7_GridLot,2)+"  |  KUL +$"+DoubleToString(S7_LockUsd,2)+" LOCK, TRAIL $"+DoubleToString(S7_TrailUsd,2)+(S7_TPCapOn ? "  |  KUL +$"+DoubleToString(S7_TPUsd,2)+" -> SAB BAND" : "  |  CAP OFF: PEAK SE $"+DoubleToString(S7_TrailUsd,2)+" GIRA -> SAB BAND")+"  |  SL NAHI"+(S7_EmergencyUsd > 0 ? "  |  AAPAAT -$"+DoubleToString(S7_EmergencyUsd,0) : ""),
        x+SC(12), y+SC(7), C'0,0,0', fs+1, QFONT);
   LblR("PFX_TITLE_R", "F6 BUY    F7 SELL    F8 CLOSE ALL", x+PW-SC(12), y+SC(8), C'0,0,0', fs);

   // ================= COLUMN 1 =================
   int yy=y0;
   Sect("SY","[1] ACTIVE PAIR & ORDER ENTRY", c1, yy);          yy+=SH+SC(6);
   int editW = MathMin(cw*55/100, SC(320));
   string es = (g_ActiveSymbol!="") ? g_ActiveSymbol : _Symbol;
   Edit(ED_SYM, es, c1+SC(10), yy, editW, SC(28), QT_DARKBTN, QT_GREEN, fs+1);
   OutBtn(BT_SYMSET, "SET", c1+SC(10)+editW+SC(8), yy, SC(90), SC(28), QT_AMBER, QT_AMBER, fs+1);
                                                                yy+=SC(28)+SC(10);
   int bw = (cw-SC(30))/2;
   OutBtn(BT_BUY,  "BUY  \x25B2", c1+SC(10),        yy, bw, SC(46), QT_GREEN, QT_GREEN, fs+3);
   OutBtn(BT_SELL, "SELL \x25BC", c1+SC(20)+bw,     yy, bw, SC(46), QT_RED,   QT_RED,   fs+3);
                                                                yy+=SC(46)+SC(10);
   int lx = c1+SC(10)+10*charW;
   Lbl ("PFX_LOT_L", DotPad("LOT SIZE",10), c1+SC(10), yy+SC(4), QT_AMBERD, fs, QFONT);
   Btn (BT_LDN,"-", lx, yy, SC(30), SC(26), QT_DARKBTN, QT_AMBER, fs+2);
   Lbl ("PFX_LOT_V","0.01", lx+SC(30)+SC(12), yy+SC(4), QT_AMBER, fs+1, QFONT);
   Btn (BT_LUP,"+", lx+SC(30)+SC(12)+6*charW, yy, SC(30), SC(26), QT_DARKBTN, QT_AMBER, fs+2);
                                                                yy+=SC(26)+SC(10);
   OutBtn(BT_CALL,"CLOSE ALL  [F8]", c1+SC(10), yy, cw-SC(20), SC(30), QT_RED, QT_RED, fs);
                                                                yy+=SC(30)+SC(12);

   Sect("GS","[2] GRID SETTINGS", c1, yy);                      yy+=SH+SC(4);
   MakeRow("GTP","TP / 0.01 LOT", c1, yy);                      yy+=RH;
   MakeRow("GGP","ADD GAP",       c1, yy);                      yy+=RH;
   MakeRow("GBT","BASKET TP",     c1, yy);                      yy+=RH;
   MakeRow("GMX","MAX ADDS",      c1, yy);                      yy+=RH;
   MakeRow("GOC","OCO PENDING",   c1, yy);                      yy+=RH;
   MakeRow("GAB","APP BRIDGE",    c1, yy);                      yy+=RH;
   MakeRow("GPL","PROFIT LOCK",   c1, yy);                      yy+=RH;
   int bottom1=yy;

   // ================= COLUMN 2 =================
   yy=y0;
   Sect("AC","[3] ACCOUNT", c2, yy);                            yy+=SH+SC(4);
   MakeRow("BAL","BALANCE",   c2, yy);                          yy+=RH;
   MakeRow("EQ", "EQUITY",    c2, yy);                          yy+=RH;
   MakeRow("DPL","DAILY P&L", c2, yy);                          yy+=RH;
   MakeRow("FPL","FLOAT P&L", c2, yy);                          yy+=RH+SC(8);

   Sect("RM","[4] RISK CONTROL", c2, yy);                       yy+=SH+SC(4);
   MakeRow("TD","TRADES TODAY", c2, yy);                        yy+=RH;
   MakeRow("DD","DAILY DD",     c2, yy);                        yy+=RH;
   MakeRow("DT","DAILY TARGET", c2, yy);                        yy+=RH+SC(8);

   Sect("LG","[5] RECENT CLOSES", c2, yy);                      yy+=SH+SC(4);
   for(int i=0;i<5;i++)
   {
      Lbl("PFX_LGT"+IntegerToString(i), "--", c2+SC(10),               yy, QT_DOTS,  fs-1, QFONT);
      Lbl("PFX_LGX"+IntegerToString(i), " ",  c2+SC(10)+10*charW,      yy, QT_WHITE, fs-1, QFONT);
      Lbl("PFX_LGP"+IntegerToString(i), " ",  c2+SC(10)+18*charW,      yy, QT_DOTS,  fs-1, QFONT);
      yy+=RH-SC(4);
   }
   int bottom2=yy;

   // ================= COLUMN 3 =================
   yy=y0;
   Sect("GM","[6] GRID MONITOR - LIVE (ANY PAIR)", c3, yy);    yy+=SH+SC(4);
   int mPair = SC(10);
   int mAdds = SC(10) + 14*charW;
   int mPL   = SC(10) + 20*charW;
   int mNext = SC(10) + 31*charW;
   Lbl("PFX_GMH0","PAIR / SIDE",  c3+mPair, yy, QT_AMBERD, fs-1, QFONT);
   Lbl("PFX_GMH1","ADDS",         c3+mAdds, yy, QT_AMBERD, fs-1, QFONT);
   Lbl("PFX_GMH2","BASKET P&L",   c3+mPL,   yy, QT_AMBERD, fs-1, QFONT);
   Lbl("PFX_GMH3","NEXT ADD",     c3+mNext, yy, QT_AMBERD, fs-1, QFONT);
   yy+=RH;
   for(int i=0;i<MAX_GRID_ROWS;i++)
   {
      string k=IntegerToString(i);
      Lbl("PFX_GMS"+k, "--", c3+mPair, yy, QT_WHITE, fs, QFONT);
      Lbl("PFX_GMA"+k, "--", c3+mAdds, yy, QT_DOTS,  fs, QFONT);
      Lbl("PFX_GMP"+k, "--", c3+mPL,   yy, QT_DOTS,  fs, QFONT);
      Lbl("PFX_GMN"+k, "--", c3+mNext, yy, QT_DOTS,  fs, QFONT);
      yy+=RH-SC(4);
   }
   int bottom3=yy;

   // ---- final panel height ----
   int bottom = MathMax(bottom1, MathMax(bottom2, bottom3));
   int PH = bottom - y + SC(10);
   Rect("PFX_BG",  x, y, PW, PH, QT_BG);
   Rect("PFX_B2",  x, y+PH-2, PW, 2, QT_BORDER);
   Rect("PFX_B3",  x, y, 2, PH, QT_BORDER);
   Rect("PFX_B4",  x+PW-2, y, 2, PH, QT_BORDER);
}

//+------------------------------------------------------------------+
//|  PANEL — UPDATE                                                   |
//+------------------------------------------------------------------+
void UpdatePanel()
{
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   double equity  = AccountInfoDouble(ACCOUNT_EQUITY);
   double floatPL = GetTotalFloatingPL();
   double eqPL    = equity - g_DayStartBalance;
   double balPL   = balance - g_DayStartBalance;

   SetV("BAL","$"+DoubleToString(balance,2), QT_WHITE);
   SetV("EQ", "$"+DoubleToString(equity,2),  QT_WHITE);
   SetV("DPL",(balPL>=0?"+$":"-$")+DoubleToString(MathAbs(balPL),2),
              balPL>=0?QT_GREEN:QT_RED);
   SetV("FPL",(floatPL>=0?"+$":"-$")+DoubleToString(MathAbs(floatPL),2),
              floatPL>=0?QT_GREEN:QT_RED);

   ObjectSetString(0,"PFX_LOT_V",OBJPROP_TEXT,DoubleToString(g_LotInput,2));

   SetV("TD", IntegerToString(g_DailyTradeCount), QT_WHITE);
   SetV("DD", (eqPL>=0?"+$":"-$")+DoubleToString(MathAbs(eqPL),2),
              eqPL<0?QT_RED:QT_WHITE);
   SetV("DT", "+$"+DoubleToString(MathMax(balPL,0),2)+" / +$"
              +DoubleToString(MaxDailyProfit,0), QT_GREEN);

   SetV("GTP","kul +$"+DoubleToString(S7_LockUsd,2)+" lock / "+(S7_TPCapOn ? "+$"+DoubleToString(S7_TPUsd,2)+" band (CAP ON)" : "CAP OFF - trail $"+DoubleToString(S7_TrailUsd,2)), QT_AMBER);
   SetV("GGP","lock $"+DoubleToString(S7_LockGapUsd,2)+" | grid $"+DoubleToString(S7_GridGapUsd,2)+" /0.01L", QT_AMBER);
   SetV("GBT","trail $"+DoubleToString(S7_TrailUsd,2)+" | SL nahi"+(S7_EmergencyUsd > 0 ? " | aapaat -$"+DoubleToString(S7_EmergencyUsd,0) : ""), QT_AMBER);
   SetV("GMX", (S7_MaxTotalLot > 0 ? "max lot "+DoubleToString(S7_MaxTotalLot,2) : "lot hadd nahi")+(S7_WaitOn && S7_WaitPairs!="" ? " | "+S7_WaitPairs+": trend+vol" : ""), QT_AMBERD);
   if(OCO_Mode==OCO_OFF) SetV("GOC","OFF", QT_AMBERD);
   else SetV("GOC",(OCO_Mode==OCO_ALL_PAIRS?"ALL":"PAIR")+" | "+IntegerToString(CountOurPendings())+" pend", QT_GREEN);
   SetV("GPL", "S1: kul trail $"+DoubleToString(S7_TrailUsd,2), QT_GREEN);
   SetV("DT", "din ki hadd nahi", QT_AMBERD);                     // v11.36: +$100 par sab band wala niyam hataya
   SetV("GAB", g_AppStatus, (g_AppStatus=="OFF") ? QT_AMBERD : (StringFind(g_AppStatus,"ON")==0 ? QT_GREEN : QT_RED));

   // ---- Grid monitor rows ----
   string symsOpen[50]; int symCount=0;
   for(int i=0;i<PositionsTotal();i++)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(!IsOurPos()) continue;
      string sym=posInfo.Symbol();
      bool found=false;
      for(int k=0;k<symCount;k++) if(symsOpen[k]==sym){found=true;break;}
      if(!found && symCount<50) symsOpen[symCount++]=sym;
   }

   for(int i=0;i<MAX_GRID_ROWS;i++)
   {
      if(i<symCount)
      {
         string sym=symsOpen[i];
         int gi = GridIndex(sym,false);
         double pl = GetSymbolFloatingPL(sym);
         string dirTxt = (gi>=0 && g_GDir[gi]==1) ? "BUY" : "SELL";
         int adds = (gi>=0) ? g_GAdds[gi] : 0;
         string addsTxt = IntegerToString(adds)+"/"+IntegerToString(Grid_MaxAdds);
         color plC = pl>=0?QT_GREEN:QT_RED;
         if(gi>=0 && g_GAdds[gi]>=Grid_MaxAdds) plC = QT_AMBER; // maxed out, waiting for TP

         ObjectSetString(0,"PFX_GMS"+IntegerToString(i),OBJPROP_TEXT, sym+" "+dirTxt);
         ObjectSetInteger(0,"PFX_GMS"+IntegerToString(i),OBJPROP_COLOR,QT_WHITE);   // v11.21
         ObjectSetString(0,"PFX_GMA"+IntegerToString(i),OBJPROP_TEXT, addsTxt);
         ObjectSetString(0,"PFX_GMP"+IntegerToString(i),OBJPROP_TEXT,
                        (pl>=0?"+$":"-$")+DoubleToString(MathAbs(pl),2));
         ObjectSetInteger(0,"PFX_GMP"+IntegerToString(i),OBJPROP_COLOR,plC);
         string nxt;
         if(adds>=Grid_MaxAdds) nxt="MAXED";
         else if(UsePriceDistanceGap && gi>=0 && g_GEntry[gi]>0)
         {
            double step = (adds+1)*GridGapDistance(sym);   // v5.8
            double lvl  = (g_GDir[gi]==1) ? g_GEntry[gi]-step : g_GEntry[gi]+step;
            nxt = DoubleToString(lvl,(int)SymbolInfoInteger(sym,SYMBOL_DIGITS));
         }
         else nxt = "-$"+DoubleToString((adds+1)*Grid_Gap_Dollar,0);
         ObjectSetString(0,"PFX_GMN"+IntegerToString(i),OBJPROP_TEXT,nxt);
         ObjectSetInteger(0,"PFX_GMN"+IntegerToString(i),OBJPROP_COLOR,(adds>=Grid_MaxAdds)?QT_AMBER:QT_WHITE);
      }
      else
      {
         ObjectSetString(0,"PFX_GMS"+IntegerToString(i),OBJPROP_TEXT,"--");
         ObjectSetInteger(0,"PFX_GMS"+IntegerToString(i),OBJPROP_COLOR,QT_WHITE);
         ObjectSetString(0,"PFX_GMA"+IntegerToString(i),OBJPROP_TEXT,"--");
         ObjectSetString(0,"PFX_GMP"+IntegerToString(i),OBJPROP_TEXT,"--");
         ObjectSetInteger(0,"PFX_GMP"+IntegerToString(i),OBJPROP_COLOR,QT_DOTS);
         ObjectSetString(0,"PFX_GMN"+IntegerToString(i),OBJPROP_TEXT,"--");
         ObjectSetInteger(0,"PFX_GMN"+IntegerToString(i),OBJPROP_COLOR,QT_DOTS);
      }
   }
   // v11.21 USER: S6 MANUAL - khali rows me "poora cycle band hone me kitne $ baaki"
   {
      double tgt = S7_TPCapOn ? S7_TPUsd : S7_LockUsd;            // v11.30: cap off -> lock tak
      int r = symCount + 1;                                       // ek khali row chhod kar
      for(int q=0; q<symCount && r+3 < MAX_GRID_ROWS; q++)
      {
         int k = -1; for(int j=0; j<g_MnlPN; j++) if(g_MnlPSym[j]==symsOpen[q]){ k = j; break; }
         if(k < 0 || TimeCurrent() - g_MnlPAt[k] > 30) continue;
         double nt = g_MnlPNet[k], bk = tgt - nt;
         string L[4], V[4]; color C[4];
         L[0] = "CYCLE "+symsOpen[q];      V[0] = (g_MnlPSt[k] != "") ? g_MnlPSt[k] : (g_MnlPLock[k] ? "LOCK LAGA | TP "+IntegerToString(g_MnlPTP[k]) : "LOCK NAHI");  C[0] = QT_AMBER;
         L[1] = "ABHI SAB BAND";           V[1] = (nt>=0?"+$":"-$")+DoubleToString(MathAbs(nt),2);                               C[1] = nt>=0 ? QT_GREEN : QT_RED;
         L[2] = "BAAKI (+$"+DoubleToString(tgt,2)+" TAK)"; V[2] = bk > 0 ? "$"+DoubleToString(bk,2) : "PURA - BAND";      C[2] = bk > 0 ? QT_AMBER : QT_GREEN;
         L[3] = "PAKKA / KHULE";           V[3] = (g_MnlPReal[k]>=0?"+$":"-$")+DoubleToString(MathAbs(g_MnlPReal[k]),2)+" / "+(g_MnlPOpen[k]>=0?"+$":"-$")+DoubleToString(MathAbs(g_MnlPOpen[k]),2);
         C[3] = QT_WHITE;
         for(int m=0; m<4; m++, r++)
         {
            string ix = IntegerToString(r);
            ObjectSetString (0,"PFX_GMS"+ix,OBJPROP_TEXT, L[m]);
            ObjectSetInteger(0,"PFX_GMS"+ix,OBJPROP_COLOR, m==0 ? QT_AMBER : QT_AMBERD);
            ObjectSetString (0,"PFX_GMA"+ix,OBJPROP_TEXT, "");
            ObjectSetString (0,"PFX_GMP"+ix,OBJPROP_TEXT, V[m]);
            ObjectSetInteger(0,"PFX_GMP"+ix,OBJPROP_COLOR, C[m]);
            ObjectSetString (0,"PFX_GMN"+ix,OBJPROP_TEXT, "");
         }
         r++;                                                     // agle pair se pehle ek khali row
      }
   }

   // ---- recent closes log ----
   for(int i=0;i<5;i++)
   {
      string n1="PFX_LGT"+IntegerToString(i);
      string n2="PFX_LGX"+IntegerToString(i);
      string n3="PFX_LGP"+IntegerToString(i);
      if(i<g_LogN)
      {
         ObjectSetString(0,n1,OBJPROP_TEXT,g_LogTime[i]);
         ObjectSetString(0,n2,OBJPROP_TEXT,g_LogText[i]);
         ObjectSetString(0,n3,OBJPROP_TEXT,(g_LogPL[i]>=0?"+$":"-$")+DoubleToString(MathAbs(g_LogPL[i]),2));
         ObjectSetInteger(0,n3,OBJPROP_COLOR,g_LogPL[i]>=0?QT_GREEN:QT_RED);
      }
      else
      {
         ObjectSetString(0,n1,OBJPROP_TEXT,"--");
         ObjectSetString(0,n2,OBJPROP_TEXT," ");
         ObjectSetString(0,n3,OBJPROP_TEXT," ");
      }
   }

   ChartRedraw(0);
}

//+------------------------------------------------------------------+
//|  UI PRIMITIVES                                                     |
//+------------------------------------------------------------------+
void Rect(string n,int x,int y,int w,int h,color c)
{
   if(ObjectFind(0,n)<0)
      ObjectCreate(0,n,OBJ_RECTANGLE_LABEL,0,0,0);
   ObjectSetInteger(0,n,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,n,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,n,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,n,OBJPROP_YSIZE,h);
   ObjectSetInteger(0,n,OBJPROP_BGCOLOR,c);
   ObjectSetInteger(0,n,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   ObjectSetInteger(0,n,OBJPROP_COLOR,c);
   ObjectSetInteger(0,n,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,n,OBJPROP_BACK,false);
   ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
}

void Lbl(string n,string t,int x,int y,color c,int f,string font)
{
   if(ObjectFind(0,n)<0)
      ObjectCreate(0,n,OBJ_LABEL,0,0,0);
   ObjectSetInteger(0,n,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,n,OBJPROP_YDISTANCE,y);
   ObjectSetString(0,n,OBJPROP_TEXT,t);
   ObjectSetInteger(0,n,OBJPROP_COLOR,c);
   ObjectSetInteger(0,n,OBJPROP_FONTSIZE,f);
   ObjectSetString(0,n,OBJPROP_FONT,font);
   ObjectSetInteger(0,n,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
}

void LblR(string n,string t,int x,int y,color c,int f)
{
   Lbl(n,t,x,y,c,f,QFONT);
   ObjectSetInteger(0,n,OBJPROP_ANCHOR,ANCHOR_RIGHT_UPPER);
}

void Btn(string n,string t,int x,int y,int w,int h,color bg,color fg,int f)
{
   if(ObjectFind(0,n)<0)
      ObjectCreate(0,n,OBJ_BUTTON,0,0,0);
   ObjectSetInteger(0,n,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,n,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,n,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,n,OBJPROP_YSIZE,h);
   ObjectSetString(0,n,OBJPROP_TEXT,t);
   ObjectSetInteger(0,n,OBJPROP_COLOR,fg);
   ObjectSetInteger(0,n,OBJPROP_BGCOLOR,bg);
   ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,bg);
   ObjectSetInteger(0,n,OBJPROP_FONTSIZE,f);
   ObjectSetString(0,n,OBJPROP_FONT,QFONT);
   ObjectSetInteger(0,n,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
}

void Edit(string n,string t,int x,int y,int w,int h,color bg,color fg,int f)
{
   if(ObjectFind(0,n)<0)
      ObjectCreate(0,n,OBJ_EDIT,0,0,0);
   ObjectSetInteger(0,n,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,n,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,n,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,n,OBJPROP_YSIZE,h);
   ObjectSetString(0,n,OBJPROP_TEXT,t);
   ObjectSetInteger(0,n,OBJPROP_COLOR,fg);
   ObjectSetInteger(0,n,OBJPROP_BGCOLOR,bg);
   ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,QT_AMBERD);
   ObjectSetInteger(0,n,OBJPROP_FONTSIZE,f);
   ObjectSetString(0,n,OBJPROP_FONT,QFONT);
   ObjectSetInteger(0,n,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,n,OBJPROP_ALIGN,ALIGN_CENTER);
   ObjectSetInteger(0,n,OBJPROP_SELECTABLE,true);
}

//+------------------------------------------------------------------+
//|  END PERSONAL FX v11.24 — STRATEGY 1 GRID / 2 SL / 3 SCALP / 6 HEDGE |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//|  v11.37 S1 RECORD -> app "S1 LIVE" (v11.38: s6live/<key>/a/<login>/s1/) |
//|  Sirf data bhejta hai - trade ke niyam par koi asar nahi.         |
//+------------------------------------------------------------------+
string   g_S1LvSym[20]; ulong g_S1LvAt[20]; int g_S1LvN = 0;
long S1Off() { return (long)(TimeCurrent() - TimeGMT()); }        // server - GMT (sec)
string S1Ms(datetime t) { return t > 0 ? IntegerToString(((long)t - S1Off())*1000) : "0"; }

void S1LivePut(string sym, double bsk, double rz, int nB, int nS, double lB, double lS, bool arm, double peak, double cMin,
               double nxB, double nxS, double nbLot, double nsLot, int dg, double bid, int fDir, double fLvl, string note)
{
   if(!S6LiveBase() || MQLInfoInteger(MQL_TESTER)) return;
   int k = -1; for(int i=0; i<g_S1LvN; i++) if(g_S1LvSym[i]==sym){ k = i; break; }
   if(k < 0){ if(g_S1LvN >= 20) return; k = g_S1LvN++; g_S1LvSym[k] = sym; g_S1LvAt[k] = 0; }
   ulong now = GetTickCount64();
   if(g_S1LvAt[k] != 0 && now - g_S1LvAt[k] < (ulong)MathMax(2, S6_LivePushSec)*1000) return;
   g_S1LvAt[k] = now;
   string gK = S7Gv("K",sym);
   bool lk = GlobalVariableCheck(gK);
   double fl = arm ? MathMax(S7_LockUsd, peak - S7_TrailUsd) : 0;
   string b = "{\"state\":\"RUN\",\"at\":"+IntegerToString((long)TimeGMT()*1000)+",\"sym\":\""+AppJsonSafe(sym)+"\",\"dg\":"+IntegerToString(dg)
            + ",\"bid\":"+DoubleToString(bid,dg)+",\"dir\":"+IntegerToString(fDir)+",\"lvl\":"+DoubleToString(fLvl,dg)
            + ",\"start\":"+S1Ms((datetime)S6GvGet(S7Gv("S",sym)))+",\"kul\":"+DoubleToString(bsk,2)+",\"rz\":"+DoubleToString(rz,2)
            + ",\"nB\":"+IntegerToString(nB)+",\"nS\":"+IntegerToString(nS)+",\"lB\":"+DoubleToString(lB,2)+",\"lS\":"+DoubleToString(lS,2)
            + ",\"arm\":"+(arm ? "true" : "false")+",\"peak\":"+DoubleToString(peak > -1e8 ? peak : 0,2)+",\"floor\":"+DoubleToString(fl,2)
            + ",\"min\":"+DoubleToString(cMin,2)+",\"lock\":"+(lk ? "true" : "false")+",\"lockAt\":"+(lk ? S1Ms((datetime)S6GvGet(gK)) : "0")
            + ",\"dd\":"+(lk ? DoubleToString(S6GvGet(S7Gv("J",sym)),2) : "0")+",\"maxLot\":"+DoubleToString(S6GvGet(S7Gv("G",sym)),2)
            + ",\"maxN\":"+IntegerToString((int)S6GvGet(S7Gv("N",sym)))
            + ",\"nxB\":"+DoubleToString(nxB,dg)+",\"nxS\":"+DoubleToString(nxS,dg)+",\"nbLot\":"+DoubleToString(nbLot,2)+",\"nsLot\":"+DoubleToString(nsLot,2)
            + ",\"lg\":"+DoubleToString(S7_LockGapUsd,2)+",\"cap\":"+(S7_TPCapOn ? DoubleToString(S7_TPUsd,2) : "0")+",\"note\":\""+AppJsonSafe(note)+"\"}";
   S6LvPut(S1A("s1/live/"+S6LvKey(sym)), b);
}

// trade ka malik: haath / panel / app / grid / band (smart close)
string S1Src(long mg, string cm, long rs)
{
   if(StringFind(cm,"PFX7B")==0 || StringFind(cm,"PFX7S")==0) return "GRID";
   if(StringFind(cm,"PFXCX")==0) return "BAND";
   if(StringFind(cm,"PFXA")==0) return "APP";
   if(StringFind(cm,"PFX_MANUAL")==0) return "PANEL";
   if(mg == 0) return rs==DEAL_REASON_MOBILE ? "HAATH-PHONE" : rs==DEAL_REASON_WEB ? "HAATH-WEB" : "HAATH";
   return "EA";
}

// cycle band: CSV line + har trade (HistorySelect S7Report kar chuka)
void S1CycPut(string sym, datetime cs, string ln)
{
   if(!S6LiveBase() || MQLInfoInteger(MQL_TESTER)) return;
   ulong pid[]; long tO[], tC[], mgA[], rsA[]; int dA[]; double vA[], pA[], pcA[], plA[]; string cmA[]; int np = 0;
   for(int i=0; i<HistoryDealsTotal(); i++)
   {
      ulong d = HistoryDealGetTicket(i);
      if(d == 0 || HistoryDealGetString(d, DEAL_SYMBOL) != sym) continue;
      ulong p = (ulong)HistoryDealGetInteger(d, DEAL_POSITION_ID);
      if(p == 0) continue;
      long ot = HistoryOrderGetInteger(p, ORDER_TIME_DONE);
      if(ot <= 0 || (datetime)ot < cs - 1) continue;
      long om = HistoryOrderGetInteger(p, ORDER_MAGIC);
      if(om != MagicNumber && !(ManageManualTrades && om == 0)) continue;
      string oc = HistoryOrderGetString(p, ORDER_COMMENT);
      if(StringFind(oc,"PFXP")==0 || StringFind(oc,"PFXN")==0 || StringFind(oc,"PFXO")==0) continue;
      int k = -1; for(int q=0; q<np; q++) if(pid[q]==p){ k = q; break; }
      if(k < 0)
      {
         if(np >= 80) continue;
         k = np++;
         ArrayResize(pid,np); ArrayResize(tO,np); ArrayResize(tC,np); ArrayResize(mgA,np); ArrayResize(rsA,np); ArrayResize(dA,np);
         ArrayResize(vA,np); ArrayResize(pA,np); ArrayResize(pcA,np); ArrayResize(plA,np); ArrayResize(cmA,np);
         pid[k] = p; tO[k] = 0; tC[k] = 0; mgA[k] = om; rsA[k] = -1; dA[k] = 0; vA[k] = 0; pA[k] = 0; pcA[k] = 0; plA[k] = 0; cmA[k] = oc;
      }
      long en = HistoryDealGetInteger(d, DEAL_ENTRY);
      long ms = HistoryDealGetInteger(d, DEAL_TIME_MSC);
      if(en == DEAL_ENTRY_IN)
      {
         tO[k] = ms; dA[k] = (HistoryDealGetInteger(d, DEAL_TYPE)==DEAL_TYPE_BUY) ? 1 : -1;
         vA[k] = HistoryDealGetDouble(d, DEAL_VOLUME); pA[k] = HistoryDealGetDouble(d, DEAL_PRICE); rsA[k] = HistoryDealGetInteger(d, DEAL_REASON);
      }
      else { plA[k] += S7DealUsd(d); tC[k] = ms; pcA[k] = HistoryDealGetDouble(d, DEAL_PRICE); }
   }
   int dg = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);
   long off = S1Off()*1000;
   string ps = "";
   for(int q=0; q<np; q++)
      ps += (q>0 ? "," : "")+"{\"t\":"+IntegerToString(tO[q] > 0 ? tO[q]-off : 0)+",\"d\":"+IntegerToString(dA[q])+",\"v\":"+DoubleToString(vA[q],2)
          + ",\"p\":"+DoubleToString(pA[q],dg)+",\"src\":\""+S1Src(mgA[q], cmA[q], rsA[q])+"\",\"pl\":"+DoubleToString(plA[q],2)
          + ",\"tc\":"+IntegerToString(tC[q] > 0 ? tC[q]-off : 0)+",\"pc\":"+DoubleToString(pcA[q],dg)+"}";
   string id = IntegerToString((long)cs)+"_"+S6LvKey(sym);
   S6LvPut(S1A("s1/cyc/"+id), "{\"at\":"+IntegerToString((long)TimeGMT()*1000)+",\"sym\":\""+AppJsonSafe(sym)+"\",\"start\":"+S1Ms(cs)+",\"row\":\""+AppJsonSafe(ln)+"\",\"pos\":["+ps+"]}");
   S6LvPut(S1A("s1/live/"+S6LvKey(sym)), "{\"state\":\"IDLE\",\"at\":"+IntegerToString((long)TimeGMT()*1000)+",\"sym\":\""+AppJsonSafe(sym)+"\",\"last\":\""+id+"\"}");
   S1CsvPush();
}

// poori cycle CSV (purani bhi) -> s1/csv (header + aakhri 1500 line)
void S1CsvPush()
{
   if(!S6LiveBase() || !S7_CycleLog || MQLInfoInteger(MQL_TESTER)) return;
   int h = FileOpen(S7CycFile(), FILE_READ|FILE_TXT|FILE_ANSI|FILE_COMMON|FILE_SHARE_READ|FILE_SHARE_WRITE);
   if(h == INVALID_HANDLE) return;
   string rows[]; int n = 0;
   while(!FileIsEnding(h))
   {
      string l = FileReadString(h);
      StringTrimRight(l); StringTrimLeft(l);
      if(l == "") continue;
      ArrayResize(rows, n+1); rows[n++] = l;
   }
   FileClose(h);
   if(n == 0) return;
   string b = "[\""+AppJsonSafe(rows[0])+"\"";
   for(int i=MathMax(1, n-1500); i<n; i++) b += ",\""+AppJsonSafe(rows[i])+"\"";
   S6LvPut(S1A("s1/csv"), b+"]");
}

