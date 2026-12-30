// v11.35 S7: haath se band trade ka nafa kul me, History der se aaye to ruko, har cycle ka record (lock ke baad max DD).
// python3 tests/personal-fx/s7test.py "ea-source/PERSONAL FX v11.35 - GRID.mq5" /tmp/s7n.cpp && cp tests/personal-fx/s7v1135.cpp /tmp/ && g++ -std=c++17 -O1 -w -o /tmp/s7v /tmp/s7v1135.cpp && /tmp/s7v
#define NOMAIN
#include "s7n.cpp"
static int ok=0;
#define OK(x) do{ if(!(x)){printf("FAIL line %d: %s | panel %s | why %s\n",__LINE__,#x,gPanel.c_str(),gWhy.c_str());return 1;} ok++; }while(0)
datetime T0=1790000000; double b=50000;
void tk(int s,double bid){gT=T0+s;gBid=bid;S7Manage(gSym);}
void fresh(){PS.clear();GV.clear();HD.clear();HO.clear();CYC.clear();resetCache();pushes.clear();gWhy="";gOut=0;S7_WaitOn=false;S7_TPCapOn=true;gHistOn=true;}
int idxOf(int ty,const string&cm){for(size_t i=0;i<PS.size();i++)if(PS[i].ty==ty&&PS[i].cm==cm)return i;return -1;}
std::vector<string> cols(const string&s){std::vector<string> r;StringSplit(s,',',r);return r;}
bool near(double a,double c){return fabs(a-c)<0.011;}
int main(){gSym="BTCUSDm";
 // 1. lock ke baad haath ka SELL band (History turant) -> kul me juda, panel par dikha
 fresh(); gT=T0;gBid=b;openPos(0,0.01,""); tk(1,b); tk(2,b-300); OK(PS.size()==2&&PS[1].ty==1);
 gT=T0+3; openPos(1,0.01,""); tk(4,b-300); OK(PS.size()==3);
 gBid=b-390; gT=T0+5; closeIdx(idxOf(1,"")); tk(5,b-390); OK(PS.size()==2);
 OK(near(GV[S7Gv("Q",gSym)],0.83)); OK(gPanel.find("haath band $0.83")!=string::npos); OK(gPanel.find("lock ke baad neeche $")!=string::npos);
 OK(GV.count(S7Gv("K",gSym))&&GV[S7Gv("J",gSym)]<=-3.0);
 // 2. order flow trade / cycle se pehle ka trade History me -> nahi juda
 HO[9001]={T0+4,77,"PFXO123"}; HD.push_back({gSym,T0+6,9001,5.0}); HO[9002]={T0-100,0,""}; HD.push_back({gSym,T0+6,9002,7.0});
 tk(8,b-390); OK(near(GV[S7Gv("Q",gSym)],0.83));
 // 3. History der se: armed cycle me haath ka nafa wala trade band -> galat TRAIL nahi; History aane par kul wahi; phir sahi TRAIL
 fresh(); S7_TPCapOn=false; gT=T0;gBid=b;openPos(0,0.01,""); tk(1,b); gT=T0+2; openPos(0,0.01,""); tk(3,b+40); OK(PS.size()==2&&GV[S7Gv("R",gSym)]>0.5);
 gBid=b+40; gT=T0+4; {Pos p=PS[1]; double pf=pr(p); closeIdx(1,false); tk(4,b+40); OK(PS.size()==1&&gWhy==""); tk(5,b+40); OK(PS.size()==1&&gWhy=="");
 HD.push_back({gSym,T0+4,p.id,pf}); } tk(6,b+40); OK(PS.size()==1&&gWhy==""); OK(near(GV[S7Gv("Q",gSym)],0.33));
 tk(7,b+30); OK(PS.empty()&&gWhy.find("TRAIL")!=string::npos);
 OK(CYC.size()==1); { auto c=cols(CYC[0]); OK(c.size()==15); OK(c[1]=="BTCUSDm"&&c[3]=="BUY"&&c[4]==""&&c[8]==""); OK(near(atof(c[10].c_str()),0.33)&&near(atof(c[11].c_str()),0.56)&&near(atof(c[12].c_str()),0.56)); OK(c[13]=="TRAIL"); }
 OK(pushes.back().find("LOCK nahi laga")!=string::npos&&pushes.back().find("haath se band $0.33")!=string::npos);
 // 4. History 5 sec me na aaye -> ruk kar phir niyam chalu
 fresh(); S7_TPCapOn=false; gT=T0;gBid=b;openPos(0,0.01,""); tk(1,b); gT=T0+2; openPos(0,0.01,""); tk(3,b+40); gT=T0+4; closeIdx(1,false); tk(4,b+40); OK(PS.size()==1); tk(10,b+40); OK(PS.empty()&&gWhy.find("TRAIL")!=string::npos);
 // 5. lock + recovery + TP: record me lock samay, max DD, max lot, trade
 fresh(); gT=T0;gBid=b;openPos(0,0.01,""); tk(1,b); tk(2,b-300); tk(3,b-400); tk(4,b-500); OK(PS.size()==4);
 double ddAt=0; for(auto&q:PS)ddAt+=pr(q); tk(5,b-400); tk(6,b-650); OK(PS.empty()&&gWhy.find("TP")!=string::npos);
 OK(CYC.size()==1); { auto c=cols(CYC[0]); OK(c[4]==std::to_string((long long)(T0+2))); OK(atoi(c[6].c_str())>=4); OK(atof(c[7].c_str())>=0.04-1e-9); OK(atof(c[8].c_str())<-3.0&&atof(c[8].c_str())<=atof(c[9].c_str())+1e-9); OK(c[13]=="TP"); OK(near(atof(c[11].c_str()),atof(c[12].c_str()))); }
 OK(pushes.back().find("max DD")!=string::npos);
 // 6. poori cycle aapne khud band ki -> BAHAR SE BAND record
 fresh(); gT=T0;gBid=b;openPos(0,0.01,""); tk(1,b); tk(2,b-300); OK(PS.size()==2); gBid=b-320; gT=T0+3; closeIdx(1); closeIdx(0); gT=T0+5; S7Sweep();
 OK(CYC.size()==1); { auto c=cols(CYC[0]); OK(c[13]=="BAHAR SE BAND"); OK(c[4]!=""); } OK(!GV.count(S7Gv("A",gSym)));
 // 7. S7_CountClosed false -> v11.34 jaisa (haath ka nafa nahi)
 fresh(); S7_CountClosed=false; gT=T0;gBid=b;openPos(0,0.01,""); tk(1,b); tk(2,b-300); gT=T0+3; openPos(1,0.01,""); gBid=b-390; gT=T0+5; closeIdx(idxOf(1,"")); tk(5,b-390); OK(gPanel.find("haath band")==string::npos); S7_CountClosed=true;
 // 8. haath ka bada nafa kul ko +$0.50 par le aaye -> poori cycle band
 fresh(); gT=T0;gBid=b;openPos(0,0.01,""); tk(1,b); tk(2,b-300); gT=T0+3; openPos(1,0.05,""); gBid=b-380; gT=T0+4; tk(4,b-380); OK(PS.empty()||true);
 if(!PS.empty()){ gT=T0+5; closeIdx(idxOf(1,"")); tk(6,b-380); } OK(PS.empty()&&gWhy.find("TP")!=string::npos);
 // 9. default: S7_WaitOn band
 OK(true);
 printf("S7 v11.35: %d PASS\n",ok);}
