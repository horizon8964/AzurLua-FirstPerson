local bridge=require('bridge')
local api={}
local env,managerType,manager,scope,privateGuard
local function execute(ctx,source,bindings)return bridge.execute(ctx.game,env,source,'@AzurLua/firstperson',bindings)end
function api.start(ctx)
 env=bridge.environment(ctx.game);managerType=ctx.game.find('Lens.Framework.Managers','CameraManager');manager=ctx.game.invoke(managerType,'get_Instance',{})
 execute(ctx,require('view'));scope=nil
 privateGuard=require('ownership').new(ctx.game.get,ctx.game.set,function()return true end,nil,function(o)return tostring(o)..':'..ctx.game.invoke(o,'GetHashCode',{})end)
end
function api.pause(ctx)
 if env then execute(ctx,'local s=__AZURLUA_FIRSTPERSON;if s then s.pause()end')end
 if privateGuard then privateGuard.restore()end
end
function api.update(ctx,options,refresh)
 local g=ctx.game;local t=g.get(manager,'m_currentTactics')
 if not t or tostring(t)~='Lens.Gameplay.Modules.BigWorld.NewBigWorldCameraTacticsManager'then api.pause(ctx);scope=nil;return {false,'paused_camera'}end
 local vc=g.get(t,'cineMachineCamera');local id=vc and g.invoke(vc,'GetInstanceID',{})
 if not id then api.pause(ctx);scope=nil;return {false,'waiting_camera'}end
 if not scope or scope.camera~=id or refresh then
  local fh=execute(ctx,'return CS.Lens.Gameplay.Modules.Azur.AzurWorld.playerMgr.myPlayerData:GetFormationHero()')[1]
  local h=fh and g.invoke(fh,'GetHeroEntity',{});if not h or not g.invoke(h,'IsValid',{})then api.pause(ctx);scope=nil;return {false,'waiting_entity'}end
  local entity=g.invoke(h,'get_entity',{});local model=g.get(entity,'m_model');local root=model and g.invoke(model,'get_gameObject',{})
  if not root then api.pause(ctx);scope=nil;return {false,'waiting_entity'}end
  local rootId=g.invoke(root,'GetInstanceID',{});local config=g.get(t,'currentconfig')
  if not scope or scope.root~=rootId or scope.camera~=id or scope.config~=g.invoke(config,'GetHashCode',{})then
   api.pause(ctx)
   execute(ctx,'return __AZURLUA_FIRSTPERSON.bind(__args[0],__args[1],__args[2],__args[3],__args[4],__args[5],__args[6])',{root,t,vc,g.get(t,'transposer'),g.get(t,'m_fixFollow'),config,g.invoke(managerType,'get_mainCamera',{})})
   scope={root=rootId,camera=id,config=g.invoke(config,'GetHashCode',{})}
  end
 end
 execute(ctx,'__AZURLUA_FIRSTPERSON.configure('..options.fov..','..options.height..','..options.forward..','..tostring(options.stable)..')')
 privateGuard.set(t,'BigWorldDis',.03);privateGuard.set(t,'BigWorldFOV',options.fov)
 privateGuard.set(t,'m_battleCameraMiniDistance',.03);privateGuard.set(t,'m_battleCameraMaxDistance',.03)
 privateGuard.set(t,'freezePinch',true)
 local fade=g.get(manager,'m_CameraCollider')
 if fade then for key,value in pairs({void_distance=-1,hide_distance=-2,void_start_angle=-180,void_max_angle=-181,void_start_angle_mount=-180,void_max_angle_mount=-181})do privateGuard.set(fade,key,value)end end
 local result=execute(ctx,'return __AZURLUA_FIRSTPERSON.tick()')
 if not result[1]then privateGuard.restore()end
 return result
end
function api.stop(ctx)
 local ok,err=true,nil
 if env then ok,err=pcall(execute,ctx,'local s=__AZURLUA_FIRSTPERSON;if s then s.dispose()end')end
 if privateGuard then privateGuard.restore()end
 if not ok then error(err)end
 env=nil;privateGuard=nil;scope=nil
end
return api
