import 'package:sign_saya/data/repositories/progress_repository.dart';
import 'package:sign_saya/domain/domain.dart';

/// In-memory [ProgressRepository] for tests.
///
/// State is deep-copied on the way in and out (via the JSON helpers in
/// `progress_repository.dart`) so a returned state can never mutate the
/// stored one, mirroring the real SharedPreferences round-trip.
class FakeProgressRepository implements ProgressRepository {
  ProgressState? _stored;

  FakeProgressRepository([ProgressState? initialState])
    : _stored = initialState == null ? null : _copy(initialState);

  /// A deep copy of the stored state, or `null` when nothing is stored.
  ProgressState? get storedState => _stored == null ? null : _copy(_stored!);

  bool get hasStoredState => _stored != null;

  static ProgressState _copy(ProgressState state) =>
      progressStateFromJson(progressStateToJson(state));

  @override
  Future<ProgressState> load({DateTime? now}) async {
    final stored = _stored;
    if (stored == null) {
      return ProgressState.initial(
        DateOnly.fromDateTime(now ?? DateTime.now()),
      );
    }
    return _copy(stored);
  }

  @override
  Future<void> save(ProgressState state) async {
    _stored = _copy(state);
  }

  @override
  Future<void> clear() async {
    _stored = null;
  }
}
