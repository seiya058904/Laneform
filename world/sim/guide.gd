extends RefCounted
const STRIDE:=12
const REAR_X:=1
const REAR_Z:=2
const PX:=3
const PY:=4
const PZ:=5
const YAW:=6
const PITCH:=7
const ROLL:=8
const CURVE:=9
const TIME:=10
const SPEED:=11
var data=JSON.parse_string(FileAccess.get_file_as_string("res://path.json"))
var stations=FileAccess.get_file_as_bytes("res://sim/guide.bin").to_float32_array()
var ds:float=stations[STRIDE]
var n:int=int(stations.size()/float(STRIDE))
var length:float=stations[(n-1)*STRIDE]

func measure(x:float,column:int)->float:
	var a=clampf(x+600.,0.,3999.999)
	var j=floori(a)
	return lerpf(data.axis[j][column],data.axis[j+1][column],a-j)

func mid(x:float)->float:
	return measure(x,1)

func level(x:float,d:float)->float:
	if absf(d)<12.6:return measure(x,2)+(12.6-absf(d))*measure(x,3)
	if absf(d)<22.9:return measure(x,4)+maxf(0.,22.8-absf(d))*measure(x,5)
	return 0.

func sample(s:float,col:int)->float:
	var u=clampf(s/ds,0.,n-1.)
	var j=mini(floori(u),n-2)
	var offset=j*STRIDE+col
	return lerpf(stations[offset],stations[offset+STRIDE],u-j)

func at_time(t:float)->float:
	var lo=0
	var hi=n-1
	while hi-lo>1:
		var mi=(lo+hi)>>1
		if stations[mi*STRIDE+TIME]<t:lo=mi
		else:hi=mi
	return (lo+clampf(inverse_lerp(stations[lo*STRIDE+TIME],stations[hi*STRIDE+TIME],t),0.,1.))*ds

func rear(s:float)->Vector2:
	return Vector2(sample(s,REAR_X),sample(s,REAR_Z))

func pose(s:float)->Transform3D:
	var angle=sample(s,YAW)
	var pitch=sample(s,PITCH)
	var roll=sample(s,ROLL)
	var b=Basis(Vector3.UP,-angle)*Basis(Vector3.BACK,pitch)*Basis(Vector3.RIGHT,roll)
	return Transform3D(b,Vector3(sample(s,PX),sample(s,PY),sample(s,PZ)))

func match_point(p:Vector2,estimate:float=-1.)->float:
	var jj=roundi(estimate/ds)
	var lower=maxi(0,jj-17) if estimate>=0. else 0
	var upper=mini(n-1,jj+17) if estimate>=0. else n-1
	var best=INF
	var pick=lower
	for i in range(lower,upper+1):
		var j=i*STRIDE
		var dx=stations[j+REAR_X]-p.x
		var dz=stations[j+REAR_Z]-p.y
		var cost=dx*dx+dz*dz
		if cost<best:
			best=cost
			pick=i
	if best>13. and estimate>=0.:
		return match_point(p)
	var s=pick*ds
	var a=sample(s,YAW)
	return clampf(s+(p-rear(s)).dot(Vector2(cos(a),sin(a))),0.,length)

func align(car:RigidBody3D,estimate:float=-1.)->float:
	var a=car.position-car.basis.x*1.302
	return match_point(Vector2(a.x,a.z),estimate)
