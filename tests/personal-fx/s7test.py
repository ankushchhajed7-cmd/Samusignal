# PERSONAL FX ka Strategy 7 hissa ASLI EA file se nikaal kar C++ me nakli MT5 (hedging broker) par chalata hai.
#   python3 tests/personal-fx/s7test.py "<EA .mq5>" <out.cpp>   phir: g++ -O2 -std=c++17 -o s7 <out.cpp>
#   ./s7 bars.csv cycles.csv SYMBOL waitOn [restart] -> har cycle: i0,dir,lockT,startT,end,why,pl,trades,minFl
import re,sys
s=open(sys.argv[1],encoding='utf8').read()
inp='\n'.join(re.findall(r'^(?:input|const) +((?:double|bool|int|string)\s+S7_\w+\s*=\s*[^;]+;)',s,re.M))
a=s.index('string S7Gv(string what, string sym)'); b=s.index('//|  v11.29 TRADE LOG',a); code=s[a:s.rindex('//+---',0,b)]
new='S7_WaitOn' in inp
if not new: inp+='\nbool S7_WaitOn=false; string S7_WaitPairs="";'
c=re.sub(r'//[^\n]*','',code)
c=re.sub(r'"(?:[^"\\]|\\.)*"',lambda m:'Str('+m.group(0)+')',c); inp=re.sub(r'//[^\n]*','',inp)
c=re.sub(r'string k\[\] = \{',r'std::vector<string> k = {',c)
c=re.sub(r'\b(string|MqlRates|double|int|datetime)\s+(\w+)\[\];',r'std::vector<\1> \2;',c)
c=re.sub(r'\bSymbolInfoInteger\(sym, SYMBOL_DIGITS\)','2',c)
open(sys.argv[2],'w').write(r'''
#include <map>
#include <string>
#include <vector>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <climits>
#include <algorithm>
#include <cstring>
typedef std::string string; typedef long long datetime; typedef unsigned long ulong; inline string Str(const char*c){return string(c);}
enum{SYMBOL_BID,SYMBOL_ASK,SYMBOL_POINT,POSITION_TYPE_BUY=0,POSITION_TYPE_SELL=1,TRADE_RETCODE_DONE=10009,TRADE_RETCODE_PLACED=10008,DEAL_SYMBOL,DEAL_ENTRY,DEAL_ENTRY_OUT,DEAL_ENTRY_OUT_BY,DEAL_ENTRY_INOUT,DEAL_MAGIC,DEAL_TIME,DEAL_PROFIT,DEAL_SWAP,DEAL_COMMISSION,DEAL_FEE,clrLime,clrSilver,clrOrange,clrRed,STRAT_7_BALANCE=7};
enum ENUM_TIMEFRAMES{PERIOD_M5=300,PERIOD_M15=900,PERIOD_H1=3600}; int Strategy=7; typedef int color;
double gBid=0,SP=7; datetime gT=0; long MagicNumber=77; int MaxOpenTrades=1000; bool UseDailyLimits=false,g_DailyLimitHit=false; datetime g_S6WarnMax=0; int nPush=0; bool gFailOpen=false;
struct MqlRates{datetime time; double open,high,low,close; long tick_volume;};
struct Bar{datetime t;double o,h,l,c;long v;}; std::vector<Bar> M1; size_t gI=0; double cO,cH,cL,cC; long cV;
struct TF{int sec;std::vector<MqlRates> b;}; TF TFs[3]={{300,{}},{900,{}},{3600,{}}}; size_t tfIdx[3];
void ArraySetAsSeries(std::vector<MqlRates>&,bool){} int PeriodSeconds(ENUM_TIMEFRAMES t){return (int)t;}
int CopyRates(string,ENUM_TIMEFRAMES tf,int,int cnt,std::vector<MqlRates>&r){int q=tf==300?0:tf==900?1:2;TF&T=TFs[q];datetime k=gT-gT%T.sec;auto it=std::upper_bound(T.b.begin(),T.b.end(),k,[](datetime a,const MqlRates&m){return a<m.time;});size_t n=it-T.b.begin();if(!n)return 0;size_t f=n>(size_t)cnt?n-cnt:0;r.assign(T.b.begin()+f,T.b.begin()+n);
 MqlRates&L=r.back(); if(L.time==k){ /* chalu candle: sirf ab tak ka hissa */ L.high=L.low=L.close=L.open; L.tick_volume=0; size_t i=gI; while(i>0&&M1[i-1].t>=k)i--; for(;i<gI;i++){L.high=std::max(L.high,M1[i].h);L.low=std::min(L.low,M1[i].l);L.close=M1[i].c;L.tick_volume+=M1[i].v;} L.close=gBid;L.high=std::max(L.high,gBid);L.low=std::min(L.low,gBid);} return r.size();}
double SymbolInfoDouble(string,int w){return w==SYMBOL_BID?gBid:w==SYMBOL_ASK?gBid+SP:0.01;}
template<class A,class B> double MathMax(A a,B b){return a>b?(double)a:(double)b;} template<class A,class B> double MathMin(A a,B b){return a<b?(double)a:(double)b;} double MathAbs(double x){return fabs(x);} double NormalizeDouble(double p,int d){double m=pow(10,d);return round(p*m)/m;}
string IntegerToString(long long x){return std::to_string(x);} string DoubleToString(double x,int d){char b[60];snprintf(b,60,"%.*f",d,x);return b;}
bool gLog=false; inline void P1(const string&s){fputs(s.c_str(),stderr);} inline void P1(const char*s){fputs(s,stderr);} template<class T> void P1(T x){fprintf(stderr,"%g",(double)x);} template<class... A> void Print(A... a){if(gLog){(P1(a),...);fputc('\n',stderr);}}
int StringFind(const string&s,const string&f){auto p=s.find(f);return p==string::npos?-1:(int)p;} string StringSubstr(const string&s,int a,int n=-1){return n<0?s.substr(a):s.substr(a,n);} int StringLen(const string&s){return s.size();} double StringToDouble(const string&s){return atof(s.c_str());}
void StringToUpper(string&s){for(auto&c:s)c=toupper(c);} void StringTrimLeft(string&s){while(!s.empty()&&s[0]==' ')s.erase(0,1);} void StringTrimRight(string&s){while(!s.empty()&&s.back()==' ')s.pop_back();}
int StringSplit(const string&s,char c,std::vector<string>&r){r.clear();size_t a=0;for(;;){size_t b=s.find(c,a);r.push_back(s.substr(a,b==string::npos?b:b-a));if(b==string::npos)break;a=b+1;}return r.size();} template<class T> int ArraySize(const std::vector<T>&v){return v.size();} template<class T> void ArrayResize(std::vector<T>&v,int n){v.resize(n);}
std::map<string,double> GV; bool GlobalVariableCheck(string k){return GV.count(k);} double GlobalVariableGet(string k){auto i=GV.find(k);return i==GV.end()?0:i->second;} void GlobalVariableSet(string k,double v){GV[k]=v;} void GlobalVariableDel(string k){GV.erase(k);} int GlobalVariablesTotal(){return GV.size();} string GlobalVariableName(int i){auto t=GV.begin();std::advance(t,i);return t->first;}
double S6GvGet(string n){return GlobalVariableGet(n);} string S6Gv(string w,string s){return "PFX6"+w+"_77_"+s;} datetime TimeCurrent(){return gT;}
struct Pos{int ty;double op,vol;datetime t;long long ms;string cm;ulong id;long mg;}; std::vector<Pos> PS; string gSym; double gOut=0; string gWhy; long long gMs=0;
int PositionsTotal(){return PS.size();} double pr(const Pos&p){return (p.ty==0?gBid-p.op:p.op-(gBid+SP))*p.vol;}
struct{Pos*c;bool SelectByIndex(int i){c=&PS[i];return true;} string Symbol(){return gSym;} double Volume(){return c->vol;} int PositionType(){return c->ty;} double PriceOpen(){return c->op;} double Swap(){return 0;} double Profit(){return pr(*c);} datetime Time(){return c->t;} long long TimeMsc(){return c->ms;} string Comment(){return c->cm;}} posInfo;
bool IsOurPos(){return true;} string PosComment(){return posInfo.Comment();} double ProfitPerPriceUnitPerLot(string){return 1.0;} double NormalizeLot(string,double l){return round(floor(l/0.01)*0.01*100)/100;} int GetSymbolPositionCount(string){return PS.size();}
struct FDeal{string sym;datetime t;ulong pid;double pf;}; std::vector<FDeal> HD; struct FOrd{datetime t;long mg;string cm;}; std::map<ulong,FOrd> HO; bool gHistOn=true; ulong gPid=1000; bool ManageManualTrades=true;
void openPosM(int ty,double lot,string cm,long mg){ulong id=++gPid;PS.push_back({ty,ty==0?gBid+SP:gBid,lot,gT,++gMs+gT*1000,cm,id,mg});HO[id]={gT,mg,cm};}
void openPos(int ty,double lot,string cm){openPosM(ty,lot,cm,cm.rfind("PFX",0)==0?77:0);}
void closeIdx(size_t i,bool hist=true){if(hist)HD.push_back({gSym,gT,PS[i].id,pr(PS[i])});PS.erase(PS.begin()+i);}
struct{void SetTypeFillingBySymbol(string){} int rc=TRADE_RETCODE_DONE; bool Buy(double l,string,double,double,double,string c){if(gFailOpen){rc=1;return false;}rc=TRADE_RETCODE_DONE;openPos(0,l,c);return true;} bool Sell(double l,string,double,double,double,string c){if(gFailOpen){rc=1;return false;}rc=TRADE_RETCODE_DONE;openPos(1,l,c);return true;} int ResultRetcode(){return rc;} string ResultRetcodeDescription(){return "";} double ResultPrice(){return gBid;}} trade;
enum{DEAL_POSITION_ID=500,ORDER_TIME_DONE,ORDER_MAGIC,ORDER_COMMENT,ACCOUNT_LOGIN,MQL_TESTER,FILE_READ=1,FILE_WRITE=2,FILE_TXT=4,FILE_ANSI=8,FILE_COMMON=16,FILE_SHARE_READ=32}; const int INVALID_HANDLE=-1;
int PfxSmartClose(string){gOut=0;for(auto&p:PS){gOut+=pr(p);HD.push_back({gSym,gT,p.id,pr(p)});}PS.clear();return 0;}
bool HistorySelect(datetime,datetime){return gHistOn;} int HistoryDealsTotal(){return HD.size();} ulong HistoryDealGetTicket(int i){return i+1;} string HistoryDealGetString(ulong d,int){return HD[d-1].sym;}
long HistoryDealGetInteger(ulong d,int w){auto&x=HD[d-1];if(w==DEAL_ENTRY)return DEAL_ENTRY_OUT;if(w==DEAL_TIME)return x.t;if(w==DEAL_POSITION_ID)return x.pid;if(w==DEAL_MAGIC)return HO[x.pid].mg;return 0;} double HistoryDealGetDouble(ulong d,int w){return w==DEAL_PROFIT?HD[d-1].pf:0;}
long HistoryOrderGetInteger(ulong pid,int w){auto it=HO.find(pid);if(it==HO.end())return 0;return w==ORDER_TIME_DONE?it->second.t:w==ORDER_MAGIC?it->second.mg:0;} string HistoryOrderGetString(ulong pid,int){auto it=HO.find(pid);return it==HO.end()?"":it->second.cm;}
std::vector<string> CYC; bool gCycHdr=false; int FileOpen(string,int){return 1;} long FileSize(int){return gCycHdr?1:0;} void FileSeek(int,long,int){} void FileWriteString(int,string s){if(!gCycHdr)gCycHdr=true;else CYC.push_back(s);} void FileClose(int){} int GetLastError(){return 0;}
long AccountInfoInteger(int){return 123456;} int MQLInfoInteger(int){return 0;} string TlIst(datetime t){return std::to_string((long long)t);}
string gMsg; std::vector<string> pushes; void S6Push(string m){nPush++;pushes.push_back(m);if(gLog)fprintf(stderr,"%lld %s\n",gT,m.c_str());} void S6Log(string,string){} void S6LvErr(string){} void S6LvWhy(string,string w){gWhy=w;} void S6SrlNow(string,string,int){} string gPanel; void S6MnlPanelSet(string,double,double,double,bool,int,string st){gPanel=st;}
template<class... A> void S1LivePut(A...){} void S1CycPut(string,datetime,string){}
'''+inp+'\n'+c+r'''
void resetCache(){
'''+('for(int i=0;i<20;i++){g_S7wSym[i]="";g_S7wBar[i]=0;} g_S7wN=0;' if new else '')+('g_S7rSym.clear();g_S7rN.clear();g_S7rV.clear();g_S7rOld.clear();g_S7rAt.clear();g_S7rCs.clear();g_S7rHold.clear();' if 'g_S7rSym' in code else '')+r'''
}
#ifndef NOMAIN
int main(int ac,char**av){ gSym=av[3]; S7_WaitOn=atoi(av[4]); bool rst=ac>5&&atoi(av[5]); if(ac>6)SP=atof(av[6]);
 {FILE*f=fopen(av[1],"r");char b[256];fgets(b,256,f);while(fgets(b,256,f)){Bar x;double sp;sscanf(b,"%lld,%lf,%lf,%lf,%lf,%ld,%lf",&x.t,&x.o,&x.h,&x.l,&x.c,&x.v,&sp);M1.push_back(x);}fclose(f);}
 for(int q=0;q<3;q++){TF&T=TFs[q];for(auto&x:M1){datetime k=x.t-x.t%T.sec;if(T.b.empty()||T.b.back().time!=k)T.b.push_back({k,x.o,x.h,x.l,x.c,x.v});else{auto&m=T.b.back();m.high=std::max(m.high,x.h);m.low=std::min(m.low,x.l);m.close=x.c;m.tick_volume+=x.v;}}}
 FILE*f=fopen(av[2],"r");char b[256];while(fgets(b,256,f)){ long i0;int d;if(sscanf(b,"%ld,%d",&i0,&d)!=2)continue; PS.clear();GV.clear();HD.clear();HO.clear();resetCache();gWhy="";gOut=0;pushes.clear(); datetime t0=M1[i0].t,lockT=0,startT=0,end=0;double mn=0;int mx=0;bool done=false;
  gI=i0;gBid=M1[i0].o;gT=t0;openPos(d>0?0:1,0.01,""); 
  auto tick=[&](double p){gBid=p;double k=0;bool B=false,S=false;for(auto&q:PS){k+=pr(q);(q.ty==0?B:S)=true;}if(k<mn)mn=k;size_t n0=PS.size();S7Manage(gSym);if((int)PS.size()>mx)mx=PS.size();if(PS.empty()&&n0){end=gT;return true;}if(!lockT){bool B2=false,S2=false;for(auto&q:PS)(q.ty==0?B2:S2)=true;if(B2&&S2)lockT=gT;}if(!startT&&GV.count(S7Gv("Y",gSym)))startT=gT;return false;};
  double last=gBid; for(size_t i=i0;i<M1.size()&&!done;i++){ if(M1[i].t-t0>14*86400){end=M1[i].t;gWhy="OPEN";gBid=M1[i-1].c;gOut=0;for(auto&q:PS)gOut+=pr(q);break;} gI=i;Bar&x=M1[i];double pt[4]={x.o,x.c>=x.o?x.l:x.h,x.c>=x.o?x.h:x.l,x.c}; if(rst&&(i-i0)%7==3)resetCache();
   for(int s=0;s<4&&!done;s++){gT=x.t+s*15; if(s==0){done=tick(x.o);last=x.o;continue;} double a=last,z=pt[s];int n=std::max(1,(int)ceil(fabs(z-a)/1.0));for(int q=1;q<=n&&!done;q++)done=tick(a+(z-a)*q/n);last=z;} }
  printf("%ld,%d,%lld,%lld,%lld,%s,%.2f,%d,%.2f\n",i0,d,lockT,startT,end,gWhy.substr(0,8).c_str(),gOut,mx,mn); } return 0; }
#endif
''')
