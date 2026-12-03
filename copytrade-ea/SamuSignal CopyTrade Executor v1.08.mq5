//+------------------------------------------------------------------+
//|  SamuSignal CopyTrade Executor v1.08                              |
//|  Ankush New Vision                                                |
//+------------------------------------------------------------------+
//  KAAM:
//   Ye EA APNE account (master password) wale MT5 terminal me lagta hai.
//   Reader EA jo file likhta hai (<Common>\Files\SamuCopy\master.txt)
//   usko padh kar wahi trades is account pe kholta / SL-TP badalta /
//   band karta hai. Internet ka koi kaam isme nahi — sab local file se,
//   isliye copy turant hoti hai.
//
//   Settings SamuSignal app ke COPY tab se aati hain (Bridge EA unhe
//   Firebase se <Common>\Files\SamuCopy\config.json me rakhta hai).
//   Status bhi yahi EA status.json me likhta hai, Bridge usko app tak
//   bhejta hai.
//
//  SURAKSHA NIYAM:
//   * Source ka data 6 sec se purana ho / source disconnected ho
//     -> kuch nahi karta (na khole, na band kare).
//   * Source account ka login badal jaye -> purane copied trades ko
//     khud band nahi karta, sirf warning deta hai.
//   * Apne account pe copied trade SL/TP/manual se band ho jaye ->
//     wo source trade dobara copy NAHI hota.
//   * Copy OFF -> naye trade nahi khulte, par pehle se copied trades
//     ka SL/TP aur close sync chalta rehta hai.
//   * Source trade band dikhne ke baad 3 alag snapshots me confirm
//     hone par hi yahan band hota hai (galti se close nahi).
//
//  CHANGELOG
//   v1.08  (03-Dec-2026)  FIX: copied PENDING bhar ke trade bana, usi pal order bhi na
//                         dikha aur position bhi abhi na dikhi -> "band/delete (manual)"
//                         maan ke chhod deta tha -> wo trade master band hone par bhi
//                         khula reh jaata tha (03 Dec, buy 0.02 @3752.996). Ab: (1) order
//                         history me FILLED ho to uski position se joda; (2) gayab hone
//                         par 5 sec ruk ke hi "manual" maanta; (3) har 5 sec "CP#" comment
//                         wale bina-nigrani trade wapas jodta (source band ho to band).
//   v1.07  (02-Dec-2026)  SAMUSIGNAL AI Copy Manager ke liye: InpFolder (apna
//                         config/status folder) + InpMasterDir (master file =
//                         <MasterDir>\m_<srcLogin>\master.txt, srcLogin app se).
//                         Ek VPS pe kai master/slave saath. Login abhi 0 ho
//                         (terminal abhi connect ho raha) to login aane tak rukta.
//                         Default inputs = pehle jaisa, purane COPY tab par asar nahi.
//   v1.06  (30-Sep-2026)  FLOATING WATCH: source (equity-balance) aur mere copied
//                         trades ka floating har 0.5 sec dekha jata hai; din ka
//                         sabse bura floating + time yaad (restart-safe). Band hue
//                         copied trades (7 din) ka sabse bura / sabse accha
//                         floating M1 candles se — purane trades ka bhi. Har din
//                         ka "sab trades mila ke" sabse bura floating (lagbhag).
//                         Sab status.json ("fl", rows me smx/dmx) se app me.
//   v1.05  (30-Sep-2026)  1) Lot setting badle (ya EA start ho) to pehle se lage
//                         copied PENDING naye lot se dobara lagte hain — MT5 pending
//                         ka lot badalne nahi deta, isliye delete + same price pe
//                         naya. 2) Filter/symbol settings badle to pehle skip hue
//                         pending ki list saaf — ab allowed hon to turant lagenge.
//   v1.04  (29-Sep-2026)  FIX: "Max Positions" me ab sirf KHULE trades gine jaate
//                         hain. Pehle copied pending orders bhi gine jaate the —
//                         8 pending lage hon aur limit 3 ho to source ke naye
//                         trade "MAXPOS" skip ho jaate the.
//   v1.03  (28-Sep-2026)  SYMBOL FILTER: "Sirf ye copy" (allow) / "Ye mat copy"
//                         (block) list app se (symMode / symList). Naam ka base
//                         milta hai — XAUUSD likho to XAUUSD#, XAUUSD+, XAUUSDm,
//                         GOLD sab. Trades + pending dono pe. Filter se chhoote
//                         trade "SKIP:FILTER". Pehle se copied trades pe asar nahi.
//   v1.02  (28-Sep-2026)  PENDING ORDERS BHI COPY: source ka Buy/Sell Stop/Limit
//                         apne account pe same price/SL/TP se lagta hai. Source
//                         price/SL/TP badle -> yahan badle. Source hataye/expire
//                         -> yahan delete. Source trigger ho aur yahan na ho ->
//                         pending delete + market copy. Copy OFF / loss limit
//                         -> copied pending delete. App me "Pending bhi copy"
//                         switch (copyPend). Stop-Limit orders copy nahi hote.
//   v1.01  (28-Sep-2026)  Source ke pending orders (Reader v1.01 ki "O|" lines)
//                         padh kar status.json me "pend" list — app me dikhte
//                         hain. Pending copy NAHI hote; trigger ho kar position
//                         bante hi copy hote hain (pehle jaisa). Reader v1.00
//                         ki purani file bhi chalti hai.
//   v1.00  (27-Sep-2026)  Pehla build — open/close/partial/SL-TP sync,
//                         4 lot modes, reverse, symbol mapping + auto
//                         suffix, purane trades skip, price-deviation
//                         guard, max positions, copy-loss $ limit,
//                         CLOSEALL / RESETDD commands, restart-safe
//                         state file, status.json for app.
//+------------------------------------------------------------------+
#property copyright "Ankush New Vision"
#property version   "1.08"
#property description "SamuSignal CopyTrade — Reader ki file se trades apne account pe copy karta hai. Settings SamuSignal app ke COPY tab se."

#include <Trade\Trade.mqh>

enum ENUM_CP_LOT
  {
   CP_LOT_SAME  = 0,   // Same lot jitna source
   CP_LOT_MULT  = 1,   // Source lot x Multiplier
   CP_LOT_FIXED = 2,   // Fixed lot har trade
   CP_LOT_RATIO = 3    // Balance ke hisaab se (x Multiplier)
  };

input group "=== Basic ==="
input long   InpMagic        = 770077;  // Copied trades ka magic number
input int    InpTimerMs      = 250;     // Kitni der me check kare (ms)
input int    InpStaleSec     = 6;       // Source data kitna purana chalega (sec)
input int    InpSlippagePts  = 100;     // Max slippage (points)
input bool   InpUseAppConfig = true;    // true = settings SamuSignal app se

input group "=== Sirf tab jab UseAppConfig = false ==="
input bool        InpCopyOn   = false;        // Copy ON
input ENUM_CP_LOT InpLotMode  = CP_LOT_SAME;  // Lot mode
input double      InpMult     = 1.0;          // Multiplier
input double      InpFixLot   = 0.01;         // Fixed lot
input double      InpMaxLot   = 1.0;          // Ek trade ka max lot
input bool        InpReverse  = false;        // Ulta copy (BUY->SELL)
input bool        InpCopySLTP = true;         // SL/TP bhi copy
input bool        InpCopyOld  = false;        // ON karte waqt khule purane trades bhi copy
input bool        InpCopyPend = true;         // Pending orders bhi copy
input double      InpMaxDev   = 0;            // Max price farak (price me, 0=off)
input int         InpMaxPos   = 50;           // Max copied positions
input double      InpDDUsd    = 0;            // Copy loss limit $ (0=off)
input bool        InpDDClose  = false;        // Limit pe sab copied band
input string      InpSymMap   = "";           // Symbol map: XAUUSD+=XAUUSDm;EURUSD+=EURUSDm
input string      InpSuffix   = "";           // Mere broker ka suffix (m, .sc ...)
input int         InpSymMode  = 0;            // Symbol filter: 0=sab, 1=sirf list wale, 2=list wale chhodo
input string      InpSymList  = "";           // Filter list: XAUUSD,BTCUSD
input long        InpSrcLogin = 0;            // Source login check (0 = koi bhi)

input group "=== Copy Manager (SAMUSIGNAL AI) — haath se mat badlo ==="
input string      InpFolder    = "SamuCopy"; // Apna folder (config/status)
input string      InpMasterDir = "";         // Khaali = <Folder>\master.txt; warna <MasterDir>\m_<srcLogin>\master.txt

//---------------------------------------------------------------------
string CP_FOLDER = "SamuCopy";
string F_MASTER  = "SamuCopy\\master.txt";
string F_CONFIG  = "SamuCopy\\config.json";
string F_STATUS  = "SamuCopy\\status.json";
string F_STTMP   = "SamuCopy\\status.tmp";
bool   g_waitLogin = false;
uint   lastRecover = 0;
const string EA_VER    = "1.08";

CTrade trade;

//--- config
bool   cOn = false, cReverse = false, cSLTP = true, cOld = false, cDDClose = false, cPend = true;
int    cLotMode = 0, cMaxPos = 50;
double cMult = 1.0, cFix = 0.01, cMaxLot = 1.0, cMaxDev = 0, cDDUsd = 0, cCmdId = 0;
long   cSrcLogin = 0;
string cSymMap = "", cSuffix = "", cCmd = "";
int    cSymMode = 0;          // 0 = sab, 1 = sirf list, 2 = list chhodo
string cSymList = "";
bool   cLoaded = false;
long   cfgAt = 0;
string cfgRawLast = "";

//--- source header
long   hSeq = 0, hLocal = 0, hLogin = 0, hSrv = 0;
string hServer = "";
double hBal = 0, hEq = 0;
bool   hConn = false, hTrade = false, hOk = false;

//--- source positions
struct SrcPos
  {
   ulong  tk;
   string sym;
   int    type;
   double vol;
   double open;
   double sl;
   double tp;
   long   time;
   long   magic;
   double pl;
  };
SrcPos SP[];
int    SPn = 0;

//--- source pending orders (sirf dikhane ke liye)
struct PendO
  {
   ulong  tk;
   string sym;
   int    type;
   double vol;
   double price;
   double sl;
   double tp;
   long   exp;
   long   setup;
  };
PendO  PO[];
int    POn = 0;

//--- map: source ticket -> meri position
struct MapE
  {
   ulong  src;
   ulong  dst;
   double srcVol0;
   double dstVol0;
   string dsym;
   int    miss;
   uint   lastMod;
  };
MapE   MP[];
int    MPn = 0;
long   mapLogin = 0;

//--- skip list (ye source tickets kabhi copy nahi honge)
ulong  SKt[];
string SKw[];
int    SKn = 0;

//--- fail retry
ulong  FLt[];
int    FLc[];
uint   FLa[];
int    FLn = 0;

//--- pending ke liye alag skip/fail (inse position copy nahi rukti)
ulong  PKt[];
int    PKn = 0;
ulong  PFt[];
int    PFc[];
uint   PFa[];
int    PFn = 0;

//--- symbol cache
string SCs[];
string SCd[];
int    SCn = 0;

//--- misc
bool   ddTrip = false;
long   startSrv = 0;
long   lastSeqEval = 0;
uint   lastCfgRead = 0, lastStatus = 0, lastPanel = 0;
string warnMsg = "";
string LOG[];
int    LOGn = 0;
double lastCmdDone = 0;
long   myLogin = 0;
bool   prevOn = false;
string lastLotSig = "", lastFSig = "";
bool   resizePend = true;          // start pe ek baar: purane pending ka lot check
ulong  RZt[];                      // resize ke liye hataye gaye (OLD check se chhoot)
int    RZn = 0;

//+------------------------------------------------------------------+
//| LOG                                                              |
//+------------------------------------------------------------------+
void Log(const string m)
  {
   string line = TimeToString(TimeLocal(), TIME_SECONDS) + " " + m;
   Print("SamuCopy: ", m);
   if(LOGn < 25)
     {
      ArrayResize(LOG, LOGn + 1);
      LOG[LOGn] = line;
      LOGn++;
     }
   else
     {
      for(int i = 1; i < LOGn; i++) LOG[i - 1] = LOG[i];
      LOG[LOGn - 1] = line;
     }
  }

//+------------------------------------------------------------------+
//| helpers                                                          |
//+------------------------------------------------------------------+
string Trim(string s)
  {
   StringTrimLeft(s);
   StringTrimRight(s);
   return s;
  }

string Upper(string s)
  {
   StringToUpper(s);
   return s;
  }

string GVName(const string what) { return "SamuCopy_" + what + "_" + IntegerToString(myLogin); }

string JEsc(string s)
  {
   StringReplace(s, "\\", "\\\\");
   StringReplace(s, "\"", "\\\"");
   StringReplace(s, "\r", " ");
   StringReplace(s, "\n", " ");
   return s;
  }

//--- flat JSON se ek value nikalo ("" = nahi mili)
string JRaw(const string &js, const string key, bool &found)
  {
   found = false;
   string pat = "\"" + key + "\":";
   int p = StringFind(js, pat);
   if(p < 0) return "";
   found = true;
   int len = StringLen(js);
   p += StringLen(pat);
   while(p < len && StringGetCharacter(js, p) == ' ') p++;
   if(p >= len) return "";
   if(StringGetCharacter(js, p) == '"')
     {
      string out = "";
      p++;
      while(p < len)
        {
         ushort c = StringGetCharacter(js, p);
         if(c == '\\' && p + 1 < len)
           {
            ushort n = StringGetCharacter(js, p + 1);
            if(n == 'n') out += "\n";
            else if(n == 't') out += " ";
            else out += ShortToString(n);
            p += 2;
            continue;
           }
         if(c == '"') break;
         out += ShortToString(c);
         p++;
        }
      return out;
     }
   int e = p;
   while(e < len)
     {
      ushort c = StringGetCharacter(js, e);
      if(c == ',' || c == '}' || c == ']') break;
      e++;
     }
   return Trim(StringSubstr(js, p, e - p));
  }

bool JBool(const string &js, const string key, const bool def)
  {
   bool f;
   string r = JRaw(js, key, f);
   if(!f) return def;
   if(r == "true" || r == "1") return true;
   if(r == "false" || r == "0") return false;
   return def;
  }

double JNum(const string &js, const string key, const double def)
  {
   bool f;
   string r = JRaw(js, key, f);
   if(!f || r == "" || r == "null") return def;
   return StringToDouble(r);
  }

string JStr(const string &js, const string key, const string def)
  {
   bool f;
   string r = JRaw(js, key, f);
   if(!f || r == "null") return def;
   return r;
  }

//--- file ko UTF-8 text ki tarah padho
bool ReadFileText(const string name, string &out)
  {
   out = "";
   if(!FileIsExist(name, FILE_COMMON)) return false;
   int h = FileOpen(name, FILE_READ | FILE_BIN | FILE_COMMON | FILE_SHARE_READ | FILE_SHARE_WRITE);
   if(h == INVALID_HANDLE) return false;
   int sz = (int)FileSize(h);
   uchar buf[];
   if(sz > 0)
     {
      ArrayResize(buf, sz);
      FileReadArray(h, buf, 0, sz);
      out = CharArrayToString(buf, 0, sz, CP_UTF8);
     }
   FileClose(h);
   return true;
  }

bool WriteFileText(const string tmp, const string name, const string text)
  {
   uchar buf[];
   int n = StringToCharArray(text, buf, 0, -1, CP_UTF8);
   if(n > 0) ArrayResize(buf, n - 1);          // aakhri \0 hatao
   int h = FileOpen(tmp, FILE_WRITE | FILE_BIN | FILE_COMMON);
   if(h == INVALID_HANDLE) return false;
   FileWriteArray(h, buf);
   FileClose(h);
   return FileMove(tmp, FILE_COMMON, name, FILE_COMMON | FILE_REWRITE);
  }

//+------------------------------------------------------------------+
//| CONFIG                                                           |
//+------------------------------------------------------------------+
void InputsToCfg()
  {
   cOn = InpCopyOn; cLotMode = (int)InpLotMode; cMult = InpMult; cFix = InpFixLot;
   cMaxLot = InpMaxLot; cReverse = InpReverse; cSLTP = InpCopySLTP; cOld = InpCopyOld; cPend = InpCopyPend;
   cMaxDev = InpMaxDev; cMaxPos = InpMaxPos; cDDUsd = InpDDUsd; cDDClose = InpDDClose;
   if(cSymMap != InpSymMap || cSuffix != InpSuffix) SCn = 0;
   cSymMap = InpSymMap; cSuffix = InpSuffix; cSrcLogin = InpSrcLogin;
   cSymMode = InpSymMode; cSymList = InpSymList;
   cLoaded = true;
  }

void SetMasterPath()
  {
   if(StringLen(InpMasterDir) == 0) return;
   string p = InpMasterDir + "\\m_" + IntegerToString(cSrcLogin) + "\\master.txt";
   if(cSrcLogin <= 0) p = InpMasterDir + "\\m_none\\master.txt";
   if(p != F_MASTER) { F_MASTER = p; Log("Master file: " + p); }
  }

void ReadConfig()
  {
   string js;
   if(!ReadFileText(F_CONFIG, js)) return;
   if(StringLen(js) < 2 || js == cfgRawLast) return;
   cfgRawLast = js;

   cOn      = JBool(js, "on", false);
   string lm = Upper(JStr(js, "lotMode", "SAME"));
   cLotMode = (lm == "MULT" ? CP_LOT_MULT : lm == "FIXED" ? CP_LOT_FIXED : lm == "RATIO" ? CP_LOT_RATIO : CP_LOT_SAME);
   cMult    = JNum(js, "mult", 1.0);    if(cMult <= 0) cMult = 1.0;
   cFix     = JNum(js, "fixLot", 0.01); if(cFix <= 0) cFix = 0.01;
   cMaxLot  = JNum(js, "maxLot", 1.0);  if(cMaxLot <= 0) cMaxLot = 1.0;
   cReverse = JBool(js, "reverse", false);
   cSLTP    = JBool(js, "sltp", true);
   cOld     = JBool(js, "copyOld", false);
   cPend    = JBool(js, "copyPend", true);
   cMaxDev  = JNum(js, "maxDev", 0);
   cMaxPos  = (int)JNum(js, "maxPos", 50); if(cMaxPos <= 0) cMaxPos = 50;
   cDDUsd   = MathAbs(JNum(js, "ddUsd", 0));
   cDDClose = JBool(js, "ddClose", false);
   string sm = JStr(js, "symMap", "");
   string sf = Trim(JStr(js, "suffix", ""));
   if(sm != cSymMap || sf != cSuffix) SCn = 0;     // mapping badla -> cache saaf
   cSymMap  = sm;
   cSuffix  = sf;
   cSrcLogin = (long)StringToInteger(JStr(js, "srcLogin", "0"));
   string smd = Upper(JStr(js, "symMode", "ALL"));
   int newMode = (smd == "ALLOW" ? 1 : smd == "BLOCK" ? 2 : 0);
   string newList = JStr(js, "symList", "");
   if(newMode != cSymMode || newList != cSymList)
      Log("Symbol filter: " + (newMode == 1 ? "sirf " + newList : newMode == 2 ? "chhodo " + newList : "sab symbols"));
   cSymMode = newMode;
   cSymList = newList;
   SetMasterPath();
   cCmd     = Upper(JStr(js, "cmd", ""));
   cCmdId   = JNum(js, "cmdId", 0);
   cfgAt    = (long)JNum(js, "at", 0);
   if(!cLoaded) Log("App settings mili — copy " + (cOn ? "ON" : "OFF"));
   cLoaded  = true;

   //--- v1.05: lot / filter badla?
   string lotSig = IntegerToString(cLotMode) + "|" + DoubleToString(cMult, 4) + "|" +
                   DoubleToString(cFix, 3) + "|" + DoubleToString(cMaxLot, 3);
   string fSig   = IntegerToString(cSymMode) + "|" + cSymList + "|" + (cPend ? "1" : "0") + "|" +
                   (cOld ? "1" : "0") + "|" + cSymMap + "|" + cSuffix;
   if(lastLotSig != "" && lotSig != lastLotSig)
     {
      resizePend = true;
      Log("Lot setting badli — copied pending naye lot se dobara lagenge");
     }
   if(lastFSig != "" && fSig != lastFSig)
     {
      PKn = 0; ArrayResize(PKt, 0);
      PFn = 0; ArrayResize(PFt, 0); ArrayResize(PFc, 0); ArrayResize(PFa, 0);
      Log("Filter/settings badli — pehle skip hue pending dobara check honge");
     }
   lastLotSig = lotSig;
   lastFSig   = fSig;
  }

//+------------------------------------------------------------------+
//| MASTER FILE (Reader ka snapshot)                                 |
//+------------------------------------------------------------------+
bool ReadMaster()
  {
   if(!FileIsExist(F_MASTER, FILE_COMMON)) return false;
   int h = FileOpen(F_MASTER, FILE_READ | FILE_TXT | FILE_ANSI | FILE_COMMON | FILE_SHARE_READ | FILE_SHARE_WRITE);
   if(h == INVALID_HANDLE) return false;        // Reader likh raha hai — agli baar

   string lines[];
   int nl = 0;
   while(!FileIsEnding(h))
     {
      string ln = FileReadString(h);
      if(StringLen(ln) == 0) continue;
      ArrayResize(lines, nl + 1);
      lines[nl] = ln;
      nl++;
     }
   FileClose(h);
   if(nl < 2) return false;

   string f[];
   if(StringSplit(lines[0], '|', f) < 11 || f[0] != "H") return false;
   string t[];
   if(StringSplit(lines[nl - 1], '|', t) < 3 || t[0] != "E") return false;
   int cnt  = (int)StringToInteger(f[10]);
   int pcnt = (ArraySize(f) >= 12) ? (int)StringToInteger(f[11]) : 0;   // Reader v1.00 me ye field nahi
   if((int)StringToInteger(t[1]) != cnt || t[2] != f[1]) return false;   // adhuri file
   if(nl - 2 != cnt + pcnt) return false;

   // header OK -> ab bharo
   hSeq    = (long)StringToInteger(f[1]);
   hLocal  = (long)StringToInteger(f[2]);
   hLogin  = (long)StringToInteger(f[3]);
   hServer = f[4];
   hSrv    = (long)StringToInteger(f[5]);
   hBal    = StringToDouble(f[6]);
   hEq     = StringToDouble(f[7]);
   hConn   = (f[8] == "1");
   hTrade  = (f[9] == "1");

   ArrayResize(SP, cnt);
   ArrayResize(PO, pcnt);
   SPn = 0;
   POn = 0;
   for(int i = 1; i < nl - 1; i++)
     {
      string p[];
      int np = StringSplit(lines[i], '|', p);
      if(np >= 11 && p[0] == "P" && SPn < cnt)
        {
         SP[SPn].tk    = (ulong)StringToInteger(p[1]);
         SP[SPn].sym   = p[2];
         SP[SPn].type  = (int)StringToInteger(p[3]);
         SP[SPn].vol   = StringToDouble(p[4]);
         SP[SPn].open  = StringToDouble(p[5]);
         SP[SPn].sl    = StringToDouble(p[6]);
         SP[SPn].tp    = StringToDouble(p[7]);
         SP[SPn].time  = (long)StringToInteger(p[8]);
         SP[SPn].magic = (long)StringToInteger(p[9]);
         SP[SPn].pl    = StringToDouble(p[10]);
         SPn++;
        }
      else if(np >= 11 && p[0] == "O" && POn < pcnt)
        {
         PO[POn].tk    = (ulong)StringToInteger(p[1]);
         PO[POn].sym   = p[2];
         PO[POn].type  = (int)StringToInteger(p[3]);
         PO[POn].vol   = StringToDouble(p[4]);
         PO[POn].price = StringToDouble(p[5]);
         PO[POn].sl    = StringToDouble(p[6]);
         PO[POn].tp    = StringToDouble(p[7]);
         PO[POn].exp   = (long)StringToInteger(p[10]);
         PO[POn].setup = (long)StringToInteger(p[8]);
         POn++;
        }
     }
   hOk = true;
   return true;
  }

bool SourceFresh()
  {
   if(!hOk) return false;
   if((long)TimeLocal() - hLocal > InpStaleSec) return false;
   return hConn;
  }

int FindSrc(const ulong tk)
  {
   for(int i = 0; i < SPn; i++) if(SP[i].tk == tk) return i;
   return -1;
  }

int FindPend(const ulong tk)
  {
   for(int i = 0; i < POn; i++) if(PO[i].tk == tk) return i;
   return -1;
  }

string PendName(const int t)
  {
   switch(t)
     {
      case 2: return "BUY LIMIT";
      case 3: return "SELL LIMIT";
      case 4: return "BUY STOP";
      case 5: return "SELL STOP";
      case 6: return "BUY STOP LIMIT";
      case 7: return "SELL STOP LIMIT";
     }
   return "PENDING";
  }

//--- source pe ye ticket abhi hai? (position ya pending)
bool SrcAny(const ulong tk) { return FindSrc(tk) >= 0 || FindPend(tk) >= 0; }

int FindPSkip(const ulong tk)
  {
   for(int i = 0; i < PKn; i++) if(PKt[i] == tk) return i;
   return -1;
  }

void AddPSkip(const ulong tk)
  {
   if(FindPSkip(tk) >= 0) return;
   ArrayResize(PKt, PKn + 1);
   PKt[PKn] = tk;
   PKn++;
  }

int FindPFail(const ulong tk)
  {
   for(int i = 0; i < PFn; i++) if(PFt[i] == tk) return i;
   return -1;
  }

int FindRZ(const ulong tk)
  {
   for(int i = 0; i < RZn; i++) if(RZt[i] == tk) return i;
   return -1;
  }

void AddRZ(const ulong tk)
  {
   if(FindRZ(tk) >= 0) return;
   if(RZn >= 500) { RZn = 0; ArrayResize(RZt, 0); }
   ArrayResize(RZt, RZn + 1);
   RZt[RZn] = tk;
   RZn++;
  }

//+------------------------------------------------------------------+
//| MAP / SKIP / FAIL lists                                          |
//+------------------------------------------------------------------+
int FindMap(const ulong src)
  {
   for(int i = 0; i < MPn; i++) if(MP[i].src == src) return i;
   return -1;
  }

void AddMap(const ulong src, const ulong dst, const double sv, const double dv, const string dsym)
  {
   ArrayResize(MP, MPn + 1);
   MP[MPn].src = src; MP[MPn].dst = dst; MP[MPn].srcVol0 = sv; MP[MPn].dstVol0 = dv;
   MP[MPn].dsym = dsym; MP[MPn].miss = 0; MP[MPn].lastMod = 0;
   MPn++;
  }

void DelMap(const int idx)
  {
   for(int i = idx + 1; i < MPn; i++)
     {
      MP[i - 1].src = MP[i].src; MP[i - 1].dst = MP[i].dst;
      MP[i - 1].srcVol0 = MP[i].srcVol0; MP[i - 1].dstVol0 = MP[i].dstVol0;
      MP[i - 1].dsym = MP[i].dsym; MP[i - 1].miss = MP[i].miss; MP[i - 1].lastMod = MP[i].lastMod;
     }
   MPn--;
   ArrayResize(MP, MPn);
  }

int FindSkip(const ulong src)
  {
   for(int i = 0; i < SKn; i++) if(SKt[i] == src) return i;
   return -1;
  }

void AddSkip(const ulong src, const string why)
  {
   if(FindSkip(src) >= 0) return;
   ArrayResize(SKt, SKn + 1);
   ArrayResize(SKw, SKn + 1);
   SKt[SKn] = src; SKw[SKn] = why;
   SKn++;
  }

//--- purane skip hatao jinka source trade ab band ho chuka (list chhoti rahe)
void PruneSkip()
  {
   if(SKn < 200 || !SourceFresh()) return;   // chhoti list ko chhedo mat (reconnect glitch se dobara copy na ho)
   int w = 0;
   for(int i = 0; i < SKn; i++)
     {
      if(!SrcAny(SKt[i])) continue;
      SKt[w] = SKt[i]; SKw[w] = SKw[i]; w++;
     }
   if(w != SKn)
     {
      SKn = w;
      ArrayResize(SKt, SKn);
      ArrayResize(SKw, SKn);
      SaveState();
     }
  }

int FindFail(const ulong src)
  {
   for(int i = 0; i < FLn; i++) if(FLt[i] == src) return i;
   return -1;
  }

//+------------------------------------------------------------------+
//| STATE FILE (restart ke baad bhi yaad rahe)                       |
//+------------------------------------------------------------------+
string StateFile() { return "SamuCopy_state_" + IntegerToString(myLogin) + ".csv"; }

void SaveState()
  {
   int h = FileOpen(StateFile(), FILE_WRITE | FILE_TXT | FILE_ANSI);
   if(h == INVALID_HANDLE) return;
   FileWriteString(h, "L|" + IntegerToString(mapLogin) + "\r\n");
   for(int i = 0; i < MPn; i++)
      FileWriteString(h, "M|" + IntegerToString((long)MP[i].src) + "|" + IntegerToString((long)MP[i].dst) + "|" +
                      DoubleToString(MP[i].srcVol0, 3) + "|" + DoubleToString(MP[i].dstVol0, 3) + "|" + MP[i].dsym + "\r\n");
   for(int i = 0; i < SKn; i++)
      FileWriteString(h, "S|" + IntegerToString((long)SKt[i]) + "|" + SKw[i] + "\r\n");
   FileClose(h);
  }

void LoadState()
  {
   MPn = 0; SKn = 0;
   ArrayResize(MP, 0); ArrayResize(SKt, 0); ArrayResize(SKw, 0);
   if(!FileIsExist(StateFile())) return;
   int h = FileOpen(StateFile(), FILE_READ | FILE_TXT | FILE_ANSI);
   if(h == INVALID_HANDLE) return;
   while(!FileIsEnding(h))
     {
      string ln = FileReadString(h);
      string p[];
      int n = StringSplit(ln, '|', p);
      if(n >= 2 && p[0] == "L") mapLogin = (long)StringToInteger(p[1]);
      else if(n >= 6 && p[0] == "M")
        {
         ulong dst = (ulong)StringToInteger(p[2]);
         if(PositionSelectByTicket(dst) || OrderSelect(dst))
            AddMap((ulong)StringToInteger(p[1]), dst, StringToDouble(p[3]), StringToDouble(p[4]), p[5]);
        }
      else if(n >= 3 && p[0] == "S") AddSkip((ulong)StringToInteger(p[1]), p[2]);
     }
   FileClose(h);
  }

//--- state file me na ho par comment "CP#..." wali position mile to wapas jodo
void RecoverByComment()
  {
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      string cm = PositionGetString(POSITION_COMMENT);
      if(StringFind(cm, "CP#") != 0) continue;
      ulong src = (ulong)StringToInteger(StringSubstr(cm, 3));
      if(src == 0 || FindMap(src) >= 0) continue;
      bool known = false;
      for(int k = 0; k < MPn; k++) if(MP[k].dst == tk) known = true;
      if(known) continue;
      double v = PositionGetDouble(POSITION_VOLUME);
      AddMap(src, tk, 0, v, PositionGetString(POSITION_SYMBOL));
      Log("Purana copied trade wapas joda: #" + IntegerToString((long)tk) + " <- source #" + IntegerToString((long)src));
     }
   //--- copied pending orders bhi
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      ulong ot = OrderGetTicket(i);
      if(ot == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
      string cm = OrderGetString(ORDER_COMMENT);
      if(StringFind(cm, "CP#") != 0) continue;
      ulong src = (ulong)StringToInteger(StringSubstr(cm, 3));
      if(src == 0 || FindMap(src) >= 0) continue;
      bool known = false;
      for(int k = 0; k < MPn; k++) if(MP[k].dst == ot) known = true;
      if(known) continue;
      AddMap(src, ot, 0, OrderGetDouble(ORDER_VOLUME_CURRENT), OrderGetString(ORDER_SYMBOL));
      Log("Purana copied pending wapas joda: #" + IntegerToString((long)ot) + " <- source #" + IntegerToString((long)src));
     }
  }

//--- v1.08: pending bhar gaya? history se uski position
ulong FilledPosOf(const ulong ord)
  {
   if(ord == 0 || !HistoryOrderSelect(ord)) return 0;
   if(HistoryOrderGetInteger(ord, ORDER_STATE) != ORDER_STATE_FILLED) return 0;
   ulong pid = (ulong)HistoryOrderGetInteger(ord, ORDER_POSITION_ID);
   if(pid > 0 && PositionSelectByTicket(pid)) return pid;
   return 0;
  }

//--- v1.08: ticket gayab — 5 sec tak dobara dikhne ka mauka
ulong LTk[]; uint LAt[]; int LTn = 0;
bool LostLong(const ulong tk)
  {
   uint now = GetTickCount();
   for(int k = 0; k < LTn; k++)
      if(LTk[k] == tk)
        {
         if(now - LAt[k] < 5000) return false;
         LTk[k] = LTk[LTn - 1]; LAt[k] = LAt[LTn - 1]; LTn--;
         ArrayResize(LTk, LTn); ArrayResize(LAt, LTn);
         return true;
        }
   if(LTn > 200) { LTn = 0; ArrayResize(LTk, 0); ArrayResize(LAt, 0); }
   ArrayResize(LTk, LTn + 1); ArrayResize(LAt, LTn + 1);
   LTk[LTn] = tk; LAt[LTn] = now; LTn++;
   return false;
  }

ulong FindDstByComment(const ulong src)
  {
   string want = "CP#" + IntegerToString((long)src);
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      if(PositionGetString(POSITION_COMMENT) == want) return tk;
     }
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      ulong ot = OrderGetTicket(i);
      if(ot == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
      if(OrderGetString(ORDER_COMMENT) == want) return ot;
     }
   return 0;
  }

//+------------------------------------------------------------------+
//| SYMBOL MAPPING                                                   |
//+------------------------------------------------------------------+
bool SymOK(const string s)
  {
   if(s == "") return false;
   return SymbolSelect(s, true);
  }

string ResolveSym(const string src)
  {
   //--- 1. app me likha hua map:  XAUUSD+=XAUUSDm
   string m = cSymMap;
   StringReplace(m, "\r", ";");
   StringReplace(m, "\n", ";");
   StringReplace(m, ",", ";");
   string parts[];
   int n = StringSplit(m, ';', parts);
   for(int i = 0; i < n; i++)
     {
      int eq = StringFind(parts[i], "=");
      if(eq <= 0) continue;
      string a = Trim(StringSubstr(parts[i], 0, eq));
      string b = Trim(StringSubstr(parts[i], eq + 1));
      if(Upper(a) == Upper(src) && SymOK(b)) return b;
     }
   //--- 2. base naam nikalo: XAUUSD+ -> XAUUSD , XAUUSDm -> XAUUSDm / XAUUSD
   string base = "";
   for(int i = 0; i < StringLen(src); i++)
     {
      ushort c = StringGetCharacter(src, i);
      bool an = (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9');
      if(!an) break;
      base += ShortToString(c);
     }
   string base6 = "";
   if(StringLen(base) > 6)
     {
      string b6 = StringSubstr(base, 0, 6);
      bool letters = true;
      for(int i = 0; i < 6; i++)
        {
         ushort c = StringGetCharacter(b6, i);
         if(!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z'))) letters = false;
        }
      if(letters) base6 = b6;
     }
   //--- 3. suffix ke saath / bina try karo
   if(cSuffix != "")
     {
      if(SymOK(base + cSuffix)) return base + cSuffix;
      if(base6 != "" && SymOK(base6 + cSuffix)) return base6 + cSuffix;
     }
   if(SymOK(src)) return src;
   if(base != "" && SymOK(base)) return base;
   if(base6 != "" && SymOK(base6)) return base6;
   //--- 4. broker ki poori list me dhoondo (XAUUSD -> XAUUSDm / XAUUSD.sc)
   string keys[2];
   keys[0] = base6; keys[1] = base;
   int total = SymbolsTotal(false);
   for(int k = 0; k < 2; k++)
     {
      string key = Upper(keys[k]);
      if(key == "") continue;
      for(int i = 0; i < total; i++)
        {
         string s = SymbolName(i, false);
         if(StringLen(s) > StringLen(key) + 4) continue;
         if(StringFind(Upper(s), key) == 0 && SymOK(s)) return s;
        }
     }
   return "";
  }

string MapSymbol(const string src)
  {
   for(int i = 0; i < SCn; i++) if(SCs[i] == src) return SCd[i];
   string d = ResolveSym(src);
   ArrayResize(SCs, SCn + 1);
   ArrayResize(SCd, SCn + 1);
   SCs[SCn] = src; SCd[SCn] = d; SCn++;
   if(d == "") Log("Symbol nahi mila: " + src + " — app me Symbol Map daalo (" + src + "=APNA_SYMBOL)");
   else if(d != src) Log("Symbol map: " + src + " -> " + d);
   return d;
  }

//+------------------------------------------------------------------+
//| LOT                                                              |
//+------------------------------------------------------------------+
double NormLot(const string sym, double v)
  {
   double step = SymbolInfoDouble(sym, SYMBOL_VOLUME_STEP);
   double mn   = SymbolInfoDouble(sym, SYMBOL_VOLUME_MIN);
   double mx   = SymbolInfoDouble(sym, SYMBOL_VOLUME_MAX);
   if(step <= 0) step = 0.01;
   if(v > cMaxLot) v = cMaxLot;
   if(mx > 0 && v > mx) v = mx;
   v = MathFloor(v / step + 1e-7) * step;
   if(v < mn) v = mn;
   int dg = 0;
   double s = step;
   while(s < 1.0 - 1e-9 && dg < 8) { s *= 10; dg++; }
   return NormalizeDouble(v, dg);
  }

double CalcLot(const string dsym, const double srcVol)
  {
   double v = srcVol;
   if(cLotMode == CP_LOT_MULT)  v = srcVol * cMult;
   if(cLotMode == CP_LOT_FIXED) v = cFix;
   if(cLotMode == CP_LOT_RATIO)
     {
      double myBal = AccountInfoDouble(ACCOUNT_BALANCE);
      v = (hBal > 0 ? srcVol * (myBal / hBal) : srcVol) * cMult;
     }
   return NormLot(dsym, v);
  }

//+------------------------------------------------------------------+
//| SL / TP                                                          |
//+------------------------------------------------------------------+
//--- position type (0 buy / 1 sell) ke hisaab se sl/tp sahi jagah hai?
void FixStops(const string sym, const int ptype, double &sl, double &tp)
  {
   MqlTick tk;
   if(!SymbolInfoTick(sym, tk)) return;
   double pt  = SymbolInfoDouble(sym, SYMBOL_POINT);
   int    dg  = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);
   long   lvl = SymbolInfoInteger(sym, SYMBOL_TRADE_STOPS_LEVEL);
   double gap = (lvl + 2) * pt;
   if(ptype == 0)
     {
      if(sl > 0 && sl >= tk.bid - gap) sl = 0;
      if(tp > 0 && tp <= tk.bid + gap) tp = 0;
     }
   else
     {
      if(sl > 0 && sl <= tk.ask + gap) sl = 0;
      if(tp > 0 && tp >= tk.ask - gap) tp = 0;
     }
   if(sl > 0) sl = NormalizeDouble(sl, dg);
   if(tp > 0) tp = NormalizeDouble(tp, dg);
  }

void WantStops(const int si, double &sl, double &tp)
  {
   sl = 0; tp = 0;
   if(!cSLTP) return;
   if(cReverse) { sl = SP[si].tp; tp = SP[si].sl; }
   else         { sl = SP[si].sl; tp = SP[si].tp; }
  }

//+------------------------------------------------------------------+
//| TRADE ACTIONS                                                    |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| SYMBOL FILTER                                                    |
//+------------------------------------------------------------------+
//--- naam ka base: shuru ke A-Z/0-9, bade akshar; GOLD=XAUUSD, SILVER=XAGUSD
string SymCanon(const string name)
  {
   string u = "";
   for(int i = 0; i < StringLen(name); i++)
     {
      ushort c = StringGetCharacter(name, i);
      bool an = (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9');
      if(!an) break;
      u += ShortToString(c);
     }
   StringToUpper(u);
   if(StringFind(u, "GOLD") == 0)   return "XAUUSD";
   if(StringFind(u, "SILVER") == 0) return "XAGUSD";
   return u;
  }

bool SymInList(const string sym)
  {
   string l = cSymList;
   StringReplace(l, "\r", ",");
   StringReplace(l, "\n", ",");
   StringReplace(l, ";", ",");
   StringReplace(l, " ", ",");
   string items[];
   int n = StringSplit(l, ',', items);
   string cs = SymCanon(sym);
   for(int i = 0; i < n; i++)
     {
      string ci = SymCanon(Trim(items[i]));
      if(ci == "") continue;
      if(StringFind(cs, ci) == 0) return true;     // XAUUSDM shuru hota hai XAUUSD se
     }
   return false;
  }

bool HasFilterList()
  {
   string l = cSymList;
   StringReplace(l, ",", ""); StringReplace(l, ";", ""); StringReplace(l, " ", "");
   StringReplace(l, "\r", ""); StringReplace(l, "\n", "");
   return StringLen(l) > 0;
  }

//--- ye source symbol copy karna hai?
bool SymAllowed(const string sym)
  {
   if(cSymMode == 0 || !HasFilterList()) return true;   // khaali list = koi filter nahi
   bool inL = SymInList(sym);
   return cSymMode == 1 ? inL : !inL;
  }

bool TradingAllowed()
  {
   return TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) != 0 &&
          MQLInfoInteger(MQL_TRADE_ALLOWED) != 0 &&
          AccountInfoInteger(ACCOUNT_TRADE_ALLOWED) != 0 &&
          AccountInfoInteger(ACCOUNT_TRADE_EXPERT) != 0;
  }

int CountMine()
  {
   int n = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk != 0 && PositionGetInteger(POSITION_MAGIC) == InpMagic) n++;
     }
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      ulong ot = OrderGetTicket(i);
      if(ot != 0 && OrderGetInteger(ORDER_MAGIC) == InpMagic) n++;
     }
   return n;
  }

//--- sirf khule copied trades (pending nahi) — Max Positions isi se
int CountMyPositions()
  {
   int n = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk != 0 && PositionGetInteger(POSITION_MAGIC) == InpMagic) n++;
     }
   return n;
  }

int CountMappedPos()
  {
   int n = 0;
   for(int i = 0; i < MPn; i++) if(PositionSelectByTicket(MP[i].dst)) n++;
   return n;
  }

int CountMyOrders()
  {
   int n = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      ulong ot = OrderGetTicket(i);
      if(ot != 0 && OrderGetInteger(ORDER_MAGIC) == InpMagic) n++;
     }
   return n;
  }

double CopiedPL()
  {
   double s = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk != 0 && PositionGetInteger(POSITION_MAGIC) == InpMagic)
         s += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
     }
   return s;
  }

bool CloseDst(const ulong dst, const string why)
  {
   if(!PositionSelectByTicket(dst)) return true;
   trade.SetTypeFillingBySymbol(PositionGetString(POSITION_SYMBOL));
   bool ok = trade.PositionClose(dst, (ulong)InpSlippagePts);
   uint rc = trade.ResultRetcode();
   if(ok && (rc == TRADE_RETCODE_DONE || rc == TRADE_RETCODE_DONE_PARTIAL || rc == TRADE_RETCODE_PLACED))
     {
      Log("BAND #" + IntegerToString((long)dst) + " (" + why + ")");
      return true;
     }
   Log("Band nahi hua #" + IntegerToString((long)dst) + " rc=" + IntegerToString(rc) + " " + trade.ResultRetcodeDescription());
   return false;
  }

bool DeleteOrd(const ulong ot, const string why)
  {
   if(!OrderSelect(ot)) return true;
   if(trade.OrderDelete(ot))
     {
      Log("PENDING HATAYA #" + IntegerToString((long)ot) + " (" + why + ")");
      return true;
     }
   Log("Pending delete nahi hua #" + IntegerToString((long)ot) + " rc=" + IntegerToString(trade.ResultRetcode()) +
       " " + trade.ResultRetcodeDescription());
   return false;
  }

//--- position ho to band, pending ho to delete
bool RemoveDst(const ulong dst, const string why)
  {
   if(PositionSelectByTicket(dst)) return CloseDst(dst, why);
   if(OrderSelect(dst)) return DeleteOrd(dst, why);
   return true;
  }

void CloseAllCopied(const string why)
  {
   for(int i = MPn - 1; i >= 0; i--)
     {
      if(RemoveDst(MP[i].dst, why))
        {
         if(SrcAny(MP[i].src)) AddSkip(MP[i].src, "CLOSED");
         DelMap(i);
        }
     }
   // map ke bahar bhi koi magic wali ho to
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk != 0 && PositionGetInteger(POSITION_MAGIC) == InpMagic) CloseDst(tk, why);
     }
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      ulong ot = OrderGetTicket(i);
      if(ot != 0 && OrderGetInteger(ORDER_MAGIC) == InpMagic) DeleteOrd(ot, why);
     }
   SaveState();
  }

//--- sirf copied PENDING hatao (copy OFF / loss limit pe) — khule trades ko nahi chhoota
void DeleteCopiedPendings(const string why)
  {
   bool ch = false;
   for(int i = MPn - 1; i >= 0; i--)
     {
      if(PositionSelectByTicket(MP[i].dst)) continue;
      if(!OrderSelect(MP[i].dst)) continue;
      if(DeleteOrd(MP[i].dst, why)) { DelMap(i); ch = true; }
     }
   if(ch) SaveState();
  }

//+------------------------------------------------------------------+
//| PENDING COPY                                                     |
//+------------------------------------------------------------------+
bool IsBuyType(const int t) { return t == 2 || t == 4; }

int ReverseType(const int t)
  {
   if(t == 2) return 5;   // buy limit  -> sell stop
   if(t == 3) return 4;   // sell limit -> buy stop
   if(t == 4) return 3;   // buy stop   -> sell limit
   return 2;              // sell stop  -> buy limit
  }

//--- pending ka price abhi sahi taraf hai?
bool PendPriceOK(const string sym, const int t, const double price)
  {
   MqlTick k;
   if(!SymbolInfoTick(sym, k) || k.bid <= 0) return false;
   double gap = (SymbolInfoInteger(sym, SYMBOL_TRADE_STOPS_LEVEL) + 1) * SymbolInfoDouble(sym, SYMBOL_POINT);
   if(t == 2) return price < k.ask - gap;   // buy limit neeche
   if(t == 3) return price > k.bid + gap;   // sell limit upar
   if(t == 4) return price > k.ask + gap;   // buy stop upar
   if(t == 5) return price < k.bid - gap;   // sell stop neeche
   return false;
  }

//--- pending ke SL/TP uske price ke hisaab se sahi jagah?
void FixPendStops(const string sym, const int t, const double price, double &sl, double &tp)
  {
   double gap = (SymbolInfoInteger(sym, SYMBOL_TRADE_STOPS_LEVEL) + 1) * SymbolInfoDouble(sym, SYMBOL_POINT);
   int dg = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);
   if(IsBuyType(t))
     {
      if(sl > 0 && sl >= price - gap) sl = 0;
      if(tp > 0 && tp <= price + gap) tp = 0;
     }
   else
     {
      if(sl > 0 && sl <= price + gap) sl = 0;
      if(tp > 0 && tp >= price - gap) tp = 0;
     }
   if(sl > 0) sl = NormalizeDouble(sl, dg);
   if(tp > 0) tp = NormalizeDouble(tp, dg);
  }

void WantPendStops(const int oi, double &sl, double &tp)
  {
   sl = 0; tp = 0;
   if(!cSLTP) return;
   if(cReverse) { sl = PO[oi].tp; tp = PO[oi].sl; }
   else         { sl = PO[oi].sl; tp = PO[oi].tp; }
  }

bool SendPending(const int t, const double lot, const double price, const string sym,
                 const double sl, const double tp, const string cm)
  {
   if(t == 2) return trade.BuyLimit(lot, price, sym, sl, tp, ORDER_TIME_GTC, 0, cm);
   if(t == 3) return trade.SellLimit(lot, price, sym, sl, tp, ORDER_TIME_GTC, 0, cm);
   if(t == 4) return trade.BuyStop(lot, price, sym, sl, tp, ORDER_TIME_GTC, 0, cm);
   return trade.SellStop(lot, price, sym, sl, tp, ORDER_TIME_GTC, 0, cm);
  }

void OpenPending(const int oi)
  {
   ulong src = PO[oi].tk;
   int st = PO[oi].type;
   if(!SymAllowed(PO[oi].sym)) { AddPSkip(src); return; }           // filter se bahar
   if(st < 2 || st > 5) { AddPSkip(src); return; }                 // stop-limit copy nahi
   if(!cOld && startSrv > 0 && PO[oi].setup < startSrv - 2 && FindRZ(src) < 0) { AddPSkip(src); return; }
   string dsym = MapSymbol(PO[oi].sym);
   if(dsym == "") { AddPSkip(src); return; }
   if(CountMyPositions() >= cMaxPos) return;                         // khule trade limit pe — jagah ka intezaar

   int pf = FindPFail(src);
   if(pf >= 0 && GetTickCount() - PFa[pf] < 3000) return;

   int dt = cReverse ? ReverseType(st) : st;
   int dg = (int)SymbolInfoInteger(dsym, SYMBOL_DIGITS);
   double price = NormalizeDouble(PO[oi].price, dg);
   bool ok = false;
   uint rc = 0;
   double lot = CalcLot(dsym, PO[oi].vol);
   if(PendPriceOK(dsym, dt, price))
     {
      double sl, tp;
      WantPendStops(oi, sl, tp);
      FixPendStops(dsym, dt, price, sl, tp);
      string cm = "CP#" + IntegerToString((long)src);
      trade.SetTypeFillingBySymbol(dsym);
      ok = SendPending(dt, lot, price, dsym, sl, tp, cm);
      rc = trade.ResultRetcode();
      if(!ok && rc == TRADE_RETCODE_INVALID_FILL)
        {
         trade.SetTypeFilling(ORDER_FILLING_RETURN);
         ok = SendPending(dt, lot, price, dsym, sl, tp, cm);
         rc = trade.ResultRetcode();
        }
      if(ok && (rc == TRADE_RETCODE_DONE || rc == TRADE_RETCODE_PLACED))
        {
         ulong dst = trade.ResultOrder();
         AddMap(src, dst, PO[oi].vol, lot, dsym);
         if(mapLogin == 0 || MPn == 1) mapLogin = hLogin;
         Log("PENDING " + PendName(dt) + " " + DoubleToString(lot, 2) + " " + dsym + " @" +
             DoubleToString(price, dg) + "  <- source #" + IntegerToString((long)src));
         SaveState();
         return;
        }
     }
   //--- fail (price galat taraf / broker ne mana kiya)
   if(pf < 0)
     {
      ArrayResize(PFt, PFn + 1); ArrayResize(PFc, PFn + 1); ArrayResize(PFa, PFn + 1);
      PFt[PFn] = src; PFc[PFn] = 0; PFa[PFn] = 0;
      pf = PFn; PFn++;
     }
   PFc[pf]++;
   PFa[pf] = GetTickCount();
   if(PFc[pf] >= 3)
     {
      AddPSkip(src);
      Log("Pending copy nahi hua #" + IntegerToString((long)src) +
          (rc > 0 ? " rc=" + IntegerToString(rc) + " " + trade.ResultRetcodeDescription() : " (price abhi galat taraf)") +
          " — trigger hone par trade copy hoga");
     }
  }

void OpenCopy(const int si)
  {
   ulong src = SP[si].tk;

   //--- symbol filter
   if(!SymAllowed(SP[si].sym))
     {
      AddSkip(src, "FILTER");
      Log("Filter: " + SP[si].sym + " skip — source #" + IntegerToString((long)src));
      SaveState();
      return;
     }

   //--- purana trade?
   if(!cOld && startSrv > 0 && SP[si].time < startSrv - 2)
     {
      AddSkip(src, "OLD");
      SaveState();
      return;
     }
   string dsym = MapSymbol(SP[si].sym);
   if(dsym == "") { AddSkip(src, "NOSYM"); SaveState(); return; }

   if(CountMyPositions() >= cMaxPos)
     {
      AddSkip(src, "MAXPOS");
      Log("Max positions (" + IntegerToString(cMaxPos) + " khule trade) poore — source #" + IntegerToString((long)src) + " skip");
      SaveState();
      return;
     }

   //--- retry ka wait
   int fi = FindFail(src);
   if(fi >= 0 && GetTickCount() - FLa[fi] < 1500) return;

   MqlTick tk;
   if(!SymbolInfoTick(dsym, tk) || tk.bid <= 0) return;

   int ptype = SP[si].type;
   if(cReverse) ptype = (ptype == 0 ? 1 : 0);
   double price = (ptype == 0 ? tk.ask : tk.bid);

   //--- price bahut door chala gaya?
   if(cMaxDev > 0)
     {
      double worse = cReverse ? MathAbs(price - SP[si].open)
                              : (ptype == 0 ? price - SP[si].open : SP[si].open - price);
      if(worse > cMaxDev)
        {
         AddSkip(src, "DEV");
         Log("Skip #" + IntegerToString((long)src) + " — price " + DoubleToString(worse, 2) + " door (max " + DoubleToString(cMaxDev, 2) + ")");
         SaveState();
         return;
        }
     }

   double lot = CalcLot(dsym, SP[si].vol);
   double sl, tp;
   WantStops(si, sl, tp);
   FixStops(dsym, ptype, sl, tp);

   trade.SetTypeFillingBySymbol(dsym);
   string cm = "CP#" + IntegerToString((long)src);
   bool ok = (ptype == 0) ? trade.Buy(lot, dsym, 0, sl, tp, cm)
                          : trade.Sell(lot, dsym, 0, sl, tp, cm);
   uint rc = trade.ResultRetcode();
   if(ok && (rc == TRADE_RETCODE_DONE || rc == TRADE_RETCODE_DONE_PARTIAL || rc == TRADE_RETCODE_PLACED))
     {
      ulong dst = trade.ResultOrder();
      if(!PositionSelectByTicket(dst))
        {
         ulong f = FindDstByComment(src);
         if(f > 0) dst = f;
        }
      double dv = lot;
      if(PositionSelectByTicket(dst)) dv = PositionGetDouble(POSITION_VOLUME);
      AddMap(src, dst, SP[si].vol, dv, dsym);
      if(mapLogin == 0 || MPn == 1) mapLogin = hLogin;
      if(fi >= 0) FLa[fi] = 0;
      Log("COPY " + (ptype == 0 ? "BUY " : "SELL ") + DoubleToString(lot, 2) + " " + dsym +
          " @" + DoubleToString(trade.ResultPrice(), (int)SymbolInfoInteger(dsym, SYMBOL_DIGITS)) +
          "  <- source #" + IntegerToString((long)src));
      SaveState();
      return;
     }

   //--- fail
   if(fi < 0)
     {
      ArrayResize(FLt, FLn + 1); ArrayResize(FLc, FLn + 1); ArrayResize(FLa, FLn + 1);
      FLt[FLn] = src; FLc[FLn] = 0; FLa[FLn] = 0;
      fi = FLn; FLn++;
     }
   FLc[fi]++;
   FLa[fi] = GetTickCount();
   Log("Copy fail #" + IntegerToString((long)src) + " try " + IntegerToString(FLc[fi]) + "/3 rc=" +
       IntegerToString(rc) + " " + trade.ResultRetcodeDescription());
   if(FLc[fi] >= 3) { AddSkip(src, "FAIL"); SaveState(); }
  }

double NormLotRaw(const string sym, double v)
  {
   double step = SymbolInfoDouble(sym, SYMBOL_VOLUME_STEP);
   if(step <= 0) step = 0.01;
   v = MathFloor(v / step + 1e-7) * step;
   int dg = 0;
   double s = step;
   while(s < 1.0 - 1e-9 && dg < 8) { s *= 10; dg++; }
   return NormalizeDouble(v, dg);
  }

//+------------------------------------------------------------------+
//| SYNC                                                             |
//+------------------------------------------------------------------+
void Sync()
  {
   warnMsg = "";
   if(!cLoaded) { warnMsg = "App settings abhi nahi aayi (Bridge EA check karo)"; return; }
   if(!SourceFresh()) { warnMsg = hOk ? "Source data purana / disconnected — ruka hua" : "Reader EA ki file nahi mili"; return; }
   if(cSrcLogin > 0 && hLogin != cSrcLogin)
     {
      warnMsg = "Source login " + IntegerToString(hLogin) + " hai, app me " + IntegerToString(cSrcLogin) + " — match nahi, copy ruka";
      return;
     }
   if(MPn == 0) mapLogin = hLogin;     // koi copied trade nahi -> naye source se shuru
   bool loginSame = (mapLogin == 0 || mapLogin == hLogin);
   if(!loginSame) warnMsg = "Source account badla — purane copied trades khud band nahi honge";

   bool newSeq = (hSeq != lastSeqEval);
   lastSeqEval = hSeq;
   bool changed = false;

   //--- copy start time
   if(cOn && startSrv == 0 && hSrv > 0)
     {
      startSrv = hSrv;
      GlobalVariableSet(GVName("start"), (double)startSrv);
      Log("Copy ON — " + (cOld ? "abhi ke khule trades bhi copy honge" : "sirf naye trades copy honge"));
     }

   //--- DD limit
   if(cDDUsd > 0 && !ddTrip)
     {
      double pl = CopiedPL();
      if(pl <= -cDDUsd)
        {
         ddTrip = true;
         GlobalVariableSet(GVName("dd"), 1);
         Log("LOSS LIMIT hit: " + DoubleToString(pl, 2) + " — naye copy band" + (cDDClose ? ", sab copied band" : ""));
         if(cDDClose) CloseAllCopied("LOSS LIMIT");
        }
     }

   //--- copy OFF / loss limit -> copied pending hatao (naye trade na khule)
   if((!cOn || ddTrip) && TradingAllowed()) DeleteCopiedPendings(!cOn ? "copy OFF" : "loss limit");

   //--- 1. mere copied trades / pendings
   for(int i = MPn - 1; i >= 0; i--)
     {
      bool dPos = PositionSelectByTicket(MP[i].dst);
      bool dOrd = !dPos && OrderSelect(MP[i].dst);
      if(!dPos && !dOrd)
        {
         ulong f = FindDstByComment(MP[i].src);
         if(f == 0) f = FilledPosOf(MP[i].dst);              // v1.08: pending bhar ke trade bana
         if(f > 0)
           {
            if(f != MP[i].dst) Log("Mera pending #" + IntegerToString((long)MP[i].dst) + " bhar ke trade #" + IntegerToString((long)f) + " bana — nigrani jaari");
            MP[i].dst = f; changed = true;
            dPos = PositionSelectByTicket(f);
            dOrd = !dPos && OrderSelect(f);
           }
         else
           {
            if(!LostLong(MP[i].dst)) continue;                 // v1.08: 5 sec ruko
            if(SrcAny(MP[i].src))
              {
               AddSkip(MP[i].src, "MYCLOSE");
               Log("Mera #" + IntegerToString((long)MP[i].dst) + " band/delete hua (SL/TP/manual) — source #" +
                   IntegerToString((long)MP[i].src) + " dobara copy nahi hoga");
              }
            DelMap(i);
            changed = true;
            continue;
           }
        }
      if(!loginSame) continue;

      int si = FindSrc(MP[i].src);
      int oi = FindPend(MP[i].src);

      //--- mera PENDING order
      if(dOrd)
        {
         if(!TradingAllowed()) continue;
         if(oi >= 0)
           {
            MP[i].miss = 0;
            //--- v1.05: lot galat hai? (setting badli / purana pending) -> hatao, naya lagega
            if(resizePend)
              {
               double want = CalcLot(MP[i].dsym, PO[oi].vol);
               double have = OrderGetDouble(ORDER_VOLUME_CURRENT);
               double stp  = SymbolInfoDouble(MP[i].dsym, SYMBOL_VOLUME_STEP);
               if(stp <= 0) stp = 0.01;
               if(MathAbs(want - have) >= stp * 0.5)
                 {
                  ulong srcTk = MP[i].src;
                  if(DeleteOrd(MP[i].dst, "lot " + DoubleToString(have, 2) + " -> " + DoubleToString(want, 2) + ", dobara lagega"))
                    {
                     DelMap(i);
                     AddRZ(srcTk);
                     changed = true;
                    }
                  continue;
                 }
              }
            if(GetTickCount() - MP[i].lastMod > 1000)
              {
               int dt = (int)OrderGetInteger(ORDER_TYPE);
               int dg = (int)SymbolInfoInteger(MP[i].dsym, SYMBOL_DIGITS);
               double pt = SymbolInfoDouble(MP[i].dsym, SYMBOL_POINT);
               double wp = NormalizeDouble(PO[oi].price, dg);
               double sl, tp;
               WantPendStops(oi, sl, tp);
               FixPendStops(MP[i].dsym, dt, wp, sl, tp);
               double cp = OrderGetDouble(ORDER_PRICE_OPEN);
               double csl = OrderGetDouble(ORDER_SL), ctp = OrderGetDouble(ORDER_TP);
               if(MathAbs(wp - cp) > pt * 0.5 || MathAbs(sl - csl) > pt * 0.5 || MathAbs(tp - ctp) > pt * 0.5)
                 {
                  MP[i].lastMod = GetTickCount();
                  if(PendPriceOK(MP[i].dsym, dt, wp) &&
                     trade.OrderModify(MP[i].dst, wp, sl, tp, ORDER_TIME_GTC, 0, 0))
                     Log("PENDING sync #" + IntegerToString((long)MP[i].dst) + " @" + DoubleToString(wp, dg) +
                         " SL " + DoubleToString(sl, dg) + " TP " + DoubleToString(tp, dg));
                 }
              }
            continue;
           }
         // source ka pending ab nahi: trigger hua (si>=0) ya hataya/expire hua
         if(newSeq) MP[i].miss++;
         if(MP[i].miss < 3) continue;
         if(DeleteOrd(MP[i].dst, si >= 0 ? "source me trigger, yahan nahi — market copy karenge" : "source ne pending hataya"))
           {
            DelMap(i);            // si>=0 ho to neeche wala naya-trade loop market copy karega
            changed = true;
           }
         continue;
        }

      //--- meri POSITION
      if(si < 0)
        {
         if(oi >= 0) { MP[i].miss = 0; continue; }   // yahan pehle trigger ho gaya, source abhi pending hai
         if(newSeq) MP[i].miss++;
         if(MP[i].miss >= 3 && TradingAllowed())
           {
            if(CloseDst(MP[i].dst, "source band")) { DelMap(i); changed = true; }
           }
         continue;
        }
      MP[i].miss = 0;
      if(!TradingAllowed()) continue;

      //--- partial close
      double dvol = PositionGetDouble(POSITION_VOLUME);
      if(MP[i].srcVol0 > 0 && SP[si].vol < MP[i].srcVol0 - 1e-6)
        {
         double target = MP[i].dstVol0 * SP[si].vol / MP[i].srcVol0;
         double step = SymbolInfoDouble(MP[i].dsym, SYMBOL_VOLUME_STEP);
         if(step <= 0) step = 0.01;
         target = MathFloor(target / step + 1e-7) * step;
         double cut = dvol - target;
         if(cut >= step - 1e-7 && target >= SymbolInfoDouble(MP[i].dsym, SYMBOL_VOLUME_MIN) - 1e-7)
           {
            cut = NormLotRaw(MP[i].dsym, cut);
            trade.SetTypeFillingBySymbol(MP[i].dsym);
            if(trade.PositionClosePartial(MP[i].dst, cut, (ulong)InpSlippagePts))
               Log("PARTIAL " + DoubleToString(cut, 2) + " band #" + IntegerToString((long)MP[i].dst));
            if(!PositionSelectByTicket(MP[i].dst)) continue;
           }
        }

      //--- SL / TP
      if(cSLTP && GetTickCount() - MP[i].lastMod > 1000)
        {
         double sl, tp;
         WantStops(si, sl, tp);
         int ptype = (int)PositionGetInteger(POSITION_TYPE);
         FixStops(MP[i].dsym, ptype, sl, tp);
         double csl = PositionGetDouble(POSITION_SL), ctp = PositionGetDouble(POSITION_TP);
         double pt = SymbolInfoDouble(MP[i].dsym, SYMBOL_POINT);
         // agar naya level abhi galat jagah hai (0 ban gaya) to purana hi rehne do
         double wantSL = sl, wantTP = tp;
         if(wantSL == 0 && (cReverse ? SP[si].tp : SP[si].sl) > 0) wantSL = csl;
         if(wantTP == 0 && (cReverse ? SP[si].sl : SP[si].tp) > 0) wantTP = ctp;
         if(MathAbs(wantSL - csl) > pt * 0.5 || MathAbs(wantTP - ctp) > pt * 0.5)
           {
            MP[i].lastMod = GetTickCount();
            if(trade.PositionModify(MP[i].dst, wantSL, wantTP))
               Log("SL/TP sync #" + IntegerToString((long)MP[i].dst) + " SL " + DoubleToString(wantSL, 2) + " TP " + DoubleToString(wantTP, 2));
           }
        }
     }

   if(resizePend && TradingAllowed()) resizePend = false;

   //--- 2. naye source trades
   if(cOn && !ddTrip && loginSame && TradingAllowed())
     {
      for(int s = 0; s < SPn; s++)
        {
         if(FindMap(SP[s].tk) >= 0) continue;
         if(FindSkip(SP[s].tk) >= 0) continue;
         OpenCopy(s);
        }
      if(cPend)
        {
         for(int o = 0; o < POn; o++)
           {
            if(FindMap(PO[o].tk) >= 0) continue;
            if(FindSkip(PO[o].tk) >= 0) continue;
            if(FindPSkip(PO[o].tk) >= 0) continue;
            OpenPending(o);
           }
        }
     }
   else if(cOn && !TradingAllowed())
      warnMsg = "Algo Trading band hai — MT5 me AutoTrading button ON karo";

   if(changed) SaveState();
  }

//+------------------------------------------------------------------+
//| COMMANDS from app                                                |
//+------------------------------------------------------------------+
void HandleCmd()
  {
   if(cCmdId <= 0 || cCmdId <= lastCmdDone) return;
   lastCmdDone = cCmdId;
   GlobalVariableSet(GVName("cmd"), lastCmdDone);
   if(cCmd == "CLOSEALL")
     {
      Log("App se: SAB COPIED TRADES BAND");
      CloseAllCopied("app command");
     }
   else if(cCmd == "RESETDD")
     {
      ddTrip = false;
      GlobalVariableDel(GVName("dd"));
      Log("App se: loss limit reset — copy phir chalu");
     }
  }

//--- ON/OFF badla?
void TrackOnOff()
  {
   if(cOn == prevOn) return;
   startSrv = 0;                       // ON: Sync() source ke time se naya start set karega
   GlobalVariableDel(GVName("start"));
   if(cOn)
     {
      ddTrip = false;                  // OFF -> ON = loss limit bhi reset
      GlobalVariableDel(GVName("dd"));
      Log("Copy ON (app se)");
     }
   else
      Log("Copy OFF — naye trade nahi khulenge (copied trades ka sync chalta rahega)");
   prevOn = cOn;
  }

//+------------------------------------------------------------------+
//| STATUS for app                                                   |
//+------------------------------------------------------------------+
string TypeName(const int t) { return t == 0 ? "BUY" : "SELL"; }


//+------------------------------------------------------------------+
//| v1.06 FLOATING WATCH                                             |
//|  live : har 0.5 sec source (equity-balance) aur mere copied      |
//|         trades ka floating. Din ka sabse bura GlobalVariable me  |
//|         (EA restart ho to bhi yaad).                             |
//|  purana: history + M1 candles se har band copied trade ka sabse  |
//|         bura / sabse accha floating, aur har din ka "sab trades  |
//|         mila ke" sabse bura floating (lagbhag, M1 high/low se).  |
//+------------------------------------------------------------------+
#define FL_DAYS 7
long   flOff = 0;                       // mera server time - GMT (sec)
int    flDay = 0;
uint   lastFlLive = 0, lastCTb = 0, lastRetro = 0;
int    lastHD = -1;

//--- live: position ticket -> ab tak ka sabse bura / sabse accha ($)
ulong  FWt[]; double FWv[], FBv[]; int FWn = 0;   // meri positions
ulong  SWt[]; double SWv[], SBv[]; int SWn = 0;   // source positions

//--- band hue copied trades
struct CTr
  {
   ulong  pid;
   string sym;
   int    type;
   double vin;
   double vout;
   long   ot;          // mere server time
   long   ct;
   double op;
   double cp;
   double pl;
   double mae;
   double mfe;
   bool   mDone;
   long   src;
  };
CTr    CT[];
int    CTn = 0;

void CTCopy(CTr &d, const CTr &s)
  {
   d.pid = s.pid;   d.sym = s.sym;   d.type = s.type;
   d.vin = s.vin;   d.vout = s.vout; d.ot = s.ot;     d.ct = s.ct;
   d.op = s.op;     d.cp = s.cp;     d.pl = s.pl;
   d.mae = s.mae;   d.mfe = s.mfe;   d.mDone = s.mDone; d.src = s.src;
  }

//--- M1 candles (sab symbols ek flat list me)
string RSs[]; int RSo[], RSc[]; int RSn = 0;
long   RT[];  double RL[], RH[]; int RTn = 0;
long   RFrom = 0;

//--- khuli positions ka M1 se sabse bura (open time se ab tak)
ulong  OMt[]; double OMv[]; int OMn = 0;          // meri
ulong  OSt[]; double OSv[]; int OSn = 0;          // source

//--- din ka basket (sab trades mila ke) sabse bura — mera account
double BKw[FL_DAYS];
long   BKa[FL_DAYS];
int    BKd = 0;
bool   BKok = false;

int DayKey(const long gmt) { return (int)((gmt + 19800) / 86400); }   // IST din

void CalcOff()
  {
   long d = (long)TimeTradeServer() - (long)TimeGMT();
   flOff = (long)MathRound(d / 900.0) * 900;
  }

int FindU(const ulong &a[], const int n, const ulong tk)
  {
   for(int i = 0; i < n; i++) if(a[i] == tk) return i;
   return -1;
  }

void TrackPos(ulong &t[], double &w[], double &b[], int &n, const ulong tk, const double v)
  {
   int i = FindU(t, n, tk);
   if(i >= 0)
     {
      if(v < w[i]) w[i] = v;
      if(v > b[i]) b[i] = v;
      return;
     }
   if(n >= 400)                          // purane 200 hatao
     {
      int k = 200;
      for(int j = k; j < n; j++) { t[j - k] = t[j]; w[j - k] = w[j]; b[j - k] = b[j]; }
      n -= k;
     }
   ArrayResize(t, n + 1);
   ArrayResize(w, n + 1);
   ArrayResize(b, n + 1);
   t[n] = tk; w[n] = v; b[n] = v;
   n++;
  }

//--- din ka sabse bura (<= 0) GlobalVariable me
void FlSet(const string w, const int dk, double v, const long g)
  {
   if(v > 0) v = 0;
   string n = GVName(w + IntegerToString(dk));
   if(GlobalVariableCheck(n) && v >= GlobalVariableGet(n) - 0.005) return;
   GlobalVariableSet(n, v);
   GlobalVariableSet(GVName(w + "a" + IntegerToString(dk)), (double)g);
  }

void FlLive()
  {
   long g  = (long)TimeGMT();
   int  dk = DayKey(g);
   if(dk != flDay)
     {
      if(flDay > 0)
         for(int d = dk - FL_DAYS - 5; d <= dk - FL_DAYS; d++)
           {
            string k = IntegerToString(d);
            GlobalVariableDel(GVName("fs" + k));
            GlobalVariableDel(GVName("fsa" + k));
            GlobalVariableDel(GVName("fm" + k));
            GlobalVariableDel(GVName("fma" + k));
           }
      flDay = dk;
     }
   if(SourceFresh())
     {
      FlSet("fs", dk, hEq - hBal, g);
      for(int s = 0; s < SPn; s++) TrackPos(SWt, SWv, SBv, SWn, SP[s].tk, SP[s].pl);
     }
   double m = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0 || PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      double v = PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
      m += v;
      TrackPos(FWt, FWv, FBv, FWn, tk, v);
     }
   FlSet("fm", dk, m, g);
  }

//--- symbol ke M1 candles (RFrom se ab tak) — ek cycle me ek hi baar load
int RatesFor(const string sym)
  {
   for(int i = 0; i < RSn; i++) if(RSs[i] == sym) return (RSc[i] > 0 ? i : -1);
   SymbolSelect(sym, true);
   MqlRates r[];
   int c = CopyRates(sym, PERIOD_M1, (datetime)RFrom, (datetime)((long)TimeTradeServer() + 120), r);
   if(c < 0) c = 0;
   ArrayResize(RSs, RSn + 1);
   ArrayResize(RSo, RSn + 1);
   ArrayResize(RSc, RSn + 1);
   RSs[RSn] = sym;
   RSo[RSn] = RTn;
   RSc[RSn] = c;
   if(c > 0)
     {
      ArrayResize(RT, RTn + c);
      ArrayResize(RL, RTn + c);
      ArrayResize(RH, RTn + c);
      for(int j = 0; j < c; j++)
        {
         RT[RTn + j] = (long)r[j].time;
         RL[RTn + j] = r[j].low;
         RH[RTn + j] = r[j].high;
        }
      RTn += c;
     }
   RSn++;
   return (c > 0 ? RSn - 1 : -1);
  }

//--- 1.0 price chalne pe kitne $ (is lot pe)
double MoveVal(const string sym, const int type, const double vol, const double op)
  {
   double d = op * 0.001;
   if(d <= 0) d = 1;
   double p = 0;
   bool ok;
   if(type == 0) ok = OrderCalcProfit(ORDER_TYPE_BUY,  sym, vol, op, op + d, p);
   else          ok = OrderCalcProfit(ORDER_TYPE_SELL, sym, vol, op, op - d, p);
   if(ok && p > 0) return p / d;
   double tv = SymbolInfoDouble(sym, SYMBOL_TRADE_TICK_VALUE);
   double ts = SymbolInfoDouble(sym, SYMBOL_TRADE_TICK_SIZE);
   return (ts > 0 ? tv / ts * vol : 0);
  }

//--- ek trade ka sabse bura / accha (M1). addAcc = din ke basket me jodo
bool Excur(const string sym, const int type, const double vol, const double op, const long ot, const long ct,
           double &mae, double &mfe, double &acc[], const bool addAcc)
  {
   mae = 0;
   mfe = 0;
   int ri = RatesFor(sym);
   if(ri < 0) return false;
   double k = MoveVal(sym, type, vol, op);
   if(k <= 0) return false;
   long a  = ot - (ot % 60);
   int  lo = RSo[ri], hi = RSo[ri] + RSc[ri] - 1;
   int  L = lo, H = hi, f = hi + 1;
   while(L <= H)
     {
      int M = (L + H) / 2;
      if(RT[M] >= a) { f = M; H = M - 1; }
      else L = M + 1;
     }
   int N = ArraySize(acc);
   for(int j = f; j <= hi && RT[j] <= ct; j++)
     {
      double w = (type == 0) ? (RL[j] - op) * k : (op - RH[j]) * k;
      double b = (type == 0) ? (RH[j] - op) * k : (op - RL[j]) * k;
      if(w < mae) mae = w;
      if(b > mfe) mfe = b;
      if(addAcc)
        {
         int x = (int)((RT[j] - RFrom) / 60);
         if(x >= 0 && x < N) acc[x] += w;
        }
     }
   return true;
  }

//--- history se band hue copied trades (7 din)
void BuildClosed()
  {
   long now = (long)TimeTradeServer();
   if(!HistorySelect((datetime)(now - (FL_DAYS + 1) * 86400), (datetime)(now + 86400))) return;
   int n = HistoryDealsTotal();
   if(n == lastHD) return;

   CTr T[];
   int Tn = 0;
   //--- entry deals (mere magic ke)
   for(int i = 0; i < n; i++)
     {
      ulong tk = HistoryDealGetTicket(i);
      if(tk == 0) continue;
      if(HistoryDealGetInteger(tk, DEAL_ENTRY) != DEAL_ENTRY_IN) continue;
      if(HistoryDealGetInteger(tk, DEAL_MAGIC) != InpMagic) continue;
      long dt = HistoryDealGetInteger(tk, DEAL_TYPE);
      if(dt != DEAL_TYPE_BUY && dt != DEAL_TYPE_SELL) continue;
      ulong pid = (ulong)HistoryDealGetInteger(tk, DEAL_POSITION_ID);
      int j = -1;
      for(int x = 0; x < Tn; x++) if(T[x].pid == pid) { j = x; break; }
      if(j < 0)
        {
         ArrayResize(T, Tn + 1);
         j = Tn;
         Tn++;
         T[j].pid   = pid;
         T[j].sym   = HistoryDealGetString(tk, DEAL_SYMBOL);
         T[j].type  = (dt == DEAL_TYPE_BUY) ? 0 : 1;
         T[j].vin   = 0;
         T[j].vout  = 0;
         T[j].ot    = (long)HistoryDealGetInteger(tk, DEAL_TIME);
         T[j].ct    = 0;
         T[j].op    = HistoryDealGetDouble(tk, DEAL_PRICE);
         T[j].cp    = 0;
         T[j].pl    = 0;
         T[j].mae   = 0;
         T[j].mfe   = 0;
         T[j].mDone = false;
         string c = HistoryDealGetString(tk, DEAL_COMMENT);
         T[j].src = (StringFind(c, "CP#") == 0) ? (long)StringToInteger(StringSubstr(c, 3)) : 0;
        }
      T[j].vin += HistoryDealGetDouble(tk, DEAL_VOLUME);
      T[j].pl  += HistoryDealGetDouble(tk, DEAL_COMMISSION);
     }
   //--- exit deals (SL/TP/manual/copier — sab)
   for(int i = 0; i < n; i++)
     {
      ulong tk = HistoryDealGetTicket(i);
      if(tk == 0) continue;
      long e = HistoryDealGetInteger(tk, DEAL_ENTRY);
      if(e != DEAL_ENTRY_OUT && e != DEAL_ENTRY_OUT_BY && e != DEAL_ENTRY_INOUT) continue;
      ulong pid = (ulong)HistoryDealGetInteger(tk, DEAL_POSITION_ID);
      int j = -1;
      for(int x = 0; x < Tn; x++) if(T[x].pid == pid) { j = x; break; }
      if(j < 0) continue;
      T[j].vout += HistoryDealGetDouble(tk, DEAL_VOLUME);
      long t = (long)HistoryDealGetInteger(tk, DEAL_TIME);
      if(t >= T[j].ct) { T[j].ct = t; T[j].cp = HistoryDealGetDouble(tk, DEAL_PRICE); }
      T[j].pl += HistoryDealGetDouble(tk, DEAL_PROFIT) + HistoryDealGetDouble(tk, DEAL_SWAP) +
                 HistoryDealGetDouble(tk, DEAL_COMMISSION);
     }
   //--- sirf poore band hue, purana hisaab (mae) wapas lo
   int idx[];
   int Kn = 0;
   for(int x = 0; x < Tn; x++)
     {
      if(T[x].ct <= 0 || T[x].vout < T[x].vin - 0.0000001) continue;
      for(int y = 0; y < CTn; y++)
         if(CT[y].pid == T[x].pid && CT[y].mDone)
           {
            T[x].mae = CT[y].mae;
            T[x].mfe = CT[y].mfe;
            T[x].mDone = true;
            break;
           }
      ArrayResize(idx, Kn + 1);
      idx[Kn] = x;
      Kn++;
     }
   //--- naya pehle (band hone ka time)
   for(int x = 1; x < Kn; x++)
     {
      int v = idx[x];
      int y = x - 1;
      while(y >= 0 && T[idx[y]].ct < T[v].ct) { idx[y + 1] = idx[y]; y--; }
      idx[y + 1] = v;
     }
   if(Kn > 1000) Kn = 1000;
   ArrayResize(CT, Kn);
   for(int x = 0; x < Kn; x++) CTCopy(CT[x], T[idx[x]]);
   CTn = Kn;
   lastHD = n;
  }

//--- M1 se: band trades ka mae/mfe, khuli positions ka, aur din ka basket
void FlRetro()
  {
   CalcOff();
   long now = (long)TimeTradeServer();
   RFrom = now - FL_DAYS * 86400;
   RFrom -= RFrom % 60;
   RSn = 0;
   RTn = 0;
   int N = (int)((now - RFrom) / 60) + 3;
   double acc[];
   ArrayResize(acc, N);
   ArrayInitialize(acc, 0);
   double dummy[];
   bool ok = true;
   double a, b;

   for(int i = 0; i < CTn; i++)
     {
      if(CT[i].ct < RFrom) continue;
      if(Excur(CT[i].sym, CT[i].type, CT[i].vin, CT[i].op, CT[i].ot, CT[i].ct, a, b, acc, true))
        {
         if(!CT[i].mDone)
           {
            int f = FindU(FWt, FWn, CT[i].pid);         // live dekha tha to wo bhi
            if(f >= 0) { a = MathMin(a, FWv[f]); b = MathMax(b, FBv[f]); }
            CT[i].mae = MathMin(a, 0);
            CT[i].mfe = MathMax(b, 0);
            CT[i].mDone = true;
           }
        }
      else ok = false;
     }

   //--- meri khuli copied positions
   OMn = 0;
   int pt = PositionsTotal();
   ulong  ptk[]; string psy[]; int pty[]; double pvo[], pop[]; long pot[];
   int pn = 0;
   for(int i = pt - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0 || PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      ArrayResize(ptk, pn + 1); ArrayResize(psy, pn + 1); ArrayResize(pty, pn + 1);
      ArrayResize(pvo, pn + 1); ArrayResize(pop, pn + 1); ArrayResize(pot, pn + 1);
      ptk[pn] = tk;
      psy[pn] = PositionGetString(POSITION_SYMBOL);
      pty[pn] = (int)PositionGetInteger(POSITION_TYPE);
      pvo[pn] = PositionGetDouble(POSITION_VOLUME);
      pop[pn] = PositionGetDouble(POSITION_PRICE_OPEN);
      pot[pn] = (long)PositionGetInteger(POSITION_TIME);
      pn++;
     }
   for(int i = 0; i < pn; i++)
     {
      if(Excur(psy[i], pty[i], pvo[i], pop[i], pot[i], now + 60, a, b, acc, true))
        {
         ArrayResize(OMt, OMn + 1);
         ArrayResize(OMv, OMn + 1);
         OMt[OMn] = ptk[i];
         OMv[OMn] = MathMin(a, 0);
         OMn++;
        }
      else ok = false;
     }

   //--- source ki khuli positions (source ka time -> GMT -> mera server time)
   OSn = 0;
   if(hOk && SPn > 0)
     {
      long sOff = hSrv - ((long)TimeGMT() - ((long)TimeLocal() - hLocal));
      sOff = (long)MathRound(sOff / 900.0) * 900;
      for(int s = 0; s < SPn; s++)
        {
         string dsy = MapSymbol(SP[s].sym);
         if(dsy == "") continue;
         long ot = SP[s].time - sOff + flOff;
         if(Excur(dsy, SP[s].type, SP[s].vol, SP[s].open, ot, now + 60, a, b, dummy, false))
           {
            ArrayResize(OSt, OSn + 1);
            ArrayResize(OSv, OSn + 1);
            OSt[OSn] = SP[s].tk;
            OSv[OSn] = MathMin(a, 0);
            OSn++;
           }
        }
     }

   //--- din ka basket sabse bura (IST din)
   int dk0 = DayKey((long)TimeGMT()) - (FL_DAYS - 1);
   for(int d = 0; d < FL_DAYS; d++) { BKw[d] = 0; BKa[d] = 0; }
   for(int x = 0; x < N; x++)
     {
      if(acc[x] >= 0) continue;
      long g = RFrom + (long)x * 60 - flOff;
      int d = DayKey(g) - dk0;
      if(d < 0 || d >= FL_DAYS) continue;
      if(acc[x] < BKw[d]) { BKw[d] = acc[x]; BKa[d] = g; }
     }
   BKd  = dk0;
   BKok = ok;
  }

void FlWork()
  {
   if(GetTickCount() - lastFlLive >= 500)
     {
      lastFlLive = GetTickCount();
      FlLive();
     }
   if(lastCTb == 0 || GetTickCount() - lastCTb >= 5000)
     {
      lastCTb = GetTickCount();
      int before = lastHD;
      BuildClosed();
      if(lastRetro == 0 || lastHD != before || GetTickCount() - lastRetro >= (uint)(BKok ? 30000 : 15000))
        {
         lastRetro = GetTickCount();
         FlRetro();
        }
     }
  }

//--- row ke liye: sabse bura (live aur M1 me jo zyada bura)
double RowWorst(const ulong tk, const bool mine, bool &has)
  {
   has = false;
   double w = 0;
   int i = mine ? FindU(FWt, FWn, tk) : FindU(SWt, SWn, tk);
   if(i >= 0) { has = true; w = MathMin(w, mine ? FWv[i] : SWv[i]); }
   int j = mine ? FindU(OMt, OMn, tk) : FindU(OSt, OSn, tk);
   if(j >= 0) { has = true; w = MathMin(w, mine ? OMv[j] : OSv[j]); }
   return w;
  }

string WJ(const ulong tk, const bool mine)
  {
   bool has;
   double w = RowWorst(tk, mine, has);
   return has ? DoubleToString(w, 2) : "null";
  }

string FlJson()
  {
   long g = (long)TimeGMT();
   bool sf = SourceFresh();
   string js = ",\"fl\":{\"sok\":" + (sf ? "true" : "false") +
               ",\"sn\":" + DoubleToString(sf ? hEq - hBal : 0, 2) +
               ",\"mn\":" + DoubleToString(CopiedPL(), 2) +
               ",\"ok\":" + (BKok ? "true" : "false") +
               ",\"days\":[";
   int today = DayKey(g);
   for(int d = 0; d < FL_DAYS; d++)
     {
      int dk = today - d;
      string k = IntegerToString(dk);
      string sv = "null", sa = "0";
      if(GlobalVariableCheck(GVName("fs" + k)))
        {
         sv = DoubleToString(GlobalVariableGet(GVName("fs" + k)), 2);
         sa = DoubleToString(GlobalVariableGet(GVName("fsa" + k)), 0);
        }
      double mw = 0;
      long   ma = 0;
      bool   mh = false;
      if(GlobalVariableCheck(GVName("fm" + k)))
        {
         mw = GlobalVariableGet(GVName("fm" + k));
         ma = (long)GlobalVariableGet(GVName("fma" + k));
         mh = true;
        }
      int bi = dk - BKd;
      if(BKd > 0 && bi >= 0 && bi < FL_DAYS && BKw[bi] < mw - 0.005)
        {
         mw = BKw[bi];
         ma = BKa[bi];
         mh = true;
        }
      if(d > 0) js += ",";
      js += "{\"d\":" + k + ",\"s\":" + sv + ",\"sa\":" + sa +
            ",\"m\":" + (mh ? DoubleToString(mw, 2) : "null") + ",\"ma\":" + IntegerToString(ma) + "}";
     }
   js += "],\"ct\":[";
   int shown = 0;
   for(int i = 0; i < CTn && shown < 20; i++)
     {
      int dg = (int)SymbolInfoInteger(CT[i].sym, SYMBOL_DIGITS);
      if(dg <= 0) dg = 2;
      if(shown > 0) js += ",";
      js += "{\"sym\":\"" + JEsc(CT[i].sym) + "\"" +
            ",\"t\":\"" + TypeName(CT[i].type) + "\"" +
            ",\"v\":" + DoubleToString(CT[i].vin, 2) +
            ",\"ot\":" + IntegerToString(CT[i].ot - flOff) +
            ",\"ct\":" + IntegerToString(CT[i].ct - flOff) +
            ",\"op\":" + DoubleToString(CT[i].op, dg) +
            ",\"cp\":" + DoubleToString(CT[i].cp, dg) +
            ",\"pl\":" + DoubleToString(CT[i].pl, 2) +
            ",\"md\":" + (CT[i].mDone ? "true" : "false") +
            ",\"mae\":" + DoubleToString(CT[i].mae, 2) +
            ",\"mfe\":" + DoubleToString(CT[i].mfe, 2) +
            ",\"src\":" + IntegerToString(CT[i].src) + "}";
      shown++;
     }
   js += "],\"nct\":" + IntegerToString(CTn) + "}";
   return js;
  }

void WriteStatus()
  {
   string js = "{";
   js += "\"v\":\"" + EA_VER + "\"";
   js += ",\"at\":" + IntegerToString((long)TimeGMT());
   js += ",\"on\":" + (cOn ? "true" : "false");
   js += ",\"cfg\":" + (cLoaded ? "true" : "false");
   js += ",\"cfgAt\":" + IntegerToString(cfgAt);
   js += ",\"dd\":" + (ddTrip ? "true" : "false");
   js += ",\"algo\":" + (TradingAllowed() ? "true" : "false");
   js += ",\"warn\":\"" + JEsc(warnMsg) + "\"";
   js += ",\"cmdDone\":" + DoubleToString(lastCmdDone, 0);
   js += ",\"symMode\":" + IntegerToString(cSymMode);

   long age = hOk ? (long)TimeLocal() - hLocal : -1;
   js += ",\"src\":{\"ok\":" + (SourceFresh() ? "true" : "false") +
         ",\"age\":" + IntegerToString(age) +
         ",\"login\":" + IntegerToString(hLogin) +
         ",\"server\":\"" + JEsc(hServer) + "\"" +
         ",\"inv\":" + (hTrade ? "false" : "true") +
         ",\"bal\":" + DoubleToString(hBal, 2) +
         ",\"eq\":" + DoubleToString(hEq, 2) +
         ",\"n\":" + IntegerToString(SPn) +
         ",\"np\":" + IntegerToString(POn) + "}";

   js += ",\"dst\":{\"login\":" + IntegerToString(myLogin) +
         ",\"server\":\"" + JEsc(AccountInfoString(ACCOUNT_SERVER)) + "\"" +
         ",\"bal\":" + DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE), 2) +
         ",\"eq\":" + DoubleToString(AccountInfoDouble(ACCOUNT_EQUITY), 2) +
         ",\"cur\":\"" + JEsc(AccountInfoString(ACCOUNT_CURRENCY)) + "\"" +
         ",\"n\":" + IntegerToString(CountMappedPos()) +
         ",\"np\":" + IntegerToString(CountMyOrders()) +
         ",\"pl\":" + DoubleToString(CopiedPL(), 2) + "}";

   //--- rows
   js += ",\"rows\":[";
   int rows = 0;
   for(int s = 0; s < SPn && rows < 40; s++)
     {
      string st = "WAIT";
      string dsym = "";
      long   dtk = 0;
      double dv = 0, dp = 0;
      int mi = FindMap(SP[s].tk);
      if(mi >= 0)
        {
         st = "COPY";
         dtk = (long)MP[mi].dst;
         dsym = MP[mi].dsym;
         if(PositionSelectByTicket(MP[mi].dst))
           {
            dv = PositionGetDouble(POSITION_VOLUME);
            dp = PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
           }
        }
      else
        {
         int k = FindSkip(SP[s].tk);
         if(k >= 0) st = "SKIP:" + SKw[k];
         else if(FindFail(SP[s].tk) >= 0) st = "RETRY";
         else if(!cOn) st = "OFF";
         else if(ddTrip) st = "LIMIT";
        }
      if(rows > 0) js += ",";
      js += "{\"s\":" + IntegerToString((long)SP[s].tk) +
            ",\"sym\":\"" + JEsc(SP[s].sym) + "\"" +
            ",\"t\":\"" + TypeName(SP[s].type) + "\"" +
            ",\"sv\":" + DoubleToString(SP[s].vol, 2) +
            ",\"sp\":" + DoubleToString(SP[s].pl, 2) +
            ",\"d\":" + IntegerToString(dtk) +
            ",\"dsym\":\"" + JEsc(dsym) + "\"" +
            ",\"dv\":" + DoubleToString(dv, 2) +
            ",\"dp\":" + DoubleToString(dp, 2) +
            ",\"smx\":" + WJ(SP[s].tk, false) +
            ",\"dmx\":" + (dtk > 0 ? WJ((ulong)dtk, true) : "null") +
            ",\"st\":\"" + st + "\"}";
      rows++;
     }
   //--- mere trades jinka source ab nahi dikh raha
   for(int i = 0; i < MPn && rows < 40; i++)
     {
      if(SrcAny(MP[i].src)) continue;
      if(!PositionSelectByTicket(MP[i].dst)) continue;   // pending ki row pend list me hai
      double dv = 0, dp = 0;
      int typ = 0;
      if(PositionSelectByTicket(MP[i].dst))
        {
         dv = PositionGetDouble(POSITION_VOLUME);
         dp = PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
         typ = (int)PositionGetInteger(POSITION_TYPE);
        }
      if(rows > 0) js += ",";
      js += "{\"s\":" + IntegerToString((long)MP[i].src) +
            ",\"sym\":\"\",\"t\":\"" + TypeName(typ) + "\",\"sv\":0,\"sp\":0" +
            ",\"d\":" + IntegerToString((long)MP[i].dst) +
            ",\"dsym\":\"" + JEsc(MP[i].dsym) + "\"" +
            ",\"dv\":" + DoubleToString(dv, 2) +
            ",\"dp\":" + DoubleToString(dp, 2) +
            ",\"dmx\":" + WJ(MP[i].dst, true) +
            ",\"st\":\"" + (mapLogin == hLogin ? "CLOSING" : "ORPHAN") + "\"}";
      rows++;
     }
   js += "]";

   //--- source ke pending orders (sirf dikhane ke liye)
   js += ",\"pend\":[";
   for(int k = 0; k < POn && k < 20; k++)
     {
      int dg = (int)SymbolInfoInteger(PO[k].sym, SYMBOL_DIGITS);
      if(dg <= 0) dg = 2;
      if(k > 0) js += ",";
      js += "{\"s\":" + IntegerToString((long)PO[k].tk) +
            ",\"sym\":\"" + JEsc(PO[k].sym) + "\"" +
            ",\"t\":\"" + PendName(PO[k].type) + "\"" +
            ",\"v\":" + DoubleToString(PO[k].vol, 2) +
            ",\"p\":" + DoubleToString(PO[k].price, dg) +
            ",\"sl\":" + DoubleToString(PO[k].sl, dg) +
            ",\"tp\":" + DoubleToString(PO[k].tp, dg) +
            ",\"exp\":" + IntegerToString(PO[k].exp);
      int pm = FindMap(PO[k].tk);
      string pst = "WAIT";
      long   pd  = 0;
      if(pm >= 0) { pst = "COPY"; pd = (long)MP[pm].dst; }
      else if(!SymAllowed(PO[k].sym))   pst = "FILTER";
      else if(FindSkip(PO[k].tk) >= 0)  pst = "SKIP";
      else if(FindPSkip(PO[k].tk) >= 0) pst = "NOPEND";
      else if(!cOn)   pst = "OFF";
      else if(!cPend) pst = "NOCOPY";
      else if(ddTrip) pst = "LIMIT";
      js += ",\"d\":" + IntegerToString(pd) + ",\"st\":\"" + pst + "\"}";
     }
   js += "]";

   js += FlJson();

   //--- log (naya pehle)
   js += ",\"log\":[";
   for(int i = LOGn - 1; i >= 0; i--)
     {
      if(i < LOGn - 1) js += ",";
      js += "\"" + JEsc(LOG[i]) + "\"";
     }
   js += "]}";

   WriteFileText(F_STTMP, F_STATUS, js);
  }

//+------------------------------------------------------------------+
//| PANEL                                                            |
//+------------------------------------------------------------------+
void Panel()
  {
   string s = "SamuSignal CopyTrade — EXECUTOR v" + EA_VER + "\n";
   s += "Copy: " + (cOn ? "ON" : "OFF") + (ddTrip ? "  (LOSS LIMIT — ruka)" : "") +
        "   Settings: " + (InpUseAppConfig ? (cLoaded ? "App se" : "App ka intezaar") : "Inputs se") + "\n";
   s += "Source: " + (hOk ? IntegerToString(hLogin) + " @ " + hServer : "—") +
        "   " + (SourceFresh() ? "LIVE" : "OFFLINE") + "   trades " + IntegerToString(SPn) +
        "   pending " + IntegerToString(POn) + "\n";
   s += "Copied: " + IntegerToString(MPn) + "   P/L " + DoubleToString(CopiedPL(), 2) + "\n";
   string dk = IntegerToString(DayKey((long)TimeGMT()));
   double fsw = GlobalVariableCheck(GVName("fs" + dk)) ? GlobalVariableGet(GVName("fs" + dk)) : 0;
   double fmw = GlobalVariableCheck(GVName("fm" + dk)) ? GlobalVariableGet(GVName("fm" + dk)) : 0;
   s += "Floating aaj sabse bura: source " + DoubleToString(fsw, 2) + "   mera " + DoubleToString(fmw, 2) +
        "   (band trades 7 din: " + IntegerToString(CTn) + ")\n";
   if(warnMsg != "") s += "! " + warnMsg + "\n";
   if(LOGn > 0) s += "Last: " + LOG[LOGn - 1];
   Comment(s);
  }

//+------------------------------------------------------------------+
//| EVENTS                                                           |
//+------------------------------------------------------------------+
int OnInit()
  {
   string fd = InpFolder;
   StringTrimLeft(fd); StringTrimRight(fd);
   if(fd == "") fd = "SamuCopy";
   CP_FOLDER = fd;
   F_MASTER  = fd + "\\master.txt";
   F_CONFIG  = fd + "\\config.json";
   F_STATUS  = fd + "\\status.json";
   F_STTMP   = fd + "\\status.tmp";
   if(StringLen(InpMasterDir) > 0) F_MASTER = InpMasterDir + "\\m_none\\master.txt";
   FolderCreate(CP_FOLDER, FILE_COMMON);

   if(AccountInfoInteger(ACCOUNT_LOGIN) == 0)
     {
      // terminal abhi login kar raha hai — login aane tak har 1 sec dekho
      g_waitLogin = true;
      EventSetTimer(1);
      Comment("SamuSignal CopyTrade — EXECUTOR v" + EA_VER + "\nAccount login ka intezaar...");
      return(INIT_SUCCEEDED);
     }
   return(DoInit() ? INIT_SUCCEEDED : INIT_FAILED);
  }

bool DoInit()
  {
   myLogin = AccountInfoInteger(ACCOUNT_LOGIN);
   trade.SetExpertMagicNumber((ulong)InpMagic);
   trade.SetDeviationInPoints((ulong)InpSlippagePts);
   trade.SetAsyncMode(false);
   trade.LogLevel(LOG_LEVEL_ERRORS);

   LoadState();
   RecoverByComment();

   if(GlobalVariableCheck(GVName("start"))) startSrv = (long)GlobalVariableGet(GVName("start"));
   if(GlobalVariableCheck(GVName("dd")))    ddTrip = true;
   if(GlobalVariableCheck(GVName("cmd")))   lastCmdDone = GlobalVariableGet(GVName("cmd"));

   if(InpUseAppConfig) ReadConfig(); else InputsToCfg();
   // pehli baar: agar copy pehle se ON thi aur start time yaad hai to wahi chalega
   prevOn = cOn;                     // restart ko ON/OFF badlaav nahi maante
   if(cOn && startSrv == 0) Log("Copy ON mila — start time source se set hoga");
   if(cCmdId > 0 && lastCmdDone == 0) { lastCmdDone = cCmdId; GlobalVariableSet(GVName("cmd"), lastCmdDone); } // purana command dobara na chale

   int ms = InpTimerMs;
   if(ms < 100) ms = 100;
   if(!EventSetMillisecondTimer(ms))
     {
      Print("SamuCopy Executor: timer start nahi hua ", GetLastError());
      return(false);
     }
   Log("Executor v" + EA_VER + " chalu — account " + IntegerToString(myLogin) + ", yaad " +
       IntegerToString(MPn) + " copied trades");
   if(AccountInfoInteger(ACCOUNT_MARGIN_MODE) != ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
      Log("DHYAN: ye NETTING account hai — hedge account best rehta hai");
   return(true);
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   if(g_waitLogin) { Comment(""); return; }
   SaveState();
   Comment("");
  }

void OnTick() { }

void OnTimer()
  {
   if(g_waitLogin)
     {
      if(AccountInfoInteger(ACCOUNT_LOGIN) == 0) return;
      EventKillTimer();
      g_waitLogin = false;
      if(!DoInit()) ExpertRemove();
      return;
     }
   if(InpUseAppConfig)
     {
      if(GetTickCount() - lastCfgRead > 1000)
        {
         lastCfgRead = GetTickCount();
         ReadConfig();
        }
     }
   else InputsToCfg();

   TrackOnOff();
   HandleCmd();
   if(GetTickCount() - lastRecover > 5000) { lastRecover = GetTickCount(); RecoverByComment(); }   // v1.08
   ReadMaster();
   Sync();
   FlWork();

   if(GetTickCount() - lastStatus > 2000)
     {
      lastStatus = GetTickCount();
      PruneSkip();
      WriteStatus();
     }
   if(GetTickCount() - lastPanel > 1000)
     {
      lastPanel = GetTickCount();
      Panel();
     }
  }
//+------------------------------------------------------------------+
