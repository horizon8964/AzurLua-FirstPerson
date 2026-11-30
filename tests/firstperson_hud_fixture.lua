return{on_start=function(ctx)
 local config={action='apply',revision='stale'};local ready,focus,typing=false,true,false;local down={}
 local camera=require('adapter');local hud=require('hud_adapter');local main=require('production')
 _G.firstpersonInput=function()return focus,typing end
 local sub={world_ready=function()return ready end,setting=function(k,d)local v=config[k];if v==nil then return d end;return v end,key_down=function(k)return down[k]or false end,report=function()end,log=function()end}
 local function tick()main.on_tick(sub,.5)end
 local function tap(k)down[k]=false;tick();down[k]=true;tick();down[k]=false;tick()end
 local serial=0;local function action(a)serial=serial+1;config.revision='cmd'..serial;config.action=a;tick()end
 main.on_start(sub);tick();tick();assert(camera.starts==0 and hud.starts==0,'Cold start used game UI or camera')
 ready=true;tick();assert(camera.starts==1 and hud.starts==1 and not camera.active and not hud.hidden,'Stale action replayed')
 tap(120);assert(hud.hidden and not camera.active,'F9 depends on first-person mode')
 tap(118);assert(camera.active and hud.hidden,'F7 changed independent HUD choice')
 tap(118);assert(not camera.active and hud.hidden,'Third person discarded independent HUD choice')
 tap(120);assert(not hud.hidden)
 config.hud_auto_hide=true;tap(118);assert(camera.active and hud.hidden,'Auto-hide did not follow first person')
 tap(120);assert(camera.active and not hud.hidden,'Manual F9 override failed');tick();assert(not hud.hidden,'Auto-hide overrode manual restoration every frame')
 tap(118);assert(not camera.active and not hud.hidden,'Leaving first person did not restore previous HUD state')
 tap(120);tap(118);assert(hud.hidden and camera.active)
 tap(120);assert(not hud.hidden);tap(118);assert(hud.hidden,'Previous manual hidden choice was lost on auto-hide exit')
 config.hud_auto_hide=false;action('apply');assert(camera.active and hud.hidden)
 action('hud_show');assert(camera.active and not hud.hidden,'HUD restore changed camera')
 action('hud_hide');assert(camera.active and hud.hidden)
 action('restore');assert(not camera.active and hud.hidden,'Camera restore replayed old HUD action')
 action('hud_show');config.hud_hotkey_vk=72;config.hud_hotkey_ctrl=true;tick()
 tap(72);assert(not hud.hidden,'HUD chord ignored modifier');down[17]=true;tap(72);down[17]=false;assert(hud.hidden and not camera.active,'Custom HUD shortcut failed')
 config.hotkey_vk=74;config.hotkey_alt=true;tick();down[18]=true;tap(74);down[18]=false;assert(camera.active and hud.hidden,'Camera and HUD bindings are not independent')
 typing=true;down[17]=true;tap(72);down[17]=false;typing=false;assert(hud.hidden,'Typing triggered HUD shortcut')
 focus=false;down[17]=true;down[72]=true;tick();focus=true;tick();assert(hud.hidden,'Held key on focus gain toggled HUD');down[72]=false;down[17]=false;tick()
 ready=false;tick();assert(not camera.active and not hud.hidden,'Loading failed to restore both systems');ready=true;tick();assert(camera.active and hud.hidden,'Choices did not resume after loading')
 config.hud_hide_world_markers=false;tick();assert(hud.markers==false)
 hud.failStop=true;local cameraStops=camera.stops;assert(not pcall(main.on_stop,sub));assert(camera.stops==cameraStops+1 and not camera.active,'HUD stop failure blocked camera restoration')
 hud.failStop=false;main.on_stop(sub);assert(not hud.hidden)
 main.on_start(sub);tick();action('hud_hide');camera.failStop=true;local hudStops=hud.stops;assert(not pcall(main.on_stop,sub));assert(hud.stops==hudStops+1 and not hud.hidden,'Camera stop failure blocked HUD restoration')
 camera.failStop=false;main.on_stop(sub)
 ctx.write_state('proof.txt','PASS independent F7/F9; namespaced custom chords; shared action revision isolation; cold/stale startup; auto-hide entry/manual override/previous-state restore; focus/typing; world transitions; marker preference; both cleanup paths attempted on failures')
end}
