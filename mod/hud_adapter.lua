local bridge=require('bridge')
local api={}
local environment,configured
local function execute(ctx,source)return bridge.execute(ctx.game,environment,source,'@AzurLua/firstperson-HUD')end
function api.start(ctx)
 environment=bridge.environment(ctx.game)
 execute(ctx,require('hud_render'));configured=nil
end
function api.configure(ctx,hidden,worldMarkers)
 local signature=tostring(hidden)..':'..tostring(worldMarkers)
 if signature~=configured then
  execute(ctx,'assert(__AZURLUA_HUD_HIDE).configure('..tostring(hidden)..','..tostring(worldMarkers)..')');configured=signature
 end
end
function api.status(ctx)
 return execute(ctx,'local s=assert(__AZURLUA_HUD_HIDE);assert(not s.error,s.error);return s.active,s.count')
end
function api.stop(ctx)
 if environment then execute(ctx,"local s=__AZURLUA_HUD_HIDE;if s and s.owner=='camera.firstperson'then s.dispose()end")end
 environment=nil;configured=nil
end
return api
