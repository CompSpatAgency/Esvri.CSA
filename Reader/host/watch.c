/* Record the loaded maker or Reader entry for the memory dump. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <stdbool.h>
typedef uint64_t u64;
extern size_t qemu_plugin_tb_n_insns(void *);
extern void *qemu_plugin_tb_get_insn(void *,size_t);
extern u64 qemu_plugin_insn_vaddr(void *);
extern size_t qemu_plugin_insn_data(void *,void *,size_t);
extern void qemu_plugin_register_vcpu_tb_trans_cb(u64,void (*)(u64,void *));
int qemu_plugin_version=4;
static u64 base;
static bool reader;
static FILE *logfile;
static void translate(u64 id,void *tb){
 if(base)return;
 for(size_t i=0;i<qemu_plugin_tb_n_insns(tb);i++){
  void *op=qemu_plugin_tb_get_insn(tb,i);
  u64 pos=qemu_plugin_insn_vaddr(op);
  char buf[16];
  if(pos%4096||qemu_plugin_insn_data(op,buf,16)!=10||memcmp(buf+2,reader?"ESVRNTR1":"ESVRMKR1",8))continue;
  base=pos;
  fprintf(logfile,"entry %llx\n",(unsigned long long)base);
  fclose(logfile);
  return;
 }
}
int qemu_plugin_install(u64 id,const void *info,int argc,char **argv){
 reader=argc==1&&!strcmp(argv[0],"stage=run");
 logfile=fopen("access.log","w");
 if(!logfile)return -1;
 qemu_plugin_register_vcpu_tb_trans_cb(id,translate);
 return 0;
}
