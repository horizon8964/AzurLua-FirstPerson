return [==[
assert(not rawget(_G,'__AZURLUA_FIRSTPERSON'),'A previous first-person view needs restoration')
local U=CS.UnityEngine
local state={active=false,records={},parts={},mixed={},boneEdits={},hidden=0,body=0,fov=75,height=.12,forward=.16,stable=true}
local function alive(o)
 if o==nil then return false end
 local ok=pcall(function()return o:GetInstanceID()end)
 return not ok or L_CommonUtil.isValid(o)
end
local function equal(a,b)
 if type(a)=='number'and type(b)=='number'then return math.abs(a-b)<.00001 end
 if type(a)=='table'and type(b)=='table'then return a.x==b.x and a.y==b.y and a.z==b.z end
 return a==b
end
local function vector(v)return {x=v.x,y=v.y,z=v.z}end
local function read(o,k)
 if k:sub(1,5)=='lens.'then return o.m_Lens[k:sub(6)]end
 if k=='m_TrackedObjectOffset'or k=='position'then return vector(o[k])end
 return o[k]
end
local function write(o,k,v)
 if k:sub(1,5)=='lens.'then local lens=o.m_Lens;lens[k:sub(6)]=v;o.m_Lens=lens
 elseif k=='m_TrackedObjectOffset'or k=='position'then o[k]=U.Vector3(v.x,v.y,v.z)
 else o[k]=v end
end
local function record(o)
 for _,r in ipairs(state.records)do if CS.System.Object.ReferenceEquals(o,r.object)then return r end end
 local r={object=o,original={},applied={}};state.records[#state.records+1]=r;return r
end
local function set(o,k,v)
 local r=record(o);local current=read(o,k);local old=r.applied[k]
 if old==nil or not equal(current,old)then r.original[k]=current end
 if not equal(current,v)then write(o,k,v)end;r.applied[k]=v
end
local function sameBones(a,b)
 if a.Length~=b.Length then return false end
 for i=0,a.Length-1 do if a[i]~=b[i]then return false end end;return true
end
local function restore()
 state.active=false
 for _,r in ipairs(state.records)do
  local ok,valid=pcall(alive,r.object)
  if ok and valid then for key,value in pairs(r.applied)do local good,current=pcall(read,r.object,key);if good and equal(current,value)then write(r.object,key,r.original[key])end end end
 end
 state.records={}
 for _,edit in ipairs(state.boneEdits)do if alive(edit.renderer)and sameBones(edit.renderer.bones,edit.applied)then edit.renderer.bones=edit.original end end
 state.boneEdits={}
 if alive(state.anchor)then U.Object.Destroy(state.anchor.gameObject)end;state.anchor=nil
 -- Retain a proxy if another writer still references it; never destroy a live external dependency.
 if alive(state.proxy)then
  local used=false
  for _,r in ipairs(state.mixed)do if alive(r)then local bs=r.bones;for i=0,bs.Length-1 do if bs[i]==state.proxy then used=true end end end end
  if not used then U.Object.Destroy(state.proxy.gameObject);state.proxy=nil end
 end
end
local function hasHeadParent(t,head)
 for i=1,40 do if not t then return false end;if t==head then return true end;t=t.parent end;return false
end
local function headPart(r,head)
 local name=r.name:lower()
 if name:find('shadow',1,true)or name:find('body',1,true)then return false end
 for _,word in ipairs({'head','hair','face','eye','mouth','teeth','tongue','helmet'})do if name:find(word,1,true)then return true end end
 if hasHeadParent(r.transform,head)then return true end
 if r:GetType().Name=='SkinnedMeshRenderer'then
  local bones=r.bones;local found=false
  for i=0,bones.Length-1 do local bone=bones[i];if bone then if not hasHeadParent(bone,head)then return false end;found=true end end
  return found
 end
 return false
end
local function visibleWorld()
 local page=C_UIMgr.GetPage('pageMainCity')
 return not page or page.bOpen
end
local function eyePosition()
 local head,neck=state.head.position,state.neck.position
 local y=state.stable and(state.root.transform.position.y+state.eyeHeight)or head.y
 local f=state.main.transform.forward
 local flat=U.Vector3(f.x,0,f.z)
 if flat.sqrMagnitude<.0001 then local rf=state.root.transform.forward;flat=U.Vector3(rf.x,0,rf.z)end
 flat=flat.normalized
 -- X/Z come from the actual neck, never the character root or the smoothed FollowNode.
 -- Pitch must not lower the camera into the torso.
 return U.Vector3(neck.x,y+state.height,neck.z)+flat*state.forward
end
local function prepare()
 if not alive(state.anchor)then local go=U.GameObject('AzurLua_FirstPerson_Eye');state.anchor=go.transform;state.anchor:SetParent(state.root.transform,false)end
 if #state.mixed>0 and #state.boneEdits==0 then
  if not alive(state.proxy)then local go=U.GameObject('AzurLua_FirstPerson_HeadRenderProxy');state.proxy=go.transform;state.proxy:SetParent(state.root.transform,false);state.proxy.localScale=U.Vector3.zero end
  for _,r in ipairs(state.mixed)do if alive(r)then
   local bones=r.bones;local applied=CS.System.Array.CreateInstance(typeof(U.Transform),bones.Length);local changed=false
   for i=0,bones.Length-1 do local bone=bones[i];if bone and hasHeadParent(bone,state.head)then applied[i]=state.proxy;changed=true else applied[i]=bone end end
   if changed then state.boneEdits[#state.boneEdits+1]={renderer=r,original=bones,applied=applied};r.bones=applied end
  end end
 end
end
function state.bind(root,tactics,vc,transposer,fixed,config,main)
 restore();state.root=root;state.tactics=tactics;state.vc=vc;state.transposer=transposer;state.fixed=fixed;state.config=config;state.main=main
 state.parts={};state.mixed={};state.hidden=0;state.body=0;state.head=nil;state.neck=nil
 local transforms=root:GetComponentsInChildren(typeof(U.Transform),true)
 for i=0,transforms.Length-1 do local t=transforms[i];local n=t.name:lower():gsub('[ _%-]','')
  if n=='head'or n=='bip001head'or n=='jhead'then state.head=t end
  if n=='neck'or n=='bip001neck'or n=='jneck'then state.neck=t end
 end
 assert(state.head,'Head bone unavailable; original view retained');state.neck=state.neck or state.head
 state.eyeHeight=state.head.position.y-root.transform.position.y
 local renderers=root:GetComponentsInChildren(typeof(U.Renderer),true)
 for i=0,renderers.Length-1 do local r=renderers[i]
  if headPart(r,state.head)then state.parts[#state.parts+1]=r else
   state.body=state.body+1
   if r:GetType().Name=='SkinnedMeshRenderer'and not r.name:lower():find('shadow',1,true)then
    local bones=r.bones;for j=0,bones.Length-1 do if bones[j]and hasHeadParent(bones[j],state.head)then state.mixed[#state.mixed+1]=r;break end end
   end
  end
 end
 assert(#state.parts>0,'Separate head/hair renderers unavailable; original view retained')
 return #state.parts,state.body
end
function state.configure(fov,height,forward,stable)state.fov=fov;state.height=height;state.forward=forward;state.stable=stable end
local function pose()
 local eye=eyePosition();state.anchor.position=eye
 if alive(state.proxy)then state.proxy.position=state.neck.position end
 return eye
end
function state.tick()
 assert(not state.lastError,state.lastError)
 if not alive(state.root)or not alive(state.head)or not alive(state.neck)or not alive(state.vc)or not alive(state.main)then restore();return false,'waiting_entity'end
 if not visibleWorld()then restore();return false,'paused_ui'end
 prepare();pose()
 set(state.vc,'Follow',state.anchor)
 set(state.transposer,'m_TrackedObjectOffset',{x=0,y=0,z=0});set(state.transposer,'m_CameraDistance',.01)
 for _,key in ipairs({'m_XDamping','m_YDamping','m_ZDamping','m_SoftZoneWidth','m_SoftZoneHeight'})do set(state.transposer,key,0)end
 set(state.transposer,'m_MinimumDistance',.01)
 set(state.vc,'lens.FieldOfView',state.fov);set(state.vc,'lens.NearClipPlane',.03)
 if state.fixed then set(state.fixed,'canPinch',false);set(state.fixed,'distanceMin',.01);set(state.fixed,'distanceMax',.03)end
 if state.config then set(state.config,'dis',.01);set(state.config,'fov',state.fov);set(state.config,'followDistanceMin',.01);set(state.config,'followDistanceMax',.03)end
 state.hidden=0
 for _,r in ipairs(state.parts)do if alive(r)then set(r,'forceRenderingOff',true);state.hidden=state.hidden+1 end end
 state.active=true;return true,'active',state.hidden,state.body
end
state.render=function()
 if not state.active then return end
 local ok,err=pcall(function()
  if not alive(state.root)or not alive(state.main)or not alive(state.head)or not alive(state.anchor)or not visibleWorld()then restore();return end
  -- Canvas rendering runs after the native camera's LateUpdate in this game's SRP.
  -- Preserve native mouse rotation and correct only the controlled world's main camera position.
  set(state.main.transform,'position',vector(pose()))
 end)
 if not ok then state.lastError=tostring(err);restore()end
end
function state.pause()restore()end
function state.dispose()
 if state.registered then U.Canvas.willRenderCanvases('-',state.render);state.registered=false end
 restore();state.root=nil;state.head=nil;state.parts={};state.mixed={};rawset(_G,'__AZURLUA_FIRSTPERSON',nil)
end
U.Canvas.willRenderCanvases('+',state.render);state.registered=true
rawset(_G,'__AZURLUA_FIRSTPERSON',state)
return true
]==]
