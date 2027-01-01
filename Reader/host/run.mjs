import fs from 'node:fs'
import {spawn} from 'node:child_process'
import {createInterface} from 'node:readline'
import {resolve,dirname} from 'node:path'
import assert from 'node:assert/strict'
import {setTimeout as sleep} from 'node:timers/promises'
const [kind,file,out,plan]=process.argv.slice(2)
const {QEMU,OVMF,QEMU_LD_LIBRARY_PATH}=process.env
const bin=resolve("inputs"), dir=resolve(out)
const observer=bin+'/watch.so'
fs.mkdirSync(dir)
fs.mkdirSync(dir+'/disk/EFI/BOOT',{recursive:true})
const image=resolve(file)
const bytes=fs.readFileSync(image)
if(plan){const packet=fs.readFileSync(plan);assert.equal(packet.length,8192);packet.copy(bytes,0x1a400)}
fs.writeFileSync(dir+'/disk/EFI/BOOT/BOOTX64.EFI',bytes)
const read=f=>fs.readFileSync(dir+'/'+f)
const write=(f,x)=>fs.writeFileSync(dir+'/'+f,x)
const share=resolve(dirname(QEMU),'../share')
let args=['-L',share+'/qemu','-L',share+'/seabios','-machine','q35,accel=tcg','-m','256','-cpu','qemu64','-smp','1']
for(const n of ['CODE','VARS'])args.push('-drive','if=pflash,format=raw,readonly=on,file='+OVMF+'/OVMF_'+n+'_4M.fd')
args.push('-device','qemu-xhci','-drive','if=none,id=media,format=raw,readonly=on,file=fat:disk','-device','usb-storage,drive=media,bootindex=1','-net','none','-vga','none','-display','none','-serial','null','-monitor','none','-no-reboot','-debugcon','file:signal','-qmp','stdio','-plugin',observer+',stage='+kind)
const env={...process.env}
if(QEMU_LD_LIBRARY_PATH)env.LD_LIBRARY_PATH=QEMU_LD_LIBRARY_PATH
const p=spawn(QEMU,args,{cwd:dir,env,stdio:['pipe','pipe',fs.openSync(dir+'/err','w')]})
const messages=createInterface({input:p.stdout})[Symbol.asyncIterator]()
async function receive(){let msg=await messages.next();if(msg.done)throw Error('VM ended: '+read('err'));return JSON.parse(msg.value)}
async function q(execute,params={}){
 p.stdin.write(JSON.stringify({execute,arguments:params})+'\n')
 for(;;){let r=await receive();if('event' in r)continue;if(r.error)throw Error(JSON.stringify(r));return r.return}
}
const timer=setTimeout(()=>p.kill('SIGKILL'),100000)
try{
 assert((await receive()).QMP)
 await q('qmp_capabilities')
 for(let i=0;i<2400;i++){
  if(fs.existsSync(dir+'/signal')&&read('signal').length)break
  if(p.exitCode!==null)throw Error(String(read('err')))
  await sleep(20)
 }
 await q('stop')
 const base=parseInt(read('access.log').toString().split('\n')[0].split(' ')[1],16)
 const data=bytes.readUInt32LE(0x1bc)-4096
 assert(base>0)
 const maker=kind==='make'
 await q('pmemsave',{val:base+data,size:bytes.readUInt32LE(0x1b8),filename:dir+'/memory'})
 const m=read('memory'),result=m[0x2d0c],steps=m.readUInt32LE(0x2d08),visits=m.readUInt32LE(0xc0)
 if(!maker)assert(steps<=0x400000&&visits<=2048)
 console.log(out,result,steps,visits)
 assert.equal(read('signal').toString(),'Q')
 if(result===1)write('product.efi',maker?m.subarray(0xb000):m.subarray(0x19000,0x19800))
 await q('quit')
}finally{clearTimeout(timer);if(p.exitCode===null){await sleep(80);if(p.exitCode===null)p.kill()}}
