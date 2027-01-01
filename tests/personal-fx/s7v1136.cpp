// v11.36: sirf Strategy 1 (purani S7), lock gap default $2.5, sandesh "S1".
// python3 tests/personal-fx/s7test.py "ea-source/PERSONAL FX v11.36 - GRID.mq5" /tmp/s7n.cpp && cp tests/personal-fx/s7v1136.cpp /tmp/ && g++ -std=c++17 -O1 -w -o /tmp/s7v36 /tmp/s7v1136.cpp && /tmp/s7v36
// (s7v1135.cpp / s7edge.cpp $3 par likhe hain: unke liye s7n.cpp me S7_LockGapUsd = 3.0 karke chalao)
#define NOMAIN
#include "s7n.cpp"
static int ok=0;
#define OK(x) do{ if(!(x)){printf("FAIL line %d: %s | panel %s | why %s\n",__LINE__,#x,gPanel.c_str(),gWhy.c_str());return 1;} ok++; }while(0)
datetime T0=1790000000; double b=50000;
void tk(int s,double bid){gT=T0+s;gBid=bid;S7Manage(gSym);}
bool hasPush(const char*f){for(auto&p:pushes) if(p.find(f)!=string::npos) return true; return false;}
int main(){ gSym="BTCUSDm";
 // 1. default lock gap 2.5
 OK(fabs(S7_LockGapUsd-2.5)<1e-9); OK(!S7_WaitOn); OK(S7_CountClosed); OK(S7_CycleLog);
 // 2. BUY b: -$2.40 par lock nahi, -$2.50 par SELL lock (level b-250)
 PS.clear();GV.clear();HD.clear();HO.clear();CYC.clear();pushes.clear();
 gT=T0;gBid=b;openPos(0,0.01,""); tk(1,b); OK(hasPush("PERSONAL FX S1: naya cycle")); OK(!hasPush("S7"));
 tk(2,b-240); OK(PS.size()==1);
 tk(3,b-250); OK(PS.size()==2); OK(PS[1].ty==1); OK(PS[1].cm.find("PFX7S")==0); OK(fabs(GV[S7Gv("L",gSym)]-(b-250))<1e-6);
 // 3. phir har $1 (100 bhaav) par agla trade: b-350 par SELL 0.01
 tk(4,b-350); OK(PS.size()==3);
 // 4. cap +$0.50 par sab band, NATEEJA "S1"
 tk(5,b-350+40); tk(6,b-350+20); // upar-neeche
 double hi=b-350; for(int s=7;s<400 && !PS.empty();s++) tk(s, hi - (s-6)*20);
 OK(PS.empty()); OK(hasPush("PERSONAL FX S1 NATEEJA")); OK(CYC.size()==1);
 printf("S1 v11.36: %d PASS\n",ok); }
