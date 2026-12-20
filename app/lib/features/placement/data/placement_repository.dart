import '../../../core/repositories.dart';
import 'placement_models.dart';

/// Where the placement test comes from and where answers are scored (UI_SPEC §7).
/// Connecting a real API later = adding one ApiPlacementRepository class.
abstract class PlacementRepository {
  Future<PlacementTest> loadTest();

  Future<PlacementResult> submit(PlacementTest test, PlacementAnswers answers);
}

/// The repository the app uses (chosen in [Repositories]). Placement has no backend yet.
PlacementRepository placementRepository() => Repositories.placement();
