"""Chép cốt truyện 20 chương từ docs/goc/cottruyen.py thành dữ liệu của app.

Chạy: python3 tool/build_story.py
"""
import json, sys
sys.path.insert(0, 'docs/goc'); sys.dont_write_bytecode = True
from cottruyen import CT, CC

ids = {h['name']: h['id'] for h in json.load(open('assets/data/heroes.json'))}
# `lord` là người chơi, hiện bằng tên và ảnh của họ.
chapters = [{'intro': intro,
             'talk': [{'by': 'lord' if who == CC else ids[who], 'text': text} for who, text in talk],
             'ending': ending} for _, _, intro, talk, ending in CT]
with open('assets/data/story.json', 'w') as f:
    json.dump(chapters, f, ensure_ascii=False, indent=1)
