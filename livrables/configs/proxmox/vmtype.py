#!/usr/bin/env python3
# Usage: vmtype.py VMID "texte"   (tape le texte puis Entrée, clavier US)
import sys, subprocess
vmid, text = sys.argv[1], sys.argv[2]
m = {" ":"spc","-":"minus",".":"dot","/":"slash","=":"equal",",":"comma",";":"semicolon","\x27":"apostrophe","\\\\":"backslash"}
sh = {"_":"minus","|":"backslash",">":"dot","<":"comma","\"":"apostrophe",":":"semicolon","+":"equal","&":"7","*":"8","(":"9",")":"0","!":"1","@":"2","#":"3","$":"4","%":"5","^":"6"}
for c in text:
    if c.isalpha() and c.isupper(): k = "shift-" + c.lower()
    elif c.isalnum(): k = c
    elif c in m: k = m[c]
    elif c in sh: k = "shift-" + sh[c]
    else: raise SystemExit("caractère non géré: %r" % c)
    subprocess.run(["qm","sendkey",vmid,k], check=True)
subprocess.run(["qm","sendkey",vmid,"ret"], check=True)
