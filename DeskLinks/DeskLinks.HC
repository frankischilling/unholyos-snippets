// DeskLinks.HC
// Prints a DolDoc launch page with clickable file links.

U0 DeskLink(U8 *label,U8 *path)
{
  U8 *full_name=FileNameAbs(path);

  if (!full_name) {
    "Unable to resolve link target\n";
    return;
  }
  DocPrint(DocPut(),"$$LK,\"%$$Q\",A=\"FI:%$$Q\"$$\n",label,full_name);
  Free(full_name);
}

U0 DeskLinks()
{
  DocPrint(DocPut(),"$$CYAN$$UnholyOS desk$$FG$$\n");
  DeskLink("Boot guide","::/Doc/Boot.DD");
  DeskLink("Date and time demo","::/Demo/DateTime.HC");
  DeskLink("HolyC print demo","::/Demo/Print.HC");
}
