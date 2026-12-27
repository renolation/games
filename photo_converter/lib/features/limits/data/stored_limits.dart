import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/plan.dart';
import '../domain/repositories/plan_store.dart';
import '../domain/repositories/points_repository.dart';

class StoredPointsRepository implements PointsRepository {
  const StoredPointsRepository(this._preferences);

  static const _key = 'points';

  final SharedPreferences _preferences;

  @override
  int? read() => _preferences.getInt(_key);

  @override
  Future<void> write(int points) => _preferences.setInt(_key, points);
}

/// Remembers the plan, so that it also works offline.
class StoredPlanCache implements PlanCache {
  const StoredPlanCache(this._preferences);

  static const _key = 'plan';

  final SharedPreferences _preferences;

  @override
  PlanKind? read() => PlanKind.values.asNameMap()[_preferences.getString(_key)];

  @override
  Future<void> write(PlanKind? plan) => plan == null
      ? _preferences.remove(_key)
      : _preferences.setString(_key, plan.name);
}
