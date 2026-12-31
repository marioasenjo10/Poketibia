# Iconos de los ataques que solo tenian el dibujo "???" (dibujos propios, abstractos). Uso: python iconos_ataques.py <carpeta moves_icon>
import sys,math,random
from PIL import Image,ImageDraw,ImageFilter
S=512;C=S/2
BG=dict(ice=(38,150,176),fight=(150,58,30),fly=(118,132,178),ground=(128,92,44),psy=(196,72,140),ghost=(74,48,120),normal=(120,116,100),steel=(104,118,134),fire=(150,34,22),dark=(58,50,66),bug=(116,140,34))
def base(c):
    im=Image.new('RGB',(S,S));p=im.load()
    for y in range(0,S,4):
        for x in range(0,S,4):
            d=math.hypot(x-C,y-C)/C;k=1.18-.62*d
            v=tuple(max(0,min(255,int(q*k))) for q in c)
            for a in range(4):
                for b in range(4):p[x+a,y+b]=v
    return im.convert('RGBA')
def capa():return Image.new('RGBA',(S,S),(0,0,0,0))
def pega(im,l,brillo=None,sombra=True):
    if sombra:
        a=l.split()[3].filter(ImageFilter.MaxFilter(17));o=Image.new('RGBA',(S,S),(18,14,20,235));o.putalpha(a.point(lambda v:v*230//255));im.alpha_composite(o)
    if brillo:
        g=l.filter(ImageFilter.GaussianBlur(26));g=Image.composite(Image.new('RGBA',(S,S),brillo+(255,)),capa(),g.split()[3].point(lambda v:min(255,int(v*1.2))));im.alpha_composite(g)
    im.alpha_composite(l)
def pol(cx,cy,pts):return [(cx+x,cy+y) for x,y in pts]
def estrella(d,cx,cy,r,r2,n,f,rot=0):
    d.polygon([(cx+(r if i%2==0 else r2)*math.sin(rot+i*math.pi/n),cy-(r if i%2==0 else r2)*math.cos(rot+i*math.pi/n)) for i in range(2*n)],fill=f)
def puno(d,cx,cy,k,c,o):
    # puno de frente: cuatro nudillos y pulgar
    d.rounded_rectangle([cx-100*k,cy-60*k,cx+100*k,cy+80*k],30*k,fill=c)
    for i in range(4):d.rounded_rectangle([cx-100*k+i*50*k,cy-88*k,cx-52*k+i*50*k,cy+10*k],22*k,fill=c,outline=o,width=int(9*k))
    d.rounded_rectangle([cx-86*k,cy+4*k,cx+44*k,cy+50*k],22*k,fill=c,outline=o,width=int(9*k))
def cristal(d,cx,cy,k,rot,a=(236,252,255),b=(130,212,240)):
    q=lambda x,y:(cx+k*(x*math.cos(rot)-y*math.sin(rot)),cy+k*(x*math.sin(rot)+y*math.cos(rot)))
    d.polygon([q(0,-90),q(34,-20),q(22,70),q(-22,70),q(-34,-20)],fill=b);d.polygon([q(0,-90),q(6,-10),q(-4,70),q(-22,70),q(-34,-20)],fill=a)
def roca(d,cx,cy,r,seed,c=(150,118,76)):
    R=random.Random(seed);P=[(cx+r*R.uniform(.78,1.08)*math.cos(i*math.pi/4),cy+r*R.uniform(.78,1.08)*math.sin(i*math.pi/4)) for i in range(8)]
    d.polygon(P,fill=c);d.polygon([P[4],P[5],P[6],P[7],(cx+r*.1,cy-r*.1)],fill=tuple(min(255,q+62) for q in c))
def ala(d,cx,cy,k,s,c,c2):
    for i,(l,a) in enumerate(((210,-62),(200,-40),(176,-18),(140,4),(100,26))):
        a=math.radians(a);x,y=cx+s*k*l*math.cos(a),cy+k*l*math.sin(a);n=a+math.pi/2;w=k*26
        d.polygon([(cx,cy+k*i*16),(cx+s*k*l*.6*math.cos(a)+s*w*math.cos(n)*-1,cy+k*l*.6*math.sin(a)-w*math.sin(n)),(x,y),(cx+s*k*l*.55*math.cos(a)+s*w*math.cos(n),cy+k*l*.55*math.sin(a)+w*math.sin(n)+k*i*6)],fill=c if i%2==0 else c2)
def arco(d,cx,cy,r,a,b,w,f):d.arc([cx-r,cy-r,cx+r,cy+r],a,b,fill=f,width=w)
D={}
def ic(n,t):
    def w(f):D[n]=(t,f);return f
    return w
@ic('avalanche','ice')
def f(im):
    l=capa();d=ImageDraw.Draw(l)
    for x,y,k,r in((150,170,1.1,.5),(300,130,.9,.7),(390,250,1.1,.4),(210,310,1.25,.6),(340,380,1.,.5)):cristal(d,x,y,k,r)
    pega(im,l,(160,230,255));l=capa();d=ImageDraw.Draw(l)
    for x,y,r in((90,440,70),(190,460,80),(300,470,70),(410,450,84)):d.ellipse([x-r,y-r,x+r,y+r],fill=(240,250,255))
    pega(im,l)
@ic('arm thrust','fight')
def f(im):
    l=capa();d=ImageDraw.Draw(l)
    for i in range(5):d.line([(60,110+i*76),(230,140+i*60)],fill=(255,206,96),width=16)
    pega(im,l,sombra=False);l=capa();d=ImageDraw.Draw(l);puno(d,300,262,1.35,(250,214,160),(120,62,30));pega(im,l,(255,150,60))
@ic('brave bird','fly')
def f(im):
    l=capa();d=ImageDraw.Draw(l)
    d.polygon([(60,120),(330,190),(250,250)],fill=(120,214,255));d.polygon([(110,440),(290,250),(340,330)],fill=(120,214,255));d.polygon([(40,280),(260,230),(270,300)],fill=(60,150,240))
    d.polygon([(450,300),(330,180),(250,240),(290,330)],fill=(255,255,255));d.polygon([(450,300),(370,270),(360,320)],fill=(255,190,60))
    pega(im,l,(90,190,255))
@ic('bulldoze','ground')
def f(im):
    l=capa();d=ImageDraw.Draw(l)
    for r in(200,140,80):d.ellipse([C-r,340-r*.42,C+r,340+r*.42],outline=(246,208,130),width=20)
    pega(im,l,(255,190,90));l=capa();d=ImageDraw.Draw(l)
    for x,y,r,s in((130,200,54,1),(256,150,74,2),(390,210,52,3)):roca(d,x,y,r,s)
    pega(im,l)
@ic('magnitude','ground')
def f(im):
    l=capa();d=ImageDraw.Draw(l)
    d.line([(30,270),(120,270),(160,190),(206,380),(256,90),(306,420),(350,200),(392,270),(482,270)],fill=(255,226,140),width=26,joint='curve');pega(im,l,(255,150,40))
    l=capa();d=ImageDraw.Draw(l)
    for x,y,r,s in((90,420,40,4),(200,446,46,5),(320,440,44,6),(430,420,42,7)):roca(d,x,y,r,s)
    pega(im,l)
@ic('cosmic power','psy')
def f(im):
    im.paste(base((52,34,110)));l=capa();d=ImageDraw.Draw(l)
    arco(d,C,C,170,20,200,22,(150,190,255));arco(d,C,C,170,210,380,10,(255,170,240));estrella(d,C,C,130,42,4,(255,250,210));estrella(d,C,C,80,30,4,(255,255,255),math.pi/4)
    R=random.Random(3)
    for _ in range(12):x,y,r=R.randint(40,470),R.randint(40,470),R.randint(5,12);d.ellipse([x-r,y-r,x+r,y+r],fill=(255,255,255))
    pega(im,l,(170,140,255),False)
@ic('curse','ghost')
def f(im):
    l=capa();d=ImageDraw.Draw(l)
    d.ellipse([110,90,402,360],fill=(150,96,230));d.polygon([(120,250),(150,440),(210,380),(256,450),(302,380),(362,440),(392,250)],fill=(150,96,230))
    pega(im,l,(190,90,255));l=capa();d=ImageDraw.Draw(l)
    d.polygon([(170,190),(240,230),(180,260)],fill=(255,70,80));d.polygon([(342,190),(272,230),(332,260)],fill=(255,70,80));d.arc([190,250,322,350],20,160,fill=(40,12,70),width=18);pega(im,l,(255,60,90),False)
@ic('disable','normal')
def f(im):
    l=capa();d=ImageDraw.Draw(l);estrella(d,C,C,120,54,5,(250,226,130));pega(im,l,(255,230,140))
    l=capa();d=ImageDraw.Draw(l);d.ellipse([70,70,442,442],outline=(226,50,48),width=44);d.line([(126,126),(386,386)],fill=(226,50,48),width=44);pega(im,l)
@ic('doom desire','steel')
def f(im):
    l=capa();d=ImageDraw.Draw(l)
    for x in(130,256,382):d.polygon([(x-44,20),(x+44,20),(x+16,330),(x-16,330)],fill=(255,240,170))
    pega(im,l,(255,220,110),False);l=capa();d=ImageDraw.Draw(l)
    for x,y,r in((130,360,70),(256,390,92),(382,360,70)):estrella(d,x,y,r,r*.4,4,(255,255,255))
    pega(im,l,(255,230,150))
@ic('fire spin','fire')
def f(im):
    l=capa();d=ImageDraw.Draw(l)
    for i,(r,y) in enumerate(((180,130),(140,210),(104,285),(70,350),(38,405))):
        d.arc([C-r,y-r*.42,C+r,y+r*.42],-30,215,fill=(255,120+i*22,30),width=44);d.arc([C-r+14,y-r*.42+8,C+r-14,y+r*.42-4],0,170,fill=(255,226,110),width=14)
    pega(im,l,(255,110,20))
@ic('fly','fly')
def f(im):
    l=capa();d=ImageDraw.Draw(l);ala(d,240,300,1.05,1,(255,255,255),(206,222,246));ala(d,272,300,1.05,-1,(255,255,255),(206,222,246));pega(im,l,(190,220,255))
    l=capa();d=ImageDraw.Draw(l);d.polygon([(256,400),(200,340),(238,340),(238,250),(274,250),(274,340),(312,340)][::1],fill=(90,170,250));l=l.transpose(Image.FLIP_TOP_BOTTOM);m=capa();m.paste(l,(0,130));pega(im,m)
@ic('ice storm','ice')
def f(im):
    l=capa();d=ImageDraw.Draw(l)
    for i in range(6):
        a=i*math.pi/3;q=lambda r,o=0:(C+r*math.cos(a+o),C+r*math.sin(a+o))
        d.line([(C,C),q(190)],fill=(255,255,255),width=22)
        for o in(.42,-.42):d.line([q(110),q(168,o)],fill=(214,244,255),width=16)
    d.ellipse([C-34,C-34,C+34,C+34],fill=(150,220,250));pega(im,l,(150,230,255))
@ic('knock off','dark')
def f(im):
    l=capa();d=ImageDraw.Draw(l);arco(d,190,330,230,-95,5,40,(196,150,255));pega(im,l,(150,90,240),False)
    l=capa();d=ImageDraw.Draw(l);d.rounded_rectangle([90,240,290,420],36,fill=(176,122,66));d.arc([140,186,240,290],180,360,fill=(120,78,40),width=22);d.rectangle([90,306,290,330],fill=(120,78,40));l=l.rotate(24,center=(190,320),resample=Image.BICUBIC);pega(im,l)
    l=capa();d=ImageDraw.Draw(l);estrella(d,356,170,110,46,8,(255,226,120));pega(im,l,(255,200,90))
@ic('pound','normal')
def f(im):
    l=capa();d=ImageDraw.Draw(l);estrella(d,C,C,220,120,10,(255,214,90));estrella(d,C,C,160,96,10,(255,246,200));pega(im,l,(255,200,80))
    l=capa();d=ImageDraw.Draw(l);puno(d,C,C+6,.95,(246,206,150),(110,66,34));pega(im,l)
@ic('strength','normal')
def f(im):
    l=capa();d=ImageDraw.Draw(l)
    for i in range(12):a=i*math.pi/6;d.line([(C+150*math.cos(a),C+150*math.sin(a)),(C+225*math.cos(a),C+225*math.sin(a))],fill=(255,206,100),width=18)
    pega(im,l,(255,170,60),False);l=capa();d=ImageDraw.Draw(l)
    d.rectangle([110,240,402,272],fill=(226,230,238))
    for x,h in((96,150),(140,110)):
        for s in(x,S-x):d.rounded_rectangle([s-22,C-h*.75,s+22,C+h*.75],12,fill=(96,110,140),outline=(180,194,220),width=8)
    pega(im,l)
@ic('prismatic laser','psy')
def f(im):
    im.paste(base((60,50,92)));l=capa();d=ImageDraw.Draw(l);d.line([(20,330),(190,270)],fill=(255,255,255),width=26)
    for i,c in enumerate(((255,80,80),(255,170,60),(255,240,90),(100,226,120),(90,170,255),(190,110,255))):d.polygon([(300,236+i*7),(500,120+i*46),(500,166+i*46),(300,244+i*7)],fill=c)
    pega(im,l,(255,200,255),False);l=capa();d=ImageDraw.Draw(l);d.polygon([(246,110),(370,360),(122,360)],fill=(206,226,255));d.polygon([(246,110),(260,360),(122,360)],fill=(244,250,255));pega(im,l,(200,220,255))
@ic('psychic fangs','psy')
def f(im):
    l=capa();d=ImageDraw.Draw(l);arco(d,C,C,190,0,360,16,(255,190,240));pega(im,l,(255,130,230),False);l=capa();d=ImageDraw.Draw(l)
    for s in(1,-1):
        y=lambda v:C-s*v
        d.pieslice([90,y(150)-90 if s==1 else C-30,422,y(150)+90 if s==1 else C+240],180 if s==1 else 0,360 if s==1 else 180,fill=None)
        d.rounded_rectangle([110,min(y(120),y(170)),402,max(y(120),y(170))],20,fill=(255,120,190))
        for x,w,h in((140,30,110),(206,22,70),(256,18,54),(306,22,70),(372,30,110)):d.polygon([(x-w,y(126)),(x+w,y(126)),(x,y(126-h))],fill=(255,255,255))
    pega(im,l,(255,90,200))
@ic('sky attack','fly')
def f(im):
    im.paste(base((150,120,60)));l=capa();d=ImageDraw.Draw(l)
    for i in range(10):a=i*math.pi/5+.2;d.polygon([(C+60*math.cos(a-.12),C+60*math.sin(a-.12)),(C+240*math.cos(a),C+240*math.sin(a)),(C+60*math.cos(a+.12),C+60*math.sin(a+.12))],fill=(255,240,160))
    pega(im,l,(255,220,110),False);l=capa();d=ImageDraw.Draw(l);ala(d,246,300,.95,1,(255,255,255),(255,224,140));ala(d,266,300,.95,-1,(255,255,255),(255,224,140));d.ellipse([222,240,290,370],fill=(255,250,220));pega(im,l,(255,230,140))
@ic('soft boiled','normal')
def f(im):
    im.paste(base((214,120,150)));l=capa();d=ImageDraw.Draw(l);d.ellipse([120,140,392,440],fill=(255,248,236));d.ellipse([146,70,366,360],fill=(255,248,236));pega(im,l,(255,220,230))
    l=capa();d=ImageDraw.Draw(l);d.ellipse([190,130,240,200],fill=(255,255,255));d.ellipse([170,330,240,400],fill=(255,206,216));d.ellipse([290,220,340,270],fill=(255,206,216));pega(im,l,None,False)
    l=capa();d=ImageDraw.Draw(l);d.rounded_rectangle([356,300,396,460],8,fill=(80,214,110));d.rounded_rectangle([296,360,456,400],8,fill=(80,214,110));pega(im,l)
@ic('thief','dark')
def f(im):
    l=capa();d=ImageDraw.Draw(l);d.ellipse([110,170,402,450],fill=(186,140,84));d.polygon([(200,190),(170,90),(256,120),(342,90),(312,190)],fill=(186,140,84));d.rounded_rectangle([190,166,322,198],14,fill=(236,206,90));pega(im,l,(120,90,60))
    l=capa();d=ImageDraw.Draw(l);d.ellipse([196,250,316,370],fill=(255,220,90));d.ellipse([222,276,290,344],outline=(190,140,30),width=14);pega(im,l)
@ic('transform','psy')
def f(im):
    im.paste(base((128,92,170)));l=capa();d=ImageDraw.Draw(l)
    for o,c in((0,(240,190,255)),(180,(150,240,255))):
        a0=o+20;arco(d,C,C,160,a0,a0+130,42,c);a=math.radians(a0+136);x,y=C+140*math.cos(a),C+140*math.sin(a);t=a+math.pi/2
        d.polygon([(x+80*math.cos(t),y+80*math.sin(t)),(x+66*math.cos(a),y+66*math.sin(a)),(x-66*math.cos(a),y-66*math.sin(a))],fill=c)
    pega(im,l,(220,150,255));l=capa();d=ImageDraw.Draw(l);d.ellipse([C-56,C-56,C+56,C+56],fill=(255,255,255));pega(im,l,(255,200,255),False)
@ic('twineedle','bug')
def f(im):
    l=capa();d=ImageDraw.Draw(l)
    for o in(-1,1):
        x0,y0,x1,y1=120+o*50,430+o*50,370+o*50,130+o*50;a=math.atan2(y1-y0,x1-x0);n=(math.cos(a+math.pi/2)*34,math.sin(a+math.pi/2)*34)
        d.polygon([(x0+n[0],y0+n[1]),(x1,y1),(x0-n[0],y0-n[1])],fill=(236,240,226));d.polygon([(x0+n[0],y0+n[1]),(x1,y1),(x0,y0)],fill=(176,190,150));d.ellipse([x0-44,y0-44,x0+44,y0+44],fill=(250,206,60))
    pega(im,l,(220,255,120))
def marco(im):
    m=Image.new('L',(S,S),0);ImageDraw.Draw(m).rounded_rectangle([8,8,S-9,S-9],96,fill=255)
    o=capa();o.paste(im,(0,0),m);ImageDraw.Draw(o).rounded_rectangle([8,8,S-9,S-9],96,outline=(142,142,146,255),width=17);return o
if __name__=='__main__':
    for n,(t,f) in D.items():
        im=base(BG[t]);f(im);o=marco(im).resize((32,32),Image.LANCZOS);o.save('%s/%s_on.png'%(sys.argv[1],n))
    print(len(D),'iconos')
