return{on_start=function(ctx)
 local nextId=0;local nodes={};local callbacks={};local other=function()end;callbacks[other]=true
 local function object(row)nextId=nextId+1;row.id=nextId;row.GetInstanceID=function(self)return self.id end;return row end
 local function array(list)local row={Length=#list};for i,v in ipairs(list)do row[i-1]=v end;return row end
 local function component(go,alpha,ignore)
  local g=object{gameObject=go,alpha=alpha or 1,blocksRaycasts=true,interactable=true,ignoreParentGroups=ignore or false};go.group=g;return g
 end
 local function node(name,parent)
  local go=object{name=name,activeInHierarchy=true};nodes[name]=go
  local t=object{name=name,gameObject=go,parent=parent and parent.transform,children={}}
  go.transform=t
  if parent then table.insert(parent.transform.children,t)end
  function t:Find(name)for _,c in ipairs(self.children)do if c.name==name and not c.gameObject.dead then return c end end end
  function go:GetComponent()if self.group and not self.group.dead then return self.group end end
  function go:AddComponent()assert(not self.fail,'Injected group creation failure');return component(self)end
  function go:GetComponentsInChildren()
   local list={};local function scan(g)if g.group and not g.group.dead then list[#list+1]=g.group end;for _,c in ipairs(g.transform.children)do scan(c.gameObject)end end;scan(self);return array(list)
  end
  local function hierarchy(t)local n=1;for _,c in ipairs(t.children)do n=n+hierarchy(c)end;return n end
  setmetatable(t,{__index=function(row,key)if key=='hierarchyCount'then return hierarchy(row)end end})
  return go
 end
 local root=node('[UI Root]');local main=node('pageMainCity',root);local guide=node('pageShortcutGuidePc',root);local network=node('NetworkInfo',root)
 local menu=node('pageInventory',root);local menuGroup=component(menu,.45)
 local ignored=node('separateGroup',main);local ignoredGroup=component(ignored,.3,true)
 local normal=node('normalGroup',main);local normalGroup=component(normal,.7,false)
 local world=node('worldUIRoot(Clone)');local worldGroup=component(world,.65)
 local page={gameObject=main,bOpen=true}
 _G.typeof=function(x)return x end
 _G.L_CommonUtil={isValid=function(o)return o~=nil and not o.dead end}
 _G.C_UIMgr={GetPage=function(name)assert(name=='pageMainCity');return page end}
 local now=1
 _G.CS={UnityEngine={CanvasGroup='CanvasGroup',Time={realtimeSinceStartupAsDouble=now},GameObject={Find=function(name)return nodes[name]end},Object={Destroy=function(o)o.dead=true end},Canvas={preWillRenderCanvases=function(action,f)if action=='+'then callbacks[f]=true else assert(callbacks[f]);callbacks[f]=nil end end}}}
 local function render()now=now+.02;CS.UnityEngine.Time.realtimeSinceStartupAsDouble=now;for f in pairs(callbacks)do f()end end
 assert(require('render_install'));local s=assert(_G.__AZURLUA_HUD_HIDE)
 render();assert(not main.group and worldGroup.alpha==.65,'Visible startup mutated HUD')
 s.configure(true,true)
 assert(main.group.alpha==0 and guide.group.alpha==0 and network.group.alpha==0 and worldGroup.alpha==0,'HUD roots not hidden')
 assert(ignoredGroup.alpha==0 and normalGroup.alpha==.7,'Nested ignoreParentGroups must hide; normal nested settings stay intact')
 assert(menuGroup.alpha==.45 and main.activeInHierarchy and guide.activeInHierarchy,'Menu or HUD lifecycle was disabled')
 assert(not main.group.blocksRaycasts and not main.group.interactable,'Invisible HUD still accepts clicks')
 main.group.alpha=.35;render();assert(main.group.alpha==0,'Native HUD fade overrode hidden mode')
 s.configure(false,true);assert(main.group.alpha==.35 and ignoredGroup.alpha==.3 and worldGroup.alpha==.65,'Latest original state was lost')
 assert(main.group.blocksRaycasts and main.group.interactable,'Click state did not restore')
 s.configure(true,false);assert(main.group.alpha==0 and worldGroup.alpha==.65,'World-marker option ignored')
 s.configure(true,true);assert(worldGroup.alpha==0)
 local late=node('lateNested',main);local lateGroup=component(late,.8,true);local fly=node('flymsgRoot',root)
 render();assert(lateGroup.alpha==0 and fly.group.alpha==0,'New HUD elements flashed through before rendering')
 page.bOpen=false;render();assert(main.group.alpha==.35 and worldGroup.alpha==.65 and not s.active,'Closed world HUD did not release to menus')
 page.bOpen=true;render();assert(main.group.alpha==0 and s.active)
 -- Scene reload with recycled instance IDs must not reuse the old group's originals.
 local oldId=main.group.id;main.dead=true;main.group.dead=true;ignoredGroup.dead=true;lateGroup.dead=true
 local replacement=node('pageMainCity',root);local replacementGroup=component(replacement,.6);replacementGroup.id=oldId;page={gameObject=replacement,bOpen=true}
 render();assert(replacementGroup.alpha==0 and menuGroup.alpha==.45)
 s.configure(false,true);assert(replacementGroup.alpha==.6,'Recycled instance ID lost new scene state')
 s.configure(true,true)
 local bad=node('interactive',root);bad.fail=true;render()
 assert(s.error and not s.wanted and replacementGroup.alpha==.6 and worldGroup.alpha==.65,'Render error left HUD hidden')
 s.dispose();assert(not _G.__AZURLUA_HUD_HIDE and callbacks[other]and next(callbacks,other)==nil,'Disposal removed another callback or leaked its own')
 assert(guide.group.dead and network.group.dead and fly.group.dead,'Owned neutral components not removed')
 assert(not replacementGroup.dead and not worldGroup.dead,'Existing UI components were destroyed')
 -- A final external change on our added group must survive disable, including the component itself.
 bad.fail=false
 local install=require('render_install_again');assert(install);local again=assert(_G.__AZURLUA_HUD_HIDE)
 again.configure(true,true);local external=guide.group;external.alpha=.2;external.ignoreParentGroups=true
 again.dispose();assert(not external.dead and external.alpha==.2 and external.ignoreParentGroups,'External final writer was overwritten')
 ctx.write_state('proof.txt','PASS HUD-only selection; nested CanvasGroup bypass; invisible click blocking; menu/lifecycle preservation; native changes; world-marker option; first render of new HUD; menu pause/resume; scene reload/recycled IDs; fail-open restoration; callback ownership; external final writes; created-component cleanup')
end}
