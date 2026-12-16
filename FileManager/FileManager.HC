// FileManager.HC
// Manages files in two DolDoc directory panes.

#define UFM_ROWS 13
#define UFM_USB_PORT 0xFFFFFFFE
#define UFM_COPY 1
#define UFM_REMOVE 3
#define UFM_MOVE 4

class UFilePane
{
  U8 *path,*back,*mask;
  CDirEntry *list,**rows;
  I64 count,pos,marked,sort,usb;
  Bool deep,hidden;
};

class UFileInput
{
  U8 value[192] format "$$DA-P,A=\"%s\"$$\n";
};

U8 *UfmAsk(U8 *title,U8 *initial="")
{
  UFileInput field;
  Bool accepted;
  U8 *header;
  MemSet(&field,0,sizeof(UFileInput));
  if (StrLen(initial)<sizeof(field.value))
    StrCpy(field.value,initial);
  header=MStrPrint("$$BG,1$$$$FG,15$$  FILES    /    INPUT                           $$BG$$$$FG$$\n\n  %s\n  > ",title);
  accepted=PopUpForm(&field,,,header,"\n  Esc  Save       Shift-Esc  Cancel\n\n");
  Free(header);
  if (accepted && field.value[0])
    return StrNew(field.value);
  return NULL;
}

U8 *UfmJoin(U8 *dir,U8 *name)
{
  if (dir[StrLen(dir)-1]=='/')
    return MStrPrint("%s%s",dir,name);
  return MStrPrint("%s/%s",dir,name);
}

Bool UfmDot(U8 *s)
{
  return !StrCmp(s,".") || !StrCmp(s,"..");
}

Bool UfmLeaf(U8 *s)
{
  // Del accepts a mask. Never pass it wildcards or a list of names.
  return s && *s && !UfmDot(s) && !StrFirstOcc(s,"*?!;:/\\") &&
    *s!='~' && s[StrLen(s)-1]!=' ' && *s!=' ' && FileNameChk(s);
}

Bool UfmInside(U8 *dir,U8 *path)
{
  I64 n=StrLen(dir);
  return !StrNICmp(dir,path,n) && (!path[n] || path[n]=='/' || dir[n-1]=='/');
}

I64 UfmUSB(U8 letter)
{
  CBlkDev *bd=Let2BlkDev(letter,FALSE);
  if (bd && bd->base0==UFM_USB_PORT)
    return bd->base1;
  return 0;
}

U8 *UfmKind(U8 letter)
{
  CDrv *dv=Let2Drv(letter,FALSE);
  if (!dv) return "Offline";
  if (UfmUSB(letter)) return "USB";
  if (dv->bd->type==BDT_RAM) return "RAM";
  if (dv->bd->type==BDT_ISO_FILE_READ) return "Image";
  if (dv->bd->type==BDT_ATAPI) return "DVD";
  if (dv->fs_type==FSt_FAT32) return "FAT32";
  if (dv->fs_type==FSt_REDSEA) return "RedSea";
  if (dv->fs_type==FSt_ISO9660) return "ISO";
  return "Disk";
}

Bool UfmOnline(UFilePane *p)
{
  return p->path && Let2Drv(*p->path,FALSE) && p->usb==UfmUSB(*p->path)
    && IsDir(p->path);
}

CDirEntry *UfmList(U8 *dir,Bool deep=FALSE)
{
  U8 *pattern=UfmJoin(dir,"*");
  CDirEntry *list;
  if (deep)
    list=FilesFind(pattern,FUF_RECURSE|FUF_JUST_FILES);
  else
    list=FilesFind(pattern);
  Free(pattern);
  return list;
}

U0 UfmDrop(UFilePane *p)
{
  Free(p->rows);
  DirTreeDel(p->list);
  p->rows=NULL;
  p->list=NULL;
  p->count=p->marked=0;
}

U0 UfmFree(UFilePane *p)
{
  UfmDrop(p);
  Free(p->path);
  Free(p->back);
  Free(p->mask);
}

Bool UfmBefore(CDirEntry *a,CDirEntry *b,I64 sort)
{
  if ((a->attr^b->attr)&RS_ATTR_DIR)
    return (a->attr&RS_ATTR_DIR)!=0;
  if (sort==1 && a->size!=b->size) return a->size>b->size;
  if (sort==2 && a->datetime!=b->datetime) return a->datetime>b->datetime;
  return StrICmp(a->name,b->name)<0;
}

U0 UfmSort(UFilePane *p)
{
  I64 i,j,step;
  CDirEntry *e;
  for (step=p->count/2;step;step/=2)
    for (i=step;i<p->count;i++) {
      e=p->rows[i];
      for (j=i;j>=step && UfmBefore(e,p->rows[j-step],p->sort);j-=step)
        p->rows[j]=p->rows[j-step];
      p->rows[j]=e;
    }
}

U0 UfmLoad(UFilePane *p)
{
  I64 n=0;
  CDirEntry *e;
  UfmDrop(p);
  if (!UfmOnline(p)) return;
  p->list=UfmList(p->path,p->deep);
  for (e=p->list;e;e=e->next) n++;
  if (n) {
    p->rows=CAlloc(n*sizeof(CDirEntry *));
    if (!p->rows) return;
    for (e=p->list;e;e=e->next)
      if (!UfmDot(e->name) && (p->hidden || !(e->attr&RS_ATTR_HIDDEN)) &&
          ((e->attr&RS_ATTR_DIR) || FilesFindMatch(e->name,p->mask,0))) {
        e->user_data=0;
        p->rows[p->count++]=e;
      }
    UfmSort(p);
  }
  if (p->pos>=p->count) p->pos=p->count-1;
  if (p->pos<0) p->pos=0;
}

Bool UfmGo(UFilePane *p,U8 *target)
{
  U8 *path;
  if (!target || !*target) return FALSE;
  path=DirNameAbs(target);
  if (!path) return FALSE;
  *path=ToUpper(*path);
  if (!Let2Drv(*path,FALSE) || !IsDir(path)) {
    Free(path);
    return FALSE;
  }
  Free(p->back);
  p->back=p->path;
  p->path=path;
  p->usb=UfmUSB(*path);
  p->pos=0;
  p->deep=FALSE;
  Free(p->mask);
  p->mask=StrNew("*");
  UfmLoad(p);
  return TRUE;
}

CDirEntry *UfmCurrent(UFilePane *p)
{
  if (p->pos>=0 && p->pos<p->count) return p->rows[p->pos];
  return NULL;
}

U0 UfmMark(UFilePane *p,CDirEntry *e,Bool mark)
{
  if (e && e->user_data!=mark) {
    if (mark) p->marked++;
    else p->marked--;
    e->user_data=mark;
  }
}

// Compare stored bytes in bounded chunks, including the last partial block.
Bool UfmEqual(U8 *src,U8 *dst)
{
  CFile *a=FOpen(src,"r"),*b=FOpen(dst,"r");
  I64 left,n,blocks;
  U8 *buf=MAlloc(65536);
  Bool ok=FALSE;
  if (a && b && buf && FSize(a)==FSize(b)) {
    left=FSize(a);
    while (left>0) {
      n=left;
      if (n>32768) n=32768;
      blocks=(n+511)/512;
      if (!FBlkRead(a,buf,,blocks) || !FBlkRead(b,buf+32768,,blocks) ||
          MemCmp(buf,buf+32768,n)) break;
      left-=n;
    }
    ok=!left;
  }
  if (a) FClose(a);
  if (b) FClose(b);
  Free(buf);
  return ok;
}

Bool UfmFresh(CDirEntry *e)
{
  CDirEntry now;
  Bool ok;
  if (!FileFind(e->full_name,&now)) return FALSE;
  ok=now.clus==e->clus && now.attr==e->attr && now.size==e->size &&
     now.datetime==e->datetime && !StrCmp(now.name,e->name);
  Free(now.full_name);
  return ok;
}

// Copy and verify the whole subtree before beginning a separate removal pass.
// In a move each file is checked again immediately before unlinking.
Bool UfmTree(CDirEntry *e,U8 *dst,I64 op,I64 depth=0)
{
  U8 *src=e->full_name,*child;
  CDirEntry *list,*k;
  Bool dir=(e->attr&RS_ATTR_DIR)!=0,ok=TRUE;
  if (depth>64 || !UfmLeaf(e->name) || !UfmFresh(e)) return FALSE;
  if (op!=UFM_REMOVE && !dst) return FALSE;
  if (op==UFM_REMOVE || op==UFM_MOVE) {
    if (!DrvIsWritable(*src,FALSE) || e->attr&RS_ATTR_READ_ONLY ||
        *e->name=='.') return FALSE;
  }
  if (op==UFM_COPY) {
    if (!DrvIsWritable(*dst,FALSE) || FileFind(dst) ||
        UfmInside(src,dst)) return FALSE;
    if (dir) {
      if (!DirMk(dst)) return FALSE;
    } else if (!CopySingle(src,dst) && e->size) return FALSE;
  }
  if (op!=UFM_REMOVE) {
    if (dir) {
      if (!IsDir(dst)) return FALSE;
    } else if (!FileFind(dst,,FUF_JUST_FILES) || !UfmEqual(src,dst))
      return FALSE;
  }
  if (dir) {
    list=UfmList(src);
    // A writable subdirectory must have its dot records. A failed
    // directory read must never turn into permission to delete it.
    if (!list && (op!=UFM_COPY || DrvIsWritable(*src,FALSE))) return FALSE;
    for (k=list;k && ok;k=k->next)
      if (!UfmDot(k->name)) {
        child=NULL;
        if (dst) child=UfmJoin(dst,k->name);
        ok=UfmTree(k,child,op,depth+1);
        Free(child);
      }
    DirTreeDel(list);
    if (!ok) return FALSE;
  }
  if (op==UFM_MOVE || op==UFM_REMOVE) {
    if (dir) {
      list=UfmList(src);
      if (!list) return FALSE;
      for (k=list;k;k=k->next)
        if (!UfmDot(k->name)) ok=FALSE;
      DirTreeDel(list);
      if (!ok) return FALSE;
    }
    if (!dir && !UfmFresh(e)) return FALSE;
    if (!Del(src,FALSE,dir,FALSE) && !dir) return FALSE;
    return Let2Drv(*src,FALSE) && !FileFind(src);
  }
  return TRUE;
}

Bool UfmTransfer(CDirEntry *e,U8 *dst,Bool move)
{
  if (!dst || !*dst) return FALSE;
  if (move && (!DrvIsWritable(*e->full_name,FALSE) ||
      (e->attr&RS_ATTR_READ_ONLY))) return FALSE;
  if (!UfmTree(e,dst,UFM_COPY)) return FALSE;
  if (!move) return TRUE;
  return UfmTree(e,dst,UFM_MOVE);
}


// Numeric DolDoc actions keep file names out of executable expressions.
U0 UfmButton(CDoc *d,U8 *label,I64 id,I64 right=0)
{
  if (!right) right=id;
  DocPrint(d,"$$MU-UL,\"%$$Q\",LE=%d,RE=%d$$",label,id,right);
}

U0 UfmText(CDoc *d,U8 *s)
{
  DocPrint(d,"$$TX,\"%$$Q\"$$",s);
}

U8 *UfmClip(U8 *s,I64 width)
{
  U8 *t;
  I64 n=StrLen(s);
  if (n>width)
    return MStrPrint("...%s",s+n-width+3);
  t=MAlloc(width+1);
  MemSet(t,' ',width);
  MemCpy(t,s,n);
  t[width]=0;
  return t;
}

U0 UfmSize(U8 *text,I64 n)
{
  if (n<10000000) StrPrint(text,"%8d",n);
  else if (n<1024*1024*1024) StrPrint(text,"%6d M",n/1048576);
  else StrPrint(text,"%6d G",n/1073741824);
}

// The frame and its hit rectangles are built together. All coordinates
// are local to the maximized 78 by 57 character window.
class UfmDesk
{
  I64 hits[640],count,hot,drag,menu,choice,options,menu_x;
  Bool dark;
  I64 paper,ink,edge,surface,muted;
};

U0 UfmHit(UfmDesk *ui,I64 id,I64 x,I64 y,I64 w,I64 h)
{
  I64 n=ui->count*5;
  if (n>=640) return;
  ui->hits[n]=id;
  ui->hits[n+1]=x;
  ui->hits[n+2]=y;
  ui->hits[n+3]=x+w;
  ui->hits[n+4]=y+h;
  ui->count++;
}

I64 UfmAt(UfmDesk *ui,I64 x,I64 y)
{
  I64 n;
  for (n=ui->count*5-5;n>=0;n-=5)
    if (x>=ui->hits[n+1] && y>=ui->hits[n+2] &&
        x<ui->hits[n+3] && y<ui->hits[n+4]) return ui->hits[n];
  return 0;
}

U0 UfmBox(CDC *dc,I64 x,I64 y,I64 w,I64 h,I64 color)
{
  dc->color=color;
  GrRect(dc,x,y,w,h);
}

U0 UfmEdge(CDC *dc,I64 x,I64 y,I64 w,I64 h,I64 color)
{
  UfmBox(dc,x,y,w,1,color);
  UfmBox(dc,x,y+h-1,w,1,color);
  UfmBox(dc,x,y,1,h,color);
  UfmBox(dc,x+w-1,y,1,h,color);
}

U0 UfmLabel(CDC *dc,I64 x,I64 y,U8 *s,I64 color)
{
  dc->color=color;
  GrPrint(dc,x,y,"%s",s);
}

U0 UfmFolder(CDC *dc,I64 x,I64 y,I64 scale)
{
  UfmBox(dc,x,y,7*scale,4*scale,BLACK);
  UfmBox(dc,x,y+2*scale,15*scale,10*scale,BLACK);
  UfmBox(dc,x+scale,y+scale,5*scale,3*scale,YELLOW);
  UfmBox(dc,x+scale,y+3*scale,13*scale,8*scale,BROWN);
  UfmBox(dc,x+2*scale,y+4*scale,11*scale,3*scale,WHITE);
  UfmBox(dc,x+scale,y+5*scale,13*scale,5*scale,YELLOW);
}

U0 UfmSheet(CDC *dc,I64 x,I64 y,I64 color)
{
  UfmBox(dc,x,y,11,14,BLACK);
  UfmBox(dc,x+1,y+1,9,12,WHITE);
  UfmBox(dc,x+7,y+1,3,3,LTGRAY);
  UfmBox(dc,x+2,y+3,4,1,color);
  UfmBox(dc,x+2,y+6,7,2,color);
  UfmBox(dc,x+2,y+10,6,1,color);
}

U0 UfmGlyph(CDC *dc,I64 x,I64 y,I64 id,I64 ink)
{
  I64 n;
  switch (id) {
    case 1:
      UfmBox(dc,x+2,y+6,12,10,BLACK);
      UfmBox(dc,x+3,y+7,10,8,WHITE);
      UfmBox(dc,x+6,y+10,4,6,BLUE);
      for (n=0;n<8;n++)
        UfmBox(dc,x+7-n,y+n,n*2+2,1,RED);
      break;
    case 2:
    case 3:
    case 19:
      for (n=0;n<7;n++) {
        if (id==2) UfmBox(dc,x+7-n,y+1+n,n*2+2,1,ink);
        if (id==3) UfmBox(dc,x+1+n,y+7-n,1,n*2+2,ink);
        if (id==19) UfmBox(dc,x+14-n,y+7-n,1,n*2+2,ink);
      }
      if (id==2) UfmBox(dc,x+6,y+7,4,8,ink);
      if (id==3) UfmBox(dc,x+7,y+6,8,4,ink);
      if (id==19) UfmBox(dc,x+1,y+6,8,4,ink);
      break;
    case 5:
      for (n=0;n<2;n++) {
        UfmBox(dc,x,y+8*n,16,7,BLACK);
        UfmBox(dc,x+1,y+8*n+1,14,5,LTGRAY);
        UfmBox(dc,x+2,y+8*n+2,7,2,DKGRAY);
        UfmBox(dc,x+12,y+8*n+2,2,2,GREEN);
      }
      break;
    case 6:
      UfmBox(dc,x,y+4,8,8,WHITE);
      UfmBox(dc,x+1,y+5,2,2,DKGRAY);
      UfmBox(dc,x+1,y+9,2,2,DKGRAY);
      UfmBox(dc,x+5,y+2,12,12,CYAN);
      UfmBox(dc,x+5,y+2,12,2,LTCYAN);
      UfmBox(dc,x+13,y+7,2,3,LTGREEN);
      break;
    case 7:
      dc->color=ink;
      GrCircle(dc,x+8,y+8,6);
      GrCircle(dc,x+8,y+8,5);
      UfmBox(dc,x+2,y+1,2,6,ink);
      UfmBox(dc,x+2,y+5,6,2,ink);
      break;
    case 15:
      UfmSheet(dc,x+2,y+1,BLUE);
      break;
    case 16:
      UfmFolder(dc,x,y+1,1);
      UfmBox(dc,x+9,y+7,8,9,GREEN);
      UfmBox(dc,x+10,y+10,6,2,WHITE);
      UfmBox(dc,x+12,y+8,2,6,WHITE);
      break;
    case 17:
      for (n=0;n<11;n++) {
        UfmBox(dc,x+1+n,y+11-n,4,4,BLACK);
        UfmBox(dc,x+2+n,y+11-n,2,3,YELLOW);
      }
      UfmBox(dc,x+12,y,4,4,LTRED);
      UfmBox(dc,x,y+14,2,2,ink);
      break;
    case 18:
      UfmSheet(dc,x,y,BLUE);
      UfmSheet(dc,x+5,y+2,CYAN);
      break;
    case 20:
      UfmBox(dc,x+3,y+4,10,12,RED);
      UfmBox(dc,x+1,y+2,14,2,RED);
      UfmBox(dc,x+5,y,6,2,RED);
      UfmBox(dc,x+6,y+6,1,8,WHITE);
      UfmBox(dc,x+9,y+6,1,8,WHITE);
      break;
    case 22:
      dc->color=ink;
      GrCircle(dc,x+6,y+6,5);
      GrCircle(dc,x+6,y+6,6);
      for (n=0;n<6;n++) UfmBox(dc,x+9+n,y+9+n,3,3,ink);
      break;
  }
}

U0 UfmTop(CDC *dc,UfmDesk *ui)
{
  I64 i,x,w,usb=0,id,color;
  U8 *s="File\0Select\0View\0Drives\0Help\0",tag[24];
  U8 *tools="03Back\0" "02Up\0" "01Home\0" "15New\0" "16MkDir\0"
    "18Copy\0" "19Move\0" "17Rename\0" "20Delete\0" "22Find\0" "05Drives\0" "07Reload\0";
  UfmBox(dc,0,0,624,36,BLACK);
  UfmFolder(dc,9,6,2);
  UfmLabel(dc,48,10,"FILES",WHITE);
  UfmLabel(dc,48,20,"UOS",LTCYAN);
  UfmBox(dc,100,8,1,20,DKGRAY);
  x=109;
  for (i=0;i<5;i++) {
    id=70+i;
    w=StrLen(s)*8+18;
    if (ui->hot==id || ui->menu==id) UfmBox(dc,x,6,w,24,BLUE);
    UfmLabel(dc,x+9,14,s,WHITE);
    UfmHit(ui,id,x,2,w,32);
    if (ui->menu==id) ui->menu_x=x;
    s+=StrLen(s)+1;
    x+=w;
  }
  for (i='A';i<='Z';i++) if (UfmUSB(i)) usb=i;
  UfmGlyph(dc,421,10,6,WHITE);
  if (usb) {
    StrPrint(tag,"USB %c",usb);
    UfmLabel(dc,445,14,tag,LTGREEN);
    UfmHit(ui,40+usb-'A',414,2,80,32);
  } else {
    UfmLabel(dc,445,14,"Scan",LTGRAY);
    UfmHit(ui,6,414,2,80,32);
  }
  UfmEdge(dc,500,7,72,22,DKGRAY);
  if (ui->dark) UfmLabel(dc,512,14,"Light",YELLOW);
  else UfmLabel(dc,516,14,"Dark",LTCYAN);
  UfmHit(ui,35,500,3,72,30);
  UfmBox(dc,586,7,29,22,RED);
  UfmLabel(dc,597,14,"X",WHITE);
  UfmHit(ui,9,586,5,29,26);
  UfmBox(dc,0,36,624,45,ui->paper);
  UfmBox(dc,0,80,624,1,ui->edge);
  for (i=0;i<12;i++) {
    x=i*52;
    id=(tools[0]-'0')*10+tools[1]-'0';
    tools+=2;
    color=ui->ink;
    if (ui->hot==id) {
      UfmBox(dc,x+1,37,50,42,LTCYAN);
      color=BLACK;
    }
    if (i==3 || i==5 || i==9) UfmBox(dc,x,42,1,32,ui->edge);
    UfmGlyph(dc,x+18,42,id,color);
    if (id==20 && !ui->dark) color=RED;
    UfmLabel(dc,x+26-StrLen(tools)*4,64,tools,color);
    UfmHit(ui,id,x,36,52,44);
    tools+=StrLen(tools)+1;
  }
}

U0 UfmItemIcon(CDC *dc,CDirEntry *e,I64 x,I64 y)
{
  I64 color=DKGRAY;
  if (e->attr&RS_ATTR_DIR) UfmFolder(dc,x,y+1,1);
  else {
    if (FilesFindMatch(e->name,"*.HC;*.HC.Z;*.UCPP;*.UHPP;*.HH;*.asm",0)) color=GREEN;
    else if (FilesFindMatch(e->name,"*.DD;*.DD.Z",0)) color=PURPLE;
    else if (FilesFindMatch(e->name,"*.GR;*.GR.Z;*.BMP",0)) color=CYAN;
    else if (IsDotZ(e->name)) color=BROWN;
    UfmSheet(dc,x+2,y,color);
  }
}

U0 UfmPanel(CDC *dc,UfmDesk *ui,UFilePane *p,I64 side,Bool active)
{
  I64 x=6+309*side,y,i,j,row,id,fg,accent=DKGRAY;
  I64 first=p->pos/UFM_ROWS*UFM_ROWS,pages=(p->count+UFM_ROWS-1)/UFM_ROWS;
  U8 *s,*t,buf[80];
  CDirEntry *e;
  if (active) accent=BLUE;
  UfmBox(dc,x+2,89,303,278,BLACK);
  UfmBox(dc,x,87,303,278,ui->paper);
  UfmEdge(dc,x,87,303,278,accent);
  UfmBox(dc,x,87,303,26,accent);
  UfmHit(ui,100+side,x,87,303,278);
  UfmHit(ui,130+side,x,87,55,26);
  UfmHit(ui,140+side,x+272,87,31,26);
  if (p->usb) UfmGlyph(dc,x+6,92,6,WHITE);
  else UfmGlyph(dc,x+6,92,5,WHITE);
  dc->color=YELLOW;
  GrPrint(dc,x+28,96,"%c:",*p->path);
  UfmBox(dc,x+50,92,1,16,LTGRAY);
  s=UfmClip(p->path+2,25);
  UfmLabel(dc,x+58,96,s,WHITE);
  Free(s);
  UfmBox(dc,x+270,92,1,16,LTGRAY);
  for (i=0;i<5;i++) UfmBox(dc,x+285-i,96+i,2*i+1,1,WHITE);
  UfmBox(dc,x+284,100,3,5,WHITE);
  UfmBox(dc,x+1,113,301,19,ui->surface);
  UfmEdge(dc,x+7,118,9,9,ui->ink);
  if (p->marked) UfmBox(dc,x+9,120,5,5,ui->ink);
  UfmHit(ui,150+side,x,113,25,19);
  UfmLabel(dc,x+42,119,"Name",ui->ink);
  UfmLabel(dc,x+252,119,"Size",ui->ink);
  UfmHit(ui,160+side,x+25,113,193,19);
  UfmHit(ui,170+side,x+218,113,85,19);
  if (!p->sort) UfmLabel(dc,x+81,119,"^",ui->ink);
  if (p->sort==1) UfmLabel(dc,x+287,119,"v",ui->ink);
  if (p->sort==2) UfmLabel(dc,x+120,119,"Newest",ui->ink);
  if (!p->count) {
    UfmFolder(dc,x+136,206,2);
    if (!UfmOnline(p)) UfmLabel(dc,x+88,243,"Drive unavailable",ui->ink);
    else UfmLabel(dc,x+100,243,"No items here",ui->ink);
  }
  for (row=0;row<UFM_ROWS && first+row<p->count;row++) {
    i=first+row;
    e=p->rows[i];
    y=133+16*row;
    id=1000+100*side+row;
    fg=ui->ink;
    if (e->attr&RS_ATTR_HIDDEN) fg=ui->muted;
    if (i==p->pos) {
      if (active) {
        UfmBox(dc,x+1,y,301,16,BLUE);
        fg=WHITE;
      } else UfmEdge(dc,x+2,y,299,16,ui->edge);
    }
    if ((ui->hot==id || ui->hot==id+400) && i!=p->pos)
      UfmEdge(dc,x+2,y,299,16,CYAN);
    if (e->user_data) {
      UfmBox(dc,x+5,y+2,13,12,YELLOW);
      UfmLabel(dc,x+8,y+4,"x",BLACK);
    } else UfmEdge(dc,x+7,y+4,9,9,ui->edge);
    UfmItemIcon(dc,e,x+22,y+1);
    s=UfmClip(e->name,23);
    UfmLabel(dc,x+42,y+4,s,fg);
    Free(s);
    if (e->attr&RS_ATTR_DIR) UfmLabel(dc,x+284,y+4,">",fg);
    else {
      UfmSize(buf,e->size);
      UfmLabel(dc,x+232,y+4,buf,fg);
    }
    UfmHit(ui,id,x+20,y,282,16);
    UfmHit(ui,id+400,x+1,y,19,16);
  }
  UfmBox(dc,x+1,342,301,22,ui->surface);
  if (p->marked) StrPrint(buf,"%d marked",p->marked);
  else if (p->count==1) StrCpy(buf,"1 item");
  else StrPrint(buf,"%d items",p->count);
  UfmLabel(dc,x+8,349,buf,ui->ink);
  if (StrCmp(p->mask,"*") || p->deep) {
    t=UfmClip(p->mask,9);
    UfmLabel(dc,x+108,349,t,ui->ink);
    Free(t);
    UfmHit(ui,180+side,x+105,342,79,22);
  } else if (!DrvIsWritable(*p->path,FALSE))
    UfmLabel(dc,x+110,349,"Read only",ui->ink);
  UfmLabel(dc,x+192,349,"<",ui->ink);
  UfmLabel(dc,x+286,349,">",ui->ink);
  j=0;
  if (pages) j=first/UFM_ROWS+1;
  StrPrint(buf,"%d/%d",j,pages);
  UfmLabel(dc,x+242-StrLen(buf)*4,349,buf,ui->ink);
  UfmHit(ui,110+side,x+184,342,24,22);
  UfmHit(ui,120+side,x+277,342,25,22);
}

U8 *UfmOptions(I64 menu)
{
  switch (menu) {
    case 70: return "10Open / edit\0" "11Plain source\0" "12Hex preview\0"
      "13Properties\0" "14Run HolyC\0" "15New file\0" "16New folder\0"
      "17Rename\0" "34Duplicate\0" "29Zip / Unzip\0" "09Exit\0";
    case 71: return "26Mark all\0" "27Clear marks\0" "36Invert marks\0"
      "18Copy to other pane\0" "19Move to other pane\0" "28Compare files\0" "20Delete\0";
    case 72: return "21Filter files\0" "22Search folders\0" "32Find text\0"
      "33Locate result\0" "23Reset search\0" "24Cycle sort\0" "25Hidden files\0"
      "04Go to path\0" "38Browse tree\0" "35Switch theme\0";
    case 73: return "05Choose volume\0" "06Rescan USB\0" "30Mount ISO\0"
      "31Eject volume\0" "07Refresh panes\0";
    case 74: return "08Keyboard and mouse\0" "37About Files\0";
  }
  return "";
}

U0 UfmPopup(CDC *dc,UfmDesk *ui)
{
  U8 *s=UfmOptions(ui->menu),*q=s;
  I64 x=ui->menu_x,y=35,i,id,color;
  ui->count=ui->options=0;
  while (*q) {
    ui->options++;
    q+=StrLen(q)+1;
  }
  UfmBox(dc,x+3,y+3,188,ui->options*20+6,BLACK);
  UfmBox(dc,x,y,188,ui->options*20+6,ui->paper);
  UfmEdge(dc,x,y,188,ui->options*20+6,ui->ink);
  for (i=0;i<ui->options;i++) {
    id=(s[0]-'0')*10+s[1]-'0';
    s+=2;
    color=ui->ink;
    if (ui->choice==i) {
      UfmBox(dc,x+3,y+3,182,20,BLUE);
      color=WHITE;
    }
    UfmLabel(dc,x+12,y+9,s,color);
    UfmHit(ui,id,x+3,y+3,182,20);
    y+=20;
    s+=StrLen(s)+1;
  }
}

U0 UfmBottom(CDC *dc,UfmDesk *ui,UFilePane *p,U8 *status)
{
  CDirEntry *e=UfmCurrent(p);
  U8 *s,*keys="08Help\0" "17Name\0" "12Hex\0" "10Edit\0" "18Copy\0"
    "19Move\0" "16Dir+\0" "20Del\0" "70Menu\0" "09Quit\0";
  I64 i,x,id;
  UfmBox(dc,6,373,612,35,ui->paper);
  if (e) {
    UfmItemIcon(dc,e,15,382);
    s=UfmClip(e->full_name,67);
    UfmLabel(dc,40,379,s,ui->ink);
    Free(s);
    dc->color=ui->muted;
    GrPrint(dc,40,393,"%D %T    %d bytes",e->datetime,e->datetime,e->size);
    UfmLabel(dc,528,393,"Properties",ui->ink);
    UfmHit(ui,13,6,373,612,35);
  }
  UfmBox(dc,0,412,624,18,BLACK);
  if (ui->drag) s=StrNew("Drop on the other pane to review a copy. Esc cancels.");
  else if (!StrCmp(status,"Ready.")) s=StrNew("Tab  Switch pane     Space  Mark     Enter  Open     Backspace  Up");
  else s=UfmClip(status,75);
  UfmLabel(dc,10,417,s,LTCYAN);
  Free(s);
  for (i=0;i<10;i++) {
    x=i*62+2;
    id=(keys[0]-'0')*10+keys[1]-'0';
    keys+=2;
    UfmBox(dc,x,432,60,22,BLUE);
    if (ui->hot==id) UfmBox(dc,x,432,60,22,CYAN);
    dc->color=YELLOW;
    GrPrint(dc,x+2,439,"F%d",i+1);
    if (i==9) UfmLabel(dc,x+30,439,keys,WHITE);
    else UfmLabel(dc,x+25,439,keys,WHITE);
    UfmHit(ui,id,x,432,60,22);
    keys+=StrLen(keys)+1;
  }
}

CDoc *UfmPage(UFilePane *l,UFilePane *r,UFilePane *p,U8 *status,UfmDesk *ui=NULL)
{
  Bool own=!ui;
  CDoc *d=DocNew("Files");
  CDC *dc=DCNew(624,456);
  U8 *sprite;
  if (own) ui=CAlloc(sizeof(UfmDesk));
  if (!ui || !dc || !d) {
    if (own) Free(ui);
    if (dc) DCDel(dc);
    if (d) DocDel(d);
    return NULL;
  }
  ui->count=0;
  ui->edge=DKGRAY;
  ui->muted=DKGRAY;
  ui->ink=BLACK;
  ui->paper=WHITE;
  ui->surface=LTGRAY;
  if (ui->dark) {
    ui->paper=BLACK;
    ui->ink=WHITE;
    ui->surface=DKGRAY;
    ui->edge=LTGRAY;
    ui->muted=LTCYAN;
  }
  DCFill(dc,ui->surface);
  UfmTop(dc,ui);
  UfmPanel(dc,ui,l,0,p==l);
  UfmPanel(dc,ui,r,1,p==r);
  UfmBottom(dc,ui,p,status);
  if (ui->menu) UfmPopup(dc,ui);
  d->flags|=DOCF_NO_CURSOR;
  sprite=DC2Sprite(dc);
  DCDel(dc);
  if (!sprite || !DocSprite(d,sprite)) {
    DocDel(d);
    d=NULL;
  }
  Free(sprite);
  if (own) Free(ui);
  return d;
}

CDoc *UfmDialog(U8 *title,I64 color=BLUE)
{
  CDoc *d=DocNew("Files");
  DocPrint(d,"$$BG,%d$$$$FG,15$$  FILES   /   %-34s$$BG$$$$FG$$\n\n",color,title);
  return d;
}

I64 UfmAnswer(CDoc *d,U8 *verb,I64 color=BLUE)
{
  I64 id;
  DocPrint(d,"\n\n  $$BG,7$$$$FG,0$$");
  UfmButton(d,"  Cancel  ",2);
  DocPrint(d,"$$BG$$       $$BG,%d$$$$FG,15$$",color);
  UfmButton(d,verb,1);
  DocPrint(d,"$$BG$$$$FG$$\n\n");
  id=PopUpMenu(d);
  DocDel(d);
  return id;
}

Bool UfmConfirm(U8 *verb,U8 *src,U8 *dst=NULL)
{
  CDoc *d=UfmDialog("Confirm action");
  DocPrint(d,"  %s?\n\n  $$FG,1$$",verb);
  UfmText(d,src);
  if (dst) {
    DocPrint(d,"\n  $$FG$$To   $$FG,1$$");
    UfmText(d,dst);
  }
  return UfmAnswer(d,"  Proceed  ")==1;
}

U0 UfmHelp()
{
  CDoc *d=UfmDialog("Quick guide");
  DocPrint(d,"$$FG,1$$Navigation$$FG$$\n"
    "Click a row to select. Double-click or right-click to open.\n"
    "Tab swaps panes. Arrows move. Space marks. Enter opens. F9 opens menus.\n"
    "Page Up/Down scroll. Backspace goes up. Drag across panes to copy.\n"
    "View > Go to accepts absolute paths, ~ and relative paths.\n\n"
    "$$FG,1$$Working with files$$FG$$\n"
    "Copy and Move send marked entries to the opposite folder.\n"
    "With no marks they act on the current row. Mark all covers every page.\n"
    "Changing folders or refreshing clears marks. No overwrites.\n"
    "Delete permanently removes the listed items and their contents.\n"
    "Open uses Ed. Plain opens source. Hex reads the first 256 bytes.\n"
    "Only run trusted HolyC files. Zip/Unzip keeps the original.\n"
    "Compare checks the two highlighted files, regardless of marks.\n\n"
    "$$FG,1$$Finding files$$FG$$\n"
    "Filter matches local files. Search includes subfolders.\n"
    "Find text searches text files. Locate opens the parent folder.\n"
    "Duplicate makes a copy under a new name in the same directory.\n"
    "Use masks such as *.HC;*.HC.Z or *Notes*. Reset clears the mask.\n"
    "Search results show the full path below. Reset before transfers.\n\n"
    "$$FG,1$$Storage$$FG$$\n"
    "Drives opens a volume. Mount opens an ISO image. Rescan USB calls\n"
    "MountIDEAuto. EFI USB needs Intel UHCI and one MBR FAT32 partition.\n"
    "Close other users of a USB drive before Eject. Wait for success.\n\n");
  UfmButton(d," Back to files ",1);
  PopUpMenu(d);
  DocDel(d);
}

U0 UfmInfo(UFilePane *p)
{
  CDirEntry *e=UfmCurrent(p);
  CDrv *dv=Let2Drv(*p->path,FALSE);
  CDoc *d=UfmDialog("Properties");
  if (e) {
    UfmText(d,e->full_name);
    DocPrint(d,"\n\nStored bytes  %d\nModified      %D %T\n"
      "Cluster       %d\nAttributes    0x%X  ",e->size,e->datetime,
      e->datetime,e->clus,e->attr);
    if (e->attr&RS_ATTR_DIR) DocPrint(d,"Directory ");
    if (e->attr&RS_ATTR_READ_ONLY) DocPrint(d,"Read only ");
    if (e->attr&RS_ATTR_HIDDEN) DocPrint(d,"Hidden ");
    if (e->attr&RS_ATTR_COMPRESSED) DocPrint(d,"Compressed ");
    if (e->attr&RS_ATTR_CONTIGUOUS) DocPrint(d,"Contiguous ");
  }
  DocPrint(d,"\n\n$$FG,1$$Volume %c  %s$$FG$$\n",*p->path,UfmKind(*p->path));
  if (dv) {
    DocPrint(d,"Capacity      %d bytes\n",dv->size*512);
    if (DrvIsWritable(*p->path,FALSE))
      DocPrint(d,"Free          %d bytes\n",DrvUnused(*p->path));
    else DocPrint(d,"Read only\n");
  }
  DocPrint(d,"\n");
  UfmButton(d," Close ",1);
  PopUpMenu(d);
  DocDel(d);
}

U0 UfmHex(CDirEntry *e)
{
  CFile *f=FOpen(e->full_name,"r");
  U8 buf[512],ascii[17];
  I64 i,j,n;
  CDoc *d=UfmDialog("Hex preview");
  UfmText(d,e->full_name);
  DocPrint(d,"\n\n");
  if (!f || !FSize(f) || !FBlkRead(f,buf))
    DocPrint(d,"Empty or unreadable file.\n");
  else {
    n=FSize(f);
    if (n>256) n=256;
    for (i=0;i<n;i+=16) {
      DocPrint(d,"$$FG,1$$%04X  $$FG$$",i);
      MemSet(ascii,0,17);
      for (j=0;j<16;j++)
        if (i+j<n) {
          DocPrint(d,"%02X ",buf[i+j]);
          ascii[j]=buf[i+j];
          if (ascii[j]<32 || ascii[j]>126) ascii[j]='.';
        } else DocPrint(d,"   ");
      UfmText(d,ascii);
      DocPrint(d,"\n");
    }
  }
  if (f) FClose(f);
  DocPrint(d,"\n");
  UfmButton(d," Close ",1);
  PopUpMenu(d);
  DocDel(d);
}

Bool UfmDrive(UFilePane *p)
{
  CDoc *d=UfmDialog("Drives");
  I64 i;
  U8 s[48];
  DocPrint(d,"$$FG,1$$Open in the active pane$$FG$$\n\n");
  for (i='A';i<='Z';i++)
    if (Let2Drv(i,FALSE)) {
      StrPrint(s,"   %c:/    %-10s",i,UfmKind(i));
      UfmButton(d,s,i);
      if (DrvIsWritable(i,FALSE)) DocPrint(d,"    $$FG,2$$Read/write$$FG$$\n\n");
      else DocPrint(d,"    $$FG,8$$Read only$$FG$$\n\n");
    }
  DocPrint(d,"\n");
  UfmButton(d," Cancel ",1);
  i=PopUpMenu(d);
  DocDel(d);
  if (i<'A' || i>'Z') return FALSE;
  StrPrint(s,"%c:/",i);
  return UfmGo(p,s);
}

Bool UfmChosen(UFilePane *p,CDirEntry *e)
{
  if (p->marked) return e->user_data!=0;
  return e==UfmCurrent(p);
}

Bool UfmReview(UFilePane *p,UFilePane *other,I64 id)
{
  CDoc *d;
  I64 i,answer,n=p->marked,first=0,seen,color=BLUE;
  U8 *action="  Copy  ";
  CDirEntry *e;
  if (!n) n=1;
  if (id==19) action="  Move  ";
  if (id==20) {
    color=RED;
    action="  Delete permanently  ";
  }
  do {
    d=UfmDialog("Review selection",color);
    DocPrint(d,"  From   ");
    UfmText(d,p->path);
    if (id==20) DocPrint(d,"\n\n  $$FG,4$$This deletes folders and their contents.$$FG$$");
    else {
      DocPrint(d,"\n  To     ");
      UfmText(d,other->path);
    }
    DocPrint(d,"\n\n  $$FG,1$$%d selected$$FG$$",n);
    if (n>12) {
      DocPrint(d,"    Page %d/%d",first/12+1,(n+11)/12);
      if (first>0) DocPrint(d,"   $$MU,\"Prev\",LE=3$$");
      if (first+12<n) DocPrint(d,"   $$MU,\"Next\",LE=4$$");
    }
    DocPrint(d,"\n");
    seen=0;
    for (i=0;i<p->count && seen<first+12;i++) {
      e=p->rows[i];
      if (UfmChosen(p,e)) {
        if (seen>=first) {
          DocPrint(d,"\n    ");
          UfmText(d,e->name);
          if (e->attr&RS_ATTR_DIR) DocPrint(d,"/");
        }
        seen++;
      }
    }
    answer=UfmAnswer(d,action,color);
    if (answer==3) first-=12;
    if (answer==4) first+=12;
  } while (answer==3 || answer==4);
  return answer==1;
}

U8 *UfmBatch(UFilePane *p,UFilePane *other,I64 id)
{
  I64 i,done=0;
  CDirEntry *e;
  Bool ok=TRUE;
  U8 *dst,*msg;
  if (!UfmCurrent(p)) return StrNew("Choose an item first.");
  if (p->deep || (id!=20 && other->deep))
    return StrNew("Reset search before changing files.");
  if (id!=18 && !DrvIsWritable(*p->path,FALSE))
    return StrNew("Source is read only.");
  if (id!=20 && (!UfmOnline(other) || !DrvIsWritable(*other->path,FALSE)))
    return StrNew("Choose a writable destination in the opposite pane.");
  if (!UfmReview(p,other,id)) return StrNew("Cancelled.");
  for (i=0;i<p->count;i++) {
    e=p->rows[i];
    if (UfmChosen(p,e)) {
      if (!UfmOnline(p) || (id!=20 && !UfmOnline(other))) {
        ok=FALSE;
        break;
      }
      if (id==20) ok=UfmTree(e,NULL,UFM_REMOVE);
      else {
        dst=UfmJoin(other->path,e->name);
        ok=UfmTransfer(e,dst,id==19);
        Free(dst);
      }
      if (!ok) break;
      done++;
    }
  }
  if (ok && done==1) msg=StrNew("Completed one item.");
  else if (ok) msg=MStrPrint("Completed %d items.",done);
  else msg=MStrPrint("Stopped after %d. Check names, space and partial results for %s",done,e->name);
  UfmLoad(p);
  UfmLoad(other);
  return msg;
}

U8 *UfmCreate(UFilePane *p,I64 id)
{
  CDirEntry *e=UfmCurrent(p);
  U8 *s,*path,*msg;
  Bool ok=FALSE;
  if (p->deep) return StrNew("Reset search before changing files.");
  if (!DrvIsWritable(*p->path,FALSE)) return StrNew("Read-only drive.");
  if (id==17) {
    if (!e) return StrNew("Choose a row to rename.");
    s=UfmAsk("New name for the selected row\n",e->name);
  } else if (id==16) s=UfmAsk("New folder name\n");
  else s=UfmAsk("New file name including extension\n");
  if (!s) return StrNew("Cancelled.");
  if (!UfmLeaf(s)) {
    Free(s);
    return StrNew("Enter one valid name without folders or wildcards.");
  }
  path=UfmJoin(p->path,s);
  if (!UfmOnline(p) || FileFind(path)) msg=StrNew("Drive changed or name already exists.");
  else {
    if (id==17) {
      if (IsDotZ(e->name)!=IsDotZ(s) && !(e->attr&RS_ATTR_DIR))
        msg=StrNew("Use Zip/Unzip to change compression.");
      else if (!UfmConfirm("Rename",e->full_name,path)) msg=StrNew("Cancelled.");
      else {
        ok=UfmOnline(p) && UfmTransfer(e,path,TRUE);
        msg=StrNew("Rename stopped. Check both names.");
      }
    } else {
      if (id==16) ok=DirMk(path);
      else {
        FileWrite(path,"",0);
        ok=FileFind(path,,FUF_JUST_FILES);
      }
      msg=StrNew("Creation failed. Check free space and name length.");
    }
    if (ok) {
      Free(msg);
      msg=MStrPrint("Saved %s",path);
    }
  }
  Free(s);
  Free(path);
  return msg;
}



U8 *UfmFilter(UFilePane *p,I64 id)
{
  U8 *mask;
  if (id==23) mask=StrNew("*");
  else if (id==21) mask=UfmAsk("File mask in this folder, e.g. *.DD;*.DD.Z\n");
  else mask=UfmAsk("Search subfolders by mask, e.g. *Notes*\n");
  if (!mask) return StrNew("Cancelled.");
  if (StrFirstOcc(mask,"/:\\")) {
    Free(mask);
    return StrNew("Use file names only. Change folders with Go to.");
  }
  Free(p->mask);
  p->mask=mask;
  p->deep=id==22;
  p->pos=0;
  UfmLoad(p);
  return MStrPrint("%d entries for %s",p->count,p->mask);
}

U8 *UfmZip(CDirEntry *e)
{
  U8 *dst,*msg,*name;
  Bool ok;
  if (!DrvIsWritable(*e->full_name,FALSE)) return StrNew("Read-only drive.");
  name=ToggleZorNotZ(e->name);
  if (!UfmLeaf(name) || IsDotZ(name)==IsDotZ(e->name)) {
    Free(name);
    return StrNew("Choose a file with an extension. Check output name length.");
  }
  Free(name);
  dst=ToggleZorNotZ(e->full_name);
  if (!dst || FileFind(dst)) msg=StrNew("Destination already exists or is invalid.");
  else {
    ok=CopySingle(e->full_name,dst);
    if (ok && FileFind(dst)) msg=MStrPrint("Original kept. Created %s",dst);
    else msg=StrNew("Conversion failed. Inspect output before retrying.");
  }
  Free(dst);
  return msg;
}

U8 *UfmEject(UFilePane *p,UFilePane *other)
{
  I64 letter=*p->path;
  CBlkDev *bd=Let2BlkDev(letter,FALSE);
  if (!bd || (!p->usb && bd->type!=BDT_ISO_FILE_READ))
    return StrNew("Select a USB or mounted image drive first.");
  if (Let2Drv()==Let2Drv(letter,FALSE))
    return StrNew("Leave this drive in the launching terminal before ejecting.");
  if (!UfmConfirm("Unmount this volume after closing its files",p->path))
    return StrNew("Cancelled.");
  if (UfmUSB(letter)!=p->usb || Let2BlkDev(letter,FALSE)!=bd)
    return StrNew("Drive changed. Refresh the drive list.");
  Unmount(letter);
  if (Let2Drv(letter,FALSE)) return StrNew("Still mounted. Check for open files.");
  if (*other->path==letter) UfmGo(other,"::/");
  UfmGo(p,"::/");
  return MStrPrint("%c unmounted.",letter);
}

U8 *UfmFindText(UFilePane *p)
{
  CDoc *d,*old=Fs->put_doc;
  U8 *s=UfmAsk("Find text in this folder and subfolders\n"),*mask;
  I64 n=0;
  if (!s) return StrNew("Cancelled.");
  mask=UfmJoin(p->path,p->mask);
  d=DocNew("Text matches");
  DocPrint(d,"$$FG,1$$Matching lines   $$FG$$");
  UfmText(d,s);
  DocPrint(d,"\n\n");
  try {
    Fs->put_doc=d;
    n=Find(s,mask);
  } catch {
    Fs->catch_except=TRUE;
    n=-1;
  }
  Fs->put_doc=old;
  Free(s);
  Free(mask);
  if (n>0) DocEd(d);
  DocDel(d);
  if (n<0) return StrNew("Text search interrupted.");
  return MStrPrint("%d text matches.",n);
}

U8 *UfmDispatch(UFilePane *p,UFilePane *other,I64 id)
{
  U8 *s,*t,*msg,root[8];
  CDirEntry *e=UfmCurrent(p),*b=UfmCurrent(other);
  I64 i;
  Bool ok=FALSE;
  if (id>=40 && id<=65) {
    StrPrint(root,"%c:/",id-40+'A');
    if (UfmGo(p,root)) return StrNew("Volume opened.");
    return StrNew("Volume unavailable.");
  }
  if (id==38) {
    s=PopUpPickDir(p->path);
    if (!s) return StrNew("Cancelled.");
    ok=UfmGo(p,s);
    Free(s);
    if (ok) return StrNew("Folder opened.");
    return StrNew("Folder unavailable.");
  }
  if (id==36) {
    for (i=0;i<p->count;i++) UfmMark(p,p->rows[i],!p->rows[i]->user_data);
    return MStrPrint("%d marked.",p->marked);
  }
  if (id==37) {
    PopUpOk("$$FG,1$$FILES   /   UnholyOS$$FG$$\n\nHolyC and DolDoc   |   Two-pane file manager\n");
    return StrNew("Ready.");
  }
  if (id==8) {
    UfmHelp;
    return StrNew("Ready.");
  }
  if (id==31) return UfmEject(p,other);
  if (id==5) {
    if (UfmDrive(p)) return StrNew("Drive opened.");
    return StrNew("Cancelled or drive not available.");
  }
  if (id==6 || id==7) {
    if (id==6) MountIDEAuto;
    UfmLoad(p);
    UfmLoad(other);
    if (id==6) {
      for (i='A';i<='Z';i++)
        if (UfmUSB(i)) {
          StrPrint(root,"%c:/",i);
          if (UfmGo(p,root)) return MStrPrint("USB volume on %s. Eject before disconnecting.",root);
        }
      return StrNew("No readable USB volume. See Help for supported devices.");
    }
    return StrNew("Refreshed both folders.");
  }
  if (id<=4) {
    if (id==1) ok=UfmGo(p,"~");
    if (id==2) {
      s=UfmJoin(p->path,"..");
      ok=UfmGo(p,s);
      Free(s);
    }
    if (id==3) ok=UfmGo(p,p->back);
    if (id==4) {
      s=UfmAsk("Go to folder\n");
      if (!s) return StrNew("Cancelled.");
      if (*s=='~' || *s=='/' || s[1]==':') t=StrNew(s);
      else t=UfmJoin(p->path,s);
      ok=UfmGo(p,t);
      Free(s);
      Free(t);
    }
    if (ok) return StrNew("Folder opened.");
    return StrNew("No such folder or previous location.");
  }
  if (!UfmOnline(p)) return StrNew("Drive or folder changed. Choose Drives or Rescan USB.");
  if (id==32) return UfmFindText(p);
  if (id==33 && e) {
    s=UfmJoin(e->full_name,"..");
    t=StrNew(e->name);
    ok=UfmGo(p,s);
    Free(s);
    if (ok) {
      p->hidden=TRUE;
      UfmLoad(p);
      for (i=0;i<p->count;i++)
        if (!StrCmp(p->rows[i]->name,t)) p->pos=i;
    }
    Free(t);
    if (ok) return StrNew("Showing the containing folder, including hidden files.");
    return StrNew("Folder not available.");
  }
  if (id==34 && e) {
    if (p->deep || !DrvIsWritable(*p->path,FALSE))
      return StrNew("Choose a writable folder outside search.");
    s=UfmAsk("Name for the new copy\n");
    if (!s) return StrNew("Cancelled.");
    if (UfmLeaf(s) && (IsDotZ(s)==IsDotZ(e->name) || e->attr&RS_ATTR_DIR)) {
      t=UfmJoin(p->path,s);
      ok=UfmOnline(p) && UfmTransfer(e,t,FALSE);
      Free(t);
    }
    Free(s);
    UfmLoad(p);
    UfmLoad(other);
    if (ok) return StrNew("Copy verified.");
    return StrNew("Check name, extension, space and any partial copy.");
  }
  if (id==13) {
    UfmInfo(p);
    return StrNew("Ready.");
  }
  if (id>=21 && id<=23) return UfmFilter(p,id);
  if (id==24) {
    p->sort=(p->sort+1)%3;
    p->pos=0;
    UfmSort(p);
    if (p->sort==1) return StrNew("Largest files first.");
    if (p->sort==2) return StrNew("Newest files first.");
    return StrNew("Sorted by name.");
  }
  if (id==25) {
    p->hidden=!p->hidden;
    UfmLoad(p);
    if (p->hidden) return StrNew("Showing hidden entries.");
    return StrNew("Hiding hidden entries.");
  }
  if (id==26 || id==27) {
    for (i=0;i<p->count;i++) UfmMark(p,p->rows[i],id==26);
    return MStrPrint("%d marked across all pages.",p->marked);
  }
  if (id>=15 && id<=17) {
    msg=UfmCreate(p,id);
    UfmLoad(p);
    UfmLoad(other);
    return msg;
  }
  if (id>=18 && id<=20) return UfmBatch(p,other,id);
  if (!e || !UfmFresh(e)) return StrNew("Select a current entry or refresh.");
  if (e->attr&RS_ATTR_DIR) {
    if (id==10 && UfmGo(p,e->full_name)) return StrNew("Folder opened.");
    return StrNew("Select a file for this action.");
  }
  if (id==28) {
    if (!b || b->attr&RS_ATTR_DIR || !UfmOnline(other) || !UfmFresh(b))
      return StrNew("Select a file in each pane.");
    if (UfmEqual(e->full_name,b->full_name)) return StrNew("The files match byte for byte.");
    return StrNew("Different stored bytes or a read error.");
  }
  if (id==12) {
    UfmHex(e);
    return StrNew("Ready.");
  }
  if (id==30) {
    if (!FilesFindMatch(e->name,"*.ISO;*.ISO.C",0))
      return StrNew("Select an ISO or ISO.C image.");
    i=MountFile(e->full_name);
    if (!i) return StrNew("Unable to mount image.");
    StrPrint(root,"%c:/",i);
    if (UfmGo(p,root)) return StrNew("Image mounted. Use Eject to unmount.");
    return StrNew("Check Drives for the mounted image.");
  }
  msg=StrNew("Ready.");
  if (id==10) Ed(e->full_name);
  if (id==11) Plain(e->full_name);
  if (id==14) {
    if (!FilesFindMatch(e->name,"*.HC;*.HC.Z",0) ||
        StrFirstOcc(e->full_name,"\"\\\n\r")) {
      Free(msg);
      return StrNew("Select a HolyC source file.");
    }
    if (UfmConfirm("Compile and execute trusted HolyC",e->full_name) &&
        UfmOnline(p) && UfmFresh(e)) PopUpFile(e->full_name);
  }
  if (id==29) {
    Free(msg);
    msg=UfmZip(e);
  }
  UfmLoad(p);
  UfmLoad(other);
  return msg;
}

I64 UfmKey(UfmDesk *ui,I64 ch,I64 sc)
{
  sc&=255;
  if (ch==CH_SHIFT_ESC) return 9;
  if (ui->menu) {
    if (ch==CH_ESC || sc==SC_F9) {
      ui->menu=0;
      return -1;
    }
    if (sc==SC_CURSOR_LEFT) return 70+(ui->menu-70+4)%5;
    if (sc==SC_CURSOR_RIGHT) return 70+(ui->menu-70+1)%5;
    if (sc==SC_CURSOR_DOWN || ch=='\t') ui->choice=(ui->choice+1)%ui->options;
    if (sc==SC_CURSOR_UP) ui->choice=(ui->choice+ui->options-1)%ui->options;
    if (ch=='\n' || ch==' ') return ui->hits[ui->choice*5];
    return -1;
  }
  if (ch==CH_ESC) {
    if (!ui->drag) return 9;
    ui->drag=0;
    return -1;
  }
  if (ch=='\n') return 10;
  if (ch==CH_BACKSPACE) return 2;
  if (ch=='\t') return 200;
  if (ch==' ') return 201;
  if (ch==CH_CTRLA) return 26;
  if (ch==CH_CTRLF) return 32;
  if (ch==CH_CTRLR) return 7;
  switch (sc) {
    case SC_F1: return 8;
    case SC_F2: return 17;
    case SC_F3: return 12;
    case SC_F4: return 10;
    case SC_F5: return 18;
    case SC_F6: return 19;
    case SC_F7: return 16;
    case SC_F8:
    case SC_DELETE: return 20;
    case SC_F9: return 70;
    case SC_F10: return 9;
    case SC_CURSOR_LEFT: return 100;
    case SC_CURSOR_RIGHT: return 101;
    case SC_CURSOR_UP: return 202;
    case SC_CURSOR_DOWN: return 203;
    case SC_HOME: return 204;
    case SC_END: return 205;
    case SC_PAGE_UP: return 206;
    case SC_PAGE_DOWN: return 207;
    case SC_INS: return 208;
  }
  return 0;
}

I64 UfmEvent(UfmDesk *ui)
{
  I64 msg,x,y,id,i,hot;
  I64 mask=(1<<MSG_KEY_DOWN)|(1<<MSG_MS_MOVE)|(1<<MSG_MS_L_DOWN)|
    (1<<MSG_MS_L_UP)|(1<<MSG_MS_R_UP)|(1<<MSG_MS_L_D_UP)|(1<<MSG_MS_R_D_UP);
  while (TRUE) {
    msg=GetMsg(&x,&y,mask);
    if (msg==MSG_KEY_DOWN) {
      id=UfmKey(ui,x,y);
      if (id) return id;
    } else {
      id=UfmAt(ui,x,y);
      if (msg==MSG_MS_MOVE) {
        if (ui->menu) {
          for (i=0;i<ui->options;i++)
            if (ui->hits[i*5]==id && ui->choice!=i) {
              ui->choice=i;
              return -1;
            }
        } else {
          hot=id;
          if (hot==100 || hot==101) hot=0;
          if (hot!=ui->hot) {
            ui->hot=hot;
            return -1;
          }
        }
      } else if (msg==MSG_MS_L_DOWN) {
        if (id>=1000 && id<1200) ui->drag=id;
      } else {
        if (ui->menu && !id) {
          ui->menu=0;
          return -1;
        }
        if (ui->drag && msg==MSG_MS_L_UP && y>=87 && y<365 &&
            ((ui->drag<1100 && x>=315 && x<618) ||
             (ui->drag>=1100 && x>=6 && x<309))) {
          id=ui->drag+600;
        } else if (ui->drag && msg==MSG_MS_L_UP && id!=ui->drag) id=0;
        else if (id>=1000 && id<1200 && msg!=MSG_MS_L_UP)
          id+=200;
        ui->drag=0;
        if (id) return id;
        return -1;
      }
    }
  }
  return 0;
}

I64 UfmSelect(UFilePane *p,I64 id)
{
  I64 code,i;
  CDirEntry *e;
  if (id>=1000) {
    code=(id-1000)/200;
    i=p->pos/UFM_ROWS*UFM_ROWS+id%100;
    if (i>=p->count) return 0;
    p->pos=i;
    e=UfmCurrent(p);
    if (code==2) UfmMark(p,e,!e->user_data);
    if (code==1) return 10;
    if (code==3) {
      if (p->marked && !e->user_data) UfmMark(p,e,TRUE);
      return 18;
    }
    return 0;
  }
  if (id==201 || id==208) {
    e=UfmCurrent(p);
    if (e) UfmMark(p,e,!e->user_data);
    if (id==208) id=203;
  }
  if (id==202) p->pos--;
  if (id==203) p->pos++;
  if (id==204) p->pos=0;
  if (id==205) p->pos=p->count-1;
  if (id==206) p->pos-=UFM_ROWS;
  if (id==207) p->pos+=UFM_ROWS;
  if (p->pos>=p->count) p->pos=p->count-1;
  if (p->pos<0) p->pos=0;
  if (id<200) {
    code=id/10;
    if (code==11 && p->pos>=UFM_ROWS) p->pos=(p->pos/UFM_ROWS-1)*UFM_ROWS;
    if (code==12 && (p->pos/UFM_ROWS+1)*UFM_ROWS<p->count)
      p->pos=(p->pos/UFM_ROWS+1)*UFM_ROWS;
    if (code==13) return 5;
    if (code==14) return 2;
    if (code==15) {
      if (p->marked) return 27;
      return 26;
    }
    if (code==16 || code==17) {
      p->sort=code-16;
      p->pos=0;
      UfmSort(p);
    }
    if (code==18) return 23;
  }
  return 0;
}

U0 UfmLoop(UFilePane *left,UFilePane *right)
{
  UFilePane *p=left,*other=right;
  UfmDesk *ui=CAlloc(sizeof(UfmDesk));
  I64 id,old_inhibit=Fs->win_inhibit;
  U8 *status=StrNew("Ready."),*msg;
  CDoc *page=NULL,*next,*display=Fs->display_doc;
  if (ui) {
    try {
      while (TRUE) {
        next=UfmPage(left,right,p,status,ui);
        if (!next) break;
        Fs->display_doc=next;
        if (page) DocDel(page);
        page=next;
        Fs->win_inhibit=old_inhibit|WIF_SELF_MS_L|WIF_SELF_MS_R;
        Refresh(1,TRUE);
        id=UfmEvent(ui);
        Fs->win_inhibit=old_inhibit;
        if (id==9) break;
        if (id>=70 && id<=74) {
          ui->choice=0;
          ui->menu=id;
        } else if (id>0) {
          ui->menu=ui->hot=ui->drag=0;
          if (id==35) {
            ui->dark=!ui->dark;
            id=0;
          }
          if (id==200) {
            if (p==left) id=101;
            else id=100;
          }
          if (id>=100) {
            if (id<200 || id>=1000) {
              p=left;
              other=right;
              if ((id<200 && id%2) || (id>=1000 && (id/100)%2)) {
                p=right;
                other=left;
              }
            }
            id=UfmSelect(p,id);
          }
          msg=NULL;
          if (id) {
            try {
              msg=UfmDispatch(p,other,id);
            } catch {
              Fs->catch_except=TRUE;
              msg=StrNew("Operation interrupted. Refresh and check both folders.");
            }
          }
          if (!msg) msg=StrNew("Ready.");
          Free(status);
          status=msg;
        }
      }
    } catch {
      PutExcept;
    }
    Fs->win_inhibit=old_inhibit;
    Fs->display_doc=display;
    if (page) DocDel(page);
    Free(ui);
  }
  Free(status);
}

U0 FileManager(U8 *left="~",U8 *right="::/")
{
  UFilePane a,b;
  I64 x1=Fs->win_left,x2=Fs->win_right,y1=Fs->win_top,y2=Fs->win_bottom;
  U8 title[144];
  I64 title_source=Fs->title_src;
  Bool ac_was_on=AutoComplete(OFF);
  MemCpy(title,Fs->task_title,sizeof(title));
  Fs->title_src=TTS_LOCKED_CONST;
  StrCpy(Fs->task_title,"File Manager");
  MemSet(&a,0,sizeof(UFilePane));
  MemSet(&b,0,sizeof(UFilePane));
  try {
    WinMax;
    if (UfmGo(&a,left) && UfmGo(&b,right)) UfmLoop(&a,&b);
    else PopUpOk("Check the two starting folders.\n");
  } catch {
    PutExcept;
  }
  UfmFree(&a);
  UfmFree(&b);
  MemCpy(Fs->task_title,title,sizeof(title));
  Fs->title_src=title_source;
  WinHorz(x1,x2);
  WinVert(y1,y2);
  if (ac_was_on) AutoComplete(ON);
}
