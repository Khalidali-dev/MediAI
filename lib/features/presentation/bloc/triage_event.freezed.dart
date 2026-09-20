part of 'triage_event.dart';

T _$identity<T>(T value) => value;

mixin _$TriageEvent {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is TriageEvent);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'TriageEvent()';
  }
}

class $TriageEventCopyWith<$Res> {
  $TriageEventCopyWith(TriageEvent _, $Res Function(TriageEvent) __);
}

extension TriageEventPatterns on TriageEvent {
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(PickAndAnalyzeImage value)? pickAndAnalyzeImage,
    TResult Function(SubmitFullTriage value)? submitFullTriage,
    TResult Function(ResetTriage value)? resetTriage,
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case PickAndAnalyzeImage() when pickAndAnalyzeImage != null:
        return pickAndAnalyzeImage(_that);
      case SubmitFullTriage() when submitFullTriage != null:
        return submitFullTriage(_that);
      case ResetTriage() when resetTriage != null:
        return resetTriage(_that);
      case _:
        return orElse();
    }
  }

  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(PickAndAnalyzeImage value) pickAndAnalyzeImage,
    required TResult Function(SubmitFullTriage value) submitFullTriage,
    required TResult Function(ResetTriage value) resetTriage,
  }) {
    final _that = this;
    switch (_that) {
      case PickAndAnalyzeImage():
        return pickAndAnalyzeImage(_that);
      case SubmitFullTriage():
        return submitFullTriage(_that);
      case ResetTriage():
        return resetTriage(_that);
    }
  }

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(PickAndAnalyzeImage value)? pickAndAnalyzeImage,
    TResult? Function(SubmitFullTriage value)? submitFullTriage,
    TResult? Function(ResetTriage value)? resetTriage,
  }) {
    final _that = this;
    switch (_that) {
      case PickAndAnalyzeImage() when pickAndAnalyzeImage != null:
        return pickAndAnalyzeImage(_that);
      case SubmitFullTriage() when submitFullTriage != null:
        return submitFullTriage(_that);
      case ResetTriage() when resetTriage != null:
        return resetTriage(_that);
      case _:
        return null;
    }
  }

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String imagePath)? pickAndAnalyzeImage,
    TResult Function(String symptoms, String? medication)? submitFullTriage,
    TResult Function()? resetTriage,
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case PickAndAnalyzeImage() when pickAndAnalyzeImage != null:
        return pickAndAnalyzeImage(_that.imagePath);
      case SubmitFullTriage() when submitFullTriage != null:
        return submitFullTriage(_that.symptoms, _that.medication);
      case ResetTriage() when resetTriage != null:
        return resetTriage();
      case _:
        return orElse();
    }
  }

  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(String imagePath) pickAndAnalyzeImage,
    required TResult Function(String symptoms, String? medication)
    submitFullTriage,
    required TResult Function() resetTriage,
  }) {
    final _that = this;
    switch (_that) {
      case PickAndAnalyzeImage():
        return pickAndAnalyzeImage(_that.imagePath);
      case SubmitFullTriage():
        return submitFullTriage(_that.symptoms, _that.medication);
      case ResetTriage():
        return resetTriage();
    }
  }

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String imagePath)? pickAndAnalyzeImage,
    TResult? Function(String symptoms, String? medication)? submitFullTriage,
    TResult? Function()? resetTriage,
  }) {
    final _that = this;
    switch (_that) {
      case PickAndAnalyzeImage() when pickAndAnalyzeImage != null:
        return pickAndAnalyzeImage(_that.imagePath);
      case SubmitFullTriage() when submitFullTriage != null:
        return submitFullTriage(_that.symptoms, _that.medication);
      case ResetTriage() when resetTriage != null:
        return resetTriage();
      case _:
        return null;
    }
  }
}

class PickAndAnalyzeImage implements TriageEvent {
  const PickAndAnalyzeImage({required this.imagePath});

  final String imagePath;

  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PickAndAnalyzeImageCopyWith<PickAndAnalyzeImage> get copyWith =>
      _$PickAndAnalyzeImageCopyWithImpl<PickAndAnalyzeImage>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PickAndAnalyzeImage &&
            (identical(other.imagePath, imagePath) ||
                other.imagePath == imagePath));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, imagePath);
  }

  @override
  String toString() {
    return 'TriageEvent.pickAndAnalyzeImage(imagePath: $imagePath)';
  }
}

abstract mixin class $PickAndAnalyzeImageCopyWith<$Res>
    implements $TriageEventCopyWith<$Res> {
  factory $PickAndAnalyzeImageCopyWith(
    PickAndAnalyzeImage value,
    $Res Function(PickAndAnalyzeImage) _then,
  ) = _$PickAndAnalyzeImageCopyWithImpl;
  @useResult
  $Res call({String imagePath});
}

class _$PickAndAnalyzeImageCopyWithImpl<$Res>
    implements $PickAndAnalyzeImageCopyWith<$Res> {
  _$PickAndAnalyzeImageCopyWithImpl(this._self, this._then);

  final PickAndAnalyzeImage _self;
  final $Res Function(PickAndAnalyzeImage) _then;

  @pragma('vm:prefer-inline')
  $Res call({Object? imagePath = null}) {
    return _then(
      PickAndAnalyzeImage(
        imagePath: null == imagePath ? _self.imagePath : imagePath as String,
      ),
    );
  }
}

class SubmitFullTriage implements TriageEvent {
  const SubmitFullTriage({required this.symptoms, this.medication});

  final String symptoms;
  final String? medication;

  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SubmitFullTriageCopyWith<SubmitFullTriage> get copyWith =>
      _$SubmitFullTriageCopyWithImpl<SubmitFullTriage>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SubmitFullTriage &&
            (identical(other.symptoms, symptoms) ||
                other.symptoms == symptoms) &&
            (identical(other.medication, medication) ||
                other.medication == medication));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, symptoms, medication);
  }

  @override
  String toString() {
    return 'TriageEvent.submitFullTriage(symptoms: $symptoms, medication: $medication)';
  }
}

abstract mixin class $SubmitFullTriageCopyWith<$Res>
    implements $TriageEventCopyWith<$Res> {
  factory $SubmitFullTriageCopyWith(
    SubmitFullTriage value,
    $Res Function(SubmitFullTriage) _then,
  ) = _$SubmitFullTriageCopyWithImpl;
  @useResult
  $Res call({String symptoms, String? medication});
}

class _$SubmitFullTriageCopyWithImpl<$Res>
    implements $SubmitFullTriageCopyWith<$Res> {
  _$SubmitFullTriageCopyWithImpl(this._self, this._then);

  final SubmitFullTriage _self;
  final $Res Function(SubmitFullTriage) _then;

  @pragma('vm:prefer-inline')
  $Res call({Object? symptoms = null, Object? medication = freezed}) {
    return _then(
      SubmitFullTriage(
        symptoms: null == symptoms ? _self.symptoms : symptoms as String,
        medication: freezed == medication
            ? _self.medication
            : medication as String?,
      ),
    );
  }
}

class ResetTriage implements TriageEvent {
  const ResetTriage();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is ResetTriage);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'TriageEvent.resetTriage()';
  }
}
