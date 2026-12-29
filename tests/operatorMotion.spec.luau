--!strict
local m = require("../src/shared/OperatorMotion")
local fit = require("../src/shared/DestinationLayout")
local camera = require("../src/client/CameraPolicy")
local count = 0
local function check(condition: boolean)
	count += 1
	assert(condition, tostring(count))
end
for _, fps in {20,30,60,90,120,144} do
	local peak, last = 0, 0
	for i=0,fps do
		local t = i/fps
		local fall = m.landing(54,t,0.5)
		peak = math.max(fall,peak)
		check(fall >= 0 and fall <= 0.34 and m.landing(80,t,0.03)==0 and m.landing(9,t,1)==0)
		check(m.slide(t) >= last and m.slide(t)<=1)
		last = m.slide(t)
		local hip,knee = m.climb(t)
		check(hip >= 0 and hip < 1.11 and knee >= 0 and knee < 1.19)
		check(m.jump(t,-45)==0 and m.jump(t,10)<=1)
		for _, run in {0,0.25,0.5,0.75,1} do
			for _, crouch in {0,1} do
				local a = m.gait(t,run,crouch,true)
				check(a>=0 and a<=1)
				check(m.gait(0,run,crouch,false)==m.gait(1,run,crouch,false))
			end
		end
	end
	check(peak>0.29 and last==1)
end
check(m.crawl(0)==m.crawl(1) and m.landing(80,0.34,0.5)==0)
for _, size in {{320,490},{390,650},{568,130},{667,190},{844,252},{1024,465},{1180,358},{1450,720},{1920,890}} do
	for _,fov in {61,76,84,86} do
		local distance = camera.HipDistance(fov,size[1],size[2])
		check(distance >= 5.45 and distance <= 7.65)
	end
	for _,replay in {false,true} do
		local w,h=size[1],size[2]
		local margin=if w<h then 38 else 2
		local deploy=math.clamp(math.round(h*0.115),36,68)
		local c=fit(w,h,margin,deploy,replay,15)
		check(c.x>=0 and c.y>=0 and c.width>=144 and c.height>=44)
		check(c.x+c.width <= w*0.5 and c.y+c.height+(if c.stack then deploy+6 else 0)<=h)
		check(c.photo>=0 and (h<190 or replay or c.photo>=14))
	end
end
print("Operator motion + destination checks",count)
