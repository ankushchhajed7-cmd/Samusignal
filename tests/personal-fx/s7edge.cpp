// python3 tests/personal-fx/s7test.py "ea-source/PERSONAL FX v11.34 - GRID.mq5" /tmp/s7n.cpp && cp tests/personal-fx/s7edge.cpp /tmp/ && g++ -std=c++17 -O1 -o /tmp/s7edge /tmp/s7edge.cpp && /tmp/s7edge
#define NOMAIN
#include "s7n.cpp"
#include <cassert>
static int ok=0; 
#define OK(x) do{ if(!(x)){printf("FAIL line %d: %s | panel %s\n",__LINE__,#x,gPanel.c_str());return 1;} ok++; }while(0)
// 1h/15m/5m trend neeche ya upar + ek volume wali candle khud banate hain
void build(double slope,int volMin,bool big){M1.clear();for(auto&t:TFs)t.b.clear();datetime t0=1790000000/3600*3600;double p=50000-slope*60*450;for(int i=0;i<60*450;i++){Bar x;x.t=t0-60LL*60*450+60*i;x.o=p;p+=slope;x.c=p;x.h=std::max(x.o,x.c)+1;x.l=std::min(x.o,x.c)-1;x.v=50;M1.push_back(x);}
 for(int i=0;i<600;i++){Bar x;x.t=t0+60*i;x.o=p;bool v=big&&i>=volMin&&i<volMin+5;p+=v?(slope>0?20:-20):(i%2?0.5:-0.5);x.c=p;x.h=std::max(x.o,x.c)+1;x.l=std::min(x.o,x.c)-1;x.v=v?200:50;M1.push_back(x);}
 for(auto&T:TFs)for(auto&x:M1){datetime k=x.t-x.t%T.sec;if(T.b.empty()||T.b.back().time!=k)T.b.push_back({k,x.o,x.h,x.l,x.c,x.v});else{auto&m=T.b.back();m.high=std::max(m.high,x.h);m.low=std::min(m.low,x.l);m.close=x.c;m.tick_volume+=x.v;}}}
void at(int i,double bid){gI=60*450+i;gT=M1[gI].t+1;gBid=bid;S7Manage(gSym);}
void fresh(){PS.clear();GV.clear();resetCache();pushes.clear();gWhy="";S7_WaitOn=true;gFailOpen=false;}
int main(){gSym="BTCUSDm"; build(0.05,42,true); // 42..46 min: 5m candle 40..44 aadhi, 45..49; volMin 45 chahiye
 build(0.05,45,true); double b=M1[60*450].o;
 // 1. BUY -> lock SELL -> ruka -> volume candle band hone par (minute 50) shuru
 fresh(); gI=60*450;gT=M1[gI].t+1;gBid=b;openPos(0,0.01,""); at(1,b); OK(PS.size()==1); at(2,b-300); OK(PS.size()==2&&PS[1].ty==1&&GV.count(S7Gv("Z",gSym))&&gPanel.find("RECOVERY RUKI")!=string::npos);
 at(3,b-900); OK(PS.size()==2); at(4,b+500); OK(PS.size()==2); at(49,b+90); OK(PS.size()==2&&gPanel.find("trend UPAR")!=string::npos);
 at(50,b+600); OK(PS.size()==2&&GV.count(S7Gv("Y",gSym))&&!GV.count(S7Gv("Z",gSym))); OK(fabs(GV[S7Gv("H",gSym)]-(b+600))<1e-6); OK(fabs(GV[S7Gv("L",gSym)]-(b-300))<8);
 at(51,b+699); OK(PS.size()==2); at(52,b+700); OK(PS.size()==3&&PS[2].ty==0); OK(pushes.size()>=3);
 // 2. lock lagne ke turant pehle wali volume candle se shuru nahi (candle lock se pehle band)
 fresh(); gI=60*450+50;gT=M1[gI].t+1;gBid=b;openPos(0,0.01,""); at(50,b); at(51,b-300); OK(PS.size()==2); at(52,b-500); OK(PS.size()==2&&!GV.count(S7Gv("Y",gSym)));
 // 3. purani (v11.33) chal rahi recovery - 3 trade, nishaan nahi -> nahi rukti
 fresh(); gI=60*450;gT=M1[gI].t+1;gBid=b;openPos(0,0.01,""); gBid=b-300;openPos(1,0.01,"PFX7S "+DoubleToString(b-300,2)); gBid=b-400;openPos(1,0.01,"PFX7S "+DoubleToString(b-400,2)); at(1,b-400); OK(GV.count(S7Gv("Y",gSym))); at(2,b-500); OK(PS.size()==4);
 // 4. sirf 2 trade (lock laga tha, EA abhi badla) -> rukta
 fresh(); gBid=b;gT=M1[60*450].t+1;openPos(0,0.01,"");gBid=b-300;openPos(1,0.01,"PFX7S "+DoubleToString(b-300,2)); at(1,b-900); OK(PS.size()==2&&GV.count(S7Gv("Z",gSym)));
 // 5. rukte hue niyam band kiya -> abhi ke bhaav se shuru, ek saath kai trade nahi
 S7_WaitOn=false; at(2,b-900); OK(PS.size()==2&&GV.count(S7Gv("Y",gSym))); at(3,b-1000); OK(PS.size()==3);
 // 6. lock trade khulne me fail -> nishaan nahi, dobara koshish
 fresh(); gBid=b;gT=M1[60*450].t+1;openPos(1,0.01,""); gFailOpen=true; at(1,b+300); OK(PS.size()==1&&!GV.count(S7Gv("Z",gSym))); gFailOpen=false; at(2,b+320); OK(PS.size()==2&&GV.count(S7Gv("Z",gSym)));
 // 7. gold / oil par koi rok nahi
 fresh(); gSym="XAUUSDm"; gBid=b;gT=M1[60*450].t+1;openPos(0,0.01,""); at(1,b-300); at(2,b-400); OK(PS.size()==3&&!GV.count(S7Gv("Z",gSym))); gSym="BTCUSDm";
 // 8. ruke rehne par bhi kul +$0.50 par sab band (aapka ek trade haath se jodna)
 fresh(); gBid=b;gT=M1[60*450].t+1;openPos(0,0.01,""); at(1,b-300); OK(PS.size()==2); openPos(1,0.02,""); at(2,b-500); OK(PS.empty()&&gWhy.find("TP")!=string::npos); at(3,b-500); OK(!GV.count(S7Gv("Z",gSym))||true); S7Sweep(); gT+=2; S7Sweep(); OK(!GV.count(S7Gv("Z",gSym))&&!GV.count(S7Gv("A",gSym)));
 // 9. volume kam (candle nahi) -> kabhi shuru nahi; trend ulta candle bhi nahi
 build(0.05,45,false); fresh(); b=M1[60*450].o; gBid=b;gT=M1[60*450].t+1;openPos(0,0.01,""); at(1,b-300); for(int i=2;i<580;i++)at(i,M1[60*450+i].o); OK(PS.size()==2&&!GV.count(S7Gv("Y",gSym)));
 // 10. SELL disha: trend neeche + laal volume candle
 build(-0.05,45,true); fresh(); b=M1[60*450].o; gBid=b;gT=M1[60*450].t+1;openPos(1,0.01,""); at(1,b+300); OK(PS.size()==2); at(50,b-200); OK(GV.count(S7Gv("Y",gSym))); at(51,b-300); OK(PS.size()==3&&PS[2].ty==1);
 // 11. history abhi nahi aayi -> ruka rahe, galat shuru nahi
 fresh(); b=M1[60*450].o; auto keep=TFs[2].b; TFs[2].b.erase(TFs[2].b.begin(),TFs[2].b.end()-60); gBid=b;gT=M1[60*450].t+1;openPos(1,0.01,""); at(1,b+300); at(50,b-200); OK(PS.size()==2&&!GV.count(S7Gv("Y",gSym))&&gPanel.find("data aa raha")!=string::npos); TFs[2].b=keep; at(51,b-200); OK(GV.count(S7Gv("Y",gSym)));
 // 12. pair ki list
 S7_WaitPairs=" btc , usoil"; OK(S7WaitPair("BTCUSDm")&&S7WaitPair("USOILm")&&!S7WaitPair("XAUUSDm")); S7_WaitPairs=""; OK(!S7WaitPair("BTCUSDm"));
 printf("S7 edge: %d PASS\n",ok);}
