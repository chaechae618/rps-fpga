# Which webcam-like condition breaks the model? Start from dataset test images (clean, thick,
# centered black-on-white) and apply one degradation at a time, then the board preprocessing.
import cv2, glob, os, random, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from webcam_demo import ROOT, load_net, classify, THRESH
net = load_net(os.path.join(ROOT,"quantize","deploy.prototxt"), os.path.join(ROOT,"quantize","deploy.caffemodel"))
items=[(p,int(p.split(os.sep)[-4])) for p in glob.glob(os.path.join(ROOT,"dataset","*","*","test","*.jpg"))]
random.seed(1); items=random.sample(items,150)

def board_pre(g):   # findRoI: gray -> threshold 100 -> 3ch
    _,b=cv2.threshold(g,THRESH,255,cv2.THRESH_BINARY); return cv2.cvtColor(b,cv2.COLOR_GRAY2BGR)
def thin(g,k):      # thinner pen stroke: dilate white background
    return cv2.dilate(g,np.ones((k,k),np.uint8))
def scale(g,s):     # digit smaller in the box
    h=int(224*s); m=cv2.resize(g,(h,h)); o=np.full((224,224),255,np.uint8); y=(224-h)//2; o[y:y+h,y:y+h]=m; return o
def shift(g,dx):    # off-center
    M=np.float32([[1,0,dx],[0,1,dx//2]]); return cv2.warpAffine(g,M,(224,224),borderValue=255)
def light(g,paper,ink):  # webcam paper is grey, ink is not black
    return (ink+(g/255.0)*(paper-ink)).astype(np.uint8)
def shadow(g):      # uneven light: gradient across the box
    grad=np.linspace(0.45,1.0,224)[None,:]; return (g*grad).astype(np.uint8)
def blur(g): return cv2.GaussianBlur(g,(9,9),3)

conds={"clean (dataset)":lambda g:g,
 "stroke thinner x2":lambda g:thin(g,9),"stroke thinner x4":lambda g:thin(g,17),
 "digit 60% size":lambda g:scale(g,.6),"digit 35% size":lambda g:scale(g,.35),
 "off-center 50px":lambda g:shift(g,50),
 "grey paper 150/ink 60":lambda g:light(g,150,60),"dim paper 95/ink 40":lambda g:light(g,95,40),
 "shadow gradient":shadow,"blur":blur,
 "thin + small + grey (typical webcam)":lambda g:light(scale(thin(g,9),.6),150,60)}
for name,f in conds.items():
    ok=sum(int(classify(net,board_pre(f(cv2.imread(p,0)))).argmax())==y for p,y in items)
    print(f"{name:40s} {ok/len(items):6.1%}")
