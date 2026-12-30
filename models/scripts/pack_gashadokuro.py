# Puts Gashadokuro's bones into the game.
# The other bosses are packed by make_bosses.gd. His bones were sculpted for his preview page
# and are saved in a file called gasha-bones.json (kept in the Gashadokuro project, not in this repo).
# Run it from the main folder (it needs Python with numpy):
#   python3 models/scripts/pack_gashadokuro.py path/to/gasha-bones.json
import base64, gzip, json, re, struct, sys
import numpy as np

GAME = 'index.html'
BLOCK = re.compile(r'(<script type="text/plain" id="model-gashadokuro">)[^<]*(</script>)')

# 1. Open the bones file: a small label at the front says where each bone's numbers start
data = base64.b64decode(json.load(open(sys.argv[1]))['b64'])
label_len = struct.unpack('<I', data[:4])[0]
parts = json.loads(data[4:4 + label_len])
start = 4 + label_len

labels, body = [], b''
for name, part in parts.items():
    at, count = start + part['off'], part['nv']
    points = np.frombuffer(data, np.float32, count * 3, at).reshape(-1, 3).astype(np.float64); at += count * 12
    at += count * 4   # skip the stored normals (which way the surface faces): the game works them out itself
    colors = np.frombuffer(data, np.uint8, count * 4, at).reshape(-1, 4); at += count * 4
    tris = np.frombuffer(data, np.uint32 if part['big'] else np.uint16, part['ni'], at).astype(np.int64)

    # 2. Sort the points in the order the triangles use them. Same shape, but it zips much smaller
    used, first = np.unique(tris, return_index=True)
    order = used[np.argsort(first)]
    if len(order) > 65535: sys.exit(name + ' has too many points for the game (the limit is 65535)')
    new_number = np.zeros(count, np.int64); new_number[order] = np.arange(len(order))
    points, colors, tris = points[order], colors[order], new_number[tris].astype(np.uint16)

    # 3. Store each point as a whole number from 0 to 65535 inside the part's own box, which takes less room
    low = np.round(points.min(0), 4)
    size = np.round(np.maximum(points.max(0) - points.min(0), .001), 4)
    small = np.clip(np.round((points - low) / size * 65535), 0, 65535).astype(np.uint16)
    labels.append(dict(n=name, v=len(order), i=len(tris), lo=low.tolist(), size=size.tolist()))
    body += small.tobytes() + colors.tobytes() + tris.tobytes()

# 4. Zip it, turn it into text and swap it into the game
raw = (json.dumps(labels, separators=(',', ':')) + '\n').encode() + body
text = base64.b64encode(gzip.compress(raw, 9, mtime=0)).decode()
game = open(GAME, encoding='utf-8', newline='').read()
game, swaps = BLOCK.subn(lambda m: m[1] + text + m[2], game)
if swaps != 1: sys.exit('Could not find the model-gashadokuro block in ' + GAME + ', so nothing was changed')
open(GAME, 'w', encoding='utf-8', newline='').write(game)
print('Packed', len(labels), 'parts,', len(text), 'letters of text')
