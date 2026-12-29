"""Tạo assets/data/heroes.json từ tuong.json và kynang.json trong docs/goc/so-lieu.

Chạy: python3 tool/build_heroes.py
"""

import json
import pathlib
import unicodedata

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / 'docs/goc/so-lieu'

FACTION = {'Ngụy': 'wei', 'Thục': 'shu', 'Ngô': 'wu', 'Thần': 'divine', 'Ma': 'demon'}
ROLE = {'Công': 'attacker', 'Thủ': 'guardian', 'Mưu': 'strategist', 'Trợ': 'support'}
TARGET = {
    'don': 'nearest', 'tat': 'all', 'yeu': 'weakest', 'manh': 'strongest',
    'day': 'lane', 'truoc': 'frontColumn', 'hsau': 'backColumn', 'sau': 'backRandom',
    'ng1': 'random1', 'ng2': 'random2', 'ng3': 'random3', 'ng4': 'random4',
}
ALLIES = {'doi': 0, 'yeu1': 1, 'yeu2': 2, 'yeu3': 3}
SKILL = {
    'm': 'power', 'ket': 'execute', 'hut': 'lifesteal', 'xuyen': 'pierce',
    'choang': 'stunChance', 'dot': 'burn', 'gcong': 'attackDown', 'gthu': 'defenseDown',
    'gno': 'rageDrain', 'giap': 'shield', 'h': 'heal', 'no': 'rage',
    'bcong': 'attackUp', 'bthu': 'defenseUp', 'xoa': 'cleanse',
}
PASSIVE = {
    'mau': 'health', 'cong': 'attack', 'thu': 'defense', 'toc': 'speed',
    'chimang': 'critical', 'ne': 'dodge', 'khang': 'resist', 'hut': 'lifesteal',
    'xuyen': 'pierce', 'no0': 'startRage', 'dcong': 'teamAttack', 'dmau': 'teamHealth',
    'dthu': 'teamDefense', 'dtoc': 'teamSpeed', 'dno': 'teamStartRage',
    'pcong': 'factionAttack', 'pmau': 'factionHealth',
}
TRIGGER = {
    'dau': ('onStart', {'dgiap': 'teamShield', 'giap': 'shield', 'gcong': 'attackDown', 'gthu': 'defenseDown'}),
    'vong': ('onTurn', {'hoi': 'heal', 'dhoi': 'teamHeal'}),
    'bi': ('onHurt', {'no': 'rage', 'phan': 'reflect'}),
    'nua': ('onHalfHealth', {'cong': 'attack', 'khang': 'resist', 'giap': 'shield', 'hoi': 'heal'}),
    'ha': ('onKill', {'no': 'rage', 'cong': 'attack', 'hoi': 'heal'}),
}


def slug(name: str) -> str:
    text = unicodedata.normalize('NFD', name.replace('Đ', 'D').replace('đ', 'd'))
    text = ''.join(c for c in text if not unicodedata.combining(c))
    return '_'.join(text.lower().split())


def skill(raw: list) -> dict:
    name, effect = raw
    result: dict = {'name': name}
    for key, value in effect.items():
        if key == 't':
            result['target'] = TARGET[value]
        elif key == 'ai':
            result['allies'] = ALLIES[value]
        else:
            result[SKILL[key]] = value
    return result


def passive(raw: list) -> dict:
    name, effect = raw
    result: dict = {'name': name}
    for key, value in effect.items():
        if key in TRIGGER:
            trigger, names = TRIGGER[key]
            result[trigger] = {names[k]: v for k, v in value.items()}
        else:
            result[PASSIVE[key]] = value
    return result


def main() -> None:
    heroes = json.loads((SOURCE / 'tuong.json').read_text())
    skills = json.loads((SOURCE / 'kynang.json').read_text())
    texts = json.loads((SOURCE / 'bang.json').read_text())['tuong']
    rows = []
    for name, (faction, rarity, role) in heroes.items():
        basic, ultimate, *passives = skills[name]
        text = texts[name]
        rows.append({
            'id': slug(name), 'name': name, 'faction': FACTION[faction],
            'rarity': rarity.lower(), 'role': ROLE[role], 'basicTarget': TARGET[basic],
            'basicText': text['thuong'],
            'ultimate': {**skill(ultimate), 'text': text['ult'][1]},
            'passives': [{**passive(p), 'text': t[1]} for p, t in zip(passives, text['nt'], strict=True)],
        })
    assert len({row['id'] for row in rows}) == len(rows)
    lines = ',\n'.join(json.dumps(row, ensure_ascii=False) for row in rows)
    target = ROOT / 'assets/data/heroes.json'
    target.parent.mkdir(exist_ok=True)
    target.write_text(f'[\n{lines}\n]\n')
    print(f'{len(rows)} heroes')


main()
