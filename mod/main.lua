local mod={manages_status=true}
local adapter=require('adapter')
local input=require('input')
local hud=require('hud')
local wanted,started,revision,key,probe,refresh,elapsed,last
local function report(ctx,state,message)
 local summary=hud.summary();if summary~=''then message=message..'；'..summary end
 local value=state..message;if value~=last then last=value;ctx.report(state,message);ctx.log(message)end
end
local function options(ctx)
 local result={fov=ctx.setting('fov',75),height=ctx.setting('height_offset',.12),forward=ctx.setting('forward_offset',.16),stable=ctx.setting('stable_head',true)}
 assert(result.fov>=50 and result.fov<=110 and result.height>=-.3 and result.height<=.5 and result.forward>=-.2 and result.forward<=.3,'第一人称机位配置无效')
 return result
end
function mod.on_start(ctx)
 assert(ctx.world_ready,'第一人称模组需要 AzurLua 0.2.12 或更新的运行时脚本')
 wanted=false;started=false;revision=ctx.setting('revision','');key=require('hotkey').new();probe=0;refresh=0;elapsed=0;last=nil
 hud.on_start(ctx)
 report(ctx,'waiting_world','等待大世界就绪；F7 切换第一人称')
end
function mod.on_tick(ctx,dt)
 dt=math.min(dt,1);probe=probe+dt;refresh=refresh+dt;elapsed=elapsed+dt
 if not started then
  if probe<.5 then return end;probe=0
  if ctx.world_ready and not ctx.world_ready()then return end
  adapter.start(ctx);started=true
 end
 local pressed,label=key(ctx.setting,ctx.key_down,input.focused(ctx),function()return input.typing(ctx)end)
 local current=ctx.setting('revision','');local action
 if current~=revision then revision=current;action=ctx.setting('action','')end
 if pressed then wanted=not wanted elseif action=='apply'then wanted=true elseif action=='restore'then wanted=false end
 local state,message,firstperson='ready','',false
 if not wanted then adapter.pause(ctx);message='第三人称；'..label..' 切换第一人称'
 elseif ctx.world_ready and not ctx.world_ready()then adapter.pause(ctx);state='waiting_world';message='等待大世界；原相机已还原'
 else
  local result=adapter.update(ctx,options(ctx),refresh>=.15);if refresh>=.15 then refresh=0 end
  firstperson=result[1]==true
  if firstperson then state='active';message='第一人称已开启；隐藏头部与头发 '..(result[3]or 0)..' 项，保留身体；'..label..' 还原'
  else message=result[2]=='paused_ui'and'菜单相机已接管；返回大世界后恢复第一人称'or'等待大世界主相机；其他相机保持原样'end
 end
 hud.on_tick(ctx,dt,firstperson)
 report(ctx,state,message)
end
function mod.on_stop(ctx)
 local hudOK,hudError=pcall(hud.on_stop,ctx)
 local cameraOK,cameraError=pcall(adapter.stop,ctx)
 started=false;wanted=false
 assert(hudOK and cameraOK,(not hudOK and tostring(hudError)or'')..(not cameraOK and'; '..tostring(cameraError)or''))
 return true
end
return mod
