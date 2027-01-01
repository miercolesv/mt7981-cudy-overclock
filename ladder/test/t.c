// SPDX-License-Identifier: GPL-2.0-only
#include "stub.h"
u32 reg[4]; int writes,stuck; unsigned long jiffies=1000; struct thermal_zone_device tz; int simtemp=65000; jmp_buf rebooted; u64 simhz=13000000;
#include "mod.c"
static int bad;
static void go(const char*name,u32 con0,u32 pcw,bool ff,unsigned mhz,int wantrc,u32 wantpcw,int wantreboot,bool nowrites){
 memset(&ctx,0,sizeof ctx);active=false;run_test=true;allow_unsafe=mhz>1700;from_flashed=ff;target_mhz=mhz;writes=0;
 reg[0]=0x000e0201;reg[1]=0x12;reg[2]=con0;reg[3]=pcw;int rc=0,rb=0; printf("* %s\n",name);
 if(!setjmp(rebooted)) rc=probe_init(); else rb=1;
 bool ok=rb==wantreboot && (rb||(rc==wantrc && reg[3]==wantpcw && reg[0]==0x000e0201)) && (!nowrites||!writes);
 if(ok&&!rb&&!rc){probe_exit(); ok=reg[3]==0x82000000&&reg[2]==0x00670111&&reg[0]==0x000e0201;}
 printf("  -> rc=%d reboot=%d con0=%08x pcw=%08x writes=%d  %s\n",rc,rb,reg[2],reg[3],writes,ok?"PASS":"FAIL"); if(!ok)bad=1;}
int main(){
 go("flashed 1700, opt-in: goes to 1300",0x00670101,0x55000000,1,1300,0,0x82000000,0,0);
 go("flashed 1700, opt-in, straight to 1800",0x00670101,0x55000000,1,1800,0,0x5a000000,0,0);
 go("flashed 1700, no opt-in: refused",0x00670101,0x55000000,0,1300,-EINVAL,0x55000000,0,1);
 go("stock start still works",0x00670111,0x82000000,1,1800,0,0x5a000000,0,0);
 go("unknown clock 1900: refused",0x00670101,0x5f000000,1,1300,-EINVAL,0x5f000000,0,1);
 go("unknown divider: refused",0x00670121,0x55000000,1,1300,-EINVAL,0x55000000,0,1);
 simhz=1; go("refused before writing: left at 1700",0x00670101,0x55000000,1,1300,-EINVAL,0x55000000,0,1); simhz=13000000;
 stuck=1; go("PLL ignores the change: reboots",0x00670101,0x55000000,1,1300,0,0,1,0);
 puts(bad?"SOME FAILED":"ALL PASSED"); return bad;}
