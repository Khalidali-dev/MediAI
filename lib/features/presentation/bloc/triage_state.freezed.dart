part of 'triage_state.dart';

T _$identity<T>(T value) => value;

mixin _$TriageState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is TriageState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'TriageState()';
  }
}

class $TriageStateCopyWith<$Res> {
  $TriageStateCopyWith(TriageState _, $Res Function(TriageState) __);
}

extension TriageStatePatterns on TriageState {
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(TriageInitial value)? initial,
    TResult Function(TriageVerifyingSkin value)? verifyingSkin,
    TResult Function(TriageSkinRejected value)? skinRejected,
    TResult Function(TriageAnalyzingSkin value)? analyzingSkin,
    TResult Function(TriageSkinAnalyzed value)? skinAnalyzed,
    TResult Function(TriageGeneratingGenUi value)? generatingGenUi,
    TResult Function(TriageSuccess value)? success,
    TResult Function(TriageFailure value)? failure,
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case TriageInitial() when initial != null:
        return initial(_that);
      case TriageVerifyingSkin() when verifyingSkin != null:
        return verifyingSkin(_that);
      case TriageSkinRejected() when skinRejected != null:
        return skinRejected(_that);
      case TriageAnalyzingSkin() when analyzingSkin != null:
        return analyzingSkin(_that);
      case TriageSkinAnalyzed() when skinAnalyzed != null:
        return skinAnalyzed(_that);
      case TriageGeneratingGenUi() when generatingGenUi != null:
        return generatingGenUi(_that);
      case TriageSuccess() when success != null:
        return success(_that);
      case TriageFailure() when failure != null:
        return failure(_that);
      case _:
        return orElse();
    }
  }

  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(TriageInitial value) initial,
    required TResult Function(TriageVerifyingSkin value) verifyingSkin,
    required TResult Function(TriageSkinRejected value) skinRejected,
    required TResult Function(TriageAnalyzingSkin value) analyzingSkin,
    required TResult Function(TriageSkinAnalyzed value) skinAnalyzed,
    required TResult Function(TriageGeneratingGenUi value) generatingGenUi,
    required TResult Function(TriageSuccess value) success,
    required TResult Function(TriageFailure value) failure,
  }) {
    final _that = this;
    switch (_that) {
      case TriageInitial():
        return initial(_that);
      case TriageVerifyingSkin():
        return verifyingSkin(_that);
      case TriageSkinRejected():
        return skinRejected(_that);
      case TriageAnalyzingSkin():
        return analyzingSkin(_that);
      case TriageSkinAnalyzed():
        return skinAnalyzed(_that);
      case TriageGeneratingGenUi():
        return generatingGenUi(_that);
      case TriageSuccess():
        return success(_that);
      case TriageFailure():
        return failure(_that);
    }
  }

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(TriageInitial value)? initial,
    TResult? Function(TriageVerifyingSkin value)? verifyingSkin,
    TResult? Function(TriageSkinRejected value)? skinRejected,
    TResult? Function(TriageAnalyzingSkin value)? analyzingSkin,
    TResult? Function(TriageSkinAnalyzed value)? skinAnalyzed,
    TResult? Function(TriageGeneratingGenUi value)? generatingGenUi,
    TResult? Function(TriageSuccess value)? success,
    TResult? Function(TriageFailure value)? failure,
  }) {
    final _that = this;
    switch (_that) {
      case TriageInitial() when initial != null:
        return initial(_that);
      case TriageVerifyingSkin() when verifyingSkin != null:
        return verifyingSkin(_that);
      case TriageSkinRejected() when skinRejected != null:
        return skinRejected(_that);
      case TriageAnalyzingSkin() when analyzingSkin != null:
        return analyzingSkin(_that);
      case TriageSkinAnalyzed() when skinAnalyzed != null:
        return skinAnalyzed(_that);
      case TriageGeneratingGenUi() when generatingGenUi != null:
        return generatingGenUi(_that);
      case TriageSuccess() when success != null:
        return success(_that);
      case TriageFailure() when failure != null:
        return failure(_that);
      case _:
        return null;
    }
  }

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function()? initial,
    TResult Function(String imagePath)? verifyingSkin,
    TResult Function(
      String imagePath,
      SkinVerificationResult verificationResult,
    )?
    skinRejected,
    TResult Function(String imagePath)? analyzingSkin,
    TResult Function(
      SkinAnalysisEntity skinAnalysis,
      SkinVerificationResult? verificationResult,
    )?
    skinAnalyzed,
    TResult Function(SkinAnalysisEntity skinAnalysis)? generatingGenUi,
    TResult Function(TriageSummaryEntity summary)? success,
    TResult Function(String message)? failure,
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case TriageInitial() when initial != null:
        return initial();
      case TriageVerifyingSkin() when verifyingSkin != null:
        return verifyingSkin(_that.imagePath);
      case TriageSkinRejected() when skinRejected != null:
        return skinRejected(_that.imagePath, _that.verificationResult);
      case TriageAnalyzingSkin() when analyzingSkin != null:
        return analyzingSkin(_that.imagePath);
      case TriageSkinAnalyzed() when skinAnalyzed != null:
        return skinAnalyzed(_that.skinAnalysis, _that.verificationResult);
      case TriageGeneratingGenUi() when generatingGenUi != null:
        return generatingGenUi(_that.skinAnalysis);
      case TriageSuccess() when success != null:
        return success(_that.summary);
      case TriageFailure() when failure != null:
        return failure(_that.message);
      case _:
        return orElse();
    }
  }

  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function() initial,
    required TResult Function(String imagePath) verifyingSkin,
    required TResult Function(
      String imagePath,
      SkinVerificationResult verificationResult,
    )
    skinRejected,
    required TResult Function(String imagePath) analyzingSkin,
    required TResult Function(
      SkinAnalysisEntity skinAnalysis,
      SkinVerificationResult? verificationResult,
    )
    skinAnalyzed,
    required TResult Function(SkinAnalysisEntity skinAnalysis) generatingGenUi,
    required TResult Function(TriageSummaryEntity summary) success,
    required TResult Function(String message) failure,
  }) {
    final _that = this;
    switch (_that) {
      case TriageInitial():
        return initial();
      case TriageVerifyingSkin():
        return verifyingSkin(_that.imagePath);
      case TriageSkinRejected():
        return skinRejected(_that.imagePath, _that.verificationResult);
      case TriageAnalyzingSkin():
        return analyzingSkin(_that.imagePath);
      case TriageSkinAnalyzed():
        return skinAnalyzed(_that.skinAnalysis, _that.verificationResult);
      case TriageGeneratingGenUi():
        return generatingGenUi(_that.skinAnalysis);
      case TriageSuccess():
        return success(_that.summary);
      case TriageFailure():
        return failure(_that.message);
    }
  }

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function()? initial,
    TResult? Function(String imagePath)? verifyingSkin,
    TResult? Function(
      String imagePath,
      SkinVerificationResult verificationResult,
    )?
    skinRejected,
    TResult? Function(String imagePath)? analyzingSkin,
    TResult? Function(
      SkinAnalysisEntity skinAnalysis,
      SkinVerificationResult? verificationResult,
    )?
    skinAnalyzed,
    TResult? Function(SkinAnalysisEntity skinAnalysis)? generatingGenUi,
    TResult? Function(TriageSummaryEntity summary)? success,
    TResult? Function(String message)? failure,
  }) {
    final _that = this;
    switch (_that) {
      case TriageInitial() when initial != null:
        return initial();
      case TriageVerifyingSkin() when verifyingSkin != null:
        return verifyingSkin(_that.imagePath);
      case TriageSkinRejected() when skinRejected != null:
        return skinRejected(_that.imagePath, _that.verificationResult);
      case TriageAnalyzingSkin() when analyzingSkin != null:
        return analyzingSkin(_that.imagePath);
      case TriageSkinAnalyzed() when skinAnalyzed != null:
        return skinAnalyzed(_that.skinAnalysis, _that.verificationResult);
      case TriageGeneratingGenUi() when generatingGenUi != null:
        return generatingGenUi(_that.skinAnalysis);
      case TriageSuccess() when success != null:
        return success(_that.summary);
      case TriageFailure() when failure != null:
        return failure(_that.message);
      case _:
        return null;
    }
  }
}

class TriageInitial implements TriageState {
  const TriageInitial();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is TriageInitial);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'TriageState.initial()';
  }
}

class TriageVerifyingSkin implements TriageState {
  const TriageVerifyingSkin({required this.imagePath});

  final String imagePath;

  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TriageVerifyingSkinCopyWith<TriageVerifyingSkin> get copyWith =>
      _$TriageVerifyingSkinCopyWithImpl<TriageVerifyingSkin>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TriageVerifyingSkin &&
            (identical(other.imagePath, imagePath) ||
                other.imagePath == imagePath));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, imagePath);
  }

  @override
  String toString() {
    return 'TriageState.verifyingSkin(imagePath: $imagePath)';
  }
}

abstract mixin class $TriageVerifyingSkinCopyWith<$Res>
    implements $TriageStateCopyWith<$Res> {
  factory $TriageVerifyingSkinCopyWith(
    TriageVerifyingSkin value,
    $Res Function(TriageVerifyingSkin) _then,
  ) = _$TriageVerifyingSkinCopyWithImpl;
  @useResult
  $Res call({String imagePath});
}

class _$TriageVerifyingSkinCopyWithImpl<$Res>
    implements $TriageVerifyingSkinCopyWith<$Res> {
  _$TriageVerifyingSkinCopyWithImpl(this._self, this._then);

  final TriageVerifyingSkin _self;
  final $Res Function(TriageVerifyingSkin) _then;

  @pragma('vm:prefer-inline')
  $Res call({Object? imagePath = null}) {
    return _then(
      TriageVerifyingSkin(
        imagePath: null == imagePath ? _self.imagePath : imagePath as String,
      ),
    );
  }
}

class TriageSkinRejected implements TriageState {
  const TriageSkinRejected({
    required this.imagePath,
    required this.verificationResult,
  });

  final String imagePath;
  final SkinVerificationResult verificationResult;

  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TriageSkinRejectedCopyWith<TriageSkinRejected> get copyWith =>
      _$TriageSkinRejectedCopyWithImpl<TriageSkinRejected>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TriageSkinRejected &&
            (identical(other.imagePath, imagePath) ||
                other.imagePath == imagePath) &&
            (identical(other.verificationResult, verificationResult) ||
                other.verificationResult == verificationResult));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, imagePath, verificationResult);
  }

  @override
  String toString() {
    return 'TriageState.skinRejected(imagePath: $imagePath, verificationResult: $verificationResult)';
  }
}

abstract mixin class $TriageSkinRejectedCopyWith<$Res>
    implements $TriageStateCopyWith<$Res> {
  factory $TriageSkinRejectedCopyWith(
    TriageSkinRejected value,
    $Res Function(TriageSkinRejected) _then,
  ) = _$TriageSkinRejectedCopyWithImpl;
  @useResult
  $Res call({String imagePath, SkinVerificationResult verificationResult});
}

class _$TriageSkinRejectedCopyWithImpl<$Res>
    implements $TriageSkinRejectedCopyWith<$Res> {
  _$TriageSkinRejectedCopyWithImpl(this._self, this._then);

  final TriageSkinRejected _self;
  final $Res Function(TriageSkinRejected) _then;

  @pragma('vm:prefer-inline')
  $Res call({Object? imagePath = null, Object? verificationResult = null}) {
    return _then(
      TriageSkinRejected(
        imagePath: null == imagePath ? _self.imagePath : imagePath as String,
        verificationResult: null == verificationResult
            ? _self.verificationResult
            : verificationResult as SkinVerificationResult,
      ),
    );
  }
}

class TriageAnalyzingSkin implements TriageState {
  const TriageAnalyzingSkin({required this.imagePath});

  final String imagePath;

  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TriageAnalyzingSkinCopyWith<TriageAnalyzingSkin> get copyWith =>
      _$TriageAnalyzingSkinCopyWithImpl<TriageAnalyzingSkin>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TriageAnalyzingSkin &&
            (identical(other.imagePath, imagePath) ||
                other.imagePath == imagePath));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, imagePath);
  }

  @override
  String toString() {
    return 'TriageState.analyzingSkin(imagePath: $imagePath)';
  }
}

abstract mixin class $TriageAnalyzingSkinCopyWith<$Res>
    implements $TriageStateCopyWith<$Res> {
  factory $TriageAnalyzingSkinCopyWith(
    TriageAnalyzingSkin value,
    $Res Function(TriageAnalyzingSkin) _then,
  ) = _$TriageAnalyzingSkinCopyWithImpl;
  @useResult
  $Res call({String imagePath});
}

class _$TriageAnalyzingSkinCopyWithImpl<$Res>
    implements $TriageAnalyzingSkinCopyWith<$Res> {
  _$TriageAnalyzingSkinCopyWithImpl(this._self, this._then);

  final TriageAnalyzingSkin _self;
  final $Res Function(TriageAnalyzingSkin) _then;

  @pragma('vm:prefer-inline')
  $Res call({Object? imagePath = null}) {
    return _then(
      TriageAnalyzingSkin(
        imagePath: null == imagePath ? _self.imagePath : imagePath as String,
      ),
    );
  }
}

class TriageSkinAnalyzed implements TriageState {
  const TriageSkinAnalyzed({
    required this.skinAnalysis,
    this.verificationResult,
  });

  final SkinAnalysisEntity skinAnalysis;
  final SkinVerificationResult? verificationResult;

  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TriageSkinAnalyzedCopyWith<TriageSkinAnalyzed> get copyWith =>
      _$TriageSkinAnalyzedCopyWithImpl<TriageSkinAnalyzed>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TriageSkinAnalyzed &&
            (identical(other.skinAnalysis, skinAnalysis) ||
                other.skinAnalysis == skinAnalysis) &&
            (identical(other.verificationResult, verificationResult) ||
                other.verificationResult == verificationResult));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, skinAnalysis, verificationResult);
  }

  @override
  String toString() {
    return 'TriageState.skinAnalyzed(skinAnalysis: $skinAnalysis, verificationResult: $verificationResult)';
  }
}

abstract mixin class $TriageSkinAnalyzedCopyWith<$Res>
    implements $TriageStateCopyWith<$Res> {
  factory $TriageSkinAnalyzedCopyWith(
    TriageSkinAnalyzed value,
    $Res Function(TriageSkinAnalyzed) _then,
  ) = _$TriageSkinAnalyzedCopyWithImpl;
  @useResult
  $Res call({
    SkinAnalysisEntity skinAnalysis,
    SkinVerificationResult? verificationResult,
  });
}

class _$TriageSkinAnalyzedCopyWithImpl<$Res>
    implements $TriageSkinAnalyzedCopyWith<$Res> {
  _$TriageSkinAnalyzedCopyWithImpl(this._self, this._then);

  final TriageSkinAnalyzed _self;
  final $Res Function(TriageSkinAnalyzed) _then;

  @pragma('vm:prefer-inline')
  $Res call({
    Object? skinAnalysis = null,
    Object? verificationResult = freezed,
  }) {
    return _then(
      TriageSkinAnalyzed(
        skinAnalysis: null == skinAnalysis
            ? _self.skinAnalysis
            : skinAnalysis as SkinAnalysisEntity,
        verificationResult: freezed == verificationResult
            ? _self.verificationResult
            : verificationResult as SkinVerificationResult?,
      ),
    );
  }
}

class TriageGeneratingGenUi implements TriageState {
  const TriageGeneratingGenUi({required this.skinAnalysis});

  final SkinAnalysisEntity skinAnalysis;

  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TriageGeneratingGenUiCopyWith<TriageGeneratingGenUi> get copyWith =>
      _$TriageGeneratingGenUiCopyWithImpl<TriageGeneratingGenUi>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TriageGeneratingGenUi &&
            (identical(other.skinAnalysis, skinAnalysis) ||
                other.skinAnalysis == skinAnalysis));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, skinAnalysis);
  }

  @override
  String toString() {
    return 'TriageState.generatingGenUi(skinAnalysis: $skinAnalysis)';
  }
}

abstract mixin class $TriageGeneratingGenUiCopyWith<$Res>
    implements $TriageStateCopyWith<$Res> {
  factory $TriageGeneratingGenUiCopyWith(
    TriageGeneratingGenUi value,
    $Res Function(TriageGeneratingGenUi) _then,
  ) = _$TriageGeneratingGenUiCopyWithImpl;
  @useResult
  $Res call({SkinAnalysisEntity skinAnalysis});
}

class _$TriageGeneratingGenUiCopyWithImpl<$Res>
    implements $TriageGeneratingGenUiCopyWith<$Res> {
  _$TriageGeneratingGenUiCopyWithImpl(this._self, this._then);

  final TriageGeneratingGenUi _self;
  final $Res Function(TriageGeneratingGenUi) _then;

  @pragma('vm:prefer-inline')
  $Res call({Object? skinAnalysis = null}) {
    return _then(
      TriageGeneratingGenUi(
        skinAnalysis: null == skinAnalysis
            ? _self.skinAnalysis
            : skinAnalysis as SkinAnalysisEntity,
      ),
    );
  }
}

class TriageSuccess implements TriageState {
  const TriageSuccess({required this.summary});

  final TriageSummaryEntity summary;

  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TriageSuccessCopyWith<TriageSuccess> get copyWith =>
      _$TriageSuccessCopyWithImpl<TriageSuccess>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TriageSuccess &&
            (identical(other.summary, summary) || other.summary == summary));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, summary);
  }

  @override
  String toString() {
    return 'TriageState.success(summary: $summary)';
  }
}

abstract mixin class $TriageSuccessCopyWith<$Res>
    implements $TriageStateCopyWith<$Res> {
  factory $TriageSuccessCopyWith(
    TriageSuccess value,
    $Res Function(TriageSuccess) _then,
  ) = _$TriageSuccessCopyWithImpl;
  @useResult
  $Res call({TriageSummaryEntity summary});
}

class _$TriageSuccessCopyWithImpl<$Res>
    implements $TriageSuccessCopyWith<$Res> {
  _$TriageSuccessCopyWithImpl(this._self, this._then);

  final TriageSuccess _self;
  final $Res Function(TriageSuccess) _then;

  @pragma('vm:prefer-inline')
  $Res call({Object? summary = null}) {
    return _then(
      TriageSuccess(
        summary: null == summary
            ? _self.summary
            : summary as TriageSummaryEntity,
      ),
    );
  }
}

class TriageFailure implements TriageState {
  const TriageFailure({required this.message});

  final String message;

  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TriageFailureCopyWith<TriageFailure> get copyWith =>
      _$TriageFailureCopyWithImpl<TriageFailure>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TriageFailure &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, message);
  }

  @override
  String toString() {
    return 'TriageState.failure(message: $message)';
  }
}

abstract mixin class $TriageFailureCopyWith<$Res>
    implements $TriageStateCopyWith<$Res> {
  factory $TriageFailureCopyWith(
    TriageFailure value,
    $Res Function(TriageFailure) _then,
  ) = _$TriageFailureCopyWithImpl;
  @useResult
  $Res call({String message});
}

class _$TriageFailureCopyWithImpl<$Res>
    implements $TriageFailureCopyWith<$Res> {
  _$TriageFailureCopyWithImpl(this._self, this._then);

  final TriageFailure _self;
  final $Res Function(TriageFailure) _then;

  @pragma('vm:prefer-inline')
  $Res call({Object? message = null}) {
    return _then(
      TriageFailure(
        message: null == message ? _self.message : message as String,
      ),
    );
  }
}
