import '../utils/json_reader.dart';

/// Nâng dữ liệu từ một phiên bản lên phiên bản kế tiếp.
typedef SaveMigration = Map<String, Object?> Function(
  Map<String, Object?> sections,
);

/// Khóa là phiên bản cũ, giá trị đưa nó lên phiên bản kế tiếp. Không sửa mục đã
/// phát hành: số trong đây là số của ngày viết, không đọc từ luật hiện hành.
const saveMigrations = <int, SaveMigration>{1: _toFifteenStageChapters};

/// Chương đổi từ mười ải sang mười lăm ải. Giữ nguyên nhãn ải người chơi đã
/// thấy (2-5 vẫn là 2-5), còn trùm x-10 cũ thành x-15.
Map<String, Object?> _toFifteenStageChapters(Map<String, Object?> sections) {
  final campaign = sections.readObject('campaign');
  final cleared = campaign.readObject('cleared');
  final normal = cleared.readInt('normal', max: 100);
  final hard = cleared.readInt('hard', max: 100);
  final quests = sections.readObject('quests');
  final tutorial = sections.readObject('tutorial');
  final finished = tutorial.readList<String>('finished');
  return {
    ...sections,
    if (campaign.isNotEmpty)
      'campaign': {
        ...campaign,
        'cleared': {
          for (final difficulty in const ['normal', 'hard', 'nightmare'])
            difficulty: _stageAt(cleared.readInt(difficulty, max: 100)),
        },
        'claimedMilestones': [
          for (final stage in campaign.readList<int>('claimedMilestones'))
            _milestoneAt(stage),
        ],
        // Mốc mở dời ra xa hơn; ai đã mở thì không bị khóa lại.
        'keptUnlocks': [if (normal >= 30) 'hard', if (hard >= 50) 'nightmare'],
      },
    if (quests.isNotEmpty)
      'quests': {
        ...quests,
        'storyClaims': [
          for (final key in quests.readList<String>('storyClaims'))
            switch (key.split('.')) {
              ['stage', final stage] =>
                'stage.${_goalAt(int.tryParse(stage) ?? 0)}',
              _ => key,
            },
        ],
      },
    if (sections.readObject('tower') case final tower when tower.isNotEmpty)
      'tower': {...tower, 'highest': _floorAt(tower.readInt('highest'))},
    // Hai mục mới nằm giữa đột phá và trùm chương 1: ai đã qua trùm thì thôi.
    if (finished.contains('boss1'))
      'tutorial': {
        ...tutorial,
        'finished': [...finished, 'guard1', 'road1'],
      },
  };
}

int _stageAt(int old) =>
    old == 0 ? 0 : (old - 1) ~/ 10 * 15 + (old % 10 == 0 ? 15 : old % 10);

/// Chương 1 có mốc ở 5 và 10; các chương sau ở 3, 5, 8 và 10.
int _milestoneAt(int old) => old <= 5
    ? old
    : (old - 1) ~/ 10 * 15 +
          switch (old % 10) {
            3 => 3,
            5 => 7,
            8 => 11,
            _ => 15,
          };

int _goalAt(int old) =>
    old <= 5 ? old : (old - 1) ~/ 10 * 15 + (old % 10 == 0 ? 15 : 8);

/// Tầng tháp đi theo sức địch: tầng mới có địch cùng cấp với tầng cũ.
int _floorAt(int old) {
  const newFloors = [0, 15, 31, 45, 62, 77, 95, 114, 135, 161, 186];
  final floor = old.clamp(0, 100);
  if (floor < 10) return floor;
  final from = newFloors[floor ~/ 10];
  return floor % 10 == 0
      ? from
      : from + (newFloors[floor ~/ 10 + 1] - from) * (floor % 10) ~/ 10;
}
