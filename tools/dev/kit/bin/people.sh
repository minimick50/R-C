#!/bin/bash
# people.sh out.png : the ten close-ups on one sheet, to hold against tools/dev/golden/people.jpg
S=@S@; rm -rf $S/em/pa
$S/bin/pic people $S/em/pa 100 > $S/em/pa.txt 2>&1; grep "SCRIPT\|PEOPLE" $S/em/pa.txt
$S/bin/strip $1 5 400 $(ls $S/em/pa/p_*.png)
# Broken pixels show as black dots in the crowd, each with a glow round it (see far_figure.gdshader). There must be none.
$S/pyenv/bin/python -c "
from PIL import Image; import numpy as np, glob
a = np.asarray(Image.open(glob.glob('$S/em/pa/p_*_crowd.png')[0]).convert('RGB')).astype(int); print('PEOPLE broken pixels in the crowd:', int((a.max(2) < 12).sum()))"
