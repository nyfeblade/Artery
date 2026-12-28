"""Copy the Blood host and embed Artery artwork into an isolated source export."""
from pathlib import Path
from base64 import b64encode
import shutil
here = Path(__file__).resolve().parent
for file in ['adapter','preview']:
    shutil.copyfile(here/(file+'.blood.in'),'apps/artery/core/'+file+'.blood')
shutil.copyfile(here/'renderer.blood.in','apps/crimson-browser/src/artery.blood')
with open('apps/artery/core/artwork.blood','w') as f:
    f.write('namespace artery\n')
    for name,func in [('Artery Dark','wordmark_png'),('Flight Dark','ribbon_png')]:
        data = b64encode(Path('apps/artery/native/Art/'+name+'.png').read_bytes()).decode()
        f.write('priv fn '+func+'() -> str { "'+data+'" }\n')
with open('apps/artery/core/preview.blood','a') as f:
    f.write('\n'+(here/'checks.blood.in').read_text().split('namespace artery',1)[1])
