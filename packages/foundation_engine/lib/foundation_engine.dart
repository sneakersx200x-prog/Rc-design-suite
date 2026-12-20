/// foundation_engine — interface only in Milestone 2. No calculation is performed here yet.
library;

/// Contract every implementation of this layer must satisfy.
abstract interface class FoundationEngine {
  /// Stable identifier used in reports and the database.
  String get id;
}
