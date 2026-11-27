-- DNA isolated observation test. No HTTP, scoring, fish rarity inference, or cheat labels.
-- Candidate animation from earlier logs; validate against actual catches before ranking.
local Players=game:GetService('Players')
local gui=Players.LocalPlayer:WaitForChild('PlayerGui')
assert(not gui:FindFirstChild('DNA_CYCLE_TEST'),'Panel uji siklus sudah terbuka')
local screen=Instance.new('ScreenGui');screen.Name='DNA_CYCLE_TEST';screen.ResetOnSpawn=false;screen.Parent=gui
local frame=Instance.new('Frame');frame.Size=UDim2.fromOffset(390,290);frame.Position=UDim2.new(0,15,0,100)
frame.BackgroundColor3=Color3.fromRGB(24,29,40);frame.Parent=screen
local function textButton(text,y,width,x)
 local b=Instance.new('TextButton');b.Size=UDim2.new(width or 1,-10,0,32);b.Position=UDim2.new(x or 0,5,0,y)
 b.Text=text;b.TextWrapped=true;b.TextSize=13;b.Parent=frame;return b
end
local header=textButton('DNA Uji Siklus | klik untuk minimize',5)
local input=Instance.new('TextBox');input.Size=UDim2.new(1,-10,0,32);input.Position=UDim2.fromOffset(5,42)
input.PlaceholderText='Username akun uji, bukan display name';input.Text='';input.ClearTextOnFocus=false;input.Parent=frame
local start=textButton('Mulai / reset pengamatan (5 menit)',80)
local stop=textButton('Hentikan + ringkasan',118,0.74)
local close=textButton('Tutup',118,0.26,0.74)
local status=Instance.new('TextLabel');status.Size=UDim2.new(1,-14,0,125);status.Position=UDim2.fromOffset(7,158)
status.BackgroundTransparency=1;status.TextColor3=Color3.new(1,1,1);status.TextSize=13;status.TextWrapped=true
status.TextXAlignment=Enum.TextXAlignment.Left;status.TextYAlignment=Enum.TextYAlignment.Top;status.Parent=frame
status.Text='Isi username. Tes 10 tangkapan nyata pada akun lain. Hitungan animasi belum tentu sama dengan tangkapan. Hasil: Output [DNA CYCLE].'
local restore=Instance.new('TextButton');restore.Size=UDim2.fromOffset(110,35);restore.Position=UDim2.new(0,15,0,100)
restore.Text='Buka Uji Siklus';restore.Visible=false;restore.Parent=screen
header.Activated:Connect(function()frame.Visible=false;restore.Visible=true end)
restore.Activated:Connect(function()frame.Visible=true;restore.Visible=false end)
local active,dead=false,false
local connections={};local bound=setmetatable({},{__mode='k'})
local run=0;local began=0;local events=0;local gaps={};local previous=nil;local target=nil
local candidate='117319000848286'
local otherCounts={}
local function log(kind,message)
 print('[DNA CYCLE] '..os.date('!%Y-%m-%dT%H:%M:%SZ')..' | run='..run..' | '..kind..' | '..message)
end
local function disconnect()
 for _,c in ipairs(connections)do c:Disconnect()end
 connections={};bound=setmetatable({},{__mode='k'})
end
local function finish(reason)
 if not active then return end
 active=false;disconnect()
 local elapsed=os.clock()-began
 local sorted={};for _,v in ipairs(gaps)do table.insert(sorted,v)end;table.sort(sorted)
 local median=nil
 if #sorted>0 then
  local mid=math.floor(#sorted/2)+1
  median=#sorted%2==1 and sorted[mid] or (sorted[mid-1]+sorted[mid])/2
 end
 local summary='username='..target.Name..'; display='..target.DisplayName..'; animationEvents='..events..'; seconds='..string.format('%.2f',elapsed)..'; medianGap='..(median and string.format('%.3f',median)or 'N/A')..'; reason='..reason..'; NOT verified catch count'
 log('SUMMARY',summary)
 for id,count in pairs(otherCounts)do log('OTHER_ANIMATION_SUMMARY','id='..id..'; events='..count)end
 status.Text='Selesai: '..events..' kejadian animasi kandidat.\nBandingkan dengan 10 tangkapan nyata.\nEkspor Output .txt. Ini bukan bukti pengguna script.'
 start.Text='Mulai / reset pengamatan (5 menit)'
end
local function bindAnimator(animator,currentRun)
 if bound[animator]or not active or run~=currentRun then return end
 bound[animator]=true
 table.insert(connections,animator.AnimationPlayed:Connect(function(track)
  if not active or run~=currentRun then return end
  local animation=track.Animation
  local full=animation and animation.AnimationId or ''
  local id=full:match('%d+')or full
  local now=os.clock()
  if id==candidate then
   events=events+1
   local gap=previous and now-previous or nil
   if gap then table.insert(gaps,gap)end
   previous=now
   log('CANDIDATE_ANIMATION','username='..target.Name..'; display='..target.DisplayName..'; count='..events..'; elapsed='..string.format('%.3f',now-began)..'; gap='..(gap and string.format('%.3f',gap)or 'N/A')..'; animationId='..id..'; name='..track.Name)
   status.Text=target.Name..' ('..target.DisplayName..')\nKejadian animasi kandidat: '..events..'\nTerakhir: '..string.format('%.2f',now-began)..' detik\nSetelah 10 tangkapan nyata, klik Hentikan. Tidak berhenti otomatis pada hitungan 10.'
  else
   local key=id~=''and id or 'unknown'
   if otherCounts[key]or next(otherCounts)==nil then
    otherCounts[key]=(otherCounts[key]or 0)+1
   else
    local distinct=0;for _ in pairs(otherCounts)do distinct=distinct+1 end
    if distinct<50 then otherCounts[key]=1 else return end
   end
   if otherCounts[key]<=2 then log('OTHER_ANIMATION','username='..target.Name..'; id='..key..'; name='..track.Name)end
  end
 end))
end
local function bindCharacter(character,currentRun)
 if not active or run~=currentRun then return end
 log('CHARACTER','username='..target.Name..'; path='..character:GetFullName()..'; character reset can create observation gaps')
 for _,o in ipairs(character:GetDescendants())do if o:IsA('Animator')then bindAnimator(o,currentRun)end end
 table.insert(connections,character.DescendantAdded:Connect(function(o)
  if o:IsA('Animator')then bindAnimator(o,currentRun)end
 end))
end
start.Activated:Connect(function()
 local name=input.Text:match('^%s*(.-)%s*$')
 local found=nil
 for _,p in ipairs(Players:GetPlayers())do if p.Name:lower()==name:lower()then found=p;break end end
 if not found then status.Text='Username tidak ditemukan. Isi username akun uji di server ini, bukan display name.';return end
 if not found.Character then status.Text='Karakter akun uji belum tersedia. Tunggu lalu klik Mulai.';return end
 finish('restarted manually')
 target=found;run=run+1;began=os.clock();events=0;gaps={};previous=nil;otherCounts={};active=true
 local currentRun=run
 log('START','username='..target.Name..'; display='..target.DisplayName..'; candidateAnimation='..candidate..'; durationLimit=300; existing playing animations NOT counted; no HTTP; no rarity inference')
 bindCharacter(target.Character,currentRun)
 table.insert(connections,target.CharacterAdded:Connect(function(c)bindCharacter(c,currentRun)end))
 table.insert(connections,Players.PlayerRemoving:Connect(function(p)if p==target then finish('target left server')end end))
 start.Text='Pengamatan aktif | klik untuk reset'
 status.Text='Aktif untuk '..target.Name..'.\nMulai lakukan 10 tangkapan nyata. Tetap dekat akun pemantau.\nAnimasi yang sudah berjalan sebelum Mulai tidak dihitung.'
 task.delay(300,function()if active and run==currentRun then finish('five-minute safety limit')end end)
end)
stop.Activated:Connect(function()finish('manual stop after actual catches')end)
close.Activated:Connect(function()finish('panel closed');screen:Destroy()end)
screen.Destroying:Connect(function()dead=true;finish('GUI destroyed');disconnect()end)
