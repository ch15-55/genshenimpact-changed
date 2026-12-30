extends RefCounted
# Hand-traced borders in the 1536 x 1024 reference. Area is independent of ownership.
const SCALE=Vector2(1536.0/64000,1024.0/40000)
const PATHS=[
 [1106,376,1120,334,1193,270,1273,212,1343,214,1399,235,1458,303,1463,365,1451,468,1424,521,1374,574,1302,612,1267,611,1228,586,1168,495],
 [867,584,884,499,951,426,1009,369,1042,369,1100,392,1166,515,1211,584,1275,650,1274,682,1235,721,1181,750,1138,758,1083,762,1003,791,973,779,925,681,880,618],
 [1010,844,1021,810,1080,777,1206,761,1239,742,1289,645,1341,603,1415,574,1476,577,1508,613,1505,920,1485,953,1390,984,1285,1006,1173,1019,1115,1010,1071,975,1028,901],
 [391,586,392,554,420,498,463,472,551,500,643,543,784,541,864,621,892,712,900,800,882,925,856,950,686,981,608,976,537,935,488,813,456,703],
 [494,468,492,419,526,371,598,318,674,280,751,227,848,244,930,269,954,289,978,383,955,425,888,505,795,532,662,544,563,510],
 [8,706,446,706,446,991,8,991],
 [164,167,181,112,246,61,295,43,396,28,630,4,752,11,1164,3,1219,17,1297,63,1321,92,1315,146,1293,167,1149,224,1040,245,805,220,748,228,660,291,568,325,466,359,372,396,315,401,275,344,196,276,171,220]
]
var polygons=[]
func _init():
 for path in PATHS:
  var poly=PackedVector2Array()
  for j in range(0,path.size(),2):poly.append(Vector2(path[j],path[j+1]))
  polygons.append(poly)
func location(p):
 for f in 7:
  if Geometry2D.is_point_in_polygon(p*SCALE,polygons[f]):return f
 return -1
func area(poly):
 var sum_=0.0
 if poly.size()<3:return sum_
 var origin=poly[0]
 for j in range(1,poly.size()-1):sum_+=(poly[j]-origin).cross(poly[j+1]-origin)
 return absf(sum_)*.5
func fraction(f,view):
 var pts=polygons[f]
 for axis in 2:
  for side in [1,-1]:
   if pts.is_empty():return 0.0
   var edge=view.position[axis] if side==1 else view.end[axis]
   var part=PackedVector2Array()
   var a=pts[-1]
   for b in pts:
    var left=(a[axis]-edge)*side>=0
    var right=(b[axis]-edge)*side>=0
    if left!=right:part.append(a.lerp(b,(edge-a[axis])/(b[axis]-a[axis])))
    if right:part.append(b)
    a=b
   pts=part
 return clampf(area(pts)/view.get_area(),0,1)
var last=Rect2()
var choice=-1
var share=0.0
func country(bounds):
 if bounds==last:return choice
 last=bounds
 var view=Rect2(bounds.position*SCALE,bounds.size*SCALE)
 share=0.0
 choice=-1
 var best=-1
 for f in 7:
  var ratio=fraction(f,view)
  if ratio>share:
   share=ratio
   best=f
  if ratio>=.50:
   choice=f
   return choice
 if share>=.30:choice=best
 return choice