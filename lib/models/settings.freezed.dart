// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppSettings {

 AppThemeMode get themeMode;/// Install a downloaded release when the app quits. Either way, release
/// builds download new releases and offer "Restart to update" (local
/// builds never update themselves).
 bool get autoUpdate;/// Terminal text size (flterm renders from font data, not app text styles).
 double get terminalFontSize;/// Treat Option as Meta in terminals: Option+letter sends `ESC`+letter (so
/// Option+F/B jump words in zsh) instead of macOS composing a glyph (ƒ, ∫).
 bool get terminalOptionAsMeta;/// Mask the address in the Benchmark tab's target bar — for screenshots
/// and screen-sharing. Display only: the real host is still what gets
/// dialled, and nothing is masked on the way into saved runs.
 bool get blurHost;/// The Saved benchmarks tab's view, as last picked there.
 SavedView get savedView; String get benchPrompt; int get benchBatchSize;/// Null = unlimited (the server stops at EOS or its max seqlen).
 int? get benchMaxTokens;/// Null = the server's default temperature.
 double? get benchTemperature;/// Model name sent in benchmark requests (vLLM requires the real one;
/// llmd ignores it). Empty = send `zml_model`.
 String get benchModel;/// Benchmark requests generate past EOS up to the token cap.
 bool get benchIgnoreEos;/// Sent as `reasoning_effort` with benchmark requests. Empty = not sent.
 String get benchReasoningEffort;/// The text "Copy results" puts on the clipboard, with `{placeholders}`
/// filled from the run — so each person can match their team's format.
 String get benchCopyTemplate;/// Where the perf benchmark's ShareGPT dataset is (or gets downloaded).
 String get perfDatasetPath;/// `zml-smi --api` to sample chip metrics from during perf runs, as typed
/// in the Perf tool's Metrics popover: empty = the target's host on
/// [perfZmlSmiPort], or a port, host:port or URL (see `zmlSmiUrl`).
 String get perfChipMetricsUrl;/// zml-smi's port wherever only a host is given (Settings).
 int get perfZmlSmiPort;/// Last-used perf run parameters — the form remembers them so nothing has
/// to be re-entered between runs.
 PerfParams get perfParams;
/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppSettingsCopyWith<AppSettings> get copyWith => _$AppSettingsCopyWithImpl<AppSettings>(this as AppSettings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AppSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppSettings&&(identical(other.themeMode, _this.themeMode) || other.themeMode == _this.themeMode)&&(identical(other.autoUpdate, _this.autoUpdate) || other.autoUpdate == _this.autoUpdate)&&(identical(other.terminalFontSize, _this.terminalFontSize) || other.terminalFontSize == _this.terminalFontSize)&&(identical(other.terminalOptionAsMeta, _this.terminalOptionAsMeta) || other.terminalOptionAsMeta == _this.terminalOptionAsMeta)&&(identical(other.blurHost, _this.blurHost) || other.blurHost == _this.blurHost)&&(identical(other.savedView, _this.savedView) || other.savedView == _this.savedView)&&(identical(other.benchPrompt, _this.benchPrompt) || other.benchPrompt == _this.benchPrompt)&&(identical(other.benchBatchSize, _this.benchBatchSize) || other.benchBatchSize == _this.benchBatchSize)&&(identical(other.benchMaxTokens, _this.benchMaxTokens) || other.benchMaxTokens == _this.benchMaxTokens)&&(identical(other.benchTemperature, _this.benchTemperature) || other.benchTemperature == _this.benchTemperature)&&(identical(other.benchModel, _this.benchModel) || other.benchModel == _this.benchModel)&&(identical(other.benchIgnoreEos, _this.benchIgnoreEos) || other.benchIgnoreEos == _this.benchIgnoreEos)&&(identical(other.benchReasoningEffort, _this.benchReasoningEffort) || other.benchReasoningEffort == _this.benchReasoningEffort)&&(identical(other.benchCopyTemplate, _this.benchCopyTemplate) || other.benchCopyTemplate == _this.benchCopyTemplate)&&(identical(other.perfDatasetPath, _this.perfDatasetPath) || other.perfDatasetPath == _this.perfDatasetPath)&&(identical(other.perfChipMetricsUrl, _this.perfChipMetricsUrl) || other.perfChipMetricsUrl == _this.perfChipMetricsUrl)&&(identical(other.perfZmlSmiPort, _this.perfZmlSmiPort) || other.perfZmlSmiPort == _this.perfZmlSmiPort)&&(identical(other.perfParams, _this.perfParams) || other.perfParams == _this.perfParams));
}


@override
int get hashCode {
  final _this = this as AppSettings;
  return Object.hash(runtimeType,_this.themeMode,_this.autoUpdate,_this.terminalFontSize,_this.terminalOptionAsMeta,_this.blurHost,_this.savedView,_this.benchPrompt,_this.benchBatchSize,_this.benchMaxTokens,_this.benchTemperature,_this.benchModel,_this.benchIgnoreEos,_this.benchReasoningEffort,_this.benchCopyTemplate,_this.perfDatasetPath,_this.perfChipMetricsUrl,_this.perfZmlSmiPort,_this.perfParams);
}

@override
String toString() {
  final _this = this as AppSettings;
  return 'AppSettings(themeMode: ${_this.themeMode}, autoUpdate: ${_this.autoUpdate}, terminalFontSize: ${_this.terminalFontSize}, terminalOptionAsMeta: ${_this.terminalOptionAsMeta}, blurHost: ${_this.blurHost}, savedView: ${_this.savedView}, benchPrompt: ${_this.benchPrompt}, benchBatchSize: ${_this.benchBatchSize}, benchMaxTokens: ${_this.benchMaxTokens}, benchTemperature: ${_this.benchTemperature}, benchModel: ${_this.benchModel}, benchIgnoreEos: ${_this.benchIgnoreEos}, benchReasoningEffort: ${_this.benchReasoningEffort}, benchCopyTemplate: ${_this.benchCopyTemplate}, perfDatasetPath: ${_this.perfDatasetPath}, perfChipMetricsUrl: ${_this.perfChipMetricsUrl}, perfZmlSmiPort: ${_this.perfZmlSmiPort}, perfParams: ${_this.perfParams})';
}


}

/// @nodoc
abstract mixin class $AppSettingsCopyWith<$Res>  {
  factory $AppSettingsCopyWith(AppSettings value, $Res Function(AppSettings) _then) = _$AppSettingsCopyWithImpl;
@useResult
$Res call({
 AppThemeMode themeMode, bool autoUpdate, double terminalFontSize, bool terminalOptionAsMeta, bool blurHost, SavedView savedView, String benchPrompt, int benchBatchSize, int? benchMaxTokens, double? benchTemperature, String benchModel, bool benchIgnoreEos, String benchReasoningEffort, String benchCopyTemplate, String perfDatasetPath, String perfChipMetricsUrl, int perfZmlSmiPort, PerfParams perfParams
});




}
/// @nodoc
class _$AppSettingsCopyWithImpl<$Res>
    implements $AppSettingsCopyWith<$Res> {
  _$AppSettingsCopyWithImpl(this._self, this._then);

  final AppSettings _self;
  final $Res Function(AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? themeMode = null,Object? autoUpdate = null,Object? terminalFontSize = null,Object? terminalOptionAsMeta = null,Object? blurHost = null,Object? savedView = null,Object? benchPrompt = null,Object? benchBatchSize = null,Object? benchMaxTokens = freezed,Object? benchTemperature = freezed,Object? benchModel = null,Object? benchIgnoreEos = null,Object? benchReasoningEffort = null,Object? benchCopyTemplate = null,Object? perfDatasetPath = null,Object? perfChipMetricsUrl = null,Object? perfZmlSmiPort = null,Object? perfParams = null,}) {
  return _then(AppSettings(
themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as AppThemeMode,autoUpdate: null == autoUpdate ? _self.autoUpdate : autoUpdate // ignore: cast_nullable_to_non_nullable
as bool,terminalFontSize: null == terminalFontSize ? _self.terminalFontSize : terminalFontSize // ignore: cast_nullable_to_non_nullable
as double,terminalOptionAsMeta: null == terminalOptionAsMeta ? _self.terminalOptionAsMeta : terminalOptionAsMeta // ignore: cast_nullable_to_non_nullable
as bool,blurHost: null == blurHost ? _self.blurHost : blurHost // ignore: cast_nullable_to_non_nullable
as bool,savedView: null == savedView ? _self.savedView : savedView // ignore: cast_nullable_to_non_nullable
as SavedView,benchPrompt: null == benchPrompt ? _self.benchPrompt : benchPrompt // ignore: cast_nullable_to_non_nullable
as String,benchBatchSize: null == benchBatchSize ? _self.benchBatchSize : benchBatchSize // ignore: cast_nullable_to_non_nullable
as int,benchMaxTokens: freezed == benchMaxTokens ? _self.benchMaxTokens : benchMaxTokens // ignore: cast_nullable_to_non_nullable
as int?,benchTemperature: freezed == benchTemperature ? _self.benchTemperature : benchTemperature // ignore: cast_nullable_to_non_nullable
as double?,benchModel: null == benchModel ? _self.benchModel : benchModel // ignore: cast_nullable_to_non_nullable
as String,benchIgnoreEos: null == benchIgnoreEos ? _self.benchIgnoreEos : benchIgnoreEos // ignore: cast_nullable_to_non_nullable
as bool,benchReasoningEffort: null == benchReasoningEffort ? _self.benchReasoningEffort : benchReasoningEffort // ignore: cast_nullable_to_non_nullable
as String,benchCopyTemplate: null == benchCopyTemplate ? _self.benchCopyTemplate : benchCopyTemplate // ignore: cast_nullable_to_non_nullable
as String,perfDatasetPath: null == perfDatasetPath ? _self.perfDatasetPath : perfDatasetPath // ignore: cast_nullable_to_non_nullable
as String,perfChipMetricsUrl: null == perfChipMetricsUrl ? _self.perfChipMetricsUrl : perfChipMetricsUrl // ignore: cast_nullable_to_non_nullable
as String,perfZmlSmiPort: null == perfZmlSmiPort ? _self.perfZmlSmiPort : perfZmlSmiPort // ignore: cast_nullable_to_non_nullable
as int,perfParams: null == perfParams ? _self.perfParams : perfParams // ignore: cast_nullable_to_non_nullable
as PerfParams,
  ));
}

}


/// Adds pattern-matching-related methods to [AppSettings].
extension AppSettingsPatterns on AppSettings {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppSettings value)  $default,){
final _that = this;
switch (_that) {
case _AppSettings():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppSettings value)?  $default,){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AppThemeMode themeMode,  bool autoUpdate,  double terminalFontSize,  bool terminalOptionAsMeta,  bool blurHost,  SavedView savedView,  String benchPrompt,  int benchBatchSize,  int? benchMaxTokens,  double? benchTemperature,  String benchModel,  bool benchIgnoreEos,  String benchReasoningEffort,  String benchCopyTemplate,  String perfDatasetPath,  String perfChipMetricsUrl,  int perfZmlSmiPort,  PerfParams perfParams)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.themeMode,_that.autoUpdate,_that.terminalFontSize,_that.terminalOptionAsMeta,_that.blurHost,_that.savedView,_that.benchPrompt,_that.benchBatchSize,_that.benchMaxTokens,_that.benchTemperature,_that.benchModel,_that.benchIgnoreEos,_that.benchReasoningEffort,_that.benchCopyTemplate,_that.perfDatasetPath,_that.perfChipMetricsUrl,_that.perfZmlSmiPort,_that.perfParams);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AppThemeMode themeMode,  bool autoUpdate,  double terminalFontSize,  bool terminalOptionAsMeta,  bool blurHost,  SavedView savedView,  String benchPrompt,  int benchBatchSize,  int? benchMaxTokens,  double? benchTemperature,  String benchModel,  bool benchIgnoreEos,  String benchReasoningEffort,  String benchCopyTemplate,  String perfDatasetPath,  String perfChipMetricsUrl,  int perfZmlSmiPort,  PerfParams perfParams)  $default,) {final _that = this;
switch (_that) {
case _AppSettings():
return $default(_that.themeMode,_that.autoUpdate,_that.terminalFontSize,_that.terminalOptionAsMeta,_that.blurHost,_that.savedView,_that.benchPrompt,_that.benchBatchSize,_that.benchMaxTokens,_that.benchTemperature,_that.benchModel,_that.benchIgnoreEos,_that.benchReasoningEffort,_that.benchCopyTemplate,_that.perfDatasetPath,_that.perfChipMetricsUrl,_that.perfZmlSmiPort,_that.perfParams);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AppThemeMode themeMode,  bool autoUpdate,  double terminalFontSize,  bool terminalOptionAsMeta,  bool blurHost,  SavedView savedView,  String benchPrompt,  int benchBatchSize,  int? benchMaxTokens,  double? benchTemperature,  String benchModel,  bool benchIgnoreEos,  String benchReasoningEffort,  String benchCopyTemplate,  String perfDatasetPath,  String perfChipMetricsUrl,  int perfZmlSmiPort,  PerfParams perfParams)?  $default,) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.themeMode,_that.autoUpdate,_that.terminalFontSize,_that.terminalOptionAsMeta,_that.blurHost,_that.savedView,_that.benchPrompt,_that.benchBatchSize,_that.benchMaxTokens,_that.benchTemperature,_that.benchModel,_that.benchIgnoreEos,_that.benchReasoningEffort,_that.benchCopyTemplate,_that.perfDatasetPath,_that.perfChipMetricsUrl,_that.perfZmlSmiPort,_that.perfParams);case _:
  return null;

}
}

}

/// @nodoc


class _AppSettings implements AppSettings {
  const _AppSettings({this.themeMode = AppThemeMode.system, this.autoUpdate = true, this.terminalFontSize = 14.0, this.terminalOptionAsMeta = true, this.blurHost = false, this.savedView = SavedView.cards, this.benchPrompt = defaultBenchmarkPrompt, this.benchBatchSize = 16, this.benchMaxTokens, this.benchTemperature, this.benchModel = '', this.benchIgnoreEos = false, this.benchReasoningEffort = '', this.benchCopyTemplate = defaultResultTemplate, required this.perfDatasetPath, this.perfChipMetricsUrl = defaultChipMetricsUrl, this.perfZmlSmiPort = defaultZmlSmiPort, this.perfParams = const PerfParams()});
  

@override@JsonKey() final  AppThemeMode themeMode;
/// Install a downloaded release when the app quits. Either way, release
/// builds download new releases and offer "Restart to update" (local
/// builds never update themselves).
@override@JsonKey() final  bool autoUpdate;
/// Terminal text size (flterm renders from font data, not app text styles).
@override@JsonKey() final  double terminalFontSize;
/// Treat Option as Meta in terminals: Option+letter sends `ESC`+letter (so
/// Option+F/B jump words in zsh) instead of macOS composing a glyph (ƒ, ∫).
@override@JsonKey() final  bool terminalOptionAsMeta;
/// Mask the address in the Benchmark tab's target bar — for screenshots
/// and screen-sharing. Display only: the real host is still what gets
/// dialled, and nothing is masked on the way into saved runs.
@override@JsonKey() final  bool blurHost;
/// The Saved benchmarks tab's view, as last picked there.
@override@JsonKey() final  SavedView savedView;
@override@JsonKey() final  String benchPrompt;
@override@JsonKey() final  int benchBatchSize;
/// Null = unlimited (the server stops at EOS or its max seqlen).
@override final  int? benchMaxTokens;
/// Null = the server's default temperature.
@override final  double? benchTemperature;
/// Model name sent in benchmark requests (vLLM requires the real one;
/// llmd ignores it). Empty = send `zml_model`.
@override@JsonKey() final  String benchModel;
/// Benchmark requests generate past EOS up to the token cap.
@override@JsonKey() final  bool benchIgnoreEos;
/// Sent as `reasoning_effort` with benchmark requests. Empty = not sent.
@override@JsonKey() final  String benchReasoningEffort;
/// The text "Copy results" puts on the clipboard, with `{placeholders}`
/// filled from the run — so each person can match their team's format.
@override@JsonKey() final  String benchCopyTemplate;
/// Where the perf benchmark's ShareGPT dataset is (or gets downloaded).
@override final  String perfDatasetPath;
/// `zml-smi --api` to sample chip metrics from during perf runs, as typed
/// in the Perf tool's Metrics popover: empty = the target's host on
/// [perfZmlSmiPort], or a port, host:port or URL (see `zmlSmiUrl`).
@override@JsonKey() final  String perfChipMetricsUrl;
/// zml-smi's port wherever only a host is given (Settings).
@override@JsonKey() final  int perfZmlSmiPort;
/// Last-used perf run parameters — the form remembers them so nothing has
/// to be re-entered between runs.
@override@JsonKey() final  PerfParams perfParams;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppSettingsCopyWith<_AppSettings> get copyWith => __$AppSettingsCopyWithImpl<_AppSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppSettings&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.autoUpdate, autoUpdate) || other.autoUpdate == autoUpdate)&&(identical(other.terminalFontSize, terminalFontSize) || other.terminalFontSize == terminalFontSize)&&(identical(other.terminalOptionAsMeta, terminalOptionAsMeta) || other.terminalOptionAsMeta == terminalOptionAsMeta)&&(identical(other.blurHost, blurHost) || other.blurHost == blurHost)&&(identical(other.savedView, savedView) || other.savedView == savedView)&&(identical(other.benchPrompt, benchPrompt) || other.benchPrompt == benchPrompt)&&(identical(other.benchBatchSize, benchBatchSize) || other.benchBatchSize == benchBatchSize)&&(identical(other.benchMaxTokens, benchMaxTokens) || other.benchMaxTokens == benchMaxTokens)&&(identical(other.benchTemperature, benchTemperature) || other.benchTemperature == benchTemperature)&&(identical(other.benchModel, benchModel) || other.benchModel == benchModel)&&(identical(other.benchIgnoreEos, benchIgnoreEos) || other.benchIgnoreEos == benchIgnoreEos)&&(identical(other.benchReasoningEffort, benchReasoningEffort) || other.benchReasoningEffort == benchReasoningEffort)&&(identical(other.benchCopyTemplate, benchCopyTemplate) || other.benchCopyTemplate == benchCopyTemplate)&&(identical(other.perfDatasetPath, perfDatasetPath) || other.perfDatasetPath == perfDatasetPath)&&(identical(other.perfChipMetricsUrl, perfChipMetricsUrl) || other.perfChipMetricsUrl == perfChipMetricsUrl)&&(identical(other.perfZmlSmiPort, perfZmlSmiPort) || other.perfZmlSmiPort == perfZmlSmiPort)&&(identical(other.perfParams, perfParams) || other.perfParams == perfParams));
}


@override
int get hashCode {
    return Object.hash(runtimeType,themeMode,autoUpdate,terminalFontSize,terminalOptionAsMeta,blurHost,savedView,benchPrompt,benchBatchSize,benchMaxTokens,benchTemperature,benchModel,benchIgnoreEos,benchReasoningEffort,benchCopyTemplate,perfDatasetPath,perfChipMetricsUrl,perfZmlSmiPort,perfParams);
}

@override
String toString() {
    return 'AppSettings(themeMode: $themeMode, autoUpdate: $autoUpdate, terminalFontSize: $terminalFontSize, terminalOptionAsMeta: $terminalOptionAsMeta, blurHost: $blurHost, savedView: $savedView, benchPrompt: $benchPrompt, benchBatchSize: $benchBatchSize, benchMaxTokens: $benchMaxTokens, benchTemperature: $benchTemperature, benchModel: $benchModel, benchIgnoreEos: $benchIgnoreEos, benchReasoningEffort: $benchReasoningEffort, benchCopyTemplate: $benchCopyTemplate, perfDatasetPath: $perfDatasetPath, perfChipMetricsUrl: $perfChipMetricsUrl, perfZmlSmiPort: $perfZmlSmiPort, perfParams: $perfParams)';
}


}

/// @nodoc
abstract mixin class _$AppSettingsCopyWith<$Res> implements $AppSettingsCopyWith<$Res> {
  factory _$AppSettingsCopyWith(_AppSettings value, $Res Function(_AppSettings) _then) = __$AppSettingsCopyWithImpl;
@override @useResult
$Res call({
 AppThemeMode themeMode, bool autoUpdate, double terminalFontSize, bool terminalOptionAsMeta, bool blurHost, SavedView savedView, String benchPrompt, int benchBatchSize, int? benchMaxTokens, double? benchTemperature, String benchModel, bool benchIgnoreEos, String benchReasoningEffort, String benchCopyTemplate, String perfDatasetPath, String perfChipMetricsUrl, int perfZmlSmiPort, PerfParams perfParams
});




}
/// @nodoc
class __$AppSettingsCopyWithImpl<$Res>
    implements _$AppSettingsCopyWith<$Res> {
  __$AppSettingsCopyWithImpl(this._self, this._then);

  final _AppSettings _self;
  final $Res Function(_AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? themeMode = null,Object? autoUpdate = null,Object? terminalFontSize = null,Object? terminalOptionAsMeta = null,Object? blurHost = null,Object? savedView = null,Object? benchPrompt = null,Object? benchBatchSize = null,Object? benchMaxTokens = freezed,Object? benchTemperature = freezed,Object? benchModel = null,Object? benchIgnoreEos = null,Object? benchReasoningEffort = null,Object? benchCopyTemplate = null,Object? perfDatasetPath = null,Object? perfChipMetricsUrl = null,Object? perfZmlSmiPort = null,Object? perfParams = null,}) {
  return _then(_AppSettings(
themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as AppThemeMode,autoUpdate: null == autoUpdate ? _self.autoUpdate : autoUpdate // ignore: cast_nullable_to_non_nullable
as bool,terminalFontSize: null == terminalFontSize ? _self.terminalFontSize : terminalFontSize // ignore: cast_nullable_to_non_nullable
as double,terminalOptionAsMeta: null == terminalOptionAsMeta ? _self.terminalOptionAsMeta : terminalOptionAsMeta // ignore: cast_nullable_to_non_nullable
as bool,blurHost: null == blurHost ? _self.blurHost : blurHost // ignore: cast_nullable_to_non_nullable
as bool,savedView: null == savedView ? _self.savedView : savedView // ignore: cast_nullable_to_non_nullable
as SavedView,benchPrompt: null == benchPrompt ? _self.benchPrompt : benchPrompt // ignore: cast_nullable_to_non_nullable
as String,benchBatchSize: null == benchBatchSize ? _self.benchBatchSize : benchBatchSize // ignore: cast_nullable_to_non_nullable
as int,benchMaxTokens: freezed == benchMaxTokens ? _self.benchMaxTokens : benchMaxTokens // ignore: cast_nullable_to_non_nullable
as int?,benchTemperature: freezed == benchTemperature ? _self.benchTemperature : benchTemperature // ignore: cast_nullable_to_non_nullable
as double?,benchModel: null == benchModel ? _self.benchModel : benchModel // ignore: cast_nullable_to_non_nullable
as String,benchIgnoreEos: null == benchIgnoreEos ? _self.benchIgnoreEos : benchIgnoreEos // ignore: cast_nullable_to_non_nullable
as bool,benchReasoningEffort: null == benchReasoningEffort ? _self.benchReasoningEffort : benchReasoningEffort // ignore: cast_nullable_to_non_nullable
as String,benchCopyTemplate: null == benchCopyTemplate ? _self.benchCopyTemplate : benchCopyTemplate // ignore: cast_nullable_to_non_nullable
as String,perfDatasetPath: null == perfDatasetPath ? _self.perfDatasetPath : perfDatasetPath // ignore: cast_nullable_to_non_nullable
as String,perfChipMetricsUrl: null == perfChipMetricsUrl ? _self.perfChipMetricsUrl : perfChipMetricsUrl // ignore: cast_nullable_to_non_nullable
as String,perfZmlSmiPort: null == perfZmlSmiPort ? _self.perfZmlSmiPort : perfZmlSmiPort // ignore: cast_nullable_to_non_nullable
as int,perfParams: null == perfParams ? _self.perfParams : perfParams // ignore: cast_nullable_to_non_nullable
as PerfParams,
  ));
}


}

// dart format on
