p='.claude/rules/flutter-apps.md'
s=open(p,encoding='utf8',newline='').read()
for a,b in [("In a designed screen every empty state has the fox and its button, and what is awaited shows the mark that fills (`docs/brand/README.md`).","Empty states: the fox and a button; waiting: the filling mark (`docs/brand/README.md`)."),
("No key or secret in the app (E7): every `--dart-define` ships in it.","No secret in the app (E7): every `--dart-define` ships.")]:
    assert a in s; s=s.replace(a,b)
s=s.replace("Pin every dependency to an exact version; a package another workspace member also uses takes the same version.","Pin exact versions, the same across the workspace.")
open(p,'w',encoding='utf8',newline='').write(s)
