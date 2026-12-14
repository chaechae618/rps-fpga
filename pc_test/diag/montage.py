import cv2, glob, os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def thin(g,k): return cv2.dilate(g,np.ones((k,k),np.uint8))
def scale(g,s):
    h=int(224*s); o=np.full((224,224),255,np.uint8); y=(224-h)//2; o[y:y+h,y:y+h]=cv2.resize(g,(h,h)); return o
def light(g,paper,ink): return (ink+(g/255.0)*(paper-ink)).astype(np.uint8)
from webcam_demo import ROOT, THRESH
p=sorted(glob.glob(os.path.join(ROOT,"dataset","2","*","test","*.jpg")))[0]; g=cv2.imread(p,0)
def bp(x): return cv2.threshold(x,THRESH,255,cv2.THRESH_BINARY)[1]
tiles=[("train data",g),("thin pen",bp(thin(g,13))),("small digit",bp(scale(g,.4))),("dim room",bp(light(g,95,40)))]
row=[]
for t,im in tiles:
    im=cv2.cvtColor(cv2.resize(im,(200,200)),cv2.COLOR_GRAY2BGR); im=cv2.copyMakeBorder(im,30,4,4,4,cv2.BORDER_CONSTANT,value=(200,200,200))
    cv2.putText(im,t,(8,22),cv2.FONT_HERSHEY_SIMPLEX,.6,(0,0,180),2); row.append(im)
cv2.imwrite(os.path.join(os.path.dirname(__file__),"montage.png"),np.hstack(row))
