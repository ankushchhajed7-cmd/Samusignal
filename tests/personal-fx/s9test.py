# PERSONAL FX v11.33 ka Strategy 9 hissa (S9LockFor + ManageFlowTrades) asli EA file se nikaal kar C++ me nakli MT5 par
import re
s=open('vps-ea/PERSONAL FX v11.33 - GRID.mq5',encoding='utf8').read()
inp='\n'.join(re.findall(r'^input ((?:double|bool|int)\s+S9_\w+\s*=\s*[^;]+;)',s,re.M))
a=s.index('datetime g_S9FailAt = 0;'); b=s.index('//|  v11.27 STRATEGY 7 - HEDGE BALANCE GRID (user 25 Dec 2026)        |'); code=s[a:s.rindex('//+---',0,b)]
code=re.sub(r'double open = ([^,]+), curSL','double open = \\1, curSL',code)
open('/tmp/s9.cpp','w').write('''
#include <map>
#include <string>
#include <cmath>
#include <cstdio>
#include <vector>
#include <algorithm>
#include <cassert>
using std::string; typedef long long datetime;
enum{SYMBOL_BID,SYMBOL_ASK,SYMBOL_POINT,SYMBOL_DIGITS,SYMBOL_TRADE_STOPS_LEVEL,SYMBOL_TRADE_FREEZE_LEVEL,POSITION_TYPE_BUY=0,POSITION_TYPE_SELL=1};
double gBid=50000,SP=6.4; long gStops=0; datetime gT=0; bool failMod=false,failClose=false;
double SymbolInfoDouble(string,int w){return w==SYMBOL_BID?gBid:w==SYMBOL_ASK?gBid+SP:0.01;} long SymbolInfoInteger(string,int w){return w==SYMBOL_DIGITS?2:w==SYMBOL_TRADE_STOPS_LEVEL?gStops:0;}
template<class A,class B> double MathMax(A a,B b){return a>b?(double)a:(double)b;} double MathFloor(double x){return floor(x);} double NormalizeDouble(double p,int d){double m=pow(10,d);return round(p*m)/m;}
string IntegerToString(long long x){return std::to_string(x);} string DoubleToString(double x,int d){char b[60];snprintf(b,60,"%.*f",d,x);return b;}
template<class... A> void Print(A...){} datetime TimeTradeServer(){return gT;} datetime TimeLocal(){return gT;}
std::map<string,double> GV; bool GlobalVariableCheck(string k){return GV.count(k);} double GlobalVariableGet(string k){return GV[k];} void GlobalVariableSet(string k,double v){GV[k]=v;} void GlobalVariableDel(string k){GV.erase(k);}
struct P{ulong tk;int ty;double op,sl;datetime t;double vol;double swap;}; std::vector<P> PS; string gWhy; double gOut=0; int nMod=0;
int PositionsTotal(){return PS.size();} double prof(P&p){return (p.ty==0?gBid-p.op:p.op-(gBid+SP))*p.vol;}
struct{P*c;bool SelectByIndex(int i){c=&PS[i];return true;} string Symbol(){return "BTCUSDm";} ulong Ticket(){return c->tk;} long long Identifier(){return c->tk;} double Volume(){return c->vol;} int PositionType(){return c->ty;} double PriceOpen(){return c->op;} double StopLoss(){return c->sl;} double TakeProfit(){return 0;} double Swap(){return c->swap;} double Profit(){return prof(*c);} datetime Time(){return c->t;}} posInfo;
bool IsFlowPos(){return true;} void S5RememberWhy(ulong,string w){gWhy=w;} double ProfitPerPriceUnitPerLot(string){return 1.0;}
struct{void SetTypeFillingBySymbol(string){} int ResultRetcode(){return 0;} string ResultRetcodeDescription(){return "";}
 bool PositionClose(ulong t){if(failClose)return false;for(size_t i=0;i<PS.size();i++)if(PS[i].tk==t){gOut=prof(PS[i]);PS.erase(PS.begin()+i);return true;}return false;}
 bool PositionModify(ulong t,double sl,double){nMod++;if(failMod)return false;for(auto&p:PS)if(p.tk==t){assert(p.ty==0?sl<gBid:sl>gBid+SP);p.sl=sl;return true;}return false;}} trade;
'''+inp+'\n'+code+'''
void broker(){for(size_t i=0;i<PS.size();i++){P&p=PS[i];if(p.sl>0&&(p.ty==0?gBid<=p.sl:gBid+SP>=p.sl)){gOut=(p.ty==0?p.sl-p.op:p.op-p.sl)*p.vol;gWhy="BROKER";PS.erase(PS.begin()+i);return;}}}
void open(int ty,double sld){PS.clear();GV.clear();gWhy="";gBid=50000;gT=1000*300+62;double op=ty==0?gBid+SP:gBid;PS.push_back({7,ty,op,ty==0?op-sld:op+sld,gT,0.01,0});}
void step(double bid,int dt=1){gT+=dt;gBid=bid;broker();ManageFlowTrades();}
#define OK(x) do{ if(!(x)){printf("FAIL line %d: %s (why %s out %.3f)\\n",__LINE__,#x,gWhy.c_str(),gOut);return 1;} n++; }while(0)
int main(){int n=0;
 OK(S9LockFor(0.34)==0); OK(fabs(S9LockFor(0.35)-0.25)<1e-9); OK(fabs(S9LockFor(0.449)-0.25)<1e-9); OK(fabs(S9LockFor(0.45)-0.35)<1e-9); OK(fabs(S9LockFor(1.0)-0.85)<1e-9);
 open(0,80); step(50020); OK(PS.size()==1&&fabs(PS[0].sl-49926.4)<1e-6); step(50041.5); OK(fabs(PS[0].sl-(50006.4+25))<0.02); step(50062); OK(fabs(PS[0].sl-(50006.4+45))<0.02); step(50055); OK(fabs(PS[0].sl-(50006.4+45))<0.02); step(50040); OK(PS.empty()&&fabs(gOut-0.45)<0.001&&gWhy=="BROKER");
 open(1,80); step(49950); OK(PS.size()==1); step(49958); OK(PS.size()==1&&fabs(PS[0].sl-(50000-25))<0.02); step(49980); OK(PS.empty()&&fabs(gOut-0.25)<0.001);
 open(0,80); step(49925); OK(PS.empty()&&fabs(gOut+0.80)<0.001);
 open(0,80); step(50010); gT=1001*300-1; ManageFlowTrades(); OK(PS.size()==1); gT=1001*300; ManageFlowTrades(); OK(PS.empty()&&gWhy=="CANDLE BAND");
 open(0,80); step(50045); gT=1001*300+40; ManageFlowTrades(); OK(PS.size()==1); step(50100); OK(PS.size()==1&&PS[0].sl>50080);
 open(0,80); failMod=true; step(50045); OK(fabs(PS[0].sl-49926.4)<1e-6); step(50030); OK(PS.empty()&&gWhy=="LOCK"); failMod=false;
 open(0,80); PS[0].sl=0; step(50000); OK(PS[0].sl>0&&fabs(PS[0].sl-(50006.4-200))<0.02);
 open(0,80); PS[0].sl=0; failMod=true; step(49800); OK(PS.empty()&&gWhy=="SL"); failMod=false;
 open(0,80); gStops=3000; step(50042); OK(PS.size()==1&&fabs(PS[0].sl-49926.4)<1e-6); step(50070); OK(fabs(PS[0].sl-49926.4)<1e-6||PS[0].sl<=50040); gStops=0;
 printf("S9 EA test: %d PASS\\n",n);return 0;}
''')
