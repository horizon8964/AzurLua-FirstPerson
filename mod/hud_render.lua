return [==[
assert(not rawget(_G,'__AZURLUA_HUD_HIDE'),'Previous HUD handler needs restoration')
local U=CS.UnityEngine
local groupType=typeof(U.CanvasGroup)
local state={owner='camera.firstperson',wanted=false,worldMarkers=true,records={},nodes={},count=0,active=false,nextWorld=0}
local desired={alpha=0,blocksRaycasts=false,interactable=false}
local screenNames={'pageShortcutGuidePc','interactive','flymsgRoot','[FlyMsgNode]','NetworkInfo','pageFps','[WaterMark]','[VisiableWaterMark]'}
local function alive(object)return object~=nil and L_CommonUtil.isValid(object)end
local function restoreRecord(record)
 if alive(record.object)then
  for key,value in pairs(record.applied)do if record.object[key]==value then record.object[key]=record.original[key]end end
 end
 record.applied={}
end
local function restore()
 state.active=false;state.count=0
 for id,record in pairs(state.records)do
  restoreRecord(record)
  if not alive(record.object)then state.records[id]=nil end
 end
end
local function recordGroup(group,owned)
 local id=group:GetInstanceID();local record=state.records[id]
 if not record or not alive(record.object)then
  record={object=group,owned=owned,original={},applied={}};state.records[id]=record
  if owned then record.created={alpha=group.alpha,blocksRaycasts=group.blocksRaycasts,interactable=group.interactable,ignoreParentGroups=group.ignoreParentGroups}end
 elseif owned then record.owned=true end
 return record
end
local function apply(group,seen)
 if not alive(group)then return end
 local record=recordGroup(group,false);seen[group:GetInstanceID()]=true
 for key,value in pairs(desired)do
  local current=group[key]
  if record.applied[key]==nil or current~=record.applied[key]then record.original[key]=current end
  if current~=value then group[key]=value end
  record.applied[key]=value
 end
end
local function addRoot(object,roots,seen,now)
 if not alive(object)then return end
 local id=object:GetInstanceID();if roots[id]then return end;roots[id]=true
 local node=state.nodes[id]
 if not node or not alive(node.object)then node={object=object,nextScan=0};state.nodes[id]=node end
 local group=object:GetComponent(groupType)
 if not alive(group)then
  group=object:AddComponent(groupType)
  recordGroup(group,true)
 end
 apply(group,seen)
 local count=object.transform.hierarchyCount
 if node.hierarchy~=count or now>=node.nextScan then
  node.hierarchy=count;node.nextScan=now+.5;node.groups={}
  local groups=object:GetComponentsInChildren(groupType,true)
  for i=0,groups.Length-1 do local child=groups[i];if alive(child)and child.ignoreParentGroups then node.groups[#node.groups+1]=child end end
 end
 for _,child in ipairs(node.groups or {})do if alive(child)and child.ignoreParentGroups then apply(child,seen)end end
 state.count=state.count+1
end
function state.refresh()
 if not state.wanted then restore();return end
 local page=C_UIMgr.GetPage('pageMainCity')
 if not page or not page.bOpen or not alive(page.gameObject)or not page.gameObject.activeInHierarchy then restore();return end
 local now=U.Time.realtimeSinceStartupAsDouble
 local roots,seen={},{};state.count=0
 addRoot(page.gameObject,roots,seen,now)
 local parent=page.gameObject.transform.parent
 if parent then for _,name in ipairs(screenNames)do local child=parent:Find(name);if alive(child)then addRoot(child.gameObject,roots,seen,now)end end end
 if state.worldMarkers then
  if not alive(state.worldRoot)and now>=state.nextWorld then state.worldRoot=U.GameObject.Find('worldUIRoot(Clone)');state.nextWorld=now+.5 end
  addRoot(state.worldRoot,roots,seen,now)
 end
 for id,record in pairs(state.records)do
  if not seen[id]then restoreRecord(record)end
  if not alive(record.object)then state.records[id]=nil end
 end
 for id,node in pairs(state.nodes)do if not alive(node.object)then state.nodes[id]=nil end end
 state.active=state.count>0
end
local function beforeRender()
 if state.disposed or state.error then return end
 local ok,err=pcall(state.refresh)
 if not ok then state.error=tostring(err);state.wanted=false;pcall(restore)end
end
function state.configure(wanted,worldMarkers)
 assert(not state.error,state.error);state.wanted=wanted;state.worldMarkers=worldMarkers
 beforeRender();assert(not state.error,state.error)
end
function state.dispose()
 state.disposed=true
 if state.attached then U.Canvas.preWillRenderCanvases('-',beforeRender);state.attached=false end
 restore()
 for _,record in pairs(state.records)do
  if record.owned and alive(record.object)then
   local neutral=true
   for key,value in pairs(record.created)do if record.object[key]~=value then neutral=false;break end end
   if neutral then U.Object.Destroy(record.object)end
  end
 end
 state.records={};state.nodes={};state.worldRoot=nil
 if rawget(_G,'__AZURLUA_HUD_HIDE')==state then rawset(_G,'__AZURLUA_HUD_HIDE',nil)end
end
U.Canvas.preWillRenderCanvases('+',beforeRender);state.attached=true
rawset(_G,'__AZURLUA_HUD_HIDE',state)
return true
]==]
