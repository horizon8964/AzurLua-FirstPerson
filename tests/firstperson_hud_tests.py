from pathlib import Path
import json,shutil,subprocess,time,re
import os
p=Path(__file__).resolve().parents[1];loader=Path(os.environ['AZURLUA_LOADER_ROOT']).resolve();root=p/'build'/('firstperson-hud-tests-'+str(time.time_ns()))
for kind in ['controller','render']:
 case=root/kind;d=case/'mods/probe';d.mkdir(parents=True);(case/'runtime').mkdir();shutil.copy2(loader/'runtime/bootstrap.lua',case/'runtime/bootstrap.lua')
 (d/'mod.ini').write_text('[mod]\napi=azlua1\nid=probe\nentry=main.lua\nenabled=true\n',encoding='utf-8')
 if kind=='controller':
  shutil.copy2(p/'tests/firstperson_hud_fixture.lua',d/'main.lua')
  for name in ['hud','hotkey','hud_hotkey']:shutil.copy2(p/'mod'/(name+'.lua'),d/(name+'.lua'))
  shutil.copy2(p/'mod/main.lua',d/'production.lua')
  (d/'input.lua').write_text('return{focused=function()local f=firstpersonInput();return f end,typing=function()local _,t=firstpersonInput();return t end}',encoding='utf-8')
  (d/'adapter.lua').write_text("local a={starts=0,stops=0};function a.start()a.starts=a.starts+1 end;function a.pause()a.active=false end;function a.update()a.active=true;return{true,'active',4}end;function a.stop()a.stops=a.stops+1;a.active=false;assert(not a.failStop,'camera stop failure')end;return a",encoding='utf-8')
  (d/'hud_adapter.lua').write_text("local a={starts=0,stops=0};function a.start()a.starts=a.starts+1 end;function a.configure(_,h,m)a.hidden=h;a.markers=m end;function a.status()return{a.hidden,10}end;function a.stop()a.stops=a.stops+1;assert(not a.failStop,'HUD stop failure');a.hidden=false end;return a",encoding='utf-8')
 else:
  s=(p/'tests/hud_hide_render_fixture.lua').read_text(encoding='utf-8')
  extra='''local adapter=require('hud_adapter');local external={owner='standalone',dispose=function()error('External handler was disposed')end};_G.__AZURLUA_HUD_HIDE=external
 assert(not pcall(adapter.start,ctx));adapter.stop(ctx);assert(_G.__AZURLUA_HUD_HIDE==external,'Failed startup removed another owner')
 _G.__AZURLUA_HUD_HIDE=nil;adapter.start(ctx);assert(_G.__AZURLUA_HUD_HIDE.owner=='camera.firstperson');adapter.stop(ctx);assert(not _G.__AZURLUA_HUD_HIDE and callbacks[other]and next(callbacks,other)==nil,'Integrated adapter did not clean its own handler')
 '''
  s=s.replace(" ctx.write_state('proof.txt'",' '+extra+" ctx.write_state('proof.txt'")
  (d/'main.lua').write_text(s,encoding='utf-8')
  for name in ['hud_adapter','hud_render']:shutil.copy2(p/'mod'/(name+'.lua'),d/(name+'.lua'))
  source=(p/'mod/hud_render.lua').read_text(encoding='utf-8').split('[==[',1)[1].rsplit(']==]',1)[0]
  for name in ['render_install.lua','render_install_again.lua']:(d/name).write_text(source,encoding='utf-8')
  (d/'render_install_bridge.lua').write_text('return function()\n'+source+'\nend',encoding='utf-8')
  stop=re.search(r'execute\(ctx,"([^"]+)"\)',(p/'mod/hud_adapter.lua').read_text(encoding='utf-8')).group(1)
  (d/'stop_command.lua').write_text('return function()\n'+stop+'\nend',encoding='utf-8')
  (d/'bridge.lua').write_text("return{environment=function()return{}end,execute=function(_,env,source)if source==require('hud_render')then return table.pack(require('render_install_bridge')())end;return table.pack(require('stop_command')())end}",encoding='utf-8')
 result=subprocess.run([str(loader/'build/VMFixture.exe'),str(case)],capture_output=True,timeout=12)
 status=json.loads((case/'status.json').read_text(encoding='utf-8'));assert result.returncode==0 and status['mods'][0]['state']=='running',status
 print((case/'state/probe/proof.txt').read_text(encoding='utf-8'))
print('Evidence:',root)
