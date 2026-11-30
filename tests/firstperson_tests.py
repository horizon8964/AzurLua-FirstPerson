import pathlib,subprocess,time
import os
loader=pathlib.Path(os.environ['AZURLUA_LOADER_ROOT']).resolve()
p=pathlib.Path(__file__).resolve().parents[1]
root=p/'build'/('firstperson-tests-'+str(time.time_ns()))
d=root/'mods/probe';d.mkdir(parents=True);(root/'runtime').mkdir()
(root/'runtime/bootstrap.lua').write_bytes((loader/'runtime/bootstrap.lua').read_bytes())
(d/'mod.ini').write_text('[mod]\napi=azlua1\nid=probe\nentry=main.lua\nenabled=true\n')
for name in ('ownership','hotkey','main'):
 (d/('firstperson_main.lua' if name=='main' else name+'.lua')).write_bytes((p/'mod'/f'{name}.lua').read_bytes())
view=(p/'mod/view.lua').read_text(encoding='utf-8-sig').split('[==[',1)[1].rsplit(']==]',1)[0]
(d/'install.lua').write_text(view,encoding='utf8')
(d/'adapter.lua').write_text('''local a={starts=0,pauses=0,updates=0,stops=0}
function a.start(ctx)assert(ctx.world_ready(),'Cold world touched');a.starts=a.starts+1 end
function a.pause()a.pauses=a.pauses+1 end
function a.update(ctx,options)assert(ctx.world_ready());a.updates=a.updates+1;return {true,'active',4,2}end
function a.stop()a.stops=a.stops+1 end
return a''')
(d/'input.lua').write_text('return {focused=function()return true end,typing=function()return false end}')
for name in ('hud','hud_hotkey'):
 (d/(name+'.lua')).write_bytes((p/'mod'/(name+'.lua')).read_bytes())
(d/'hud_adapter.lua').write_text('local a={};function a.start()end;function a.configure(_,h)a.hidden=h end;function a.status()return{a.hidden,0}end;function a.stop()a.hidden=false end;return a')
(d/'main.lua').write_text(r'''
return {on_start=function(ctx)
 local data={x=1};local writes=0
 local guard=require('ownership').new(function(o,k)return o.data[k]end,function(o,k,v)writes=writes+1;o.data[k]=v end,function(o)return not o.dead end,nil,function(o)return o.id end)
 local a={id=7,data=data};local wrapper={id=7,data=data}
 guard.set(a,'x',2);guard.set(wrapper,'x',2);guard.restore();assert(data.x==1 and writes==2,'Changing SDK wrappers lost originals')
 guard.set(a,'x',2);data.x=3;guard.set(wrapper,'x',2);guard.restore();assert(data.x==3,'External updates lost')
 guard.set(a,'x',2);data.x=4;guard.restore();assert(data.x==4,'External final writer lost')
 local settings={};local down={};local key=require('hotkey').new()
 local function cfg(k,v)local x=settings[k];if x==nil then return v end;return x end
 local function press(focus)return key(cfg,function(k)return down[k]or false end,focus,function()return false end)end
 assert(not press(true));down[0x76]=true;assert(press(true));assert(not press(true));down[0x76]=false;assert(not press(true))
 assert(not press(false));down[0x76]=true;assert(not press(true),'Focus gain fired a held hotkey');down[0x76]=false;press(true);down[0x76]=true;assert(press(true))
 local main=require('firstperson_main');local adapter=require('adapter');local ready=false
 local sub={world_ready=function()return ready end,setting=cfg,key_down=function()return false end,log=function()end,report=function()end}
 main.on_start(sub);for i=1,8 do main.on_tick(sub,.5)end;assert(adapter.starts==0,'Cold-start used game Lua')
 main.on_stop(sub);ready=true;settings.action='apply';settings.revision='stale';main.on_start(sub);main.on_tick(sub,.5)
 assert(adapter.starts==1 and adapter.updates==0,'Stale apply replayed')
 settings.revision='fresh';main.on_tick(sub,.1);assert(adapter.updates==1)
 ready=false;main.on_tick(sub,.1);assert(adapter.updates==1,'Transition called camera adapter');main.on_stop(sub)
 -- Run the real render implementation with Unity ownership and frame-order mocks.
 local nextId=0
 local function object(t)nextId=nextId+1;t.id=nextId;t.GetInstanceID=function(self)return self.id end;return t end
 local function array(items)local a={Length=#items};for i,o in ipairs(items)do a[i-1]=o end;return a end
 local VM={};local V={}
 local function vec(x,y,z)return setmetatable({x=x,y=y,z=z},VM)end
 VM.__add=function(a,b)return vec(a.x+b.x,a.y+b.y,a.z+b.z)end
 VM.__mul=function(a,b)return vec(a.x*b,a.y*b,a.z*b)end
 VM.__index=function(a,k)if k=='sqrMagnitude'then return a.x*a.x+a.y*a.y+a.z*a.z end;if k=='normalized'then local n=math.sqrt(a.sqrMagnitude);return vec(a.x/n,a.y/n,a.z/n)end end
 setmetatable(V,{__call=function(_,x,y,z)return vec(x,y,z)end});V.zero=vec(0,0,0);V.up=vec(0,1,0)
 local function transform(name,parent,pos)return object{name=name,parent=parent,position=pos or vec(0,0,0),forward=vec(0,0,1),localScale=vec(1,1,1),SetParent=function(self,t)self.parent=t end}end
 local rt=transform('Root',nil,vec(10,20,30));local hips=transform('Hips',rt);local neck=transform('Neck',hips,vec(10.2,21.3,30.1));local head=transform('Head',neck,vec(10.22,21.4,30.1));local ear=transform('Ear_L',head);local bodyBone=transform('Chest',hips)
 local hair=object{name='mesh_hair',transform=rt,forceRenderingOff=false,GetType=function()return {Name='SkinnedMeshRenderer'}end,bones=array({head,ear})}
 local body=object{name='mesh_cloth',transform=rt,forceRenderingOff=false,GetType=hair.GetType,bones=array({bodyBone,head,ear})}
 local shadow=object{name='mesh_shadowproxy',transform=rt,forceRenderingOff=false,GetType=hair.GetType,bones=array({head,hips})}
 local oldBones=body.bones;local oldHeadScale=head.localScale
 local rootObj=object{transform=rt,GetComponentsInChildren=function(_,typ)if typ=='Transform'then return array({rt,hips,neck,head,ear,bodyBone})end;return array({hair,body,shadow})end}
 local follow=transform('NativeFollow');local vc=object{Follow=follow,m_Lens={FieldOfView=60,NearClipPlane=.1}}
 local transposer=object{m_TrackedObjectOffset=vec(0,1.5,0),m_CameraDistance=3.5,m_XDamping=.3,m_YDamping=.3,m_ZDamping=.3,m_SoftZoneWidth=.3,m_SoftZoneHeight=.3,m_MinimumDistance=1}
 local fixed=object{canPinch=true,distanceMin=1,distanceMax=3.5};local config=object{dis=3.5,fov=60,followDistanceMin=1,followDistanceMax=3.5}
 local mainCamera=object{transform=transform('Camera',nil,vec(0,0,0))};mainCamera.transform.forward=vec(0,-.99,.1)
 local callbacks={};local page={bOpen=true};local destroyed=0
 local U={Vector3=V,Transform='Transform',Renderer='Renderer',GameObject=function(name)local go=object{name=name};go.transform=transform(name);go.transform.gameObject=go;return go end,
 Object={Destroy=function(o)o.dead=true;o.transform.dead=true;destroyed=destroyed+1 end},Canvas={willRenderCanvases=function(action,callback)if action=='+'then callbacks[callback]=true else assert(callbacks[callback]);callbacks[callback]=nil end end}}
 _G.CS={UnityEngine=U,System={Object={ReferenceEquals=rawequal},Array={CreateInstance=function(_,n)local a={Length=n};return a end}}};_G.L_CommonUtil={isValid=function(o)return o and not o.dead end};_G.typeof=function(t)return t end;_G.C_UIMgr={GetPage=function()return page end}
 require('install');local s=assert(_G.__AZURLUA_FIRSTPERSON);s.bind(rootObj,{},vc,transposer,fixed,config,mainCamera);s.configure(80,.12,.16,true)
 assert(s.tick());assert(hair.forceRenderingOff and not body.forceRenderingOff and not shadow.forceRenderingOff)
 assert(body.bones[0]==bodyBone and body.bones[1]==s.proxy and body.bones[2]==s.proxy,'Mixed cloth head attachments did not use render-only proxy')
 assert(head.localScale==oldHeadScale and oldBones[1]==head,'Original skeleton or original bones array mutated')
 for callback in pairs(callbacks)do callback()end
 local eye=mainCamera.transform.position
 assert(math.abs(eye.x-10.2)<.00001 and math.abs(eye.y-21.52)<.00001 and math.abs(eye.z-30.26)<.00001,'Eye not neck-centered or pitch lowered eye into body')
 -- Native camera LateUpdate and actor motion happen after the ordinary mod tick.
 neck.position=vec(15.2,21.3,37.1);rt.position=vec(15,20,37);mainCamera.transform.position=vec(-99,-99,-99)
 for callback in pairs(callbacks)do callback()end
 eye=mainCamera.transform.position;assert(math.abs(eye.x-15.2)<.00001 and math.abs(eye.z-37.26)<.00001,'Render-stage pose failed to follow moving actor')
 page.bOpen=false;for callback in pairs(callbacks)do callback()end
 assert(not s.active and vc.Follow==follow and body.bones==oldBones and not hair.forceRenderingOff,'Menu did not restore camera/model')
 assert(vc.m_Lens.FieldOfView==60 and transposer.m_XDamping==.3 and fixed.canPinch,'Camera fields not restored')
 page.bOpen=true;s.tick();local external=array({bodyBone,head,ear});body.bones=external
 s.pause();assert(body.bones==external,'Stop replaced externally changed renderer bones');s.pause()
 s.tick();mainCamera.transform.forward=nil;for callback in pairs(callbacks)do callback()end
 assert(not s.active and s.lastError,'Render callback error did not safely pause');assert(not pcall(s.tick),'Render callback failure was hidden from runtime status');s.dispose();s.dispose()
 assert(next(callbacks)==nil and _G.__AZURLUA_FIRSTPERSON==nil and destroyed>=4,'Callbacks or owned helper objects leaked')
 ctx.write_state('proof.txt','PASS native wrapper ownership, external changes, hotkey focus, cold start, stale action, neck-centered horizontal eye offset, render-stage moving follow, mixed-mesh head attachments, original skeleton/body preservation, menu/disable restoration, callback cleanup')
end}
''',encoding='utf8')
r=subprocess.run([str(loader/'build/VMFixture.exe'),str(root)],capture_output=True,timeout=8)
assert r.returncode==0,(r.stdout,r.stderr)
proof=root/'state/probe/proof.txt'
assert proof.exists(),(root/'status.json').read_text(encoding='utf8')
print(proof.read_text(encoding='utf8'));print('First-person test evidence:',root)
