local adapter=require('hud_adapter')
local input=require('input')
local api={}
local wanted,started,key,revision,probe,elapsed,label,active,autoApplied,autoPrior
function api.on_start(ctx)
 wanted=ctx.setting('hud_hide_on_start',false);started=false;key=require('hud_hotkey').new()
 revision=ctx.setting('revision','');probe=0;elapsed=.25;active=false;autoApplied=false;autoPrior=nil
 label=require('hud_hotkey').binding(function(k,d)return ctx.setting('hud_'..k,d)end).label
end
function api.on_tick(ctx,dt,firstperson)
 probe=probe+dt;elapsed=elapsed+dt;local ready=ctx.world_ready()
 local automatic=ctx.setting('hud_auto_hide',false)and firstperson
 if automatic and not autoApplied then autoPrior=wanted;wanted=true;autoApplied=true
 elseif not automatic and autoApplied then wanted=autoPrior;autoPrior=nil;autoApplied=false end
 local pressed;pressed,label=key(function(k,d)return ctx.setting('hud_'..k,d)end,ctx.key_down,input.focused(ctx),function()return input.typing(ctx)end)
 local current=ctx.setting('revision','')
 if current~=revision then
  revision=current;local action=ctx.setting('action','')
  if action=='hud_hide'then wanted=true elseif action=='hud_show'then wanted=false end
 elseif pressed then wanted=not wanted end
 if not started then
  if not ready or probe<.5 then return end;probe=0
  adapter.start(ctx);started=true
 end
 adapter.configure(ctx,ready and wanted,ctx.setting('hud_hide_world_markers',true))
 if not ready then active=false;return end
 if elapsed<.25 then return end;elapsed=0
 active=adapter.status(ctx)[1]==true
end
function api.summary()
 return (active and'HUD 已隐藏；'or'HUD 显示中；')..(label or'F9')..(active and' 恢复 HUD'or' 隐藏 HUD')
end
function api.on_stop(ctx)
 adapter.stop(ctx);started=false;wanted=false;active=false;autoApplied=false;autoPrior=nil
end
return api
