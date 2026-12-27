enum VehicleCategoryType {
  car, bike, cng;

  // Unknown rather than a guess: the API is free to add a category this build has never heard of.
  static VehicleCategoryType? fromName(String? name) => values.asNameMap()[name];
}

// SUMMARY
// The vehicle categories a driver can be registered under, and the lookup that turns the category
// name the API sends into one of them.
