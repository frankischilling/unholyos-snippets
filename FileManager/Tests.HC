// Tests.HC
// Exercises FileManager operations in a scratch directory.

// Run after loading FileManager.HC. Uses only a new B:/UfmTest folder.
I64 UfmTestFailures;

U0 UfmExpect(Bool ok,U8 *what)
{
  if (ok) "PASS  %s\n",what;
  else {
    "FAIL  %s\n",what;
    UfmTestFailures++;
  }
}

I64 FileManagerTest()
{
  UFilePane p;
  U8 *buf,*msg,*old,*now;
  CDirEntry *e;
  I64 i;
  CDoc *d;
  UfmDesk *ui;

  UfmTestFailures=0;
  if (!Let2Drv('B',FALSE) || !DrvIsWritable('B',FALSE) ||
      FileFind("B:/UfmTest") || !DirMk("B:/UfmTest")) {
    "Need a writable B drive with no UfmTest entry.\n";
    return -1;
  }
  old=DirCur;
  MemSet(&p,0,sizeof(UFilePane));
  UfmExpect(UfmLeaf("note.DD") && !UfmLeaf("..") && !UfmLeaf("a/b") &&
    !UfmLeaf("*") && !UfmLeaf("f;g") && !UfmLeaf("a?"),"Literal names");
  UfmExpect(UfmInside("B:/foo","B:/FOO/bar") &&
    !UfmInside("B:/foo","B:/foobar"),"Folder boundaries");
  DirMk("B:/UfmTest/From");
  DirMk("B:/UfmTest/From/Empty");
  buf=MAlloc(65539);
  for (i=0;i<65539;i++) buf[i]=i*17;
  FileWrite("B:/UfmTest/From/Data.BIN",buf,65539);
  Free(buf);
  FileWrite("B:/UfmTest/From/Zero.TXT","",0);
  FileWrite("B:/UfmTest/From/Note.DD","blue",4);
  FileWrite("B:/UfmTest/Peer.DD","gold",4);
  UfmExpect(UfmGo(&p,"B:/UfmTest") && p.count==2,"Browse");
  e=UfmCurrent(&p);
  if (e) {
    UfmMark(&p,e,TRUE);
    UfmMark(&p,e,TRUE);
    UfmExpect(p.marked==1,"Mark once");
    UfmExpect(!UfmTransfer(e,"B:/UfmTest/From/Loop",FALSE) &&
      !FileFind("B:/UfmTest/From/Loop"),"Reject self nesting");
    UfmExpect(UfmTransfer(e,"B:/UfmTest/To",FALSE),"Copy tree");
  }
  UfmExpect(IsDir("B:/UfmTest/To/Empty") &&
    FileFind("B:/UfmTest/To/Zero.TXT"),"Empty folder and file");
  UfmExpect(UfmEqual("B:/UfmTest/From/Data.BIN","B:/UfmTest/To/Data.BIN"),
    "Multi-block copy plus tail");
  UfmExpect(!UfmEqual("B:/UfmTest/From/Note.DD","B:/UfmTest/Peer.DD"),
    "Same length, different bytes");
  UfmExpect(UfmGo(&p,"B:/UfmTest/From") && p.count==4,"Enter folder");
  p.sort=1;
  UfmSort(&p);
  if (p.count==4) UfmExpect(p.rows[1]->size==65539,"Size order");
  e=FilesFind("B:/UfmTest/From/Note.DD",FUF_SINGLE);
  if (e) {
    UfmExpect(!UfmTransfer(e,"B:/UfmTest/Peer.DD",TRUE) &&
      FileFind(e->full_name) && !UfmEqual(e->full_name,"B:/UfmTest/Peer.DD"),
      "No clobber on move");
    msg=UfmZip(e);
    Free(msg);
    UfmExpect(FileFind("B:/UfmTest/From/Note.DD.Z"),"Compress");
    DirTreeDel(e);
  }
  e=FilesFind("B:/UfmTest/To",FUF_SINGLE);
  if (e) {
    UfmExpect(UfmTransfer(e,"B:/UfmTest/Renamed",TRUE) &&
      !IsDir("B:/UfmTest/To") && IsDir("B:/UfmTest/Renamed"),"Move tree");
    DirTreeDel(e);
  }
  UfmGo(&p,"B:/UfmTest");
  p.deep=TRUE;
  Free(p.mask);
  p.mask=StrNew("*.DD");
  UfmLoad(&p);
  UfmExpect(p.count==3,"Recursive file mask");
  ui=CAlloc(sizeof(UfmDesk));
  d=UfmPage(&p,&p,&p,"Testing",ui);
  UfmExpect(d!=NULL && ui->count<128,"DolDoc frame");
  UfmExpect(UfmAt(ui,40,139)==1000 && UfmAt(ui,355,139)==1100 &&
    UfmAt(ui,12,139)==1400 && UfmAt(ui,321,139)==1500,"Rows and marks");
  UfmExpect(UfmAt(ui,289,56)==18 && UfmAt(ui,264,440)==18 &&
    UfmKey(ui,0,SC_F5)==18,"Copy shortcuts");
  UfmExpect(UfmKey(ui,0,SC_F8)==20 && UfmKey(ui,0,SC_F10)==9 &&
    UfmKey(ui,CH_ESC,0)==9,"Delete and exit shortcuts");
  DocDel(d);
  UfmSelect(&p,203);
  UfmSelect(&p,201);
  UfmExpect(p.pos==1 && p.marked==1,"Row keyboard navigation");
  UfmSelect(&p,205);
  UfmSelect(&p,203);
  UfmExpect(p.pos==2 && UfmSelect(&p,1200)==10 && p.pos==0,"Open and clamp");
  UfmExpect(UfmSelect(&p,1600)==18 && p.marked==2,"Cross-pane drop");
  ui->dark=TRUE;
  ui->menu=70;
  d=UfmPage(&p,&p,&p,"Testing",ui);
  UfmExpect(d && ui->options>0 && UfmKey(ui,'\n',0)==10 &&
    UfmAt(ui,40,139)==0,"Menu shields the pane");
  UfmKey(ui,CH_ESC,0);
  UfmExpect(!ui->menu,"Esc closes the menu");
  DocDel(d);
  Free(ui);
  UfmFree(&p);
  now=DirCur;
  UfmExpect(!StrCmp(old,now),"Preserve working folder");
  Free(old);
  Free(now);
  if (!UfmTestFailures) {
    e=FilesFind("B:/UfmTest",FUF_SINGLE);
    UfmExpect(e && UfmTree(e,NULL,UFM_REMOVE) && !FileFind("B:/UfmTest"),
      "Delete fixture tree");
    DirTreeDel(e);
  }
  "%d failures\n",UfmTestFailures;
  return UfmTestFailures;
}
