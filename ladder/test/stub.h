// SPDX-License-Identifier: GPL-2.0-only
#pragma once
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <stdbool.h>
#include <string.h>
#define EPERM 1
#define EIO 5
#define ENOMEM 12
#define ENODEV 19
#define EINVAL 22
#define ERANGE 34
#include <setjmp.h>
#define __KERNEL_SIM__
typedef uint32_t u32; typedef unsigned long long u64;
#define __iomem
#undef __always_inline
#define __always_inline inline
#define noinline
#define __init
#define __exit
#define BIT(n) (1U<<(n))
#define GENMASK(h,l) (((~0U)>>(31-(h)))&((~0U)<<(l)))
#define module_param(a,b,c)
#define MODULE_PARM_DESC(a,b)
#define MODULE_LICENSE(a)
#define MODULE_DESCRIPTION(a)
#define module_init(a)
#define module_exit(a)
#define module_param_cb(a,b,c,d)
struct kernel_param{int x;}; struct kernel_param_ops{int(*get)(char*,const struct kernel_param*);};
#define DEFINE_MUTEX(m) int m
#define mutex_lock(m) ((void)(m))
#define mutex_unlock(m) ((void)(m))
struct work_struct{int x;}; struct delayed_work{int x;}; struct thermal_zone_device{int x;};
#define INIT_DELAYED_WORK(a,b) ((void)(b))
#define schedule_delayed_work(a,b) ((void)(a))
#define cancel_delayed_work_sync(a) ((void)(a))
#define HZ 100
extern unsigned long jiffies;
#define time_before(a,b) ((long)((a)-(b))<0)
#define time_after_eq(a,b) ((long)((a)-(b))>=0)
#define msecs_to_jiffies(m) ((m)/10)
#define PAGE_SIZE 4096
#define scnprintf snprintf
#define pr_info(...) printf("    " __VA_ARGS__)
#define pr_warn(...) printf("    " __VA_ARGS__)
#define pr_emerg(...) printf("    " __VA_ARGS__)
extern jmp_buf rebooted; static inline void emergency_restart(void){longjmp(rebooted,1);}
#define of_machine_is_compatible(x) 1
#define cpu_online(x) 1
#define num_online_cpus() 2
#define cpumask_of(x) 0
#define stop_machine(f,a,c) (f)(a)
#define IS_ERR(x) 0
#define PTR_ERR(x) 0
extern struct thermal_zone_device tz; extern int simtemp;
#define thermal_zone_get_zone_by_name(n) (&tz)
static inline int thermal_zone_get_temp(struct thermal_zone_device*z,int*t){(void)z;*t=simtemp;return 0;}
#define dsb(x)
#define isb()
extern u32 reg[4]; extern int writes, stuck;
#define ioremap(a,l) ((void*)&reg[(a)==0x104007c0?0:(a)==0x10400640?1:(a)==0x1001e200?2:3])
#define iounmap(a)
static inline u32 readl(void*p){return *(u32*)p;}
static inline void writel(u32 v,void*p){ writes++; 
 if((u32*)p==&reg[3]){ if(stuck) return; if(((reg[2]>>4)&7)==0){printf("    SIM: CON1 write ignored at divider 1\n");return;} 
   if((reg[2]&1)&&(reg[0]&BIT(9))){printf("    SIM: UNSAFE PLL change while CPU runs from it\n");exit(9);} }
 if((u32*)p==&reg[2] && (reg[0]&BIT(9))){printf("    SIM: UNSAFE divider change while CPU runs from it\n");exit(9);}
 *(u32*)p=v;}
