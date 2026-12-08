enum IntentType {
  // conversation control
  yes, no, cancel, stop, help, greeting, back, changeLanguage,
  // navigation
  navigate, search, openEntity, sort, filter, clearFilters,
  // digitisation flows
  addFarmer, addAsset, raiseAlert, selectAlertType, fillTask, selectAssets,
  selectAll, next, modifySelection, openReport,
  // form control
  formFill, whatsLeft, readBack, submit, saveDraft, clearField,
  useCurrentLocation, takePhotos,
  // questions
  countQuery, assetFieldQuery, intelligenceQuery, alertsQuery, tasksQuery,
  farmerQuery,
  unknown,
}

class Intent {
  const Intent(this.type, [this.slots = const {}]);
  final IntentType type;
  final Map<String, String> slots;

  String? operator [](String k) => slots[k];

  @override
  String toString() => '$type$slots';
}
